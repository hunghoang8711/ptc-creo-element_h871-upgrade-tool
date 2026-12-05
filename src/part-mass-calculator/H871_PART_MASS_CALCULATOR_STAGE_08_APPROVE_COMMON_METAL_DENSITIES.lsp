;;; ============================================================================
;;; H871 PART MASS CALCULATOR - STAGE 08: APPROVE COMMON METAL DENSITIES
;;; Target: PTC Creo Elements/Direct Modeling 18.1
;;;
;;; Command:
;;;   H871_PMC_APPROVE_COMMON_METAL_DENSITIES
;;;
;;; Scope:
;;;   6061 A6061 = 2700 kg/m^3
;;;   201  SUS201 = 7930 kg/m^3
;;;   304  SUS304 = 7930 kg/m^3
;;;   400  SS400  = 7850 kg/m^3
;;;
;;; This command edits ONLY the separate physical-density DB in the user's
;;; Home directory. It does not write CAD Density Instance/Base properties.
;;; A timestamped backup is created before any DB change.
;;;
;;; Existing numeric values are never overwritten. A target record must be
;;; either NIL/UNAPPROVED or already contain this exact approved value.
;;; Remaining five material records are preserved unchanged.
;;; ============================================================================

(in-package :cl-user)
(use-package :oli)

(defparameter *h871-pmc-s08-db-filename*
  "H871_PMC_MATERIAL_DENSITY_DB.lsp")

(defparameter *h871-pmc-s08-targets*
  '((6061 "A6061" 2700
     "REFERENCE"
     "Nominal 6061 density 2.70 g/cm^3 (2700 kg/m^3). Aluminum Association Teal Sheets, Dec 2025: https://www.aluminum.org/sites/default/files/2026-01/Teal%20Sheets%20December%202025.pdf")
    (201 "SUS201" 7930
     "REFERENCE"
     "JIS G 4310 specific-gravity table groups SUS201 at 7.93. SUSALL product catalog: https://www.susall.co.jp/wp-content/themes/common/assets/images/products.pdf ; cross-check Yamco: https://steel.yamco.co.jp/en/guide/specific_gravity/")
    (304 "SUS304" 7930
     "REFERENCE"
     "SUS304 density 7.93 g/cm^3. Inoue stainless material table: https://www.kk-inoue.co.jp/en/material_stainless-en/ ; Nippon Steel: https://www.nipponsteel.com/en/product/stainless/steel_shape/")
    (400 "SS400" 7850
     "REFERENCE"
     "JIS G3101 SS400 nominal density 7850 kg/m^3. Hakudo SS400 round-bar catalog: https://www.hakudo.co.jp/e-catalog-japan/e-stock/book/pdf/342.pdf")))

(defun h871-pmc-s08-db-path ()
  (merge-pathnames *h871-pmc-s08-db-filename*
                   (user-homedir-pathname)))

(defun h871-pmc-s08-find-records (records code)
  (let ((found nil))
    (dolist (record records)
      (when (and (listp record)
                 (equal (getf record :code) code))
        (push record found)))
    (nreverse found)))

(defun h871-pmc-s08-copy-text-file (source destination)
  (with-open-file (in source :direction :input)
    (with-open-file (out destination
                         :direction :output
                         :if-exists :error
                         :if-does-not-exist :create)
      (loop for ch = (read-char in nil nil)
            while ch
            do (write-char ch out))))
  destination)

(defun h871-pmc-s08-write-db (path records)
  (with-open-file (stream path
                   :direction :output
                   :if-exists :supersede
                   :if-does-not-exist :create)
    (format stream ";;; H871 PMC - PHYSICAL MATERIAL DENSITY DATABASE~%")
    (format stream ";;; Units: kg/m^3. Approved reference values are documented per record.~%")
    (format stream "(in-package :cl-user)~%~%")
    (format stream "(defparameter *h871-pmc-material-density-db*~%  '(")
    (dolist (record records)
      (format stream
        "~%    (:code ~S :name ~S :density-kg-m3 ~S :source ~S :reference ~S :active ~S)"
        (getf record :code)
        (getf record :name)
        (getf record :density-kg-m3)
        (getf record :source)
        (getf record :reference)
        (getf record :active)))
    (format stream "))~%"))
  path)

