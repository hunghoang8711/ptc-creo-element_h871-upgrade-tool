;; H871 QUICK COMMAND CORE V0.3.2 – SEARCH / SELECT CANDIDATE
;; Target: PTC Creo Elements/Direct Modeling 18.1 (not Creo Parametric)
;;
;; V0.3.2 objectives:
;; - Preserve V0.2 unchanged.
;; - Provisional case-insensitive substring search of command names and H871 aliases.
;; - Show selectable results in a Dialog Generator range.
;; - Keep H871 Lisp actions separate from PTC-native Action Routines.
;; - Never dispatch a PTC Action Routine until its 18.1 launch path is verified.
;;
;; Evidence boundary:
;; - PTC UI documentation confirms Search for Command lets the user enter a
;;   command name, select a result and start that command.
;; - Secondary reference material is inconsistent about whether descriptions
;;   are searched. V0.3.2 currently searches names and H871 aliases only; verify
;;   exact matching behavior against the installed Modeling 18.1 UI.
;; - Dynamic range / SD-SET-RANGE / :AFTER-INPUT are documented in later
;;   PTC Integration Kit manuals. Modeling 18.1 runtime compatibility MUST
;;   be tested before treating this UI as accepted.
;; - V0.3.2 is an isolated validation candidate; V0.3 remains unchanged.
;; - Adds duplicate-alias detection within a single registration request.
;; - This file is a candidate. Static validation is not runtime acceptance.
;;
;; Load by the established drag-and-drop method, then invoke:
;;     H871_QUICK_COMMAND_V032
;;
;; Safe test:
;;     H871-QC-V032-SELFTEST
;;
;; Do not EVAL user-entered text. Do not modify V0.2.

(in-package :oli)

(defvar *h871-qc-v032-registry* nil
  "V0.3.2 command catalog. Each entry is a property list.")

(defun h871-qc-v032-normalize (value)
  (if (stringp value) (string-upcase value) ""))

(defun h871-qc-v032-substring-p (query candidate)
  (let ((q (h871-qc-v032-normalize query))
        (c (h871-qc-v032-normalize candidate)))
    (or (equal q "")
        (and (stringp c) (search q c)))))

(defun h871-qc-v032-entry-matches-p (query entry)
  ;; Search command name and H871 aliases; description is display metadata.
  (or (h871-qc-v032-substring-p query (getf entry :name))
      (some #'(lambda (alias)
                (h871-qc-v032-substring-p query alias))
            (getf entry :aliases))))

(defun h871-qc-v032-search (query)
  (let ((matches nil))
    (dolist (entry *h871-qc-v032-registry*)
      (when (h871-qc-v032-entry-matches-p query entry)
        (push entry matches)))
    (nreverse matches)))

