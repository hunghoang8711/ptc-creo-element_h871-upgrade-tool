;; H871 QUICK COMMAND CORE V0.3.1 – SEARCH / SELECT CANDIDATE
;; Target: PTC Creo Elements/Direct Modeling 18.1 (not Creo Parametric)
;;
;; V0.3.1 objectives:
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
;;   are searched. V0.3.1 currently searches names and H871 aliases only; verify
;;   exact matching behavior against the installed Modeling 18.1 UI.
;; - Dynamic range / SD-SET-RANGE / :AFTER-INPUT are documented in later
;;   PTC Integration Kit manuals. Modeling 18.1 runtime compatibility MUST
;;   be tested before treating this UI as accepted.
;; - V0.3.1 is an isolated validation candidate; V0.3 remains unchanged.
;; - Adds duplicate-alias detection within a single registration request.
;; - This file is a candidate. Static validation is not runtime acceptance.
;;
;; Load by the established drag-and-drop method, then invoke:
;;     H871_QUICK_COMMAND_V0311
;;
;; Safe test:
;;     H871-QC-V0311-SELFTEST
;;
;; Do not EVAL user-entered text. Do not modify V0.2.

(in-package :oli)

(defvar *h871-qc-v031-registry* nil
  "V0.3.1 command catalog. Each entry is a property list.")

(defun h871-qc-v031-normalize (value)
  (if (stringp value) (string-upcase value) ""))

(defun h871-qc-v031-substring-p (query candidate)
  (let ((q (h871-qc-v031-normalize query))
        (c (h871-qc-v031-normalize candidate)))
    (or (equal q "")
        (and (stringp c) (search q c)))))

(defun h871-qc-v031-entry-matches-p (query entry)
  ;; Search command name and H871 aliases; description is display metadata.
  (or (h871-qc-v031-substring-p query (getf entry :name))
      (some #'(lambda (alias)
                (h871-qc-v031-substring-p query alias))
            (getf entry :aliases))))

(defun h871-qc-v031-search (query)
  (let ((matches nil))
    (dolist (entry *h871-qc-v031-registry*)
      (when (h871-qc-v031-entry-matches-p query entry)
        (push entry matches)))
    (nreverse matches)))

