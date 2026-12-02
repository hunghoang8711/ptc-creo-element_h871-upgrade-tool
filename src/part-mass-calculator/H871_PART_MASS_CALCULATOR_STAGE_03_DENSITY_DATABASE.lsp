;;; ============================================================================
;;; H871 PART MASS CALCULATOR - STAGE 03: PHYSICAL DENSITY DATABASE
;;; Target: PTC Creo Elements/Direct Modeling 18.1
;;;
;;; Commands:
;;;   H871_PMC_DENSITY_DB_SETUP  - create editable database template if absent
;;;   H871_PMC_DENSITY_DB_CHECK  - load and validate the database
;;;
;;; Database file:
;;;   H871_PMC_MATERIAL_DENSITY_DB.lsp in the user's home directory.
;;;
;;; IMPORTANT:
;;; - CAD Density Instance/Base codes are NOT physical material densities.
;;; - No physical density values are pre-filled or guessed.
;;; - Enter approved kg/m^3 values in the database file.
;;; - This stage does not calculate mass or modify CAD properties.
;;; ============================================================================

(in-package :cl-user)
(use-package :oli)

(defparameter *h871-pmc-s03-db-filename*
  "H871_PMC_MATERIAL_DENSITY_DB.lsp")

(defparameter *h871-pmc-s03-material-catalog*
  '((6061 "A6061")
    (201  "SUS201")
    (304  "SUS304")
    (400  "SS400")
    (10   "POM")
    (20   "Bakelit")
    (30   "MC")
    (40   "MIKA")
    (50   "PU")))

(defparameter *h871-pmc-material-density-db* nil)

(defun h871-pmc-s03-db-path ()
  (merge-pathnames *h871-pmc-s03-db-filename*
                   (user-homedir-pathname)))

(defun h871-pmc-s03-write-template (path)
  (with-open-file
    (stream path
      :direction :output
      :if-exists :error
      :if-does-not-exist :create)
    (format stream ";;; H871 PMC - EDITABLE PHYSICAL MATERIAL DENSITY DATABASE~%")
    (format stream ";;; Units: kg/m^3. Enter only approved values.~%")
    (format stream ";;; Keep :density-kg-m3 NIL until a value is verified.~%")
    (format stream ";;; :source should identify USER or REFERENCE.~%")
    (format stream ";;; :reference should identify the material standard/source.~%~%")
    (format stream "(in-package :cl-user)~%~%")
    (format stream "(defparameter *h871-pmc-material-density-db*~%  '(")
    (dolist (entry *h871-pmc-s03-material-catalog*)
      (format stream "~%    (:code ~D :name ~S :density-kg-m3 nil :source \"UNAPPROVED\" :reference \"\" :active t)"
        (first entry) (second entry)))
    (format stream "))~%")
    (format stream "~%;;; Add or edit records using the same property structure.~%"))
  path)

(defun h871-pmc-s03-setup ()
  (let ((path (h871-pmc-s03-db-path)))
    (if (probe-file path)
        (sd-display-message
          (format nil
            "H871 PMC density database already exists; it was NOT overwritten.~%File: ~A"
            (namestring path)))
      (progn
        (h871-pmc-s03-write-template path)
        (sd-display-message
          (format nil
            "H871 PMC density database template created.~%No physical density values were assumed.~%Edit the file and enter approved kg/m^3 values.~%File: ~A"
            (namestring path)))))
    path))

