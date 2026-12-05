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
  (let ((path (h871-pmc-s05-path)))
    (unless (probe-file path)
      (return-from h871-pmc-s05-read-db
        (values nil nil "Database missing. Run H871_PMC_OTHER_SETUP.")))
    (let ((*package* (find-package :cl-user)))
      (load path))
    (let ((rows cl-user::*h871-pmc-other-mass-rows*))
      (unless (and (listp rows) (every #'h871-pmc-s05-valid-row-p rows))
        (return-from h871-pmc-s05-read-db
          (values nil path "Database contains invalid rows.")))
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
  (let ((max-id 0))
    (dolist (r rows)
      (when (> (getf r :id) max-id)
        (setq max-id (getf r :id))))
    (1+ max-id)))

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

(defun h871-pmc-s05-delete (row-id)
  (multiple-value-bind (rows path err) (h871-pmc-s05-read-db)
    (when err
      (sd-display-error (format nil "H871 PMC: ~A" err))
      (return-from h871-pmc-s05-delete nil))
    (unless (h871-pmc-s05-find-row row-id rows)
      (sd-display-error (format nil "Row ID ~D not found." row-id))
      (return-from h871-pmc-s05-delete nil))
    (h871-pmc-s05-write-db
      (remove-if (lambda (r) (= (getf r :id) row-id)) rows))
    (sd-display-message
      (format nil "Other row ~D deleted.~%~A" row-id (namestring path)))
    t))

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
  :dialog-title "H871 PMC - Delete Other Row"
  :variables
  '((ROW_ID :value-type :integer :title "Row ID to Delete" :initial-value 1))
  :ok-action
  '(progn (h871-pmc-s05-delete ROW_ID)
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