(defun h871-qc-v031-find-exact (name)
  (let ((key (h871-qc-v031-normalize name))
        (found nil))
    (dolist (entry *h871-qc-v031-registry* found)
      (when (or (equal key (getf entry :name))
                (member key (getf entry :aliases) :test #'equal))
        (return entry)))))

(defun h871-qc-v031-result-range (query)
  (let ((entries (h871-qc-v031-search query))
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

(defun h871-qc-v031-selftest-action ()
  (sd-display-message
    "H871 Quick Command V0.3.1 self-test PASS: selected H871 Lisp action dispatched.")
  t)

(defun h871-qc-v031-register
       (name description action aliases category source status)
  (let ((key (h871-qc-v031-normalize name))
        (seen-aliases nil))
    (when (equal key "")
      (error "H871 QC V0.3.1: command name cannot be empty."))
    (unless (and (symbolp action) (fboundp action))
      (error "H871 QC V0.3.1: H871 Lisp action must be a defined function."))
    (when (h871-qc-v031-find-exact key)
      (error "H871 QC V0.3.1: duplicate command key ~A." key))
    (dolist (alias aliases)
      (let ((alias-key (h871-qc-v031-normalize alias)))
        (when (or (equal alias-key "")
                  (equal alias-key key)
                  (member alias-key seen-aliases :test #'equal)
                  (h871-qc-v031-find-exact alias-key))
          (error "H871 QC V0.3.1: invalid or duplicate alias ~A." alias-key))
        (push alias-key seen-aliases)))
    (let ((entry
            (list :name key
                  :description (if (stringp description) description "")
                  :action action
                  :action-type :h871-lisp-function
                  :aliases (mapcar #'h871-qc-v031-normalize aliases)
                  :category (if (stringp category) category "H871")
                  :source (if (stringp source) source "H871")
                  :status status)))
      (setf *h871-qc-v031-registry*
            (append *h871-qc-v031-registry* (list entry)))
      entry)))

(defun h871-qc-v031-register-catalog-only
       (name description aliases category source action-type)
  ;; Register a discoverable command without enabling dispatch.
  ;; Intended for PTC-native Action Routines / UDCs until their
  ;; invocation is verified in Modeling 18.1.
  (let ((key (h871-qc-v031-normalize name))
        (seen-aliases nil))
    (when (equal key "")
      (error "H871 QC V0.3.1: catalog command name cannot be empty."))
    (when (h871-qc-v031-find-exact key)
      (error "H871 QC V0.3.1: duplicate catalog key ~A." key))
    (dolist (alias aliases)
      (let ((alias-key (h871-qc-v031-normalize alias)))
        (when (or (equal alias-key "")
                  (equal alias-key key)
                  (member alias-key seen-aliases :test #'equal)
                  (h871-qc-v031-find-exact alias-key))
          (error "H871 QC V0.3.1: invalid or duplicate catalog alias ~A."
                 alias-key))
        (push alias-key seen-aliases)))
    (let ((entry
            (list :name key
                  :description (if (stringp description) description "")
                  :action nil
                  :action-type action-type
                  :aliases (mapcar #'h871-qc-v031-normalize aliases)
                  :category (if (stringp category) category "PTC")
                  :source (if (stringp source) source "PTC")
                  :status :catalog-only)))
      (setf *h871-qc-v031-registry*
            (append *h871-qc-v031-registry* (list entry)))
      entry)))

(defun h871-qc-v031-dispatch (selected-name)
  (let ((entry (h871-qc-v031-find-exact selected-name)))
    (cond
      ((null entry)
       (sd-display-error "H871 QC V0.3.1: select a valid command result.")
       nil)
      ((not (eq (getf entry :status) :ready))
       (sd-display-error
         (format nil "H871 QC V0.3.1: command is catalog-only / not verified: ~A"
                 (getf entry :name)))
       nil)
      ((eq (getf entry :action-type) :h871-lisp-function)
       (if (and (symbolp (getf entry :action))
                (fboundp (getf entry :action)))
           (funcall (getf entry :action))
         (sd-display-error
           (format nil "H871 QC V0.3.1: action is no longer available: ~A"
                   (getf entry :name)))))
      ;; PTC Action Routines and UDCs are deliberately blocked until
      ;; their exact Modeling 18.1 dispatch mechanism is verified.
      (t
       (sd-display-error
         (format nil "H871 QC V0.3.1: unsupported dispatch type for ~A"
                 (getf entry :name)))
       nil))))

;; Initial safe entry only. Add production H871 tools after their public
;; commands and dependencies have been independently verified.
(h871-qc-v031-register
 "H871-QC-V0311-SELFTEST"
 "Safe diagnostic; displays a message and does not modify model data."
 'h871-qc-v031-selftest-action
 '("HQC31" "QC-V0311")
 "DIAGNOSTIC"
 "H871"
 :ready)

;; PTC-native entries can be indexed without enabling execution:
;; (h871-qc-v031-register-catalog-only
;;   "VERIFIED-COMMAND-NAME" "Description" nil "PTC" "PTC 18.1 catalog"
;;   :ptc-action-routine)
;; Catalog-only entries are searchable/selectable but dispatch is blocked.

(sd-defdialog 'h871_quick_command_v031
  :dialog-title "H871 - COMMAND FINDER V0.3.1"
  :variables
  '((QUERY
      :value-type :string
      :title "Search command"
      :initial-value ""
      :after-input
        (let ((new-range (h871-qc-v031-result-range query)))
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
         (h871-qc-v031-dispatch RESULT)
       (sd-display-message "H871 QC V0.3.1: no command selected."))
     (sd-return-from-ok-action)))

(format t "~%[H871 QC] V0.3.1 candidate loaded. Registry entries: ~A~%"
        (length *h871-qc-v031-registry*))
(format t "[H871 QC] Public command: H871_QUICK_COMMAND_V031~%")
