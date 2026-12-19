;; H871 QUICK COMMAND CORE V0.2
(in-package :oli)

(defvar *h871-qc-command-registry* nil
  "Registered H871 Quick Command entries.")

(defun h871-qc-normalize (value)
  (if (stringp value) (string-upcase value) ""))

(defun h871-qc-prefix-p (prefix candidate)
  (let ((p (h871-qc-normalize prefix))
        (c (h871-qc-normalize candidate)))
    (and (<= (length p) (length c))
         (string= p c :end2 (length p)))))

(defun h871-qc-entry-owns-key-p (entry key)
  (or (equal key (getf entry :name))
      (member key (getf entry :aliases) :test #'equal)))

(defun h871-qc-key-conflict-p (key entries)
  (let ((conflict nil))
    (dolist (entry entries conflict)
      (if (h871-qc-entry-owns-key-p entry key)
          (return entry)))))

(defun h871-qc-validate-aliases (name aliases)
  (let ((normalized nil))
    (dolist (alias aliases)
      (let ((key (h871-qc-normalize alias)))
        (when (equal key "")
          (error "H871 Quick Command: alias cannot be empty."))
        (when (equal key name)
          (error "H871 Quick Command: alias cannot equal command name."))
        (when (member key normalized :test #'equal)
          (error "H871 Quick Command: duplicate alias ~A." key))
        (push key normalized)))
    (nreverse normalized)))

(defun h871-qc-register
       (name description action &optional aliases category dependency)
  (let* ((normalized-name (h871-qc-normalize name))
         (normalized-aliases nil)
         (existing nil)
         (candidate-entries nil)
         (entry nil))
    (when (equal normalized-name "")
      (error "H871 Quick Command: command name cannot be empty."))
    (unless (and (symbolp action) (fboundp action))
      (error "H871 Quick Command: action must name an existing function."))
    (setf normalized-aliases
          (h871-qc-validate-aliases normalized-name aliases))
    (dolist (item *h871-qc-command-registry*)
      (unless (equal normalized-name (getf item :name))
        (push item candidate-entries)))
    (dolist (key (cons normalized-name normalized-aliases))
      (setf existing (h871-qc-key-conflict-p key candidate-entries))
      (when existing
        (error "H871 Quick Command: key ~A already belongs to ~A."
               key (getf existing :name))))
    (setf entry
          (list :name normalized-name
                :description (if (stringp description) description "")
                :action action
                :action-type :lisp-function
                :aliases normalized-aliases
                :category (if (stringp category) category "H871")
                :dependency (if (stringp dependency) dependency "")
                :status :ready))
    (setf *h871-qc-command-registry*
          (cons entry candidate-entries))
    entry))

(defun h871-qc-entry-alias-prefix-p (query entry)
  (let ((matched nil))
    (dolist (alias (getf entry :aliases) matched)
      (if (h871-qc-prefix-p query alias)
          (return t)))))

(defun h871-qc-search (text)
  (let ((query (h871-qc-normalize text))
        (matches nil))
    (dolist (entry *h871-qc-command-registry*)
      (if (or (equal query "")
              (h871-qc-prefix-p query (getf entry :name))
              (h871-qc-entry-alias-prefix-p query entry))
          (push entry matches)))
    (nreverse matches)))

(defun h871-qc-find-exact (text)
  (let ((query (h871-qc-normalize text))
        (found nil))
    (dolist (entry *h871-qc-command-registry* found)
      (if (h871-qc-entry-owns-key-p entry query)
          (return entry)))))

(defun h871-qc-run (text)
  (let ((entry (h871-qc-find-exact text)))
    (cond
      ((null entry)
       (format t "~%[H871 QC] No exact command registered for: ~A~%"
               (h871-qc-normalize text))
       nil)
      ((not (eq (getf entry :status) :ready))
       (format t "~%[H871 QC] Command is not ready: ~A~%"
               (getf entry :name))
       nil)
      ((not (eq (getf entry :action-type) :lisp-function))
       (format t "~%[H871 QC] Unsupported action type for this core: ~A~%"
               (getf entry :action-type))
       nil)
      (t
       ;; HANDLER-CASE is intentionally not used: availability in
       ;; Modeling 18.1 has not been verified. Host Lisp errors propagate.
       (funcall (getf entry :action))))))

(defun h871-qc-list (text)
  (let ((matches (h871-qc-search text)))
    (format t "~%[H871 QC] Matches for '~A':~%"
            (h871-qc-normalize text))
    (if matches
        (dolist (entry matches)
          (format t "  ~A | ~A | ~A~%"
                  (getf entry :name)
                  (getf entry :category)
                  (getf entry :description)))
        (format t "  (no matches)~%"))
    matches))

(defun h871-qc-self-test-action ()
  (format t "~%[H871 QC] Self-test action executed.~%")
  t)

(h871-qc-register
 "H871-QC-SELFTEST"
 "Internal test command; writes a confirmation to the Lisp output."
 'h871-qc-self-test-action
 '("HQC" "QC-TEST")
 "DIAGNOSTIC"
 "")

(format t "~%[H871 QC] Core V0.2 loaded. Registry entries: ~A~%"
        (length *h871-qc-command-registry*))
(format t "[H871 QC] Try: (h871-qc-list \\"H\\")~%")
(format t "[H871 QC] Try: (h871-qc-run \\"HQC\\")~%")
