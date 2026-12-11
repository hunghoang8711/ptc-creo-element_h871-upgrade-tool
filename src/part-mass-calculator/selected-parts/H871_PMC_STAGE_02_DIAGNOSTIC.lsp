;;; ============================================================================
;;; H871 PMC - STAGE 02 DIAGNOSTIC PROBES
;;; Target: Creo Elements/Direct Modeling 18.1
;;;
;;; Load after RC01 + Stage 01 Result Model + Stage 02 Browser.
;;; Command: H871_PMC_STAGE_02_DIAGNOSTIC
;;;
;;; This diagnostic isolates numeric/model/display operations one by one.
;;; It does not access a live Assembly, density DB, or Other Mass DB.
;;; It does not modify RC01 or replace the original Stage 02 self-test.
;;; ============================================================================

(in-package :oli)

(defun h871-pmc-dg-fixture-cad-rows ()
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

(defun h871-pmc-dg-fixture-other-rows ()
  (list
    (list :id 91 :item "TEST_FIXTURE" :quantity 2
          :unit-mass-kg 1.5d0 :note "SELFTEST")))

(defun h871-pmc-dg-run-probe (label thunk)
  (multiple-value-bind (value condition)
      (ignore-errors (funcall thunk))
    (if condition
        (progn
          (format t "~%[FAIL] ~A: ~A~%" label condition)
          (list :label label :status :fail :detail (princ-to-string condition)))
      (progn
        (format t "~%[PASS] ~A~%" label)
        (list :label label :status :pass :value value)))))

(defun h871-pmc-stage-02-diagnostic ()
  (unless (and (fboundp 'h871-pmc-sp-other-subtotal)
               (fboundp 'h871-pmc-sp-group-cad-rows)
               (fboundp 'h871-pmc-sp-build-result-model)
               (fboundp 'h871-pmc-sbr-build-display-rows))
    (sd-display-error
      "H871 PMC Diagnostic: Load RC01, Stage 01 and Stage 02 first.")
    (return-from h871-pmc-stage-02-diagnostic nil))
  (let* ((cad-rows (h871-pmc-dg-fixture-cad-rows))
         (other-rows (h871-pmc-dg-fixture-other-rows))
         (results nil)
         (model nil))
    ;; Probe 1: arithmetic for Other subtotal only.
    (push
      (h871-pmc-dg-run-probe
        "P1 - Other subtotal arithmetic"
        (lambda () (h871-pmc-sp-other-subtotal other-rows)))
      results)
    ;; Probe 2: grouping and per-group subtotal calculations.
    (push
      (h871-pmc-dg-run-probe
        "P2 - CAD Process-Material grouping"
        (lambda () (h871-pmc-sp-group-cad-rows cad-rows)))
      results)
    ;; Probe 3: complete Stage 01 result model.
    (push
      (h871-pmc-dg-run-probe
        "P3 - Complete Result Model"
        (lambda ()
          (setf model
            (h871-pmc-sp-build-result-model cad-rows other-rows 12 nil))
          model))
      results)
    ;; Probe 4: Stage 02 display row construction.
    (push
      (h871-pmc-dg-run-probe
        "P4 - Display Rows construction"
        (lambda ()
          (unless model
            (error "P3 did not produce a Result Model."))
          (h871-pmc-sbr-build-display-rows model)))
      results)
    (setf results (nreverse results))
    (let* ((failed
             (remove-if-not
               (lambda (item) (eq (getf item :status) :fail))
               results))
           (summary
             (with-output-to-string (stream)
               (format stream "H871 PMC STAGE 02 DIAGNOSTIC~%")
               (dolist (item results)
                 (format stream "~A: ~A"
                   (getf item :label)
                   (if (eq (getf item :status) :pass) "PASS" "FAIL"))
                 (when (getf item :detail)
                   (format stream " - ~A" (getf item :detail)))
                 (terpri stream))
               (format stream "~%Overall: ~A"
                 (if failed "FAIL - inspect first failed probe" "ALL PROBES PASS")))))
      (format t "~%~A~%" summary)
      (sd-display-message summary)
      (values (if failed :fail :pass) results))))

(sd-defdialog 'h871_pmc_stage_02_diagnostic
  :dialog-title "H871 PMC - Stage 02 Diagnostic"
  :variables nil
  :ok-action
  '(progn
     (h871-pmc-stage-02-diagnostic)
     (sd-return-from-ok-action)))

;;; ============================================================================
;;; END STAGE 02 DIAGNOSTIC
;;; ============================================================================
