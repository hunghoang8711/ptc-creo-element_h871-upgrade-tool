;;; ============================================================================
;;; H871 PART MASS CALCULATOR - STAGE 07: DENSITY APPROVAL AUDIT
;;; Target: PTC Creo Elements/Direct Modeling 18.1
;;;
;;; Command: H871_PMC_DENSITY_APPROVAL_AUDIT
;;; Requires Stage 04 mass engine to be loaded first.
;;;
;;; This command is READ-ONLY. It does not edit the density DB, assign values,
;;; or modify CAD Density properties. It checks the approval metadata required
;;; before Stage 04/06 may use a physical density value.
;;; ============================================================================

(in-package :oli)

(defparameter *h871-pmc-s07-material-catalog*
  '((6061 "A6061")
    (201 "SUS201")
    (304 "SUS304")
    (400 "SS400")
    (10 "POM")
    (20 "Bakelit")
    (30 "MC")
    (40 "MIKA")
    (50 "PU")))

(defparameter *h871-pmc-s07-report-filename*
  "H871_PMC_DENSITY_APPROVAL_AUDIT.txt")

(defun h871-pmc-s07-report-path ()
  (merge-pathnames *h871-pmc-s07-report-filename*
                   (user-homedir-pathname)))

(defun h871-pmc-s07-find-code (code records)
  (find-if (lambda (record) (equal code (getf record :code))) records))

(defun h871-pmc-s07-audit (records)
  (let ((errors nil)
        (seen nil)
        (approved 0)
        (pending 0)
        (inactive 0)
        (lines nil))
    (unless (listp records)
      (return-from h871-pmc-s07-audit
        (values nil 0 0 0
                '("Density DB root is not a list.") nil)))
    (dolist (record records)
      (let* ((code (and (listp record) (getf record :code)))
             (name (and (listp record) (getf record :name)))
             (density (and (listp record) (getf record :density-kg-m3)))
             (source (and (listp record) (getf record :source)))
             (reference (and (listp record) (getf record :reference)))
             (active (and (listp record) (getf record :active)))
             (catalog-entry (assoc code *h871-pmc-s07-material-catalog*)))
        (when (null catalog-entry)
          (push (format nil "Unknown/missing material code: ~S" code) errors))
        (when (member code seen :test #'equal)
          (push (format nil "Duplicate material code: ~S" code) errors))
        (push code seen)
        (when (and catalog-entry (not (equal name (second catalog-entry))))
          (push (format nil "Material name mismatch for code ~S; expected ~A, got ~S."
                        code (second catalog-entry) name) errors))
        (unless (or (eq active t) (null active))
          (push (format nil "Active flag for code ~S must be T or NIL." code) errors))
        (unless (stringp reference)
          (push (format nil "Reference for code ~S must be a string." code) errors))
        (cond
          ((null density)
           (incf pending)
           (unless (equal source "UNAPPROVED")
             (push (format nil "Code ~S has NIL density but source is not UNAPPROVED." code) errors)))
          ((not (and (numberp density) (> density 0)))
           (push (format nil "Density for code ~S must be positive kg/m^3 or NIL." code) errors))
          ((not (member source '("USER" "REFERENCE") :test #'equal))
           (push (format nil "Numeric density for code ~S must use source USER or REFERENCE." code) errors))
          ((or (not (stringp reference)) (= (length reference) 0))
           (push (format nil "Numeric density for code ~S requires a non-empty reference/approval note." code) errors))
          (t
           (if active
               (incf approved)
             (incf inactive)))
        )
        (push (list code name density source reference active) lines)))
    (dolist (entry *h871-pmc-s07-material-catalog*)
      (unless (member (first entry) seen :test #'equal)
        (push (format nil "Missing required material record: ~A (code ~D)." (second entry) (first entry)) errors)))
    (values (null errors) approved pending inactive
            (nreverse errors) (nreverse lines))))

(defun h871-pmc-s07-run ()
  (unless (fboundp 'h871-pmc-s04-load-density-db)
    (sd-display-error
      "H871 PMC Stage 07 requires Stage 04 mass engine. Load Stage 04 first.")
    (return-from h871-pmc-s07-run nil))
  (multiple-value-bind (records db-path db-error)
      (h871-pmc-s04-load-density-db)
    (when db-error
      (sd-display-error
        (format nil "H871 PMC Stage 07 cannot load density DB.~%~A" db-error))
      (return-from h871-pmc-s07-run nil))
    (multiple-value-bind (valid approved pending inactive errors lines)
        (h871-pmc-s07-audit records)
      (let ((report (h871-pmc-s07-report-path)))
        (with-open-file
          (s report :direction :output :if-exists :supersede
                   :if-does-not-exist :create)
          (format s "H871 PMC - PHYSICAL DENSITY APPROVAL AUDIT~%")
          (format s "Target: Creo Elements/Direct Modeling 18.1~%")
          (format s "Database: ~A~%~%" (namestring db-path))
          (format s "CODE | MATERIAL | DENSITY_kg_m3 | SOURCE | REFERENCE | ACTIVE~%")
          (dolist (line lines)
            (format s "~S | ~A | ~S | ~A | ~A | ~S~%"
              (first line) (second line) (third line) (fourth line)
              (fifth line) (sixth line)))
          (format s "~%SUMMARY~%")
          (format s "Active approved numeric density records: ~D~%" approved)
          (format s "Pending NIL density records: ~D~%" pending)
          (format s "Approved but inactive records: ~D~%" inactive)
          (format s "Database metadata status: ~A~%"
            (if valid "VALID" "INVALID"))
          (format s "Mass calculation readiness: ~A~%"
            (if (and valid (> approved 0)) "PARTIAL - CHECK PENDING MATERIALS"
              "NO - NO ACTIVE APPROVED DENSITIES"))
          (when errors
            (format s "~%ERRORS~%")
            (dolist (message errors) (format s "- ~A~%" message)))
          (format s "~%READ-ONLY AUDIT: no database or CAD properties were modified.~%"))
        (sd-display-message
          (format nil
            "H871 PMC Density Approval Audit complete.~%Metadata: ~A~%Active approved densities: ~D~%Pending: ~D~%Inactive: ~D~%Report: ~A"
            (if valid "VALID" "INVALID") approved pending inactive
            (namestring report)))
        (values valid approved pending inactive errors report)))))

(sd-defdialog 'h871_pmc_density_approval_audit
  :dialog-title "H871 PMC - Density Approval Audit"
  :variables nil
  :ok-action '(progn
                (h871-pmc-s07-run)
                (sd-return-from-ok-action)))

;;; ============================================================================
;;; END STAGE 07
;;; ============================================================================
