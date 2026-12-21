;; H871 QUICK COMMAND CORE V0.2
;; Target: PTC Creo Elements/Direct Modeling 18.1
;;
;; V0.2 update:
;; - Keeps the registry/search/dispatch engine.
;; - Adds a native Modeling Dialog Generator entry point:
;;       H871_QUICK_COMMAND
;; - Uses the same SD-DEFDIALOG / :ok-action / SD-RETURN-FROM-OK-ACTION
;;   pattern found in user-confirmed H871 Part Filter and Central DB tools.
;; - Uses SD-DISPLAY-MESSAGE / SD-DISPLAY-ERROR for visible UI feedback.
;;
;; Invocation workflow:
;; 1. LOAD this file by the established Modeling drag-and-drop method.
;; 2. Enter H871_QUICK_COMMAND in the Modeling User Input Line.
;; 3. Enter an exact command name/alias to execute it.
;; 4. A prefix-only query shows suggestions and does NOT execute.
;;
;; Compatibility boundary:
;; The command-wrapper APIs are present in other H871 tools user-confirmed
;; in Modeling 18.1. This combined Quick Command source still requires its
;; own load/runtime test. No Quick Command runtime PASS is implied by source
;; inspection or static checks.
;;
;; Preserve V0.1 as baseline. Do not EVAL user-entered strings.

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
    ;; PUSH above reverses the surviving entries. Restore their original order
    ;; before adding the replacement at the front of the registry.
    (setf candidate-entries (nreverse candidate-entries))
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
    ;; Registry mutation occurs only after all validation has passed.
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

(defun h871-qc-format-matches (matches)
  (let ((output ""))
    (dolist (entry matches output)
      (setf output
        (concatenate 'string output
          (format nil "~%  ~A  |  ~A  |  ~A"
            (getf entry :name)
            (getf entry :category)
            (getf entry :description)))))))

(defun h871-qc-list (text)
  (let ((matches (h871-qc-search text)))
    (if matches
        (sd-display-message
          (format nil "H871 Quick Command - Suggestions for '~A':~A"
            (h871-qc-normalize text)
            (h871-qc-format-matches matches)))
      (sd-display-message
        (format nil "H871 Quick Command: no matches for '~A'."
          (h871-qc-normalize text))))
    matches))

(defun h871-qc-run (text)
  (let ((entry (h871-qc-find-exact text)))
    (cond
      ((null entry)
       (sd-display-error
         (format nil "H871 Quick Command: no exact command registered for '~A'."
           (h871-qc-normalize text)))
       nil)
      ((not (eq (getf entry :status) :ready))
       (sd-display-error
         (format nil "H871 Quick Command: command is not ready: ~A"
           (getf entry :name)))
       nil)
      ((not (eq (getf entry :action-type) :lisp-function))
       (sd-display-error
         (format nil "H871 Quick Command: unsupported action type: ~A"
           (getf entry :action-type)))
       nil)
      ((not (and (symbolp (getf entry :action))
                 (fboundp (getf entry :action))))
       (sd-display-error
         (format nil "H871 Quick Command: registered action is no longer available: ~A"
           (getf entry :name)))
       nil)
      (t
       ;; Do not use HANDLER-CASE until verified in Modeling 18.1.
       ;; Native host Lisp errors intentionally propagate.
       (funcall (getf entry :action))))))

(defun h871-qc-submit (text)
  (let ((normalized (h871-qc-normalize text))
        (entry nil))
    (setf entry (h871-qc-find-exact normalized))
    (if entry
        ;; Exact name/alias is required for execution.
        (h871-qc-run normalized)
      ;; Prefix matches are suggestions only; they never auto-execute.
      (h871-qc-list normalized))))

(defun h871-qc-self-test-action ()
  (sd-display-message
    "H871 Quick Command V0.2 self-test PASS: native command wrapper reached the registered Lisp action.")
  t)

;; Built-in harmless diagnostic entry.
(h871-qc-register
 "H871-QC-SELFTEST"
 "Internal test command; displays a visible confirmation message."
 'h871-qc-self-test-action
 '("HQC" "QC-TEST")
 "DIAGNOSTIC"
 "")

;; Public Modeling command entry point.
;; SD-DEFDIALOG is used by the accepted Part Filter / Central DB tools.
;; The string field collects a query; :OK-ACTION delegates to the engine.
(sd-defdialog 'h871_quick_command
  :dialog-title "H871 - QUICK COMMAND V0.2"
  :variables
  '((QUERY
      :value-type :string
      :title "Command / Alias"
      :initial-value ""))
  :start-variable 'QUERY
  :ok-action
  '(progn
     (h871-qc-submit QUERY)
     (sd-return-from-ok-action)))

;; LOAD this file by the established Modeling drag-and-drop method.
;; Then invoke the public Modeling command: H871_QUICK_COMMAND.
(format t "~%[H871 QC] Core V0.2 loaded. Registry entries: ~A~%"
        (length *h871-qc-command-registry*))
(format t "[H871 QC] Public command: H871_QUICK_COMMAND~%")
