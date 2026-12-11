;;; ============================================================================
;;; H871 PMC - SELECTED PARTS RESULTS MODEL - STAGE 01
;;; Target: Creo Elements/Direct Modeling 18.1
;;;
;;; Development-only module. Do NOT load as an additional production module.
;;; These helpers prepare grouped Results data from the validated RC01 Stage 06
;;; row model. They do not scan CAD, modify CAD properties, create UI controls,
;;; or change the existing Assembly Total workflow.
;;;
;;; Input CAD row fields from RC01:
;;;   :name :path :process-label :material-label :status :status-label
;;;   :volume :density :mass
;;; Input Other row fields from the existing Stage 05 database:
;;;   :id :item :quantity :unit-mass-kg :note
;;;
;;; Output model:
;;;   :groups, :unmapped-rows, :all-cad-rows, status counts,
;;;   :cad-subtotal, :other-rows, :other-subtotal, :combined-total, :incomplete
;;; ============================================================================

(in-package :oli)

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
