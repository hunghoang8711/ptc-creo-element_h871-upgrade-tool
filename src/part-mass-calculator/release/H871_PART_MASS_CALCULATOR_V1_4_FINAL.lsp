;;; ============================================================================
;;; H871 PART MASS CALCULATOR - V1.4 FINAL (based on V1.3 Final)
;;; Target: PTC Creo Elements/Direct Modeling 18.1
;;; Release source: V1.0 preserved + shared Central Database Engine adapter.
;;;
;;; PRIMARY COMMAND
;;;   H871_PART_MASS_CALCULATOR
;;;
;;; USER WORKFLOW
;;;   1. LOAD this file once in Creo Elements/Direct Modeling 18.1.
;;;   2. Run H871_PART_MASS_CALCULATOR and select the target Assembly.
;;;   3. The interactive Assembly Results Browser opens automatically.
;;;   4. Use the Results Browser for Assembly mass, Part Notes and CSV export.
;;;   4. Use H871_PMC_OTHER_* commands for manual Other mass management.
;;;   5. Use H871_PMC_DENSITY_* commands for density DB audit/setup.
;;;
;;; Persistent physical-density and Other databases, backups and reports are
;;; stored separately in the user's Home directory. They are data files, not
;;; additional LISP modules that the user must LOAD. A missing Other database
;;; is automatically created empty; an existing invalid database is not replaced.
;;;
;;; V1.4 Final is derived directly from the user-accepted V1.3 Final.
;;; Accepted changes include Other row bulk deletion, lowest-free-ID allocation, and resetting Assembly selection on every launch.
;;; Density, calculation, traversal, Results Browser, Part Note and CSV modules
;;; are retained from V1.3 without intentional functional changes.
;;; V1.2 and earlier accepted release sources remain unchanged.
;;;
;;; This release consolidates the user-accepted RC02 integration and Results
;;; Browser workflow. See the repository Mass Calculator README for scope,
;;; calculation rules, validation evidence and known acceptance boundaries.
;;; Preserve the original Stage sources and RC01 rollback baseline.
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
    ;; Modeling 18.1 compatibility: avoid HANDLER-CASE.
    ;; A native LOAD error is allowed to surface instead of calling an
    ;; unsupported condition handler.
    (load path)
    (setf loaded t)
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

