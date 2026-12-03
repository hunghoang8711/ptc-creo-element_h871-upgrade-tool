;;; Creo Elements/Direct Modeling 18.1 - visible part volume export.
;;; UPDATE: export in Structure Browser name order (siblings A-Z).
;;; UPDATE: any assembly whose name contains "TH_" is exported as ONE row;
;;;         volume = sum of visible descendant parts; children are not output.
;;; UPDATE: TH_ groups inherit the most common descendant part density for
;;;         DensityInstance and DensityBase (majority by visible part count).
;;;         Missing density is ignored; ties use first part in tree order.
;;; Note: The Structure Browser can have custom sorting; this script uses
;;;       alphabetical sibling order (usual/default tree display order).
;;; Verify Analysis > Part > Volume shows mm3 before use.
(in-package :cl-user)
(use-package :oli)

(defun adesign-csv-text (text stream)
  (write-char #\" stream)
  (dotimes (i (length text))
    (let ((ch (char text i)))
      (when (char= ch #\") (write-char ch stream))
      (write-char ch stream)))
  (write-char #\" stream))

;;; Original writer and manual-selection command remain unchanged.
(defun adesign-write-volume-csv (parts filename)
  (if (null parts)
      (sd-display-error "Select at least one part.")
      (let ((ok 0) (failed 0) (saved nil))
        (with-open-file (stream filename :direction :output
                               :if-exists nil :if-does-not-exist :create)
          (when stream
            (write-line "RootPath,PartName,PartPath,Volume_mm3,Volume_cm3,Status,DensityInstance,DensityBase" stream)
            (dolist (part parts)
              (let ((part-path (sd-inq-obj-pathname part))
                    (volume (sd-call-cmds
                             (get_vol_prop :for_part :part part :volume)
                             :failure nil)))
                (let ((separator (position (code-char 47) part-path :start 1)))
                  (adesign-csv-text (if separator (subseq part-path 0 separator) "/")
                                    stream))
                (write-char #\, stream)
                (adesign-csv-text (sd-inq-obj-basename part) stream)
                (write-char #\, stream)
                (adesign-csv-text part-path stream)
                (if (and (numberp volume) (> volume 0))
                    (progn
                      (incf ok)
                      (format stream ",~,6F,~,9F,OK"
                              volume (/ volume 1000.0d0)))
                    (progn
                      (incf failed)
                      (write-string ",,,MEASURE_ERROR" stream)))
                (dolist (kind '(:instance :contents))
                  (write-char #\, stream)
                  (let* ((density (sd-inq-part-density part kind))
                         (user-density (and (numberp density)
                                            (sd-sys-to-user-units :density density))))
                    (when (numberp user-density)
                      (format stream "~F" user-density))))
                (terpri stream)))
            (setq saved t)))
        (if saved
            (sd-display-message
             (format nil "CSV saved: ~A~%Measured: ~D. Failed: ~D."
                     filename ok failed))
            (sd-display-error "CSV already exists. Enter a new filename.")))))

(defun adesign-export-visible-parts (parts filename)
  (let ((viewport (sd-inq-current-vp))
        (visible-parts nil))
    (cond
      ((null viewport)
       (sd-display-error "No active viewport."))
      (t
       (dolist (part parts)
         (when (sd-inq-vp-drawlist-member-p viewport part)
           (push part visible-parts)))
       (if visible-parts
           (adesign-write-volume-csv (nreverse visible-parts) filename)
           (sd-display-error "No matching visible parts in the active viewport."))))))

(sd-defdialog 'adesign_export_volume
  :dialog-title "ADESIGN - Export Part Volumes (18.1)"
  :variables
  '((parts :value-type :part :multiple-items t :modifies :nil
           :title "Parts" :prompt-text "Select solid parts to measure.")
    (filename :value-type :filename :title "Save As..."
              :direction :output
              :initialdirectory "C:/Temp"
              :initialpattern "*.csv"
              :initial-optional t
              :initial-value '("C:/Temp/Part_Volumes.csv" nil)
              :after-input (when (first filename)
                             (setq output-path (first filename))))
    (output-path :value-type :display-only :title "CSV output"
                 :initial-value "C:/Temp/Part_Volumes.csv"))
  :start-variable 'parts
  :ok-action '(adesign-export-visible-parts parts output-path))

;;; ===== NEW: order + TH_ collapsing for the EXPORT ALL command =====

;;; Default Structure Browser table order is alphabetical among siblings.
;;; Sorting a copy keeps the Modeling object tree itself unmodified.
(defun adesign-sorted-children (parent)
  (stable-sort (copy-list (sd-inq-obj-children parent))
               #'string-lessp
               :key #'sd-inq-obj-basename))

;;; TH_ can occur anywhere in the name, ignoring upper/lower case.
(defun adesign-th-name-p (object)
  (let ((name (sd-inq-obj-basename object)))
    (and (stringp name) (search "TH_" name :test #'char-equal))))

;;; Returns only visible parts under an assembly, regardless of nesting.
(defun adesign-visible-descendant-parts (parent viewport)
  (loop for child in (adesign-sorted-children parent)
        nconc (if (sd-inq-part-p child)
                  (if (sd-inq-vp-drawlist-member-p viewport child)
                      (list child)
                      nil)
                  (adesign-visible-descendant-parts child viewport))))

;;; Output row = (model-object visible-contributing-parts is-group).
;;; For TH_ assemblies, output exactly one group row and STOP recursion.
;;; For normal assemblies, recurse into their children in tree order.
(defun adesign-collect-tree-rows (parent viewport)
  (loop for child in (adesign-sorted-children parent)
        nconc
        (cond
          ((sd-inq-part-p child)
           (when (sd-inq-vp-drawlist-member-p viewport child)
             (list (list child (list child) nil))))
          ((and (sd-inq-assembly-p child) (adesign-th-name-p child))
           (let ((visible-parts
                  (adesign-visible-descendant-parts child viewport)))
             (when visible-parts
               (list (list child visible-parts t)))))
          (t
           (adesign-collect-tree-rows child viewport)))))

;;; Sum ALL VISIBLE constituent part volumes of a TH_ assembly.
;;; If some parts cannot be measured, mark the row PARTIAL_ERROR.
(defun adesign-sum-part-volumes (parts)
  (let ((total 0.0d0) (measured 0) (failed 0))
    (dolist (part parts)
      (let ((volume (sd-call-cmds
                     (get_vol_prop :for_part :part part :volume)
                     :failure nil)))
        (if (and (numberp volume) (> volume 0))
            (progn
              (incf measured)
              (incf total volume))
            (incf failed))))
    (values (and (> measured 0) total)
            (cond ((zerop measured) "MEASURE_ERROR")
                  ((> failed 0) "PARTIAL_ERROR")
                  (t "OK")))))

;;; Read one density field exactly as for ordinary parts.
;;; :instance = DensityInstance, :contents = DensityBase.
(defun adesign-part-density-user (part kind)
  (let ((density (sd-inq-part-density part kind)))
    (when (numberp density)
      (let ((user-density (sd-sys-to-user-units :density density)))
        (when (numberp user-density) user-density)))))

;;; Majority selection: count VISIBLE part instances with each density value.
;;; No density = no vote.  Ties keep the first value encountered in the
;;; sorted 3D tree traversal; we only replace the winner when count is greater.
;;; This works independently for DensityInstance and DensityBase.
(defun adesign-most-common-density (parts kind)
  (let ((counts nil)
        (winner nil)
        (winner-count 0))
    (dolist (part parts winner)
      (let ((density (adesign-part-density-user part kind)))
        (when (numberp density)
          (let ((bucket (assoc density counts :test #'=)))
            (unless bucket
              (setf bucket (cons density 0))
              (push bucket counts))
            (incf (cdr bucket))
            (when (> (cdr bucket) winner-count)
              (setf winner density
                    winner-count (cdr bucket)))))))))

(defun adesign-write-tree-volume-csv (rows filename)
  (if (null rows)
      (sd-display-error "No matching visible parts in the active viewport.")
      (let ((ok 0) (failed 0) (groups 0) (saved nil))
        (with-open-file (stream filename :direction :output
                               :if-exists nil :if-does-not-exist :create)
          (when stream
            ;; Keep the same 8-column CSV format as the original script.
            (write-line "RootPath,PartName,PartPath,Volume_mm3,Volume_cm3,Status,DensityInstance,DensityBase" stream)
            (dolist (row rows)
              (let* ((obj (first row))
                     (parts (second row))
                     (group-p (third row))
                     (obj-path (sd-inq-obj-pathname obj))
                     (separator (position (code-char 47) obj-path :start 1)))
                (when group-p (incf groups))
                (adesign-csv-text
                 (if separator (subseq obj-path 0 separator) "/") stream)
                (write-char #\, stream)
                (adesign-csv-text (sd-inq-obj-basename obj) stream)
                (write-char #\, stream)
                (adesign-csv-text obj-path stream)
                (multiple-value-bind (volume status)
                    (adesign-sum-part-volumes parts)
                  (if (string= status "OK")
                      (incf ok)
                      (incf failed))
                  (if (numberp volume)
                      (format stream ",~,6F,~,9F,~A"
                              volume (/ volume 1000.0d0) status)
                      (format stream ",,,~A" status)))
                ;; Normal parts: read their own density as before.
                ;; TH_ assemblies: get the most common density of their
                ;; visible descendant parts for EACH density column.
                (dolist (kind '(:instance :contents))
                  (write-char #\, stream)
                  (let ((density
                         (if group-p
                             (adesign-most-common-density parts kind)
                             (adesign-part-density-user obj kind))))
                    (when (numberp density)
                      (format stream "~F" density))))
                (terpri stream)))
            (setq saved t)))
        (if saved
            (sd-display-message
             (format nil
                     "CSV saved: ~A~%Rows OK: ~D. Rows with errors: ~D.~%TH_ groups: ~D."
                     filename ok failed groups))
            (sd-display-error "CSV already exists. Enter a new filename.")))))

(defun adesign-export-all-parts (filename)
  (let ((viewport (sd-inq-current-vp))
        (root (sd-pathname-to-obj "/")))
    (cond
      ((null viewport) (sd-display-error "No active viewport."))
      ((null root) (sd-display-error "Cannot access the model root."))
      (t
       (adesign-write-tree-volume-csv
        (adesign-collect-tree-rows root viewport) filename)))))

(sd-defdialog 'adesign_export_all_volume
  :dialog-title "ADESIGN - Export Visible Volumes (Tree + TH_)"
  :variables
  '((filename :value-type :filename :title "Save As..."
              :direction :output
              :initialdirectory "C:/Temp"
              :initialpattern "*.csv"
              :initial-optional t
              :initial-value '("C:/Temp/All_Part_Volumes_TH.csv" nil)
              :after-input (when (first filename)
                             (setq output-path (first filename))))
    (output-path :value-type :display-only :title "CSV output"
                 :initial-value "C:/Temp/All_Part_Volumes_TH.csv"))
  :ok-action '(adesign-export-all-parts output-path))

;;; End of Export_Volume_RootPath_TH_Property.lsp