(defun h871-pmc-s08-validate-targets (records)
  ;; Return one property list; do not depend on multiple-value propagation.
  (let ((errors nil)
        (diagnostics nil)
        (changes 0)
        (already-approved 0))
    (dolist (target *h871-pmc-s08-targets*)
      (let* ((code (first target))
             (name (second target))
             (density (third target))
             (matches (h871-pmc-s08-find-records records code)))
        (if (/= (length matches) 1)
            (push (format nil "Code ~D must occur exactly once; found ~D."
                          code (length matches))
                  errors)
          (let* ((record (first matches))
                 (current-density (getf record :density-kg-m3))
                 (source (getf record :source))
                 (reference (getf record :reference))
                 (active (getf record :active)))
            (push (format nil
                    "Code ~D: name=~S density=~S source=~S reference-present=~S active=~S"
                    code (getf record :name) current-density source
                    (and (stringp reference) (> (length reference) 0)) active)
                  diagnostics)
            (unless (equal (getf record :name) name)
              (push (format nil "Code ~D name mismatch; expected ~A."
                            code name)
                    errors))
            (unless (eq active t)
              (push (format nil "Code ~D is not active; refusing to activate automatically."
                            code)
                    errors))
            (cond
              ((null current-density)
               (unless (equal source "UNAPPROVED")
                 (push (format nil "Code ~D has NIL density but source is not UNAPPROVED."
                               code)
                       errors))
               (incf changes))
              ((and (numberp current-density)
                    (= current-density density)
                    (equal source "REFERENCE")
                    (stringp reference)
                    (> (length reference) 0))
               (incf already-approved))
              (t
               (push (format nil
                       "Code ~D already has a different/nonstandard approval; value was not overwritten."
                       code)
                     errors)))))))
    (list :ok (null errors)
          :changes changes
          :already-approved already-approved
          :errors (nreverse errors)
          :diagnostics (nreverse diagnostics))))
(defun h871-pmc-s08-apply ()
  (let* ((path (h871-pmc-s08-db-path))
         (backup nil)
         (records nil)
         (changes 0)
         (already-approved 0)
         (errors nil))
    (unless (probe-file path)
      (sd-display-error
        (format nil "Density database not found: ~A" (namestring path)))
      (return-from h871-pmc-s08-apply nil))
    (load path)
    (setf records *h871-pmc-material-density-db*)
    (unless (listp records)
      (sd-display-error "Density database root is not a list. No changes made.")
      (return-from h871-pmc-s08-apply nil))
    (let* ((validation (h871-pmc-s08-validate-targets records))
           (ok (getf validation :ok))
           (change-count (getf validation :changes))
           (approved-count (getf validation :already-approved))
           (validation-errors (getf validation :errors))
           (diagnostics (getf validation :diagnostics)))
      (setf changes change-count
            already-approved approved-count
            errors validation-errors)
      (unless ok
        (let ((report (merge-pathnames
                        "H871_PMC_STAGE08_DIAGNOSTIC.txt"
                        (user-homedir-pathname))))
          (with-open-file (s report :direction :output
                                  :if-exists :supersede
                                  :if-does-not-exist :create)
            (format s "STAGE 08 VALIDATION FAILED - NO DATABASE CHANGE~%")
            (format s "Database: ~A~%~%" (namestring path))
            (format s "TARGET RECORD SNAPSHOT~%")
            (dolist (line diagnostics) (format s "~A~%" line))
            (format s "~%VALIDATION ERRORS~%")
            (dolist (line validation-errors) (format s "- ~A~%" line)))
          (sd-display-error
            (format nil
              "Stage 08 stopped; database was NOT changed.~%Diagnostic report: ~A~%~{ - ~A~%~}"
              (namestring report) validation-errors)))
        (return-from h871-pmc-s08-apply nil)))
    (when (> changes 0)
      (setf backup
        (merge-pathnames
          (format nil "H871_PMC_MATERIAL_DENSITY_DB_PRE_STAGE08_~D.lsp"
                  (get-universal-time))
          (user-homedir-pathname)))
      (h871-pmc-s08-copy-text-file path backup)
      (dolist (target *h871-pmc-s08-targets*)
        (let* ((record (first (h871-pmc-s08-find-records records (first target)))))
          (when (null (getf record :density-kg-m3))
            (setf (getf record :density-kg-m3) (third target)
                  (getf record :source) (fourth target)
                  (getf record :reference) (fifth target)))))
      (h871-pmc-s08-write-db path records)
      (load path)
      (setf records *h871-pmc-material-density-db*))
    (let ((approved 0)
          (pending 0))
      (dolist (record records)
        (if (and (numberp (getf record :density-kg-m3))
                 (> (getf record :density-kg-m3) 0)
                 (eq (getf record :active) t))
            (incf approved)
          (when (null (getf record :density-kg-m3))
            (incf pending))))
      (sd-display-message
        (format nil
          "H871 PMC Stage 08 complete.~%Newly approved: ~D~%Already approved: ~D~%Total active numeric densities: ~D~%Pending NIL records: ~D~%Database: ~A~%Backup: ~A~%Next: run H871_PMC_DENSITY_APPROVAL_AUDIT."
          changes already-approved approved pending
          (namestring path)
          (if backup (namestring backup) "Not required"))))
    (values t changes already-approved path backup)))

(sd-defdialog 'h871_pmc_approve_common_metal_densities
  :dialog-title "H871 PMC - Approve Common Metal Densities"
  :variables nil
  :ok-action '(progn
                (h871-pmc-s08-apply)
                (sd-return-from-ok-action)))

;;; ============================================================================
;;; END STAGE 08
;;; ============================================================================
