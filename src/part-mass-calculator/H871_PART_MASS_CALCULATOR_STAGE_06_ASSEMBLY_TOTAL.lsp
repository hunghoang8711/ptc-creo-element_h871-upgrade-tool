;;; ============================================================================
;;; H871 PART MASS CALCULATOR - STAGE 06: ASSEMBLY TOTAL INTEGRATION
;;; Target: PTC Creo Elements/Direct Modeling 18.1
;;;
;;; Command: H871_PART_MASS_CALCULATOR_STAGE_06
;;; LOAD REQUIREMENTS:
;;;   1) H871_PART_MASS_CALCULATOR_STAGE_04_MASS_ENGINE.lsp
;;;   2) H871_PART_MASS_CALCULATOR_STAGE_05_OTHER_MANUAL_MASS.lsp
;;;   3) This file
;;;
;;; Stage 06 does not modify Stage 04/05 source or either database.
;;; It reuses Stage 04's verified mapping/density/volume helpers and
;;; Stage 05's verified persistent Other database reader.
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

(sd-defdialog 'h871_part_mass_calculator_stage_06
  :dialog-title "H871 - PART MASS CALCULATOR / STAGE 06"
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