(defun h871-pmc-s03-catalog-name (code)
  (second (assoc code *h871-pmc-s03-material-catalog* :test #'equal)))

(defun h871-pmc-s03-record-value (record key)
  (getf record key))

(defun h871-pmc-s03-valid-density-p (value)
  (and (numberp value)
       (> value 0)))

(defun h871-pmc-s03-validate-records (records)
  (let ((errors nil)
        (seen-codes nil)
        (valid-count 0)
        (pending-count 0))
    (unless (listp records)
      (push "Database root is not a list." errors)
      (return-from h871-pmc-s03-validate-records
        (values nil 0 0 errors)))
    (dolist (record records)
      (let* ((code (h871-pmc-s03-record-value record :code))
             (name (h871-pmc-s03-record-value record :name))
             (density (h871-pmc-s03-record-value record :density-kg-m3))
             (source (h871-pmc-s03-record-value record :source))
             (reference (h871-pmc-s03-record-value record :reference)))
        (cond
          ((not (integerp code))
           (push (format nil "Invalid/missing material code in record: ~S" record) errors))
          ((member code seen-codes :test #'equal)
           (push (format nil "Duplicate material code: ~D" code) errors))
          (t (push code seen-codes)))
        (unless (and (stringp name) (> (length name) 0))
          (push (format nil "Missing material name for code ~S." code) errors))
        (unless (member code (mapcar #'first *h871-pmc-s03-material-catalog*) :test #'equal)
          (push (format nil "Unrecognized material code: ~S." code) errors))
        (unless (member source '("USER" "REFERENCE" "UNAPPROVED") :test #'equal)
          (push (format nil "Invalid source for code ~S; use USER, REFERENCE or UNAPPROVED." code) errors))
        (unless (stringp reference)
          (push (format nil "Reference/source description must be text for code ~S." code) errors))
        (if (null density)
            (incf pending-count)
          (if (h871-pmc-s03-valid-density-p density)
              (incf valid-count)
            (push (format nil "Density for code ~S must be a positive number in kg/m^3 or NIL." code) errors)))))
    (values (null errors) valid-count pending-count (nreverse errors))))

(defun h871-pmc-s03-check ()
  (let* ((path (h871-pmc-s03-db-path))
         (report (merge-pathnames
                   "H871_PMC_DENSITY_DB_CHECK.txt"
                   (user-homedir-pathname)))
         (loaded nil)
         (load-error nil)
         (valid-count 0)
         (pending-count 0)
         (errors nil))
    (unless (probe-file path)
      (sd-display-error
        (format nil "Density database not found.~%Run H871_PMC_DENSITY_DB_SETUP first.~%Expected: ~A"
          (namestring path)))
      (return-from h871-pmc-s03-check nil))
    (handler-case
      (progn
        (load path)
        (setf loaded t))
      (error (condition)
        (setf load-error (princ-to-string condition))))
    (when loaded
      (multiple-value-bind (ok valid pending validation-errors)
          (h871-pmc-s03-validate-records *h871-pmc-material-density-db*)
        (setf valid-count valid
              pending-count pending
              errors validation-errors)
        (unless ok
          (setf loaded nil))))
    (with-open-file
      (stream report
        :direction :output :if-exists :supersede :if-does-not-exist :create)
      (format stream "H871 PMC - PHYSICAL DENSITY DATABASE CHECK~%")
      (format stream "Target: Creo Elements/Direct Modeling 18.1~%")
      (format stream "Database: ~A~%~%" (namestring path))
      (cond
        (load-error
         (format stream "STATUS: LOAD ERROR~%Details: ~A~%" load-error))
        (loaded
         (format stream "STATUS: STRUCTURE VALID~%")
         (format stream "Records with numeric density: ~D~%" valid-count)
         (format stream "Records pending approval/value: ~D~%" pending-count))
        (t
         (format stream "STATUS: INVALID DATABASE~%")))
      (when errors
        (format stream "~%ERRORS~%")
        (dolist (message errors)
          (format stream "- ~A~%" message)))
      (format stream "~%No CAD Density fields were read or modified by this stage.~%"))
    (sd-display-message
      (format nil
        "H871 PMC density database check complete.~%Status: ~A~%Numeric density records: ~D~%Pending records: ~D~%Report: ~A"
        (if loaded "STRUCTURE VALID" (if load-error "LOAD ERROR" "INVALID"))
        valid-count pending-count (namestring report)))
    (values loaded valid-count pending-count report)))

(sd-defdialog 'h871_pmc_density_db_setup
  :dialog-title "H871 PMC - Setup Material Density Database"
  :variables nil
  :ok-action '(progn
                (h871-pmc-s03-setup)
                (sd-return-from-ok-action)))

(sd-defdialog 'h871_pmc_density_db_check
  :dialog-title "H871 PMC - Check Material Density Database"
  :variables nil
  :ok-action '(progn
                (h871-pmc-s03-check)
                (sd-return-from-ok-action)))

;;; ============================================================================
;;; END STAGE 03
;;; ============================================================================
