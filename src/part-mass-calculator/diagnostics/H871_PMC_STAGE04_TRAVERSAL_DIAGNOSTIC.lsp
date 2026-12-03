;;; H871 PMC - STAGE 04 TRAVERSAL DIAGNOSTIC
;;; Target: Creo Elements/Direct Modeling 18.1
;;; Purpose: isolate Assembly traversal before/after loading the physical
;;; density database. No mass calculation, no Volume calls, no model edits.
;;; Command: H871_PMC_STAGE04_TRAVERSAL_DIAGNOSTIC

(in-package :oli)

(defparameter *h871-pmc-dg-max-visited* 100000)
(defparameter *h871-pmc-dg-db-filename*
  "H871_PMC_MATERIAL_DENSITY_DB.lsp")

(defun h871-pmc-dg-db-path ()
  (merge-pathnames *h871-pmc-dg-db-filename*
                   (user-homedir-pathname)))

(defun h871-pmc-dg-scan (assembly sorted-p)
  (let ((stack (list assembly))
        (visited 0)
        (parts 0)
        (assemblies 0)
        (children-total 0)
        (empty-child-objects 0)
        (root-child-count nil)
        (stopped nil))
    (loop while stack do
      (when (>= visited *h871-pmc-dg-max-visited*)
        (setf stopped t stack nil))
      (when stack
        (let* ((obj (pop stack))
               (children (sd-inq-obj-children obj)))
          (incf visited)
          (when (eq obj assembly)
            (setf root-child-count (length children)))
          (if (null children)
              (incf empty-child-objects)
              (incf children-total (length children)))
          (when (sd-inq-part-p obj)
            (incf parts))
          (when (sd-inq-assembly-p obj)
            (incf assemblies))
          (when sorted-p
            (setf children
              (stable-sort (copy-list children)
                           #'string-lessp
                           :key #'sd-inq-obj-basename)))
          (dolist (child children)
            (push child stack)))))
    (list :visited visited
          :parts parts
          :assemblies assemblies
          :children-total children-total
          :empty-child-objects empty-child-objects
          :root-child-count root-child-count
          :stopped stopped
          :sorted sorted-p)))

(defun h871-pmc-dg-write-scan (stream label result)
  (format stream "~%~A~%" label)
  (format stream "Sorted children: ~A~%" (getf result :sorted))
  (format stream "Root immediate children: ~S~%" (getf result :root-child-count))
  (format stream "Visited objects: ~D~%" (getf result :visited))
  (format stream "Part objects: ~D~%" (getf result :parts))
  (format stream "Assembly objects: ~D~%" (getf result :assemblies))
  (format stream "Total child references: ~D~%" (getf result :children-total))
  (format stream "Objects with no children: ~D~%" (getf result :empty-child-objects))
  (format stream "Safety limit reached: ~A~%" (getf result :stopped)))

(defun h871-pmc-stage04-traversal-diagnostic (assembly)
  (unless (and assembly (sd-inq-assembly-p assembly))
    (sd-display-error "H871 PMC Diagnostic: Select a valid Assembly.")
    (return-from h871-pmc-stage04-traversal-diagnostic nil))
  (let* ((db-path (h871-pmc-dg-db-path))
         (before-stack (h871-pmc-dg-scan assembly nil))
         (before-sorted (h871-pmc-dg-scan assembly t))
         (db-loaded nil)
         (db-error nil)
         (after-stack nil)
         (after-sorted nil)
         (report
           (merge-pathnames
             "H871_PMC_STAGE04_TRAVERSAL_DIAGNOSTIC.txt"
             (user-homedir-pathname))))
    (if (probe-file db-path)
        (progn
          ;; Match Stage 04's package binding while loading the DB.
          (let ((*package* (find-package :oli)))
            (load db-path))
          (setf db-loaded t))
        (setf db-error "Density database file not found."))
    (when db-loaded
      (setf after-stack (h871-pmc-dg-scan assembly nil)
            after-sorted (h871-pmc-dg-scan assembly t)))
    (with-open-file
      (stream report
        :direction :output :if-exists :supersede :if-does-not-exist :create)
      (format stream "H871 PMC - STAGE 04 TRAVERSAL DIAGNOSTIC~%")
      (format stream "Target: Creo Elements/Direct Modeling 18.1~%")
      (format stream "Assembly: ~A~%" (sd-inq-obj-pathname assembly))
      (format stream "Database: ~A~%" (namestring db-path))
      (format stream "Database loaded: ~A~%" db-loaded)
      (when db-error (format stream "Database error: ~A~%" db-error))
      (h871-pmc-dg-write-scan stream "BEFORE DATABASE LOAD / STACK" before-stack)
      (h871-pmc-dg-write-scan stream "BEFORE DATABASE LOAD / ADESIGN SORTED CHILDREN" before-sorted)
      (when db-loaded
        (h871-pmc-dg-write-scan stream "AFTER DATABASE LOAD / STACK" after-stack)
        (h871-pmc-dg-write-scan stream "AFTER DATABASE LOAD / ADESIGN SORTED CHILDREN" after-sorted))
      (format stream "~%INTERPRETATION~%")
      (format stream "Compare BEFORE and AFTER counts. If they differ, DB loading affects traversal context.~%")
      (format stream "Compare STACK and SORTED counts. They should match; sorting must not change occurrence counts.~%")
      (format stream "This diagnostic does not use viewport visibility and does not read Volume or Density values.~%"))
    (sd-display-message
      (format nil
        "H871 PMC traversal diagnostic complete.~%Before DB: ~D objects / ~D Parts.~%After DB: ~A~%Report: ~A"
        (getf before-stack :visited)
        (getf before-stack :parts)
        (if after-stack
            (format nil "~D objects / ~D Parts"
                    (getf after-stack :visited)
                    (getf after-stack :parts))
            "NOT RUN")
        (namestring report)))
    report))

(sd-defdialog 'h871_pmc_stage04_traversal_diagnostic
  :dialog-title "H871 PMC - STAGE 04 TRAVERSAL DIAGNOSTIC"
  :variables
  '((ASSEMBLY
      :value-type :assembly
      :title "Select Assembly"
      :prompt-text "Select the same Assembly used in Stage 01 and Stage 04."))
  :start-variable 'ASSEMBLY
  :ok-action
  '(progn
     (h871-pmc-stage04-traversal-diagnostic ASSEMBLY)
     (sd-return-from-ok-action)))

;;; END H871 PMC STAGE04 TRAVERSAL DIAGNOSTIC
