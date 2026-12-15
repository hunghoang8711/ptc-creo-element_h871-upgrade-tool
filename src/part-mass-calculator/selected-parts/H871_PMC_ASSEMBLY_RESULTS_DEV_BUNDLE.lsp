;;; ============================================================================
;;; H871 PMC - ASSEMBLY RESULTS DEVELOPMENT BUNDLE
;;; Target: Creo Elements/Direct Modeling 18.1
;;; Branch: feature/pmc-selected-parts-results
;;;
;;; CONSOLIDATED DEVELOPMENT ADD-ON
;;; Load RC01 first, then load this single file.
;;; Combines Stage 01 + Stage 02 + Stage 03 sources in dependency order.
;;; Stage 03 intentionally redefines the Stage 02 Browser hook to add menus.
;;; It does not include or replace RC01 and does not modify CAD properties.
;;;
;;; Runtime-accepted features:
;;; - Full Assembly occurrence scan and grouped Results Browser
;;; - Other / Manual Mass ADD, EDIT, DELETE, LIST popup menu
;;; - Refresh and recomputation using the unchanged RC01 Other database
;;;
;;; Do not load the individual Stage 01/02/03 files after this bundle.
;;; DEVELOPMENT ONLY - not a production replacement for RC01.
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
      (* (h871-pmc-sp-required-number
            (getf row :quantity) :quantity (getf row :id))
         (h871-pmc-sp-required-number
            (getf row :unit-mass-kg) :unit-mass-kg (getf row :id)))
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
      (= (count "GROUP" types :test #'equal) 4)
      "Display must include two CAD groups, one unmapped group and one Other group")
    (h871-pmc-sbr-test-assert
      (= (count "PART" types :test #'equal) 4)
      "Display must include all four mapped and unmapped Part occurrences")
    (h871-pmc-sbr-test-assert
      (= (count "OTHER" types :test #'equal) 1)
      "Display must include the Other manual equipment row")
    (h871-pmc-sbr-test-assert
      (= (count "TOTAL" types :test #'equal) 1)
      "Display must include one Assembly Total row")
    (h871-pmc-sbr-test-assert
      (find "TEST_UNMAPPED" display-rows
            :key (lambda (row) (getf row :name)) :test #'equal)
      "Display must retain the unmapped Part occurrence")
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
      :okButtonLabel "Close"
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
