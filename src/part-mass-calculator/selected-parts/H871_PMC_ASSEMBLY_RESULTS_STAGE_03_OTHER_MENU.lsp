;;; ============================================================================
;;; H871 PMC - ASSEMBLY RESULTS BROWSER - DEVELOPMENT STAGE 03
;;; Target: Creo Elements/Direct Modeling 18.1
;;;
;;; Load after:
;;;   1) H871_PART_MASS_CALCULATOR_RC01.lsp
;;;   2) H871_PMC_SELECTED_PARTS_STAGE_01_RESULT_MODEL.lsp
;;;   3) H871_PMC_ASSEMBLY_RESULTS_STAGE_02_BROWSER.lsp
;;;
;;; Adds native Browser menu access to the already validated RC01 Stage 05
;;; Other dialogs. It does not duplicate CRUD or database persistence logic.
;;; After ADD / EDIT / DELETE, run the Refresh Results menu command and
;;; reselect the same Assembly to rebuild the result model from saved data.
;;;
;;; CLEAR is intentionally excluded. Use the guarded RC01 CLEAR command only.
;;; DEVELOPMENT ONLY. Modeling 18.1 runtime validation is required.
;;; ============================================================================

(in-package :oli)

(defun h871-pmc-sbr-stage03-open-browser ()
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
    (return-from h871-pmc-sbr-stage03-open-browser nil))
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
      :okButtonLabel "Close"
      :abortButtonLabel "Close"
      :topMenu
        '(( "other-actions"
            :label "Other / Manual Mass"
            :contents
              (( "other-add"
                 :label "Add Other Item"
                 :push (h871_pmc_other_add))
               ( "other-edit"
                 :label "Edit Other Item"
                 :push (h871_pmc_other_edit))
               ( "other-delete"
                 :label "Delete Other Item"
                 :push (h871_pmc_other_delete))
               ( "other-list"
                 :label "List Other Items"
                 :push (h871_pmc_other_list))
               ( "refresh-results"
                 :label "Refresh Results (reselect Assembly)"
                 :push (h871_pmc_assembly_results_refresh))))))
    (sd-display-error "H871 PMC: Could not create Assembly Results Browser.")
    (return-from h871-pmc-sbr-stage03-open-browser nil))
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
    (return-from h871-pmc-sbr-stage03-open-browser nil))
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

(defun h871-pmc-sbr-stage03-run (assembly)
  ;; Separate runner: do not temporarily replace Stage 02 function bindings.
  (unless (and assembly (sd-inq-assembly-p assembly))
    (sd-display-error "H871 PMC: Select a valid Assembly.")
    (return-from h871-pmc-sbr-stage03-run nil))
  (unless (and (fboundp 'h871-pmc-sp-build-result-model)
               (fboundp 'h871-pmc-s04-load-density-db)
               (fboundp 'h871-pmc-s05-read-db))
    (sd-display-error
      "H871 PMC: Load RC01, Stage 01 and Stage 02 before Stage 03.")
    (return-from h871-pmc-sbr-stage03-run nil))
  (multiple-value-bind (density-records density-path density-error)
      (h871-pmc-s04-load-density-db)
    (declare (ignore density-path))
    (when density-error
      (sd-display-error
        (format nil "H871 PMC: Density DB error.~%~A" density-error))
      (return-from h871-pmc-sbr-stage03-run nil))
    (multiple-value-bind (other-rows other-path other-error)
        (h871-pmc-s05-read-db)
      (declare (ignore other-path))
      (when other-error
        (sd-display-error
          (format nil "H871 PMC: Other DB error.~%~A" other-error))
        (return-from h871-pmc-sbr-stage03-run nil))
      (multiple-value-bind (cad-rows visited stopped)
          (h871-pmc-sbr-scan-assembly assembly density-records)
        (setf *h871-pmc-sbr-assembly* assembly
              *h871-pmc-sbr-model*
                (h871-pmc-sp-build-result-model
                  cad-rows other-rows visited stopped))
        (h871-pmc-sbr-build-display-rows *h871-pmc-sbr-model*)
        (unless (h871-pmc-sbr-stage03-open-browser)
          (return-from h871-pmc-sbr-stage03-run nil))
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

;;; Use the Stage 02 runner that has already passed live Assembly runtime tests.
;;; This avoids a second Stage 03 calculation runner while isolating the menu work.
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