(defun h871-qc-v032-find-exact (name)
  (let ((key (h871-qc-v032-normalize name))
        (found nil))
    (dolist (entry *h871-qc-v032-registry* found)
      (when (or (equal key (getf entry :name))
                (member key (getf entry :aliases) :test #'equal))
        (return entry)))))

(defun h871-qc-v032-result-range (query)
  (let ((entries (h871-qc-v032-search query))
        (items nil))
    (dolist (entry entries)
      (push
        (list (getf entry :name)
              :label
              (format nil "~A  |  ~A  |  ~A"
                      (getf entry :name)
                      (getf entry :category)
                      (getf entry :description)))
        items))
    (if items
        (nreverse items)
      (list (list " " :label "No matching commands")))))

(defun h871-qc-v032-selftest-action ()
  (sd-display-message
    "H871 Quick Command V0.3.2 self-test PASS: selected H871 Lisp action dispatched.")
  t)

(defun h871-qc-v032-validate-aliases (key aliases)
  ;; Return a reason string on failure, NIL when all aliases are valid.
  ;; This helper is non-mutating and shared by both registration paths.
  (let ((seen-aliases nil)
        (reason nil))
    (dolist (alias aliases)
      (let ((alias-key (h871-qc-v032-normalize alias)))
        (cond
          ((equal alias-key "")
           (setq reason "empty alias"))
          ((equal alias-key key)
           (setq reason (format nil "alias duplicates command name: ~A" alias-key)))
          ((member alias-key seen-aliases :test #'equal)
           (setq reason (format nil "duplicate alias in request: ~A" alias-key)))
          ((h871-qc-v032-find-exact alias-key)
           (setq reason (format nil "alias already registered: ~A" alias-key))))
        (when reason (return)))
      (push (h871-qc-v032-normalize alias) seen-aliases))
    reason))

(defun h871-qc-v032-valid-action-p (action)
  (and (symbolp action) (fboundp action)))

(defun h871-qc-v032-register
       (name description action aliases category source status)
  (let ((key (h871-qc-v032-normalize name)))
    (when (equal key "")
      (error "H871 QC V0.3.2: command name cannot be empty."))
    (unless (h871-qc-v032-valid-action-p action)
      (error "H871 QC V0.3.2: H871 Lisp action must be a defined function."))
    (when (h871-qc-v032-find-exact key)
      (error "H871 QC V0.3.2: duplicate command key ~A." key))
    (let ((reason (h871-qc-v032-validate-aliases key aliases)))
      (when reason (error "H871 QC V0.3.2: ~A." reason)))
    (let ((entry
            (list :name key
                  :description (if (stringp description) description "")
                  :action action
                  :action-type :h871-lisp-function
                  :aliases (mapcar #'h871-qc-v032-normalize aliases)
                  :category (if (stringp category) category "H871")
                  :source (if (stringp source) source "H871")
                  :status status)))
      (setf *h871-qc-v032-registry*
            (append *h871-qc-v032-registry* (list entry)))
      entry)))

(defun h871-qc-v032-register-catalog-only
       (name description aliases category source action-type)
  ;; Register a discoverable command without enabling dispatch.
  (let ((key (h871-qc-v032-normalize name)))
    (when (equal key "")
      (error "H871 QC V0.3.2: catalog command name cannot be empty."))
    (when (h871-qc-v032-find-exact key)
      (error "H871 QC V0.3.2: duplicate catalog key ~A." key))
    (let ((reason (h871-qc-v032-validate-aliases key aliases)))
      (when reason (error "H871 QC V0.3.2: ~A." reason)))
    (let ((entry
            (list :name key
                  :description (if (stringp description) description "")
                  :action nil
                  :action-type action-type
                  :aliases (mapcar #'h871-qc-v032-normalize aliases)
                  :category (if (stringp category) category "PTC")
                  :source (if (stringp source) source "PTC")
                  :status :catalog-only)))
      (setf *h871-qc-v032-registry*
            (append *h871-qc-v032-registry* (list entry)))
      entry)))

(defun h871-qc-v032-registry-selftest-action ()
  ;; Exercise non-mutating validation paths; no model or registry changes.
  (let ((before (copy-list *h871-qc-v032-registry*))
        (duplicate-aliases '("DUP" "dup"))
        (valid t))
    (unless (h871-qc-v032-validate-aliases "TEST-CMD" duplicate-aliases)
      (setq valid nil))
    ;; Catalog-only registration uses the same validator.
    (unless (h871-qc-v032-validate-aliases "TEST-CATALOG" duplicate-aliases)
      (setq valid nil))
    ;; Existing registered alias must be rejected.
    (unless (h871-qc-v032-validate-aliases "OTHER-CMD" '("HQC32"))
      (setq valid nil))
    ;; Undefined action symbols must not pass action validation.
    (when (h871-qc-v032-valid-action-p 'h871-qc-v032-missing-action)
      (setq valid nil))
    (unless (equal before *h871-qc-v032-registry*)
      (setq valid nil))
    (if valid
        (sd-display-message
          "H871 Quick Command V0.3.2 self-test PASS: duplicate-alias, catalog-only, collision, invalid-action and registry-preservation checks passed.")
      (sd-display-error
        "H871 Quick Command V0.3.2 self-test FAIL: registry validation check failed."))
    valid))

(defun h871-qc-v032-dispatch (selected-name)
  (let ((entry (h871-qc-v032-find-exact selected-name)))
    (cond
      ((null entry)
       (sd-display-error "H871 QC V0.3.2: select a valid command result.")
       nil)
      ((not (eq (getf entry :status) :ready))
       (sd-display-error
         (format nil "H871 QC V0.3.2: command is catalog-only / not verified: ~A"
                 (getf entry :name)))
       nil)
      ((eq (getf entry :action-type) :h871-lisp-function)
       (if (and (symbolp (getf entry :action))
                (fboundp (getf entry :action)))
           (funcall (getf entry :action))
         (sd-display-error
           (format nil "H871 QC V0.3.2: action is no longer available: ~A"
                   (getf entry :name)))))
      ;; PTC Action Routines and UDCs are deliberately blocked until
      ;; their exact Modeling 18.1 dispatch mechanism is verified.
      (t
       (sd-display-error
         (format nil "H871 QC V0.3.2: unsupported dispatch type for ~A"
                 (getf entry :name)))
       nil))))

;; Initial safe entry only. Add production H871 tools after their public
;; commands and dependencies have been independently verified.
(h871-qc-v032-register
 "H871-QC-V032-SELFTEST"
 "Safe diagnostic; displays a message and does not modify model data."
 'h871-qc-v032-registry-selftest-action
 '("HQC32" "QC-V032")
 "DIAGNOSTIC"
 "H871"
 :ready)

;; PTC-native entries can be indexed without enabling execution:
;; (h871-qc-v032-register-catalog-only
;;   "VERIFIED-COMMAND-NAME" "Description" nil "PTC" "PTC 18.1 catalog"
;;   :ptc-action-routine)
;; Catalog-only entries are searchable/selectable but dispatch is blocked.

(sd-defdialog 'h871_quick_command_v032
  :dialog-title "H871 - COMMAND FINDER V0.3.2"
  :variables
  '((QUERY
      :value-type :string
      :title "Search command"
      :initial-value ""
      :after-input
        (let ((new-range (h871-qc-v032-result-range query)))
          (sd-set-range 'RESULT new-range)
          (setq RESULT (first (first new-range)))))
    (RESULT
      :range ((" " :label "Enter a search term or choose a command"))
      :title "Matching commands"))
  :start-variable 'QUERY
  :ok-action
  '(progn
     (if (and (stringp RESULT)
              (not (equal RESULT " ")))
         (h871-qc-v032-dispatch RESULT)
       (sd-display-message "H871 QC V0.3.2: no command selected."))
     (sd-return-from-ok-action)))

(format t "~%[H871 QC] V0.3.2 candidate loaded. Registry entries: ~A~%"
        (length *h871-qc-v032-registry*))
(format t "[H871 QC] Public command: H871_QUICK_COMMAND_V032~%")