;;; ============================================================================
;;; MACHINE-SPECIFIC DENSITY API SCALE
;;; Edit ONLY the numeric value on the next line when the Modeling unit/API
;;; scale differs between workstations:
;;;   1000.0 = use when this Modeling configuration returns Density values
;;;            scaled by 1000 (previous kg-unit configuration).
;;;   1.0    = use when this Modeling configuration returns Density values
;;;            directly (current gram-unit configuration).
;;; This factor normalizes BOTH Density Instance (Process) and Density Base
;;; (Material) codes. It does NOT scale Geometry Volume or physical density.
;;; Keep the value greater than zero.
;;; ============================================================================
(defparameter *h871-pmc-s04-density-api-multiplier* 1.0)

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
  (when (and (numberp *h871-pmc-s04-density-api-multiplier*)
             (> *h871-pmc-s04-density-api-multiplier* 0))
    (let* ((raw-i (sd-inq-part-density part :instance))
           (raw-b (sd-inq-part-density part :contents))
           (i (when (numberp raw-i)
                (/ raw-i *h871-pmc-s04-density-api-multiplier*)))
           (b (when (numberp raw-b)
                (/ raw-b *h871-pmc-s04-density-api-multiplier*))))
      (when (and (h871-pmc-s04-known-process-p i)
                 (h871-pmc-s04-known-material-p b))
        (list i b)))))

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
      (format stream "Central Database CSV: ~A~%" (namestring database-path))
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
        (format nil "H871 PMC: Cannot reload shared Central Database CSV.~%~A" db-error))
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
  ;; Other / Manual Mass is optional user data. A missing file means an empty
  ;; database, not a calculation dependency failure. Create it only when absent.
  ;; Existing files are never replaced by this recovery path.
  (let ((path (h871-pmc-s05-path))
        (auto-initialized nil))
    (unless (probe-file path)
      (h871-pmc-s05-write-db nil)
      (unless (probe-file path)
        (return-from h871-pmc-s05-read-db
          (values nil path "Could not create the missing Other database.")))
      (setf auto-initialized t))
    ;; Bind *package* so the database's IN-PACKAGE form cannot leak into
    ;; the active Creo Modeling session.
    (let ((*package* (find-package :cl-user)))
      (load path))
    (let ((rows cl-user::*h871-pmc-other-mass-rows*))
      (unless (and (listp rows) (every #'h871-pmc-s05-valid-row-p rows))
        (return-from h871-pmc-s05-read-db
          (values nil path "Database exists but contains invalid rows; file was not overwritten.")))
      (when auto-initialized
        (sd-display-message
          (format nil
            "H871 PMC: Other database was missing and has been initialized as EMPTY.~%No previous manual mass rows were recovered.~%Database: ~A"
            (namestring path))))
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
  ;; Return the lowest unused positive integer; deleted IDs are reusable.
  (let ((candidate 1))
    (loop
      (if (h871-pmc-s05-find-row candidate rows)
          (incf candidate)
        (return candidate)))))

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

;;; Parse a semicolon-separated list of positive integer IDs.
;;; Empty tokens, non-digits and ID 0 are rejected before any file write.
(defun h871-pmc-s05-parse-delete-ids (text)
  (unless (and (stringp text) (> (length text) 0))
    (return-from h871-pmc-s05-parse-delete-ids
      (values nil "Enter one or more row IDs separated by semicolons.")))
  (let ((ids nil) (token "") (bad nil))
    (labels ((finish-token ()
               (let ((trimmed (string-trim '(#\Space #\Tab) token)))
                 (when (= (length trimmed) 0)
                   (setq bad "Empty ID between separators.")
                   (return-from finish-token nil))
                 (unless (every #'digit-char-p trimmed)
                   (setq bad (format nil "Invalid row ID: ~A" trimmed))
                   (return-from finish-token nil))
                 (let ((id (parse-integer trimmed)))
                   (when (<= id 0)
                     (setq bad "Row IDs must be positive integers.")
                     (return-from finish-token nil))
                   (unless (member id ids)
                     (push id ids))))))
      (loop for ch across text do
        (if (char= ch #\;)
            (progn (finish-token) (setq token ""))
          (setq token (concatenate 'string token (string ch)))))
      (unless bad (finish-token)))
    (if bad
        (values nil bad)
      (values (nreverse ids) nil))))

(defun h871-pmc-s05-delete-many (row-ids delete-all)
  (multiple-value-bind (rows path err) (h871-pmc-s05-read-db)
    (when err
      (sd-display-error (format nil "H871 PMC: ~A" err))
      (return-from h871-pmc-s05-delete-many nil))
    (let* ((ids (if delete-all (mapcar (lambda (r) (getf r :id)) rows) row-ids))
           (missing (remove-if (lambda (id) (h871-pmc-s05-find-row id rows)) ids))
           (remaining (remove-if (lambda (r) (member (getf r :id) ids)) rows))
           (backup nil))
      (when missing
        (sd-display-error
          (format nil "Delete cancelled. Missing ID(s): ~{~D~^, ~}. No rows were changed." missing))
        (return-from h871-pmc-s05-delete-many nil))
      (when (null ids)
        (sd-display-message "No Other rows to delete; database is already empty.")
        (return-from h871-pmc-s05-delete-many t))
      (setq backup (h871-pmc-s05-clear-backup-path))
      (h871-pmc-s05-copy-text-file path backup)
      (h871-pmc-s05-write-db remaining)
      ;; Verify the saved rows using the primary return value only.
      ;; Modeling 18.1 raised CHECK-ERROR as a variable in the former
      ;; multiple-value-bind verification path, after the file was written.
      (let ((check-rows (h871-pmc-s05-read-db)))
        (when (or (not (listp check-rows))
                  (/= (length check-rows) (length remaining))
                  (some (lambda (id)
                          (h871-pmc-s05-find-row id check-rows))
                        ids))
          (sd-display-error
            (format nil
              "Delete verification failed. Backup retained: ~A"
              (namestring backup)))
          (return-from h871-pmc-s05-delete-many nil)))
      (sd-display-message
        (format nil "Other deletion successful.~%Deleted rows: ~D~%Remaining rows: ~D~%Backup: ~A~%Database: ~A"
                (length ids) (length remaining)
                (namestring backup) (namestring path)))
      t)))

(defun h871-pmc-s05-delete (row-id)
  (h871-pmc-s05-delete-many (list row-id) nil))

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
  :dialog-title "H871 PMC - Delete Other Rows"
  :variables
  '((ROW_IDS :value-type :string
             :title "Row IDs (example: 1;2;5;6)"
             :initial-value "1")
    (DELETE_ALL :value-type :boolean
                :title "Delete ALL Other Items"
                :initial-value nil))
  :ok-action
  '(progn
     (if DELETE_ALL
         (h871-pmc-s05-delete-many nil t)
       (multiple-value-bind (ids parse-error)
           (h871-pmc-s05-parse-delete-ids ROW_IDS)
         (if parse-error
             (sd-display-error (format nil "H871 PMC: ~A" parse-error))
           (h871-pmc-s05-delete-many ids nil))))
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
        (format s "Central Database CSV: ~A~%" (namestring density-db-path))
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
        (format nil "H871 PMC Stage 06: Cannot reload shared Central Database CSV.~%~A"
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
  ;; Clear any retained dialog value before every invocation. This prevents
  ;; Modeling's current Active Part/previous Assembly from being preselected;
  ;; the user must explicitly select the target Assembly each time.
  :after-initialization '(setq ASSEMBLY nil)
  :variables
  '((ASSEMBLY
      :value-type :assembly
      :title "Select Assembly"
      :prompt-text "Select the Assembly to calculate. A new Assembly must be selected each time." ))
  :start-variable 'ASSEMBLY
  :ok-action
  '(progn
     ;; Primary workflow: calculate and open the interactive Results Browser.
     ;; Do not show the legacy Stage 06 completion message dialog.
     (h871-pmc-sbr-run ASSEMBLY)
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

;;; ============================================================================
;;; RC02 CANDIDATE ADD-ON - ASSEMBLY RESULTS + OTHER MENU
;;; Source: validated development bundle, appended without changing RC01 code.
;;; RC01 source section above is preserved verbatim.
;;; ============================================================================
(in-package :oli)

;;; ============================================================================
;;; STAGE 01 - SOURCE MERGED WITHOUT FUNCTIONAL CHANGES
;;; ============================================================================

(defun h871-pmc-sp-status-count (rows status)
  (count status rows :key (lambda (row) (getf row :status)) :test #'eq))

(defun h871-pmc-sp-mapped-row-p (row)
  (and (not (eq (getf row :status) :unmapped))
       (stringp (getf row :process-label))
       (> (length (getf row :process-label)) 0)
       (not (equal (getf row :process-label) "UNMAPPED"))
       (stringp (getf row :material-label))
       (> (length (getf row :material-label)) 0)
       (not (equal (getf row :material-label) "UNMAPPED"))))

(defun h871-pmc-sp-find-group (process-label material-label groups)
  (find-if
    (lambda (group)
      (and (equal process-label (getf group :process-label))
           (equal material-label (getf group :material-label))))
    groups))

(defun h871-pmc-sp-required-number (value field row-id)
  ;; Never allow NIL or text to reach arithmetic. Report the exact field.
  (unless (numberp value)
    (error "H871 PMC Result Model: row ~S has non-numeric ~S value ~S."
           row-id field value))
  value)

(defun h871-pmc-sp-group-cad-rows (cad-rows)
  ;; Build groups in first-seen order, then construct each final group as a
  ;; fresh property list. Do not depend on mutating a temporary group plist.
  (let ((groups nil))
    (dolist (row (reverse cad-rows))
      (when (h871-pmc-sp-mapped-row-p row)
        (let* ((process (getf row :process-label))
               (material (getf row :material-label))
               (group (h871-pmc-sp-find-group process material groups)))
          (if group
              (setf (getf group :rows)
                    (append (getf group :rows) (list row)))
            (setf groups
              (append groups
                (list (list :process-label process
                            :material-label material
                            :rows (list row)))))))))
    (mapcar
      (lambda (source-group)
        (let* ((rows (getf source-group :rows))
               (ok (h871-pmc-sp-status-count rows :ok))
               (missing (h871-pmc-sp-status-count rows :density-missing))
               (failed (h871-pmc-sp-status-count rows :volume-failed))
               (subtotal 0.0d0))
          (dolist (row rows)
            (when (eq (getf row :status) :ok)
              (incf subtotal
                (coerce
                  (h871-pmc-sp-required-number
                    (getf row :mass) :mass (getf row :path))
                  'double-float))))
          ;; Explicitly construct every field consumed by Stage 02.
          (list :process-label (getf source-group :process-label)
                :material-label (getf source-group :material-label)
                :rows rows
                :row-count (length rows)
                :calculated-count ok
                :density-missing-count missing
                :volume-failed-count failed
                :subtotal-kg subtotal)))
      groups)))

(defun h871-pmc-sp-other-subtotal (other-rows)
  (let ((subtotal 0.0d0))
    (dolist (row other-rows subtotal)
      (let* ((row-id (getf row :id))
             (quantity
               (h871-pmc-sp-required-number
                 (getf row :quantity) :quantity row-id))
             (unit-mass
               (h871-pmc-sp-required-number
                 (getf row :unit-mass-kg) :unit-mass-kg row-id)))
        (unless (and (integerp quantity) (> quantity 0))
          (error "H871 PMC Result Model: Other row ~S has invalid quantity ~S."
                 row-id quantity))
        (when (< unit-mass 0)
          (error "H871 PMC Result Model: Other row ~S has negative unit mass ~S."
                 row-id unit-mass))
        (incf subtotal
          (coerce (* quantity unit-mass) 'double-float))))))

(defun h871-pmc-sp-build-result-model
    (cad-rows other-rows visited stopped)
  ;; This is a pure transformation of already-collected RC01 result rows.
  ;; It deliberately does not decide how Parts are selected from the Assembly.
  (let* ((groups (h871-pmc-sp-group-cad-rows cad-rows))
         (unmapped (h871-pmc-sp-status-count cad-rows :unmapped))
         (missing (h871-pmc-sp-status-count cad-rows :density-missing))
         (failed (h871-pmc-sp-status-count cad-rows :volume-failed))
         (calculated (h871-pmc-sp-status-count cad-rows :ok))
         (cad-subtotal 0.0d0)
         (other-subtotal (h871-pmc-sp-other-subtotal other-rows)))
    (dolist (group groups)
      (incf cad-subtotal
        (coerce
          (h871-pmc-sp-required-number
            (getf group :subtotal-kg) :group-subtotal
            (list (getf group :process-label)
                  (getf group :material-label)))
          'double-float)))
    (list
      :groups groups
      :unmapped-rows
        (remove-if-not (lambda (row) (eq (getf row :status) :unmapped))
                       (reverse cad-rows))
      :all-cad-rows (reverse cad-rows)
      :visited visited
      :stopped stopped
      :mapped-group-occurrences
        (loop for group in groups sum (getf group :row-count))
      :calculated-occurrences calculated
      :unmapped-count unmapped
      :density-missing-count missing
      :volume-failed-count failed
      :cad-subtotal-kg cad-subtotal
      :other-rows other-rows
      :other-subtotal-kg other-subtotal
      :combined-total-kg (+ cad-subtotal other-subtotal)
      :incomplete
        (or stopped
            (= (+ calculated unmapped missing failed) 0)
            (> unmapped 0)
            (> missing 0)
            (> failed 0)))))

;;; ============================================================================
;;; END STAGE 01 RESULT MODEL
;;; ============================================================================


;;; ============================================================================
;;; STAGE 02 - SOURCE MERGED WITHOUT FUNCTIONAL CHANGES
;;; ============================================================================

(defparameter *h871-pmc-sbr-browser-name* "h871-pmc-assembly-results")
(defparameter *h871-pmc-sbr-tree-name* "h871-pmc-assembly-results-tree")
(defparameter *h871-pmc-sbr-table-name* "h871-pmc-assembly-results-table")
(defparameter *h871-pmc-sbr-display-rows* nil)
(defparameter *h871-pmc-sbr-model* nil)
(defparameter *h871-pmc-sbr-assembly* nil)

(defun h871-pmc-sbr-format-number (value)
  (if (numberp value)
      (format nil "~,6F" value)
    "-"))

(defun h871-pmc-sbr-row-data (node)
  (browsernode-objclientdata node))

(defun h871-pmc-sbr-col-type (node browser-name)
  (declare (ignore browser-name))
  (getf (h871-pmc-sbr-row-data node) :row-type))

(defun h871-pmc-sbr-col-name (node browser-name)
  (declare (ignore browser-name))
  (getf (h871-pmc-sbr-row-data node) :name))

(defun h871-pmc-sbr-col-pair (node browser-name)
  (declare (ignore browser-name))
  (getf (h871-pmc-sbr-row-data node) :pair))

(defun h871-pmc-sbr-col-volume (node browser-name)
  (declare (ignore browser-name))
  (h871-pmc-sbr-format-number
    (getf (h871-pmc-sbr-row-data node) :volume)))

(defun h871-pmc-sbr-col-density (node browser-name)
  (declare (ignore browser-name))
  (h871-pmc-sbr-format-number
    (getf (h871-pmc-sbr-row-data node) :density)))

(defun h871-pmc-sbr-col-mass (node browser-name)
  (declare (ignore browser-name))
  (h871-pmc-sbr-format-number
    (getf (h871-pmc-sbr-row-data node) :mass)))

(defun h871-pmc-sbr-col-status (node browser-name)
  (declare (ignore browser-name))
  (getf (h871-pmc-sbr-row-data node) :status))

(defun h871-pmc-sbr-col-path (node browser-name)
  (declare (ignore browser-name))
  (getf (h871-pmc-sbr-row-data node) :path))

(defun h871-pmc-sbr-add-row
    (row-type name pair volume density mass status path part)
  (setf *h871-pmc-sbr-display-rows*
    (append *h871-pmc-sbr-display-rows*
      (list
        (list :row-type row-type
              :name name :pair pair
              :volume volume :density density :mass mass
              :status status :path path :part part)))))

(defun h871-pmc-sbr-add-separator ()
  ;; A native string-column row used as a visual divider between sections.
  (h871-pmc-sbr-add-row
    "--------" "--------------------------------"
    "--------------------" nil nil nil
    "------------------------" nil nil))

(defun h871-pmc-sbr-build-display-rows (model)
  (setf *h871-pmc-sbr-display-rows* nil)
  ;; Each mapped Process-Material group is visually separated. Uppercase
  ;; labels improve hierarchy where native font styling is unavailable.
  (let ((first-group t))
    (dolist (group (getf model :groups))
      (unless first-group
        (h871-pmc-sbr-add-separator))
      (setf first-group nil)
      (let* ((process (getf group :process-label))
             (material (getf group :material-label))
             (pair (format nil "~A - ~A" process material)))
        (h871-pmc-sbr-add-row
          "GROUP" (format nil ">>>  ~A" pair) pair nil nil nil
          (format nil "~D occurrence(s)" (getf group :row-count)) nil nil)
        (dolist (row (getf group :rows))
          (h871-pmc-sbr-add-row
            "PART" (getf row :name) pair
            (getf row :volume) (getf row :density) (getf row :mass)
            (getf row :status-label) (getf row :path) (getf row :part)))
        (h871-pmc-sbr-add-row
          "SUBTOTAL"
          (format nil "SUBTOTAL - ~A" pair) pair
          nil nil (getf group :subtotal-kg)
          (format nil "~D calculated / ~D total"
            (getf group :calculated-count) (getf group :row-count))
          nil nil))))
  ;; Unmapped Part details remain hidden; their counts remain in diagnostics.
  (h871-pmc-sbr-add-separator)
  ;; Other/manual equipment section.
  (h871-pmc-sbr-add-row
    "GROUP" ">>>  OTHER / MANUAL EQUIPMENT" "OTHER"
    nil nil nil
    (format nil "~D row(s)" (length (getf model :other-rows))) nil nil)
  (dolist (row (getf model :other-rows))
    (h871-pmc-sbr-add-row
      "OTHER"
      (format nil "#~D  ~A  (Qty ~D)"
        (getf row :id) (getf row :item) (getf row :quantity))
      "OTHER" nil (getf row :unit-mass-kg)
      (* (h871-pmc-sp-required-number
            (getf row :quantity) :quantity (getf row :id))
         (h871-pmc-sp-required-number
            (getf row :unit-mass-kg) :unit-mass-kg (getf row :id)))
      (getf row :note) nil nil))
  (h871-pmc-sbr-add-row
    "SUBTOTAL" "SUBTOTAL - OTHER / MANUAL" "OTHER" nil nil
    (getf model :other-subtotal-kg) "MANUAL MASS" nil nil)
  ;; Separate the final Assembly summary from the detail sections.
  (h871-pmc-sbr-add-separator)
  (h871-pmc-sbr-add-row
    "SUMMARY" "CAD MAPPED MASS" "ASSEMBLY"
    nil nil (getf model :cad-subtotal-kg) "CAD SUBTOTAL" nil nil)
  (h871-pmc-sbr-add-row
    "SUMMARY" "OTHER / MANUAL MASS" "ASSEMBLY"
    nil nil (getf model :other-subtotal-kg) "OTHER SUBTOTAL" nil nil)
  (h871-pmc-sbr-add-row
    "TOTAL" "=== ASSEMBLY TOTAL ===" "ASSEMBLY"
    nil nil (getf model :combined-total-kg)
    (if (getf model :incomplete) "INCOMPLETE" "COMPLETE") nil nil)
  (h871-pmc-sbr-add-row
    "DIAGNOSTIC" "OCCURRENCE DIAGNOSTICS" "ASSEMBLY"
    nil nil nil
    (format nil
      "Calculated ~D | Unmapped ~D | Density missing ~D | Volume failed ~D | Visited ~D | Limit ~A"
      (getf model :calculated-occurrences)
      (getf model :unmapped-count)
      (getf model :density-missing-count)
      (getf model :volume-failed-count)
      (getf model :visited)
      (if (getf model :stopped) "YES" "NO"))
    nil nil)
  *h871-pmc-sbr-display-rows*)

(defun h871-pmc-sbr-build-tree ()
  (let ((root
          (sd-create-browsernode
            :tree *h871-pmc-sbr-tree-name*
            :parent nil
            :objPath "/H871_PMC_ASSEMBLY_RESULTS"
            :objPname "H871 Assembly Mass Results"
            :objClientData (list :row-type "ROOT"))))
    (let ((index 0))
      (dolist (data *h871-pmc-sbr-display-rows*)
        (incf index)
        (sd-create-browsernode
          :tree *h871-pmc-sbr-tree-name*
          :parent root
          :objPath (format nil "/H871_PMC_ASSEMBLY_RESULTS/ROW_~D" index)
          :objPname (getf data :name)
          :objClientData data)))
    root))

(defun h871-pmc-sbr-open-browser ()
  ;; Follow the known ver-02 native Browser lifecycle pattern.
  (ignore-errors
    (sd-hide-graphical-browser *h871-pmc-sbr-browser-name*))
  (ignore-errors
    (sd-destroy-graphical-browser *h871-pmc-sbr-browser-name*))
  (ignore-errors
    (sd-destroy-browser-tree *h871-pmc-sbr-tree-name*))
  (unless
    (sd-create-browser-tree
      *h871-pmc-sbr-tree-name*
      :update-events oli:*SD-CHANGE-OBJECT-TREE-EVENT*
      :update-func 'h871-pmc-sbr-build-tree)
    (sd-display-error "H871 PMC: Could not create Assembly Results data tree.")
    (return-from h871-pmc-sbr-open-browser nil))
  (unless
    (sd-create-graphical-browser
      *h871-pmc-sbr-browser-name*
      :tree *h871-pmc-sbr-tree-name*
      :topLabel "H871 - ASSEMBLY MASS RESULTS"
      :treeStatusBar
        (format nil
          "Assembly: ~A | Full Assembly calculation | Other data uses RC01 database"
          (h871-pmc-s04-path *h871-pmc-sbr-assembly*))
      :minHeight 320
      :maxWidth 1250
      :maxHeight 820
      :okButtonLabel "Close"
      :abortButtonLabel "Close")
    (sd-display-error "H871 PMC: Could not create Assembly Results Browser.")
    (return-from h871-pmc-sbr-open-browser nil))
  (unless
    (sd-browser-define-table
      *h871-pmc-sbr-browser-name*
      :table-name *h871-pmc-sbr-table-name*
      :with-name-column nil
      :column-definition
        '((:label "Type" :type :string-column
           :display-func h871-pmc-sbr-col-type :initial-width 11)
          (:label "Part / Item" :type :string-column
           :display-func h871-pmc-sbr-col-name :initial-width 28)
          (:label "Process - Material" :type :string-column
           :display-func h871-pmc-sbr-col-pair :initial-width 19)
          (:label "Volume mm^3" :type :string-column
           :display-func h871-pmc-sbr-col-volume :initial-width 14)
          (:label "Density kg/m^3" :type :string-column
           :display-func h871-pmc-sbr-col-density :initial-width 14)
          (:label "Mass kg" :type :string-column
           :display-func h871-pmc-sbr-col-mass :initial-width 13)
          (:label "Status / Note" :type :string-column
           :display-func h871-pmc-sbr-col-status :initial-width 25)
          (:label "Assembly Path" :type :string-column
           :display-func h871-pmc-sbr-col-path :initial-width 40)))
    (sd-display-error "H871 PMC: Could not define Assembly Results table.")
    (return-from h871-pmc-sbr-open-browser nil))
  (sd-browser-set-active-table
    *h871-pmc-sbr-browser-name*
    :table-name *h871-pmc-sbr-table-name*)
  (sd-browser-exec-cmd *h871-pmc-sbr-browser-name* :set-table-mode)
  (sd-show-graphical-browser *h871-pmc-sbr-browser-name*)
  (let ((root
          (sd-get-browsernode-struct *h871-pmc-sbr-tree-name* :root)))
    (when root
      (sd-browser-exec-cmd
        *h871-pmc-sbr-browser-name* :change-table-root root t)))
  t)

(defun h871-pmc-sbr-scan-assembly (assembly density-records)
  (let ((stack (list assembly))
        (visited 0)
        (cad-rows nil)
        (stopped nil))
    (loop while stack do
      (when (>= visited *h871-pmc-s06-max-visited*)
        (setf stopped t stack nil))
      (when stack
        (let ((obj (pop stack)))
          (incf visited)
          (when (sd-inq-part-p obj)
            (let* ((pair (h871-pmc-s04-mapped-pair obj))
                   (row
                     (list :part obj
                           :name (h871-pmc-s04-name obj)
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
                       (density (h871-pmc-s04-approved-density record))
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
                     (setf (getf row :status) :ok
                           (getf row :status-label) "OK"
                           (getf row :mass)
                             (/ (* (coerce volume 'double-float)
                                   (coerce density 'double-float))
                                1000000000.0d0))))))
              (push row cad-rows)))
          ;; Traverse child objects for both Parts and Assemblies.
          (dolist (child (sd-inq-obj-children obj))
            (push child stack)))))
    (values cad-rows visited stopped)))

(defun h871-pmc-sbr-run (assembly)
  (unless (and assembly (sd-inq-assembly-p assembly))
    (sd-display-error "H871 PMC: Select a valid Assembly.")
    (return-from h871-pmc-sbr-run nil))
  (unless (and (fboundp 'h871-pmc-sp-build-result-model)
               (fboundp 'h871-pmc-s04-load-density-db)
               (fboundp 'h871-pmc-s05-read-db))
    (sd-display-error
      "H871 PMC: Load RC01 and Stage 01 Result Model before this prototype.")
    (return-from h871-pmc-sbr-run nil))
  (multiple-value-bind (density-records density-path density-error)
      (h871-pmc-s04-load-density-db)
    (declare (ignore density-path))
    (when density-error
      (sd-display-error
        (format nil "H871 PMC: Density DB error.~%~A" density-error))
      (return-from h871-pmc-sbr-run nil))
    (multiple-value-bind (other-rows other-path other-error)
        (h871-pmc-s05-read-db)
      (declare (ignore other-path))
      (when other-error
        (sd-display-error
          (format nil "H871 PMC: Other DB error.~%~A" other-error))
        (return-from h871-pmc-sbr-run nil))
      (multiple-value-bind (cad-rows visited stopped)
          (h871-pmc-sbr-scan-assembly assembly density-records)
        (setf *h871-pmc-sbr-assembly* assembly
              *h871-pmc-sbr-model*
                (h871-pmc-sp-build-result-model
                  cad-rows other-rows visited stopped))
        (h871-pmc-sbr-build-display-rows *h871-pmc-sbr-model*)
        (unless (h871-pmc-sbr-open-browser)
          (return-from h871-pmc-sbr-run nil))
        (sd-browser-set-status-text
          *h871-pmc-sbr-browser-name*
          :value
            (format nil
              "Parts calculated for full Assembly. CAD ~,6F kg + Other ~,6F kg = Total ~,6F kg | ~A"
              (getf *h871-pmc-sbr-model* :cad-subtotal-kg)
              (getf *h871-pmc-sbr-model* :other-subtotal-kg)
              (getf *h871-pmc-sbr-model* :combined-total-kg)
              (if (getf *h871-pmc-sbr-model* :incomplete)
                  "INCOMPLETE" "COMPLETE")))
        (values *h871-pmc-sbr-model* *h871-pmc-sbr-display-rows*)))))

(sd-defdialog 'h871_pmc_assembly_results_browser_test
  :dialog-title "H871 PMC - Assembly Results Browser TEST"
  :variables
  '((ASSEMBLY
      :value-type :assembly
      :title "Select Assembly"
      :prompt-text "Calculate the entire selected Assembly, including all Part occurrences."))
  :start-variable 'ASSEMBLY
  :ok-action
  '(progn
     (h871-pmc-sbr-run ASSEMBLY)
     (sd-return-from-ok-action)))

;;; ============================================================================
;;; END DEVELOPMENT STAGE 02
;;; ============================================================================


;;; ---------------------------------------------------------------------------
;;; Deterministic model/UI-row self-test.
;;; This test does not require a live CAD Assembly or modify any database.
;;; Run after loading RC01 + Stage 01 + this Stage 02 file:
;;;   H871_PMC_ASSEMBLY_RESULTS_STAGE_02_SELFTEST
;;; ---------------------------------------------------------------------------

(defun h871-pmc-sbr-test-assert (condition label)
  (unless condition
    (error "H871 PMC Stage 02 self-test FAILED: ~A" label))
  t)

(defun h871-pmc-sbr-test-near (actual expected)
  (and (numberp actual)
       (<= (abs (- actual expected)) 0.0000001d0)))

(defun h871-pmc-sbr-selftest ()
  (unless (and (fboundp 'h871-pmc-sp-build-result-model)
               (fboundp 'h871-pmc-sbr-build-display-rows))
    (error "Load Stage 01 and Stage 02 before running the self-test."))
  (let* ((cad-rows
           (list
             (list :part :fake-part-1 :name "TEST_A1" :path "/TEST/A1"
                   :process-label "CNC" :material-label "A6061"
                   :status :ok :status-label "OK"
                   :volume 1000000.0d0 :density 2700.0d0 :mass 0.0027d0)
             (list :part :fake-part-2 :name "TEST_A2" :path "/TEST/A2"
                   :process-label "CNC" :material-label "A6061"
                   :status :density-missing :status-label "DENSITY_MISSING"
                   :volume 2000000.0d0 :density nil :mass nil)
             (list :part :fake-part-3 :name "TEST_B1" :path "/TEST/B1"
                   :process-label "KH" :material-label "SS400"
                   :status :ok :status-label "OK"
                   :volume 1000000.0d0 :density 7850.0d0 :mass 0.00785d0)
             (list :part :fake-part-4 :name "TEST_UNMAPPED" :path "/TEST/U1"
                   :process-label "UNMAPPED" :material-label "UNMAPPED"
                   :status :unmapped :status-label "UNMAPPED"
                   :volume nil :density nil :mass nil)))
         (other-rows
           (list
             (list :id 91 :item "TEST_FIXTURE" :quantity 2
                   :unit-mass-kg 1.5d0 :note "SELFTEST")))
         (model nil)
         (display-rows nil)
         (types nil)
         (cad-subtotal nil)
         (other-subtotal nil)
         (combined nil))
    (setf model
      (h871-pmc-sp-build-result-model cad-rows other-rows 12 nil))
    (setf cad-subtotal (getf model :cad-subtotal-kg)
          other-subtotal (getf model :other-subtotal-kg)
          combined (getf model :combined-total-kg))
    (h871-pmc-sbr-test-assert
      (h871-pmc-sbr-test-near cad-subtotal 0.01055d0)
      "CAD subtotal must equal 0.0027 + 0.00785 kg")
    (h871-pmc-sbr-test-assert
      (h871-pmc-sbr-test-near other-subtotal 3.0d0)
      "Other subtotal must equal quantity 2 x unit mass 1.5 kg")
    (h871-pmc-sbr-test-assert
      (h871-pmc-sbr-test-near combined 3.01055d0)
      "Assembly total must equal CAD + Other")
    (h871-pmc-sbr-test-assert
      (= (length (getf model :groups)) 2)
      "Two distinct Process-Material groups must be built")
    (h871-pmc-sbr-test-assert
      (= (getf model :calculated-occurrences) 2)
      "Two mapped occurrences must be calculated")
    (h871-pmc-sbr-test-assert
      (= (getf model :density-missing-count) 1)
      "Density-missing occurrence must be retained")
    (h871-pmc-sbr-test-assert
      (= (getf model :unmapped-count) 1)
      "Unmapped occurrence must be retained")
    (h871-pmc-sbr-test-assert
      (getf model :incomplete)
      "Any unresolved CAD occurrence must mark result INCOMPLETE")
    (setf display-rows (h871-pmc-sbr-build-display-rows model)
          types (mapcar (lambda (row) (getf row :row-type)) display-rows))
    (h871-pmc-sbr-test-assert
      (= (count "GROUP" types :test #'equal) 3)
      "Display must include two mapped CAD groups and one Other group")
    (h871-pmc-sbr-test-assert
      (= (count "--------" types :test #'equal) 3)
      "Display must separate CAD groups, Other section and Assembly summary")
    (h871-pmc-sbr-test-assert
      (= (count "PART" types :test #'equal) 3)
      "Display must include only mapped Part occurrences")
    (h871-pmc-sbr-test-assert
      (= (count "OTHER" types :test #'equal) 1)
      "Display must include the Other manual equipment row")
    (h871-pmc-sbr-test-assert
      (= (count "TOTAL" types :test #'equal) 1)
      "Display must include one Assembly Total row")
    (h871-pmc-sbr-test-assert
      (= (getf model :unmapped-count) 1)
      "Unmapped occurrence must remain in assembly-wide diagnostics")
    (h871-pmc-sbr-test-assert
      (not (find "TEST_UNMAPPED" display-rows
                 :key (lambda (row) (getf row :name)) :test #'equal))
      "Unmapped Part occurrence must be hidden from the Result Browser")
    (format t
      "~%H871 PMC Stage 02 SELFTEST: PASS~%CAD subtotal: ~,9F kg~%Other subtotal: ~,9F kg~%Assembly total: ~,9F kg~%Status: INCOMPLETE (expected)~%"
      cad-subtotal other-subtotal combined)
    (values t model display-rows)))

(sd-defdialog 'h871_pmc_assembly_results_stage_02_selftest
  :dialog-title "H871 PMC - Stage 02 Model Self-Test"
  :variables nil
  :ok-action
  '(progn
     (h871-pmc-sbr-selftest)
     (sd-display-message
       "H871 PMC Stage 02 self-test PASS. See Modeling output for test totals.")
     (sd-return-from-ok-action)))


;;; ============================================================================
;;; STAGE 03 - SOURCE MERGED WITHOUT FUNCTIONAL CHANGES
;;; ============================================================================

;;; ---------------------------------------------------------------------------
;;; Per-Part Note integration
;;; Shared with Part Filter VER-03-PARTNOTE.
;;; Notes are instance-level UDA values filed inside the Creo Modeling file.
;;; ---------------------------------------------------------------------------

(defvar *h871-pmc-sbr-note-attribute-name* "H871_PART_FILTER_NOTE")
(defvar *h871-pmc-sbr-note-edit-part* nil)

(defun h871-pmc-sbr-read-part-note (part)
  (or
    (sd-inq-item-attribute
      part *h871-pmc-sbr-note-attribute-name*
      :note :attachment :instance)
    ""))

(defun h871-pmc-sbr-write-part-note (part note)
  (let ((attached
          (member
            *h871-pmc-sbr-note-attribute-name*
            (sd-inq-item-attributes part :attachment :instance)
            :test #'string=)))
    (if attached
        (sd-mod-item-attribute
          part *h871-pmc-sbr-note-attribute-name*
          :attachment :instance :filing :sd-file
          :values (list :note note))
      (sd-attach-item-attribute
        part *h871-pmc-sbr-note-attribute-name*
        :attachment :instance :filing :sd-file
        :values (list :note note)))
    (equal note (h871-pmc-sbr-read-part-note part))))

(defun h871-pmc-sbr-col-status (node browser-name)
  (declare (ignore browser-name))
  (let* ((data (h871-pmc-sbr-row-data node))
         (status (getf data :status))
         (part (getf data :part)))
    (if (and (equal (getf data :row-type) "PART") part)
        (let ((note (h871-pmc-sbr-read-part-note part)))
          (if (> (length note) 0)
              (if status (format nil "~A | ~A" status note) note)
            status))
      status)))

;;; ---------------------------------------------------------------------------
;;; CSV export for the current Assembly Results Browser
;;; Exports the same visible rows and includes the full Assembly Path column.
;;; Part Note is read live from the shared Part Filter instance UDA.
;;; ---------------------------------------------------------------------------

(defparameter *h871-pmc-sbr-csv-filename*
  "H871_ASSEMBLY_MASS_RESULTS.csv")

(defun h871-pmc-sbr-csv-path (&optional file-value)
  (let ((selected (and file-value (first file-value))))
    (if (and selected (> (length selected) 0))
        (if (pathname-type selected)
            selected
          (concatenate 'string selected ".csv"))
      (merge-pathnames
        *h871-pmc-sbr-csv-filename*
        (user-homedir-pathname)))))

(defun h871-pmc-sbr-csv-field (value)
  (let* ((text-value
           (cond
             ((null value) "")
             ((stringp value) value)
             ((numberp value) (format nil "~A" value))
             (t (format nil "~A" value))))
         (quoted
           (with-output-to-string (out)
             (write-char #\" out)
             (loop for ch across text-value do
               (when (char= ch #\")
                 (write-char #\" out))
               (write-char ch out))
             (write-char #\" out))))
    quoted))

(defun h871-pmc-sbr-csv-write-row (stream fields)
  (loop for value in fields
        for first = t then nil do
    (unless first (write-char #\, stream))
    (write-string (h871-pmc-sbr-csv-field value) stream))
  (terpri stream))

(defun h871-pmc-sbr-export-csv (&optional file-value)
  (unless (and *h871-pmc-sbr-model* *h871-pmc-sbr-display-rows*)
    (sd-display-error
      "H871 PMC: No Assembly Results are available to export.")
    (return-from h871-pmc-sbr-export-csv nil))
  (let ((path (h871-pmc-sbr-csv-path file-value))
        (count 0))
    (with-open-file
      (stream path
        :direction :output
        :if-exists :supersede
        :if-does-not-exist :create)
      (h871-pmc-sbr-csv-write-row
        stream
        '("Type" "Part / Item" "Process - Material"
          "Volume mm^3" "Density kg/m^3" "Mass kg"
          "Status / Note" "Assembly Path"))
      (dolist (row *h871-pmc-sbr-display-rows*)
        (let* ((row-type (getf row :row-type))
               (part (getf row :part))
               (status (getf row :status))
               (note (if (and (equal row-type "PART") part)
                         (h871-pmc-sbr-read-part-note part)
                       ""))
               (status-note
                 (if (> (length note) 0)
                     (if status (format nil "~A | ~A" status note) note)
                   status)))
          (h871-pmc-sbr-csv-write-row
            stream
            (list
              row-type
              (getf row :name)
              (getf row :pair)
              (h871-pmc-sbr-format-number (getf row :volume))
              (h871-pmc-sbr-format-number (getf row :density))
              (h871-pmc-sbr-format-number (getf row :mass))
              status-note
              (getf row :path)))
          (incf count)))
      (force-output stream))
    (sd-display-message
      (format nil
        "H871 PMC: CSV export complete.~%Rows: ~D~%File: ~A"
        count (namestring path)))
    (namestring path)))

(defun h871-pmc-sbr-edit-selected-note ()
  (let ((parts nil))
    (dolist (node
              (sd-query-browser
                *h871-pmc-sbr-browser-name* :get-selected-objects))
      (let* ((data (h871-pmc-sbr-row-data node))
             (part (getf data :part)))
        (when (and (equal (getf data :row-type) "PART") part)
          (push part parts))))
    (setf parts (nreverse parts))
    (cond
      ((null parts)
       (sd-display-message
         "H871 PMC: Select one Part row before choosing Edit Part Note."))
      ((cdr parts)
       (sd-display-message
         "H871 PMC: Edit Part Note supports one Part at a time. Select exactly one Part row."))
      (t
       (setf *h871-pmc-sbr-note-edit-part* (car parts))
       ;; Queue the interactive editor after the native Browser callback returns.
       (sd-put-buffer "h871_pmc_sbr_note_editor")))))

(sd-defdialog 'h871_pmc_sbr_note_editor
  :dialog-title "H871 PMC - EDIT PART NOTE"
  :after-initialization
    '(setq NOTE
       (h871-pmc-sbr-read-part-note *h871-pmc-sbr-note-edit-part*))
  :variables
  '((NOTE
      :value-type :string
      :title "Part Note"
      :initial-value ""))
  :ok-action
  '(progn
     (if (and *h871-pmc-sbr-note-edit-part*
              (h871-pmc-sbr-write-part-note
                *h871-pmc-sbr-note-edit-part* NOTE))
         (progn
           (sd-display-message "H871 PMC: Part Note saved to the Modeling file.")
           ;; Rebuild the existing result view using the same calculated model.
           ;; No mass recalculation or CAD property changes are performed.
           (when *h871-pmc-sbr-model*
             (h871-pmc-sbr-build-display-rows *h871-pmc-sbr-model*)
             (h871-pmc-sbr-open-browser)))
       (sd-display-error "H871 PMC: Could not save the Part Note."))))

(defun h871-pmc-sbr-open-browser ()
  ;; Recreate the same Stage 02 Browser, extending only its native menu.
  (ignore-errors
    (sd-hide-graphical-browser *h871-pmc-sbr-browser-name*))
  (ignore-errors
    (sd-destroy-graphical-browser *h871-pmc-sbr-browser-name*))
  (ignore-errors
    (sd-destroy-browser-tree *h871-pmc-sbr-tree-name*))
  (unless
    (sd-create-browser-tree
      *h871-pmc-sbr-tree-name*
      :update-events oli:*SD-CHANGE-OBJECT-TREE-EVENT*
      :update-func 'h871-pmc-sbr-build-tree)
    (sd-display-error "H871 PMC: Could not create Assembly Results data tree.")
    (return-from h871-pmc-sbr-open-browser nil))
  (unless
    (sd-create-graphical-browser
      *h871-pmc-sbr-browser-name*
      :tree *h871-pmc-sbr-tree-name*
      :topLabel "H871 - ASSEMBLY MASS RESULTS"
      :treeStatusBar
        (format nil
          "Assembly: ~A | Full Assembly calculation | Other uses RC01 database"
          (h871-pmc-s04-path *h871-pmc-sbr-assembly*))
      :minHeight 320
      :maxWidth 1250
      :maxHeight 820
      ;; Suppress the unused OK/Select-and-Execute footer button.
      ;; Keep the native Abort/Close button as the sole close control.
      :okButtonLabel "Export CSV"
      ;; The former unused left-side OK button now launches the file picker.
      :okButtonAction '(sd-put-buffer "H871_PMC_SBR_EXPORT_CSV")
      :abortButtonLabel "Close"
      ;; Mirror the proven Part Filter ver-02 native Browser menu setup.
      ;; Provide both button/context menu and top-level menu access.
      :buttonMenu
        '(( "other-add"
            :label "Add Other Item"
            :push "H871_PMC_OTHER_ADD")
          ( "other-edit"
            :label "Edit Other Item"
            :push "H871_PMC_OTHER_EDIT")
          ( "other-delete"
            :label "Delete Other Item"
            :push "H871_PMC_OTHER_DELETE")
          ( "other-list"
            :label "List Other Items"
            :push "H871_PMC_OTHER_LIST")
          ( "edit-part-note"
            :label "Edit Part Note (select one Part)"
            :push "H871_PMC_SBR_EDIT_SELECTED_NOTE")
          ( "export-csv"
            :label "Export Results to CSV"
            :push "H871_PMC_SBR_EXPORT_CSV")
          ( "refresh-results"
            :label "Refresh Results"
            :push "H871_PMC_ASSEMBLY_RESULTS_REFRESH"))
      :buttonMenuOffObjectOnly nil
      :topMenu
        '(( "other-actions"
            :label "Other / Manual Mass"
            :contents
              (( "other-add"
                 :label "Add Other Item"
                 :push "H871_PMC_OTHER_ADD")
               ( "other-edit"
                 :label "Edit Other Item"
                 :push "H871_PMC_OTHER_EDIT")
               ( "other-delete"
                 :label "Delete Other Item"
                 :push "H871_PMC_OTHER_DELETE")
               ( "other-list"
                 :label "List Other Items"
                 :push "H871_PMC_OTHER_LIST")
               ( "edit-part-note"
                 :label "Edit Part Note (select one Part)"
                 :push "H871_PMC_SBR_EDIT_SELECTED_NOTE")
               ( "export-csv"
                 :label "Export Results to CSV"
                 :push "H871_PMC_SBR_EXPORT_CSV")
               ( "refresh-results"
                 :label "Refresh Results (reselect Assembly)"
                 :push "H871_PMC_ASSEMBLY_RESULTS_REFRESH")))))
    (sd-display-error "H871 PMC: Could not create Assembly Results Browser.")
    (return-from h871-pmc-sbr-open-browser nil))
  (unless
    (sd-browser-define-table
      *h871-pmc-sbr-browser-name*
      :table-name *h871-pmc-sbr-table-name*
      :with-name-column nil
      :column-definition
        '((:label "Type" :type :string-column
           :display-func h871-pmc-sbr-col-type :initial-width 11)
          (:label "Part / Item" :type :string-column
           :display-func h871-pmc-sbr-col-name :initial-width 28)
          (:label "Process - Material" :type :string-column
           :display-func h871-pmc-sbr-col-pair :initial-width 19)
          (:label "Volume mm^3" :type :string-column
           :display-func h871-pmc-sbr-col-volume :initial-width 14)
          (:label "Density kg/m^3" :type :string-column
           :display-func h871-pmc-sbr-col-density :initial-width 14)
          (:label "Mass kg" :type :string-column
           :display-func h871-pmc-sbr-col-mass :initial-width 13)
          (:label "Status / Note" :type :string-column
           :display-func h871-pmc-sbr-col-status :initial-width 25)
          (:label "Assembly Path" :type :string-column
           :display-func h871-pmc-sbr-col-path :initial-width 40)))
    (sd-display-error "H871 PMC: Could not define Assembly Results table.")
    (return-from h871-pmc-sbr-open-browser nil))
  (sd-browser-set-active-table
    *h871-pmc-sbr-browser-name*
    :table-name *h871-pmc-sbr-table-name*)
  (sd-browser-exec-cmd *h871-pmc-sbr-browser-name* :set-table-mode)
  (sd-show-graphical-browser *h871-pmc-sbr-browser-name*)
  (let ((root
          (sd-get-browsernode-struct *h871-pmc-sbr-tree-name* :root)))
    (when root
      (sd-browser-exec-cmd
        *h871-pmc-sbr-browser-name* :change-table-root root t)))
  t)

(sd-defdialog 'h871_pmc_sbr_export_csv
  :dialog-title "H871 PMC - Export Results to CSV"
  :variables
  '((FILE
      :value-type :filename
      :title "Save CSV File"
      :direction :output
      :if-exists :confirm-overwrite
      :initialdirectory (namestring (user-homedir-pathname))
      :initial-value (list
        (namestring (merge-pathnames
          *h871-pmc-sbr-csv-filename*
          (user-homedir-pathname)))
        :overwrite)))
  :start-variable 'FILE
  :ok-action
    '(progn
       (h871-pmc-sbr-export-csv FILE)
       (sd-return-from-ok-action)))

(sd-defdialog 'h871_pmc_sbr_edit_selected_note
  :dialog-title "H871 PMC - Edit Selected Part Note"
  :variables nil
  :ok-action
    '(progn
       (h871-pmc-sbr-edit-selected-note)
       (sd-return-from-ok-action)))

;;; The Stage 02 runner calls H871-PMC-SBR-OPEN-BROWSER dynamically.
;;; Loading this file after Stage 02 adds the menu while retaining Stage 02 scanning.
(sd-defdialog 'h871_pmc_assembly_results_refresh
  :dialog-title "H871 PMC - Refresh Assembly Results"
  :variables
  '((ASSEMBLY
      :value-type :assembly
      :title "Select Assembly"
      :prompt-text "Select the Assembly to rebuild the accepted Stage 02 results."))
  :start-variable 'ASSEMBLY
  :ok-action
  '(progn
     (h871-pmc-sbr-run ASSEMBLY)
     (sd-return-from-ok-action)))

;;; ============================================================================
;;; END DEVELOPMENT STAGE 03
;;; ============================================================================

; END H871 PMC ASSEMBLY RESULTS DEVELOPMENT BUNDLE


;;; ============================================================================
;;; H871 PMC V1.1 - CENTRAL DATABASE ENGINE ADAPTER
;;; Target: Creo Elements/Direct Modeling 18.1
;;;
;;; Shared Engine is loaded by the existing sd_customize setup. Every Assembly
;;; calculation / Results Browser refresh silently reloads and validates the
;;; shared CSV. Missing/invalid Engine or CSV => fail closed; no legacy catalog
;;; fallback. The legacy PMC density LISP DB is preserved but is not read or
;;; written by V1.1. Other/manual mass DB remains separate and unchanged.
;;; ============================================================================

(in-package :oli)

(defun h871-pmc-cdb-engine-ready-p ()
  (and
    (fboundp 'cl-user::h871-db-reload)
    (fboundp 'cl-user::h871-db-processes)
    (fboundp 'cl-user::h871-db-materials)
    (fboundp 'cl-user::h871-db-combinations)
    (fboundp 'cl-user::h871-db-find-combination)
    (fboundp 'cl-user::h871-db-find-process)
    (fboundp 'cl-user::h871-db-find-material)
    (boundp 'cl-user::*h871-db-last-status*)
    (boundp 'cl-user::*h871-db-loaded-path*)
    (boundp 'cl-user::*h871-db-csv-path*)))

(defun h871-pmc-cdb-records-from-engine ()
  (mapcar
    (lambda (material)
      (list
        :code (getf material :code)
        :name (getf material :name)
        :density-kg-m3 (getf material :density)
        :source (getf material :density-source)
        :reference (getf material :density-reference)
        :active (getf material :active)
        :density-status (getf material :density-status)))
    (cl-user::h871-db-materials)))

(defun h871-pmc-s04-load-density-db ()
  ;; Preserve the existing Stage 06 / Browser / audit function contract.
  (unless (h871-pmc-cdb-engine-ready-p)
    (return-from h871-pmc-s04-load-density-db
      (values nil nil
        "Central Database Engine is not loaded/configured. Load the shared Engine first and set *h871-db-csv-path* in sd_customize.")))
  ;; Silent by default; Engine replaces its cache only after full validation.
  (cl-user::h871-db-reload)
  (unless (equal cl-user::*h871-db-last-status* "VALID")
    (return-from h871-pmc-s04-load-density-db
      (values nil cl-user::*h871-db-csv-path*
        "Central Database CSV is invalid. Run H871_DB_CHECK; Mass Calculator was not started.")))
  (let ((records (h871-pmc-cdb-records-from-engine)))
    (unless (and (listp records) records)
      (return-from h871-pmc-s04-load-density-db
        (values nil cl-user::*h871-db-loaded-path*
          "Central Database contains no active Material records.")))
    (setf *h871-pmc-s07-material-catalog*
      (mapcar (lambda (r) (list (getf r :code) (getf r :name))) records))
    (setf cl-user::*h871-pmc-s03-material-catalog*
      (mapcar (lambda (r) (list (getf r :code) (getf r :name))) records))
    (values records cl-user::*h871-db-loaded-path* nil)))

(defun h871-pmc-s04-process-label (code)
  (let* ((normalized (if (numberp code) (round code) nil))
         (record (and normalized
                      (cl-user::h871-db-find-process normalized))))
    (or (and record (getf record :name)) "UNKNOWN")))

(defun h871-pmc-s04-material-entry (code)
  (let* ((normalized (if (numberp code) (round code) nil))
         (record (and normalized
                      (cl-user::h871-db-find-material normalized))))
    (when record
      (list (getf record :code) (getf record :name)))))

(defun h871-pmc-s04-known-process-p (code)
  (let ((normalized (and (numberp code) (round code))))
    (and normalized
         (h871-pmc-s04-num-equal code normalized)
         (cl-user::h871-db-find-process normalized)
         t)))

(defun h871-pmc-s04-known-material-p (code)
  (let ((normalized (and (numberp code) (round code))))
    (and normalized
         (h871-pmc-s04-num-equal code normalized)
         (cl-user::h871-db-find-material normalized)
         t)))

(defun h871-pmc-s04-mapped-pair (part)
  ;; Exact Density Instance AND Density Base pair; normalize only the CAD API
  ;; code scale, then require the pair in the Engine-generated active catalog.
  (when (and (numberp *h871-pmc-s04-density-api-multiplier*)
             (> *h871-pmc-s04-density-api-multiplier* 0))
    (let* ((raw-i (sd-inq-part-density part :instance))
           (raw-b (sd-inq-part-density part :contents))
           (i (when (numberp raw-i)
                (/ raw-i *h871-pmc-s04-density-api-multiplier*)))
           (b (when (numberp raw-b)
                (/ raw-b *h871-pmc-s04-density-api-multiplier*)))
           (process-code (and i (round i)))
           (material-code (and b (round b))))
      (when (and i b
                 (h871-pmc-s04-known-process-p i)
                 (h871-pmc-s04-known-material-p b)
                 (cl-user::h871-db-find-combination
                   process-code material-code))
        (list process-code material-code)))))

(defun h871-pmc-s04-approved-density (record)
  ;; Physical density is usable only when explicitly approved in the shared
  ;; CSV, positive, active and traceable to USER/REFERENCE.
  (let ((density (and record (getf record :density-kg-m3)))
        (source (and record (getf record :source)))
        (approval (and record (getf record :density-status)))
        (active (and record (getf record :active))))
    (when (and (eq active t)
               (equal approval "APPROVED")
               (numberp density) (> density 0)
               (member source '("USER" "REFERENCE") :test #'equal))
      density)))

(in-package :cl-user)

(defun h871-pmc-s03-setup ()
  (sd-display-message
    "H871 PMC V1.1 uses the shared H871 Central Database CSV. No separate PMC density DB will be created. Load the shared Engine and configure *h871-db-csv-path* in sd_customize, then run H871_PMC_DENSITY_DB_CHECK."))

(defun h871-pmc-s03-check ()
  (if (fboundp 'oli::h871-pmc-s04-load-density-db)
      (multiple-value-bind (records path load-error)
          (oli::h871-pmc-s04-load-density-db)
        (if load-error
            (progn
              (sd-display-error
                (format nil "H871 PMC: Central Database check failed.~%~A" load-error))
              nil)
          (let ((approved 0) (pending 0))
            (dolist (record records)
              (if (and (equal (getf record :density-status) "APPROVED")
                       (numberp (getf record :density-kg-m3))
                       (> (getf record :density-kg-m3) 0))
                  (incf approved)
                (incf pending)))
            (sd-display-message
              (format nil
                "H871 PMC Central Database check complete.~%Status: VALID~%Active Materials: ~D~%Approved physical densities: ~D~%Pending densities: ~D~%CSV: ~A"
                (length records) approved pending (namestring path)))
            (values t approved pending path))))
    (sd-display-error
      "H871 PMC: Central Database adapter is unavailable. Reload V1.1.")))

(defun h871-pmc-s08-apply ()
  (sd-display-error
    "H871 PMC V1.1 does not write to a separate local density DB. Update DENSITY_KG_M3, DENSITY_STATUS, DENSITY_SOURCE and DENSITY_REFERENCE in the shared Central Database CSV, then run H871_DB_CHECK and H871_DB_RELOAD. No file was changed."))

(in-package :oli)

;;; End H871 PMC V1.1 Central Database adapter.
