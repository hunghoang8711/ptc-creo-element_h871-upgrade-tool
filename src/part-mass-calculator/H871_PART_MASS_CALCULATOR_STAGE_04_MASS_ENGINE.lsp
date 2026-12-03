;;; ============================================================================
;;; H871 PART MASS CALCULATOR - STAGE 04: MASS CALCULATION ENGINE
;;; Target: PTC Creo Elements/Direct Modeling 18.1
;;;
;;; Command: H871_PART_MASS_CALCULATOR_STAGE_04
;;; Requires: H871_PMC_MATERIAL_DENSITY_DB.lsp created by Stage 03.
;;; Output: H871_PART_MASS_CALCULATOR_STAGE_04.txt in user home directory.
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
        (values report total))))))

(sd-defdialog 'h871_part_mass_calculator_stage_04
  :dialog-title "H871 - PART MASS CALCULATOR / STAGE 04"
  :variables
  '((ASSEMBLY
      :value-type :assembly
      :title "Select Assembly"
      :prompt-text "Select Assembly. Calculates mapped Part occurrences using approved physical density records." ))
  :start-variable 'ASSEMBLY
  :ok-action
  '(progn
     (h871-pmc-s04-run ASSEMBLY)
     (sd-return-from-ok-action)))

;;; ============================================================================
;;; END STAGE 04
;;; ============================================================================
