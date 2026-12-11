;;; ============================================================================
;;; H871 PART MASS CALCULATOR - CONSOLIDATED SINGLE-FILE CANDIDATE
;;; Target: PTC Creo Elements/Direct Modeling 18.1
;;; Candidate: RC01 - engineering integration build, NOT YET runtime accepted
;;;
;;; USER WORKFLOW
;;;   1. LOAD this file once.
;;;   2. Run H871_PART_MASS_CALCULATOR to calculate an Assembly total.
;;;   3. Other manager commands are included in this same file:
;;;      H871_PMC_OTHER_SETUP / ADD / EDIT / DELETE / LIST / CLEAR
;;;      H871_PMC_DENSITY_DB_SETUP / CHECK
;;;      H871_PMC_DENSITY_APPROVAL_AUDIT
;;;      H871_PMC_APPROVE_COMMON_METAL_DENSITIES
;;;
;;; The persistent physical-density and Other databases remain separate data
;;; files in the user's Home directory. They are NOT additional LISP modules
;;; that the user must LOAD. Backups and text reports are also stored there.
;;;
;;; Consolidated from the separately runtime-tested development stages.
;;; This file has not yet been loaded or runtime-tested in Modeling 18.1.
;;; Do not replace or delete the Stage source files.
;;; ============================================================================


;;; ===== CONSOLIDATED MODULE BOUNDARY =====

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


;;; ===== CONSOLIDATED MODULE BOUNDARY =====

;;; ============================================================================
;;; H871 PART MASS CALCULATOR - STAGE 04: MASS CALCULATION ENGINE
;;; Target: PTC Creo Elements/Direct Modeling 18.1
;;;
;;; Internal engine functions used by the consolidated main command.
;;; Requires the persistent physical-density DB created by included setup.
;;; The standalone Stage 04 dialog is intentionally omitted from RC01.
;;;
;;; Volume unit: mm^3 (accepted by user after known-cube API comparison).
;;; Physical density unit: kg/m^3.
;;; Formula: mass_kg = volume_mm3 * density_kg_m3 / 1,000,000,000.
;;;
;;; This stage calculates only exact mapped Process-Material occurrences
;;; with an approved numeric physical density. Missing/invalid records are
;;; excluded and cause INCOMPLETE status. No CAD properties are modified.
;;; ============================================================================

(in-package :oli)

(defparameter *h871-pmc-s04-density-api-multiplier* 1000.0)
(defparameter *h871-pmc-s04-max-visited* 100000)
(defparameter *h871-pmc-s04-db-filename*
  "H871_PMC_MATERIAL_DENSITY_DB.lsp")

(defun h871-pmc-s04-db-path ()
  (merge-pathnames *h871-pmc-s04-db-filename*
                   (user-homedir-pathname)))

(defun h871-pmc-s04-name (obj)
  (or (sd-inq-obj-basename obj) "<NO NAME>"))

(defun h871-pmc-s04-path (obj)
  (or (sd-inq-obj-pathname obj) "<NO PATH>"))

(defun h871-pmc-s04-num-equal (a b)
  (and (numberp a) (numberp b)
       (<= (abs (- a b)) 0.0000001)))

