;;; ============================================================================
;;; H871 PMC - ASSEMBLY RESULTS BROWSER - DEVELOPMENT STAGE 02
;;; Target: Creo Elements/Direct Modeling 18.1
;;;
;;; DEVELOPMENT ONLY. Load after:
;;;   1) H871_PART_MASS_CALCULATOR_RC01.lsp
;;;   2) H871_PMC_SELECTED_PARTS_STAGE_01_RESULT_MODEL.lsp
;;;
;;; Test command: H871_PMC_ASSEMBLY_RESULTS_BROWSER_TEST
;;;
;;; This prototype calculates the WHOLE selected Assembly. It does not
;;; implement Selected-Part filtering and does not modify RC01 Stage 06.
;;; Results are displayed in one visible native Graphical Browser.
;;; The browser uses a flat native table with explicit GROUP / PART /
;;; SUBTOTAL row types. This avoids assuming nested table hierarchy support
;;; in Modeling 18.1 while retaining clear visual grouping.
;;;
;;; Other data is read from and written by the existing RC01 Stage 05
;;; global database and CRUD commands. No DB schema migration is performed.
;;; ============================================================================

(in-package :oli)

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

(defun h871-pmc-sbr-build-display-rows (model)
  (setf *h871-pmc-sbr-display-rows* nil)
  ;; Exact mapped Process-Material groups, including failed/missing rows.
  (dolist (group (getf model :groups))
    (let* ((process (getf group :process-label))
           (material (getf group :material-label))
           (pair (format nil "~A - ~A" process material)))
      (h871-pmc-sbr-add-row
        "GROUP" pair pair nil nil nil
        (format nil "~D occurrence(s)" (getf group :row-count)) nil nil)
      (dolist (row (getf group :rows))
        (h871-pmc-sbr-add-row
          "PART" (getf row :name) pair
          (getf row :volume) (getf row :density) (getf row :mass)
          (getf row :status-label) (getf row :path) (getf row :part)))
      (h871-pmc-sbr-add-row
        "SUBTOTAL"
        (format nil "Subtotal - ~A" pair) pair
        nil nil (getf group :subtotal-kg)
        (format nil "~D calculated / ~D total"
          (getf group :calculated-count) (getf group :row-count))
        nil nil)))
  ;; Unmapped occurrences are never hidden or silently discarded.
  (let ((unmapped (getf model :unmapped-rows)))
    (when unmapped
      (h871-pmc-sbr-add-row
        "GROUP" "UNMAPPED / EXCLUDED" "UNMAPPED"
        nil nil nil
        (format nil "~D occurrence(s)" (length unmapped)) nil nil)
      (dolist (row unmapped)
        (h871-pmc-sbr-add-row
          "PART" (getf row :name) "UNMAPPED"
          nil nil nil "UNMAPPED"
          (getf row :path) (getf row :part)))))
  ;; Other/manual equipment rows from the unchanged RC01 database.
  (h871-pmc-sbr-add-row
    "GROUP" "OTHER / MANUAL EQUIPMENT" "OTHER"
    nil nil nil
    (format nil "~D row(s)" (length (getf model :other-rows))) nil nil)
  (dolist (row (getf model :other-rows))
    (h871-pmc-sbr-add-row
      "OTHER"
      (format nil "#~D  ~A  (Qty ~D)"
        (getf row :id) (getf row :item) (getf row :quantity))
      "OTHER" nil (getf row :unit-mass-kg)
      (* (getf row :quantity) (getf row :unit-mass-kg))
      (getf row :note) nil nil))
  (h871-pmc-sbr-add-row
    "SUBTOTAL" "Other subtotal" "OTHER" nil nil
    (getf model :other-subtotal-kg) "MANUAL MASS" nil nil)
  ;; Final Assembly summary.
  (h871-pmc-sbr-add-row
    "SUMMARY" "CAD Mapped Mass" "ASSEMBLY"
    nil nil (getf model :cad-subtotal-kg) "CAD SUBTOTAL" nil nil)
  (h871-pmc-sbr-add-row
    "SUMMARY" "Other / Manual Mass" "ASSEMBLY"
    nil nil (getf model :other-subtotal-kg) "OTHER SUBTOTAL" nil nil)
  (h871-pmc-sbr-add-row
    "TOTAL" "ASSEMBLY TOTAL" "ASSEMBLY"
    nil nil (getf model :combined-total-kg)
    (if (getf model :incomplete) "INCOMPLETE" "COMPLETE") nil nil)
  (h871-pmc-sbr-add-row
    "DIAGNOSTIC" "Occurrence diagnostics" "ASSEMBLY"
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
      :abortButtonLabel "Refresh"
      :abortButtonAction '(h871-pmc-sbr-refresh)
      :buttonMenu
        '(( "refresh-results"
            :label "Refresh Results"
            :push (h871-pmc-sbr-refresh)))
      :buttonMenuOffObjectOnly nil)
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

(defun h871-pmc-sbr-refresh ()
  ;; Re-run the full selected Assembly scan; never calculate selected rows.
  (when (and *h871-pmc-sbr-assembly*
             (sd-inq-assembly-p *h871-pmc-sbr-assembly*))
    (h871-pmc-sbr-run *h871-pmc-sbr-assembly*)))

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
                                1000000000.0d0)))))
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
