;;; ============================================================================
;;; H871 PMC - STAGE 04 EXECUTION DIAGNOSTIC
;;; Target: Creo Elements/Direct Modeling 18.1
;;;
;;; Command: H871_PMC_STAGE04_EXECUTION_DIAGNOSTIC
;;; Purpose:
;;;   Instrument the Stage 04 execution path in the same Modeling session.
;;;   Records stack state, children returned, object classification, mapping,
;;;   density lookup and Volume API results.
;;;
;;; This is diagnostic only. It does not modify CAD properties or model data.
;;; It does not use viewport/drawlist filtering and does not deduplicate.
;;; ============================================================================

(in-package :oli)

(defparameter *h871-pmc-s04d-max-visited* 100000)
(defparameter *h871-pmc-s04d-density-api-multiplier* 1000.0)
(defparameter *h871-pmc-s04d-db-filename* "H871_PMC_MATERIAL_DENSITY_DB.lsp")

(defun h871-pmc-s04d-db-path ()
  (merge-pathnames *h871-pmc-s04d-db-filename* (user-homedir-pathname)))

(defun h871-pmc-s04d-load-db ()
  (let ((path (h871-pmc-s04d-db-path)))
    (unless (probe-file path)
      (return-from h871-pmc-s04d-load-db (values nil path "DB_FILE_NOT_FOUND")))
    (let ((*package* (find-package :oli)))
      (load path))
    (let ((records cl-user::*h871-pmc-material-density-db*))
      (if (listp records)
          (values records path nil)
          (values nil path "DB_VARIABLE_NOT_A_LIST")))))

(defun h871-pmc-s04d-num-equal (a b)
  (and (numberp a) (numberp b)
       (<= (abs (- a b)) 0.0000001)))