(defun h871-pmc-s04-process-label (code)
  (or (cadr (find-if
    (lambda (x) (h871-pmc-s04-num-equal code (car x)))
    '((1 "CNC") (2 "KH") (3 "CG") (4 "COVER"))))
    "UNKNOWN"))

(defun h871-pmc-s04-material-entry (code)
  (find-if
    (lambda (x) (h871-pmc-s04-num-equal code (car x)))
    '((6061 "A6061") (201 "SUS201") (304 "SUS304")
      (400 "SS400") (10 "POM") (20 "Bakelit")
      (30 "MC") (40 "MIKA") (50 "PU"))))

(defun h871-pmc-s04-material-label (code)
  (or (cadr (h871-pmc-s04-material-entry code)) "UNKNOWN"))

(defun h871-pmc-s04-known-process-p (code)
  (not (null (member code '(1 2 3 4) :test #'h871-pmc-s04-num-equal))))

(defun h871-pmc-s04-known-material-p (code)
  (not (null (find-if
    (lambda (known) (h871-pmc-s04-num-equal code known))
    '(6061 201 304 400 10 20 30 40 50)))))

(defun h871-pmc-s04-mapped-pair (part)
  (let* ((raw-i (sd-inq-part-density part :instance))
         (raw-b (sd-inq-part-density part :contents))
         (i (when (numberp raw-i)
              (/ raw-i *h871-pmc-s04-density-api-multiplier*)))
         (b (when (numberp raw-b)
              (/ raw-b *h871-pmc-s04-density-api-multiplier*))))
    (when (and (h871-pmc-s04-known-process-p i)
               (h871-pmc-s04-known-material-p b))
      (list i b))))

(defun h871-pmc-s04-read-volume (part)
  (sd-call-cmds
    (get_vol_prop :for_part :part part :volume)
    :failure nil))

(defun h871-pmc-s04-find-density-record (material-code records)
  (find-if
    (lambda (record)
      (h871-pmc-s04-num-equal
        material-code (getf record :code)))
    records))

(defun h871-pmc-s04-approved-density (record)
  (let ((density (and record (getf record :density-kg-m3)))
        (source (and record (getf record :source)))
        (active (and record (getf record :active))))
    (when (and active
               (numberp density) (> density 0)
               (member source '("USER" "REFERENCE") :test #'equal))
      density)))

(defun h871-pmc-s04-load-density-db ()
  (let ((path (h871-pmc-s04-db-path)))
    (unless (probe-file path)
      (return-from h871-pmc-s04-load-density-db
        (values nil nil "Density database file not found.")))
    ;; Bind *package* so the database's IN-PACKAGE form cannot leak
    ;; into the active Creo Modeling session.
    (let ((*package* (find-package :oli)))
      (load path))
    (let ((records cl-user::*h871-pmc-material-density-db*))
      (if (listp records)
          (values records path nil)
        (values nil path "Database variable is not a list.")))))

(defun h871-pmc-s04-write-report
    (assembly rows visited stopped database-path)
  (let ((report
          (merge-pathnames
            "H871_PART_MASS_CALCULATOR_STAGE_04.txt"
            (user-homedir-pathname)))
        (valid-mass-count 0)
        (density-missing-count 0)
        (unmapped-count 0)
        (volume-failed-count 0)
        (total 0.0d0))
    (dolist (row rows)
      (case (getf row :status)
        (:ok (incf valid-mass-count)
             (incf total (getf row :mass)))
        (:density-missing (incf density-missing-count))
        (:unmapped (incf unmapped-count))
        (:volume-failed (incf volume-failed-count))))
    (with-open-file
      (stream report
        :direction :output :if-exists :supersede :if-does-not-exist :create)
      (format stream "H871 PART MASS CALCULATOR - STAGE 04~%")
      (format stream "Target: Creo Elements/Direct Modeling 18.1~%")
      (format stream "Assembly: ~A~%" (h871-pmc-s04-path assembly))
      (format stream "Density database: ~A~%" (namestring database-path))
      (format stream "Volume unit: mm^3~%Physical density unit: kg/m^3~%Mass unit: kg~%")
      (format stream "Formula: Volume_mm3 * Density_kg_m3 / 1000000000~%")
      (format stream "Traversal visited objects: ~D~%" visited)
      (format stream "Safety limit reached: ~A~%~%" (if stopped "YES" "NO"))
      (format stream "STATUS | PROCESS | MATERIAL | PART | VOLUME_mm3 | DENSITY_kg_m3 | MASS_kg | PATH~%")
      (dolist (row (reverse rows))
        (format stream "~A | ~A | ~A | ~A | ~S | ~S | ~S | ~A~%"
          (getf row :status-label)
          (getf row :process-label)
          (getf row :material-label)
          (getf row :name)
          (getf row :volume)
          (getf row :density)
          (getf row :mass)
          (getf row :path)))
      (format stream "~%SUMMARY~%")
      (format stream "Mapped Part occurrences with calculated mass: ~D~%" valid-mass-count)
      (format stream "Mapped occurrences missing approved physical density: ~D~%" density-missing-count)
      (format stream "Unmapped/incomplete Density occurrences: ~D~%" unmapped-count)
      (format stream "Mapped occurrences with Volume failure: ~D~%" volume-failed-count)
      (format stream "Assembly mapped mass subtotal (kg): ~,9F~%" total)
      (format stream "Overall status: ~A~%"
        (if (or stopped
                (= (+ valid-mass-count density-missing-count
                      unmapped-count volume-failed-count) 0)
                (> density-missing-count 0)
                (> unmapped-count 0)
                (> volume-failed-count 0))
            "INCOMPLETE" "COMPLETE"))
      (format stream "~%NOTE: Other/manual rows are not implemented in Stage 04 and are not included in this subtotal.~%"))
    (values report total valid-mass-count density-missing-count
            unmapped-count volume-failed-count)))

(defun h871-pmc-s04-run (assembly)
  (unless (and assembly (sd-inq-assembly-p assembly))
    (sd-display-error "H871 PMC: Please select a valid Assembly.")
    (return-from h871-pmc-s04-run nil))
  (multiple-value-bind (records db-path db-error)
      (h871-pmc-s04-load-density-db)
    (when db-error
      (sd-display-error
        (format nil "H871 PMC: Cannot load density database.~%~A" db-error))
      (return-from h871-pmc-s04-run nil))
    (let ((stack (list assembly))
          (visited 0)
          (rows nil)
          (stopped nil))
      (loop while stack do
        (when (>= visited *h871-pmc-s04-max-visited*)
          (setf stopped t stack nil))
        (when stack
          (let ((obj (pop stack)))
            (incf visited)
            (when (sd-inq-part-p obj)
            (let* ((pair (h871-pmc-s04-mapped-pair obj))
                   (row
                     (list :name (h871-pmc-s04-name obj)
                           :path (h871-pmc-s04-path obj)
                           :process-label "UNMAPPED"
                           :material-label "UNMAPPED"
                           :status :unmapped
                           :status-label "UNMAPPED"
                           :volume nil :density nil :mass nil)))
              (when pair
                (let* ((process (car pair))
                       (material (cadr pair))
                       (material-record
                         (h871-pmc-s04-find-density-record material records))
                       (density
                         (h871-pmc-s04-approved-density material-record))
                       (volume (h871-pmc-s04-read-volume obj)))
                  (setf (getf row :process-label)
                          (h871-pmc-s04-process-label process)
                        (getf row :material-label)
                          (h871-pmc-s04-material-label material)
                        (getf row :volume) volume
                        (getf row :density) density)
                  (cond
                    ((not (and (numberp volume) (> volume 0)))
                     (setf (getf row :status) :volume-failed
                           (getf row :status-label) "VOLUME_FAILED"))
                    ((null density)
                     (setf (getf row :status) :density-missing
                           (getf row :status-label) "DENSITY_MISSING"))
                    (t
                     (let ((mass
                             (/ (* (coerce volume 'double-float)
                                   (coerce density 'double-float))
                                1000000000.0d0)))
                       (setf (getf row :status) :ok
                             (getf row :status-label) "OK"
                             (getf row :mass) mass)))))
              )
              ;; Keep every Part occurrence, including unmapped occurrences.
              (push row rows)))
          ;; Child traversal must run for both Assemblies and Parts.
          (dolist (child (sd-inq-obj-children obj))
            (push child stack)))))
      (multiple-value-bind
          (report total ok missing unmapped failed)
          (h871-pmc-s04-write-report
            assembly rows visited stopped db-path)
        (sd-display-message
          (format nil
            "H871 PMC Stage 04 complete.~%Calculated mapped occurrences: ~D~%Density missing: ~D~%Unmapped: ~D~%Volume failures: ~D~%Mapped mass subtotal: ~,6F kg~%Status: ~A~%Report: ~A"
            ok missing unmapped failed total
            (if (or stopped
                    (= (+ ok missing unmapped failed) 0)
                    (> missing 0) (> unmapped 0) (> failed 0))
                "INCOMPLETE" "COMPLETE")
            (namestring report)))
        (values report total)))))

;;; Stage 04 standalone dialog omitted from consolidated product; engine helpers retained.

;;; ============================================================================
;;; END STAGE 04
;;; ============================================================================


;;; ===== CONSOLIDATED MODULE BOUNDARY =====

;;; H871 PMC STAGE 05 - OTHER / MANUAL MASS
;;; Target: Creo Elements/Direct Modeling 18.1
;;; Commands: H871_PMC_OTHER_SETUP / ADD / EDIT / DELETE / LIST / CLEAR
;;; Row total = quantity * unit mass (kg). No CAD properties are modified.

(in-package :oli)

(defparameter *h871-pmc-s05-db-filename* "H871_PMC_OTHER_MASS_DB.lsp")

(defun h871-pmc-s05-path ()
  (merge-pathnames *h871-pmc-s05-db-filename* (user-homedir-pathname)))

(defun h871-pmc-s05-report-path ()
  (merge-pathnames "H871_PMC_OTHER_MASS_REPORT.txt" (user-homedir-pathname)))

(defun h871-pmc-s05-valid-row-p (row)
  (and (listp row)
       (integerp (getf row :id)) (> (getf row :id) 0)
       (stringp (getf row :item)) (> (length (getf row :item)) 0)
       (integerp (getf row :quantity)) (> (getf row :quantity) 0)
       (numberp (getf row :unit-mass-kg)) (>= (getf row :unit-mass-kg) 0)
       (stringp (getf row :note))))

(defun h871-pmc-s05-read-db ()
  (let ((path (h871-pmc-s05-path)))
    (unless (probe-file path)
      (return-from h871-pmc-s05-read-db
        (values nil nil "Database missing. Run H871_PMC_OTHER_SETUP.")))
    (let ((*package* (find-package :cl-user)))
      (load path))
    (let ((rows cl-user::*h871-pmc-other-mass-rows*))
      (unless (and (listp rows) (every #'h871-pmc-s05-valid-row-p rows))
        (return-from h871-pmc-s05-read-db
          (values nil path "Database contains invalid rows.")))
      (values rows path nil))))

(defun h871-pmc-s05-write-db (rows)
  (let ((path (h871-pmc-s05-path)))
    (with-open-file (s path :direction :output :if-exists :supersede
                            :if-does-not-exist :create)
      (format s ";;; H871 PMC - OTHER / MANUAL MASS DATABASE~%")
      (format s ";;; Quantity = pieces; unit mass = kg.~%")
      (format s "(in-package :cl-user)~%")
      (format s "(defparameter *h871-pmc-other-mass-rows* '~%  ")
      (prin1 rows s)
      (format s ")~%"))
    path))

;;; Make a plain-text backup before the destructive CLEAR operation.
;;; File-copy is implemented with character streams for Modeling compatibility.
(defun h871-pmc-s05-copy-text-file (source destination)
  (with-open-file (in source :direction :input)
    (with-open-file (out destination
                         :direction :output
                         :if-exists :error
                         :if-does-not-exist :create)
      (loop for ch = (read-char in nil nil)
            while ch
            do (write-char ch out))))
  destination)

(defun h871-pmc-s05-clear-backup-path ()
  (let ((stamp (get-universal-time))
        (suffix 0)
        (candidate nil))
    (loop
      (setq candidate
        (merge-pathnames
          (format nil "H871_PMC_OTHER_MASS_DB_PRE_CLEAR_~D_~D.lsp"
                  stamp suffix)
          (user-homedir-pathname)))
      (unless (probe-file candidate)
        (return candidate))
      (incf suffix))))

;;; Avoid sequence keyword arguments for Modeling 18.1 compatibility.
(defun h871-pmc-s05-next-id (rows)
  (let ((max-id 0))
    (dolist (r rows)
      (when (> (getf r :id) max-id)
        (setq max-id (getf r :id))))
    (1+ max-id)))

(defun h871-pmc-s05-find-row (row-id rows)
  (dolist (r rows nil)
    (when (= (getf r :id) row-id)
      (return r))))

(defun h871-pmc-s05-total (row)
  (* (getf row :quantity) (getf row :unit-mass-kg)))

(defun h871-pmc-s05-setup ()
  (let ((path (h871-pmc-s05-path)))
    (if (probe-file path)
        (sd-display-message
          (format nil "Other database already exists; not overwritten.~%~A"
                  (namestring path)))
        (progn
          (h871-pmc-s05-write-db nil)
          (sd-display-message
            (format nil "Empty Other database created.~%~A"
                    (namestring path)))))
    path))

(defun h871-pmc-s05-add (item quantity unit-mass note)
  (multiple-value-bind (rows path err) (h871-pmc-s05-read-db)
    (when err
      (sd-display-error (format nil "H871 PMC: ~A" err))
      (return-from h871-pmc-s05-add nil))
    (unless (and (stringp item) (> (length item) 0)
                 (integerp quantity) (> quantity 0)
                 (numberp unit-mass) (>= unit-mass 0)
                 (stringp note))
      (sd-display-error "Invalid row: item required; quantity positive integer; unit mass >= 0.")
      (return-from h871-pmc-s05-add nil))
    (let* ((row (list :id (h871-pmc-s05-next-id rows)
                      :item item :quantity quantity
                      :unit-mass-kg unit-mass :note note))
           (new-rows (append rows (list row))))
      (h871-pmc-s05-write-db new-rows)
      (sd-display-message
        (format nil "Other row added. ID ~D; total ~,6F kg.~%~A"
                (getf row :id) (h871-pmc-s05-total row) (namestring path)))
      row)))

(defun h871-pmc-s05-edit (row-id item quantity unit-mass note)
  (multiple-value-bind (rows path err) (h871-pmc-s05-read-db)
    (when err
      (sd-display-error (format nil "H871 PMC: ~A" err))
      (return-from h871-pmc-s05-edit nil))
    (unless (and (integerp row-id) (> row-id 0)
                 (stringp item) (> (length item) 0)
                 (integerp quantity) (> quantity 0)
                 (numberp unit-mass) (>= unit-mass 0)
                 (stringp note))
      (sd-display-error "Invalid row ID or field value.")
      (return-from h871-pmc-s05-edit nil))
    (unless (h871-pmc-s05-find-row row-id rows)
      (sd-display-error (format nil "Row ID ~D not found." row-id))
      (return-from h871-pmc-s05-edit nil))
    (h871-pmc-s05-write-db
      (mapcar (lambda (r)
                (if (= (getf r :id) row-id)
                    (list :id row-id :item item :quantity quantity
                          :unit-mass-kg unit-mass :note note)
                    r))
              rows))
    (sd-display-message
      (format nil "Other row ~D updated. Total ~,6F kg.~%~A"
              row-id (* quantity unit-mass) (namestring path)))
    t))

(defun h871-pmc-s05-delete (row-id)
  (multiple-value-bind (rows path err) (h871-pmc-s05-read-db)
    (when err
      (sd-display-error (format nil "H871 PMC: ~A" err))
      (return-from h871-pmc-s05-delete nil))
    (unless (h871-pmc-s05-find-row row-id rows)
      (sd-display-error (format nil "Row ID ~D not found." row-id))
      (return-from h871-pmc-s05-delete nil))
    (h871-pmc-s05-write-db
      (remove-if (lambda (r) (= (getf r :id) row-id)) rows))
    (sd-display-message
      (format nil "Other row ~D deleted.~%~A" row-id (namestring path)))
    t))

(defun h871-pmc-s05-list ()
  (multiple-value-bind (rows path err) (h871-pmc-s05-read-db)
    (when err
      (sd-display-error (format nil "H871 PMC: ~A" err))
      (return-from h871-pmc-s05-list nil))
    (let ((report (h871-pmc-s05-report-path)) (subtotal 0.0d0))
      (with-open-file (s report :direction :output :if-exists :supersede
                               :if-does-not-exist :create)
        (format s "H871 PMC - OTHER / MANUAL MASS~%Database: ~A~%~%"
                (namestring path))
        (format s "ID | ITEM | QTY | UNIT_MASS_kg | ROW_TOTAL_kg | NOTE~%")
        (dolist (r rows)
          (let ((row-total (h871-pmc-s05-total r)))
            (incf subtotal (coerce row-total 'double-float))
            (format s "~D | ~A | ~D | ~,9F | ~,9F | ~A~%"
                    (getf r :id) (getf r :item) (getf r :quantity)
                    (getf r :unit-mass-kg) row-total (getf r :note))))
        (format s "~%Rows: ~D~%Other subtotal (kg): ~,9F~%"
                (length rows) subtotal))
      (sd-display-message
        (format nil "Other rows: ~D~%Subtotal: ~,6F kg~%Report: ~A"
                (length rows) subtotal (namestring report)))
      (values report subtotal))))

(defun h871-pmc-s05-clear (confirmed)
  (unless confirmed
    (sd-display-message "Clear cancelled; rows preserved.")
    (return-from h871-pmc-s05-clear nil))
  (multiple-value-bind (rows path err) (h871-pmc-s05-read-db)
    (when err
      (sd-display-error (format nil "H871 PMC: ~A" err))
      (return-from h871-pmc-s05-clear nil))
    (let ((backup nil))
      ;; Preserve the current database before replacing it with an empty DB.
      (when rows
        (setf backup (h871-pmc-s05-clear-backup-path))
        (h871-pmc-s05-copy-text-file path backup))
      (h871-pmc-s05-write-db nil)
      ;; Read back the saved file; report success only if it is actually empty.
      (multiple-value-bind (verified-rows verified-path verify-error)
          (h871-pmc-s05-read-db)
        (declare (ignore verified-path))
        (when (or verify-error verified-rows)
          (sd-display-error
            (format nil "CLEAR verification failed. Backup: ~A"
                    (if backup (namestring backup) "Not created")))
          (return-from h871-pmc-s05-clear nil)))
      (sd-display-message
        (format nil "All Other rows cleared and verified.~%Database: ~A~%Backup: ~A"
                (namestring path)
                (if backup (namestring backup) "Not required; database was already empty")))
      t)))

(sd-defdialog 'h871_pmc_other_add
  :dialog-title "H871 PMC - Add Other / Manual Mass"
  :variables
  '((ITEM :value-type :string :title "Item / Equipment Name" :initial-value "")
    (QUANTITY :value-type :integer :title "Quantity" :initial-value 1)
    (UNIT_MASS :value-type :number :title "Unit Mass (kg)" :initial-value 0.0)
    (NOTE :value-type :string :title "Note" :initial-value ""))
  :ok-action
  '(progn (h871-pmc-s05-add ITEM QUANTITY UNIT_MASS NOTE)
          (sd-return-from-ok-action)))

(sd-defdialog 'h871_pmc_other_edit
  :dialog-title "H871 PMC - Edit Other Row"
  :variables
  '((ROW_ID :value-type :integer :title "Row ID" :initial-value 1)
    (ITEM :value-type :string :title "Item / Equipment Name" :initial-value "")
    (QUANTITY :value-type :integer :title "Quantity" :initial-value 1)
    (UNIT_MASS :value-type :number :title "Unit Mass (kg)" :initial-value 0.0)
    (NOTE :value-type :string :title "Note" :initial-value ""))
  :ok-action
  '(progn (h871-pmc-s05-edit ROW_ID ITEM QUANTITY UNIT_MASS NOTE)
          (sd-return-from-ok-action)))

(sd-defdialog 'h871_pmc_other_delete
  :dialog-title "H871 PMC - Delete Other Row"
  :variables
  '((ROW_ID :value-type :integer :title "Row ID to Delete" :initial-value 1))
  :ok-action
  '(progn (h871-pmc-s05-delete ROW_ID)
          (sd-return-from-ok-action)))

(sd-defdialog 'h871_pmc_other_clear
  :dialog-title "H871 PMC - Clear Other Database"
  :variables
  '((CONFIRM_CLEAR :value-type :boolean
                   :title "Confirm deletion of all Other rows"
                   :initial-value nil))
  :ok-action
  '(progn (h871-pmc-s05-clear CONFIRM_CLEAR)
          (sd-return-from-ok-action)))

(sd-defdialog 'h871_pmc_other_setup
  :dialog-title "H871 PMC - Setup Other Database"
  :variables nil
  :ok-action '(progn (h871-pmc-s05-setup)
                     (sd-return-from-ok-action)))

(sd-defdialog 'h871_pmc_other_list
  :dialog-title "H871 PMC - List Other Rows"
  :variables nil
  :ok-action '(progn (h871-pmc-s05-list)
                     (sd-return-from-ok-action)))

;;; END STAGE 05


;;; ===== CONSOLIDATED MODULE BOUNDARY =====

;;; ============================================================================
;;; H871 PART MASS CALCULATOR - STAGE 06: ASSEMBLY TOTAL INTEGRATION
;;; Target: PTC Creo Elements/Direct Modeling 18.1
;;;
;;; Main command: H871_PART_MASS_CALCULATOR
;;; Integrated main command: H871_PART_MASS_CALCULATOR
;;;
;;; All required Stage 04/05 helper functions are included earlier in this
;;; same file. No separate Stage LISP LOAD sequence is required.
;;; The persistent density and Other databases remain external data files.
;;; The original Stage 04/05 sources are not modified by this release build.
;;; ============================================================================

(in-package :oli)

(defparameter *h871-pmc-s06-max-visited* 100000)
(defparameter *h871-pmc-s06-report-filename*
  "H871_PART_MASS_CALCULATOR_STAGE_06_ASSEMBLY_TOTAL.txt")

(defun h871-pmc-s06-report-path ()
  (merge-pathnames *h871-pmc-s06-report-filename*
                   (user-homedir-pathname)))

(defun h871-pmc-s06-check-dependencies ()
  (let ((required
          '(h871-pmc-s04-load-density-db
            h871-pmc-s04-mapped-pair
            h871-pmc-s04-find-density-record
            h871-pmc-s04-approved-density
            h871-pmc-s04-process-label
            h871-pmc-s04-material-label
            h871-pmc-s04-read-volume
            h871-pmc-s04-name
            h871-pmc-s04-path
            h871-pmc-s05-read-db
            h871-pmc-s05-total)))
    (dolist (symbol required)
      (unless (fboundp symbol)
        (return-from h871-pmc-s06-check-dependencies symbol)))
    nil))

(defun h871-pmc-s06-write-report
    (assembly cad-rows other-rows visited stopped density-db-path other-db-path)
  (let ((report (h871-pmc-s06-report-path))
        (cad-ok 0)
        (density-missing 0)
        (unmapped 0)
        (volume-failed 0)
        (cad-subtotal 0.0d0)
        (other-subtotal 0.0d0))
    (dolist (row cad-rows)
      (case (getf row :status)
        (:ok (incf cad-ok) (incf cad-subtotal (getf row :mass)))
        (:density-missing (incf density-missing))
        (:unmapped (incf unmapped))
        (:volume-failed (incf volume-failed))))
    (dolist (row other-rows)
      (incf other-subtotal
            (coerce (h871-pmc-s05-total row) 'double-float)))
    (let* ((assembly-total (+ cad-subtotal other-subtotal))
           (incomplete
             (or stopped
                 (= (+ cad-ok density-missing unmapped volume-failed) 0)
                 (> density-missing 0)
                 (> unmapped 0)
                 (> volume-failed 0))))
      (with-open-file
        (s report :direction :output :if-exists :supersede
                 :if-does-not-exist :create)
        (format s "H871 PART MASS CALCULATOR - STAGE 06 / ASSEMBLY TOTAL~%")
        (format s "Target: Creo Elements/Direct Modeling 18.1~%")
        (format s "Assembly: ~A~%" (h871-pmc-s04-path assembly))
        (format s "Density database: ~A~%" (namestring density-db-path))
        (format s "Other database: ~A~%" (namestring other-db-path))
        (format s "Volume: mm^3 | Physical density: kg/m^3 | Mass: kg~%")
        (format s "Formula: Volume_mm3 * Density_kg_m3 / 1000000000~%")
        (format s "Traversal visited objects: ~D~%" visited)
        (format s "Safety limit reached: ~A~%~%" (if stopped "YES" "NO"))
        (format s "CAD MAPPED PART OCCURRENCES~%")
        (format s "STATUS | PROCESS | MATERIAL | PART | VOLUME_mm3 | DENSITY_kg_m3 | MASS_kg | PATH~%")
        (dolist (row (reverse cad-rows))
          (format s "~A | ~A | ~A | ~A | ~S | ~S | ~S | ~A~%"
            (getf row :status-label) (getf row :process-label)
            (getf row :material-label) (getf row :name)
            (getf row :volume) (getf row :density)
            (getf row :mass) (getf row :path)))
        (format s "~%OTHER / MANUAL ITEMS~%")
        (format s "ID | ITEM | QTY | UNIT_MASS_kg | ROW_TOTAL_kg | NOTE~%")
        (dolist (row other-rows)
          (format s "~D | ~A | ~D | ~,9F | ~,9F | ~A~%"
            (getf row :id) (getf row :item) (getf row :quantity)
            (getf row :unit-mass-kg)
            (h871-pmc-s05-total row) (getf row :note)))
        (format s "~%SUMMARY~%")
        (format s "CAD mapped occurrences calculated: ~D~%" cad-ok)
        (format s "CAD mapped occurrences missing approved density: ~D~%" density-missing)
        (format s "CAD unmapped/incomplete Density occurrences: ~D~%" unmapped)
        (format s "CAD mapped occurrences with Volume failure: ~D~%" volume-failed)
        (format s "CAD mapped mass subtotal (kg): ~,9F~%" cad-subtotal)
        (format s "Other rows: ~D~%" (length other-rows))
        (format s "Other subtotal (kg): ~,9F~%" other-subtotal)
        (format s "Assembly total (kg): ~,9F~%" assembly-total)
        (format s "Overall status: ~A~%" (if incomplete "INCOMPLETE" "COMPLETE"))
        (when incomplete
          (format s "WARNING: Assembly total includes only successfully calculated CAD mapped mass plus saved Other rows. Excluded CAD occurrences remain unresolved.~%"))
        (format s "~%Other rows are manual inputs and do not resolve CAD mapping/density/volume exclusions.~%"))
      (values report cad-subtotal other-subtotal assembly-total
              cad-ok density-missing unmapped volume-failed incomplete))))

(defun h871-pmc-s06-run (assembly)
  (unless (and assembly (sd-inq-assembly-p assembly))
    (sd-display-error "H871 PMC Stage 06: Please select a valid Assembly.")
    (return-from h871-pmc-s06-run nil))
  (let ((missing-dependency (h871-pmc-s06-check-dependencies)))
    (when missing-dependency
      (sd-display-error
        (format nil
          "H871 PMC Stage 06 dependencies are not loaded.~%Missing function: ~A~%Load Stage 04, Stage 05, then Stage 06."
          missing-dependency))
      (return-from h871-pmc-s06-run nil)))
  (multiple-value-bind (density-records density-db-path density-error)
      (h871-pmc-s04-load-density-db)
    (when density-error
      (sd-display-error
        (format nil "H871 PMC Stage 06: Cannot load density database.~%~A"
          density-error))
      (return-from h871-pmc-s06-run nil))
    (multiple-value-bind (other-rows other-db-path other-error)
        (h871-pmc-s05-read-db)
      (when other-error
        (sd-display-error
          (format nil "H871 PMC Stage 06: Cannot read Other database.~%~A"
            other-error))
        (return-from h871-pmc-s06-run nil))
      (let ((stack (list assembly))
            (visited 0)
            (cad-rows nil)
            (stopped nil))
        (loop while stack do
          (when (>= visited *h871-pmc-s06-max-visited*)
            (setq stopped t stack nil))
          (when stack
            (let ((obj (pop stack)))
              (incf visited)
              (when (sd-inq-part-p obj)
                (let* ((pair (h871-pmc-s04-mapped-pair obj))
                       (row
                         (list :name (h871-pmc-s04-name obj)
                               :path (h871-pmc-s04-path obj)
                               :process-label "UNMAPPED"
                               :material-label "UNMAPPED"
                               :status :unmapped
                               :status-label "UNMAPPED"
                               :volume nil :density nil :mass nil)))
                  (when pair
                    (let* ((process (car pair))
                           (material (cadr pair))
                           (record
                             (h871-pmc-s04-find-density-record
                               material density-records))
                           (density
                             (h871-pmc-s04-approved-density record))
                           (volume (h871-pmc-s04-read-volume obj)))
                      (setf (getf row :process-label)
                              (h871-pmc-s04-process-label process)
                            (getf row :material-label)
                              (h871-pmc-s04-material-label material)
                            (getf row :volume) volume
                            (getf row :density) density)
                      (cond
                        ((not (and (numberp volume) (> volume 0)))
                         (setf (getf row :status) :volume-failed
                               (getf row :status-label) "VOLUME_FAILED"))
                        ((null density)
                         (setf (getf row :status) :density-missing
                               (getf row :status-label) "DENSITY_MISSING"))
                        (t
                         (let ((mass
                                 (/ (* (coerce volume 'double-float)
                                       (coerce density 'double-float))
                                    1000000000.0d0)))
                           (setf (getf row :status) :ok
                                 (getf row :status-label) "OK"
                                 (getf row :mass) mass))))))
                  ;; Preserve every Part occurrence, including unmapped ones.
                  (push row cad-rows)))
              ;; Traverse children for both Assembly and Part objects.
              (dolist (child (sd-inq-obj-children obj))
                (push child stack)))))
        (multiple-value-bind
            (report cad-total other-total assembly-total ok missing unmapped failed incomplete)
            (h871-pmc-s06-write-report
              assembly cad-rows other-rows visited stopped
              density-db-path other-db-path)
          (sd-display-message
            (format nil
              "H871 PMC Stage 06 complete.~%CAD mapped mass: ~,6F kg (~D occurrences)~%Other mass: ~,6F kg (~D rows)~%Assembly total: ~,6F kg~%Density missing: ~D~%Unmapped: ~D~%Volume failures: ~D~%Status: ~A~%Report: ~A"
              cad-total ok other-total (length other-rows) assembly-total
              missing unmapped failed
              (if incomplete "INCOMPLETE" "COMPLETE")
              (namestring report)))
          (values report cad-total other-total assembly-total
                  ok missing unmapped failed incomplete))))))

(sd-defdialog 'h871_part_mass_calculator
  :dialog-title "H871 - PART MASS CALCULATOR"
  :variables
  '((ASSEMBLY
      :value-type :assembly
      :title "Select Assembly"
      :prompt-text "Calculates mapped CAD mass plus saved Other/manual mass." ))
  :start-variable 'ASSEMBLY
  :ok-action
  '(progn
     (h871-pmc-s06-run ASSEMBLY)
     (sd-return-from-ok-action)))

;;; ============================================================================
;;; END STAGE 06
;;; ============================================================================


;;; ===== CONSOLIDATED MODULE BOUNDARY =====

;;; ============================================================================
;;; H871 PART MASS CALCULATOR - STAGE 07: DENSITY APPROVAL AUDIT
;;; Target: PTC Creo Elements/Direct Modeling 18.1
;;;
;;; Command: H871_PMC_DENSITY_APPROVAL_AUDIT
;;; Uses the Stage 04 density DB reader included earlier in this same file.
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


;;; ===== CONSOLIDATED MODULE BOUNDARY =====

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