(defun h871-pmc-s04d-mapped-pair (part)
  (let* ((raw-i (sd-inq-part-density part :instance))
         (raw-b (sd-inq-part-density part :contents))
         (i (when (numberp raw-i) (/ raw-i *h871-pmc-s04d-density-api-multiplier*)))
         (b (when (numberp raw-b) (/ raw-b *h871-pmc-s04d-density-api-multiplier*))))
    (when (and (find-if (lambda (x) (h871-pmc-s04d-num-equal i x)) '(1 2 3 4))
               (find-if (lambda (x) (h871-pmc-s04d-num-equal b x))
                        '(6061 201 304 400 10 20 30 40 50)))
      (list i b))))

(defun h871-pmc-s04d-read-volume (part)
  (sd-call-cmds
    (get_vol_prop :for_part :part part :volume)
    :failure nil))

(defun h871-pmc-s04d-find-record (material records)
  (find-if (lambda (record)
             (h871-pmc-s04d-num-equal material (getf record :code)))
           records))

(defun h871-pmc-s04d-approved-density (record)
  (let ((density (and record (getf record :density-kg-m3)))
        (source (and record (getf record :source)))
        (active (and record (getf record :active))))
    (when (and active (numberp density) (> density 0)
               (member source '("USER" "REFERENCE") :test #'equal))
      density)))

(defun h871-pmc-s04d-safe-name (obj)
  (or (sd-inq-obj-basename obj) "<NO NAME>"))

(defun h871-pmc-s04d-safe-path (obj)
  (or (sd-inq-obj-pathname obj) "<NO PATH>"))

(defun h871-pmc-s04d-run (assembly)
  (unless (and assembly (sd-inq-assembly-p assembly))
    (sd-display-error "H871 PMC diagnostic: select a valid Assembly.")
    (return-from h871-pmc-s04d-run nil))
  (multiple-value-bind (records db-path db-error)
      (h871-pmc-s04d-load-db)
    (when db-error
      (sd-display-error (format nil "H871 PMC diagnostic: ~A" db-error))
      (return-from h871-pmc-s04d-run nil))
    (let* ((report (merge-pathnames
                     "H871_PMC_STAGE04_EXECUTION_DIAGNOSTIC.txt"
                     (user-homedir-pathname)))
           (stack (list assembly))
           (visited 0)
           (part-count 0)
           (assembly-count 0)
           (mapped-count 0)
           (unmapped-count 0)
           (density-missing-count 0)
           (volume-failed-count 0)
           (valid-mass-count 0)
           (child-reference-count 0)
           (empty-child-count 0)
           (loop-count 0)
           (max-visited *h871-pmc-s04d-max-visited*)
           (stopped nil)
           (rows nil))
      (with-open-file
        (stream report :direction :output :if-exists :supersede
                       :if-does-not-exist :create)
        (format stream "H871 PMC - STAGE 04 EXECUTION DIAGNOSTIC~%")
        (format stream "Target: Creo Elements/Direct Modeling 18.1~%")
        (format stream "Assembly: ~A~%" (h871-pmc-s04d-safe-path assembly))
        (format stream "Database: ~A~%" (namestring db-path))
        (format stream "Database loaded: T~%")
        (format stream "DB records: ~D~%" (length records))
        (format stream "Max visited variable: ~S~%~%" max-visited)
        (format stream "ITERATION LOG~%")
        (format stream "Loop | Visited | Stack-before | Object-type | Object-name | Children | Stack-after | Mapping | Volume | Density | Status~%")
        ;; This loop deliberately follows the Stage 04 stack traversal shape.
        (loop while stack do
          (when (>= visited max-visited)
            (setf stopped t stack nil))
          (when stack
            (incf loop-count)
            (let* ((stack-before (length stack))
                   (obj (pop stack))
                   (is-part (sd-inq-part-p obj))
                   (is-assembly (and (not is-part) (sd-inq-assembly-p obj)))
                   (children nil)
                   (child-count 0)
                   (pair nil)
                   (volume nil)
                   (density nil)
                   (status "NON_PART"))
              (incf visited)
              (when is-part
                (incf part-count)
                (setf pair (h871-pmc-s04d-mapped-pair obj))
                (if pair
                    (progn
                      (incf mapped-count)
                      (setf volume (h871-pmc-s04d-read-volume obj))
                      (setf density
                            (h871-pmc-s04d-approved-density
                              (h871-pmc-s04d-find-record (cadr pair) records)))
                      (cond
                        ((not (and (numberp volume) (> volume 0)))
                         (incf volume-failed-count)
                         (setf status "VOLUME_FAILED"))
                        ((null density)
                         (incf density-missing-count)
                         (setf status "DENSITY_MISSING"))
                        (t
                         (incf valid-mass-count)
                         (setf status "OK"))))
                    (progn
                      (incf unmapped-count)
                      (setf status "UNMAPPED"))))
              (when is-assembly (incf assembly-count))
              (setf children (sd-inq-obj-children obj))
              (setf child-count (length children))
              (incf child-reference-count child-count)
              (when (zerop child-count) (incf empty-child-count))
              (dolist (child children)
                (push child stack))
              (format stream "~D | ~D | ~D | ~A | ~A | ~D | ~D | ~A | ~S | ~S | ~A~%"
                loop-count visited stack-before
                (cond (is-part "PART") (is-assembly "ASSEMBLY") (t "OTHER"))
                (h871-pmc-s04d-safe-name obj)
                child-count (length stack)
                (if pair (format nil "~A-~A" (car pair) (cadr pair)) "-")
                volume density status))))
        (format stream "~%SUMMARY~%")
        (format stream "Loop iterations: ~D~%" loop-count)
        (format stream "Visited objects: ~D~%" visited)
        (format stream "Part objects: ~D~%" part-count)
        (format stream "Assembly objects: ~D~%" assembly-count)
        (format stream "Total child references: ~D~%" child-reference-count)
        (format stream "Objects with no children: ~D~%" empty-child-count)
        (format stream "Mapped occurrences: ~D~%" mapped-count)
        (format stream "Unmapped occurrences: ~D~%" unmapped-count)
        (format stream "Density missing: ~D~%" density-missing-count)
        (format stream "Volume failures: ~D~%" volume-failed-count)
        (format stream "Calculated mass occurrences: ~D~%" valid-mass-count)
        (format stream "Safety limit reached: ~A~%" (if stopped "YES" "NO"))
        (format stream "Final stack length: ~D~%" (length stack))
        (format stream "~%INTERPRETATION~%")
        (format stream "Expected traversal reference from Stage 01/diagnostic: 530 objects / 365 Parts.~%")
        (format stream "If this report visits 530 objects, Stage 04 traversal itself is sound; compare its counters and mapping results.~%")
        (format stream "If it stops at 1, inspect the first iteration's Stack-after and Children values.~%")
        (format stream "A zero calculated mass count is not proof of COMPLETE; unapproved densities are expected to be reported as DENSITY_MISSING.~%"))
      (sd-display-message
        (format nil
          "H871 PMC Stage 04 execution diagnostic complete.~%Visited: ~D~%Parts: ~D~%Mapped: ~D~%Unmapped: ~D~%Density missing: ~D~%Volume failures: ~D~%Report: ~A"
          visited part-count mapped-count unmapped-count
          density-missing-count volume-failed-count (namestring report)))
      (values report visited part-count))))

(sd-defdialog 'h871_pmc_stage04_execution_diagnostic
  :dialog-title "H871 - PMC STAGE 04 EXECUTION DIAGNOSTIC"
  :variables
  '((ASSEMBLY
      :value-type :assembly
      :title "Select Assembly"
      :prompt-text "Select the same Assembly used in Stage 01 and Stage 04. Diagnostic only; no model changes."))
  :start-variable 'ASSEMBLY
  :ok-action
  '(progn
     (h871-pmc-s04d-run ASSEMBLY)
     (sd-return-from-ok-action)))

;;; ============================================================================
;;; END STAGE 04 EXECUTION DIAGNOSTIC
;;; ============================================================================
