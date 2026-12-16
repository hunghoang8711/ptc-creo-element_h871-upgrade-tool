;;; ============================================================================
;;; H871 CENTRAL DATABASE ENGINE - PHASE 02 DRAFT
;;; Target: PTC Creo Elements/Direct Modeling 18.1
;;;
;;; Standalone development module. DO NOT LOAD into production workflows until
;;; it has passed the user's Modeling 18.1 runtime tests.
;;;
;;; Data file:
;;;   H871_CENTRAL_DATABASE.csv beside this Engine file by default.
;;;   The Engine attempts one automatic CSV initialization at the end of LOAD.
;;;   Override *h871-db-csv-path* before manually running H871_DB_CHECK / RELOAD.
;;;
;;; Commands:
;;;   H871_DB_CHECK  - read, parse, validate and report; does not replace cache
;;;   H871_DB_RELOAD - validate then atomically replace the in-memory cache
;;;
;;; CSV v1 restrictions:
;;; - Header has exactly 16 columns, in the documented order.
;;; - One record per physical line; quoted commas and doubled quotes supported.
;;; - Embedded newlines inside quoted fields are not supported.
;;; - UTF-8 BOM is skipped when the Lisp runtime exposes it as U+FEFF.
;;; - Keep v1 data text ASCII-compatible for reliable Modeling 18.1 file I/O.
;;; - Only PROCESS and MATERIAL rows are accepted. Combinations are generated.
;;;
;;; Engineering rules:
;;; - Every active Process is combined with every active Material.
;;; - Pending/missing density is never treated as zero or approved.
;;; - CAD Density Instance/Base multiplier is not physical density.
;;; - This module does not read or modify CAD model properties.
;;; ============================================================================

(in-package :cl-user)
(use-package :oli)

(defparameter *h871-db-csv-filename* "H871_CENTRAL_DATABASE.csv")

;; Resolve the CSV beside the Engine source. During LOAD, *load-truename*
;; identifies the actual Engine file path; this avoids a workstation-specific
;; absolute path and keeps the Engine/CSV pair portable as one folder.
(defparameter *h871-db-engine-directory*
  (when *load-truename*
    (make-pathname :name nil :type nil :defaults *load-truename*)))

(defparameter *h871-db-csv-path*
  (if *h871-db-engine-directory*
      (merge-pathnames *h871-db-csv-filename* *h871-db-engine-directory*)
    (merge-pathnames *h871-db-csv-filename* (user-homedir-pathname))))

(defvar *h871-db-process-records* nil)
(defvar *h871-db-material-records* nil)
(defvar *h871-db-generated-combinations* nil)
(defvar *h871-db-version* nil)
(defvar *h871-db-schema-version* nil)
(defvar *h871-db-loaded-path* nil)
(defvar *h871-db-last-status* "NOT LOADED")

(defparameter *h871-db-expected-header*
  '("RECORD_TYPE" "RECORD_ID" "PROCESS_CODE" "PROCESS_NAME"
    "MATERIAL_CODE" "MATERIAL_NAME" "DENSITY_KG_M3" "DENSITY_STATUS"
    "DENSITY_SOURCE" "DENSITY_REFERENCE" "ACTIVE" "DATABASE_VERSION"
    "SCHEMA_VERSION" "UPDATED_DATE" "UPDATED_BY" "NOTES"))

(defun h871-db-trim (value)
  (string-trim (list (code-char 32) (code-char 9) (code-char 13)) value))

(defun h871-db-empty-p (value)
  (or (null value) (= (length (h871-db-trim value)) 0)))

(defun h871-db-csv-parse-line (line)
  ;; RFC-4180-style single-line parser: quoted commas and "" escapes.
  ;; Multiline quoted fields are deliberately rejected by this v1 reader.
  (let ((fields nil)
        (field-chars nil)
        (in-quotes nil)
        (after-quote nil)
        (index 0)
        (line-length (length line))
        (parse-error nil))
    (loop while (< index line-length) do
      (let ((character (char line index)))
        (cond
          (in-quotes
           (if (char= character (code-char 34))
               (if (and (< (+ index 1) line-length)
                        (char= (char line (+ index 1)) (code-char 34)))
                   (progn
                     (push (code-char 34) field-chars)
                     (incf index))
                 (setf in-quotes nil
                       after-quote t))
             (push character field-chars)))
          (after-quote
           (if (char= character (code-char 44))
               (progn
                 (push (coerce (nreverse field-chars) 'string) fields)
                 (setf field-chars nil
                       after-quote nil))
             (setf parse-error
               (format nil
                 "Unexpected character after closing quote at column ~D."
                 (+ index 1)))))
          ((char= character (code-char 44))
           (push (coerce (nreverse field-chars) 'string) fields)
           (setf field-chars nil))
          ((char= character (code-char 34))
           (if field-chars
               (setf parse-error
                 (format nil "Quote inside unquoted field at column ~D."
                   (+ index 1)))
             (setf in-quotes t)))
          (t
           (push character field-chars))))
      (when parse-error
        (return))
      (incf index))
    (when (and (null parse-error) in-quotes)
      (setf parse-error "Unclosed quoted field; multiline fields are unsupported."))
    (unless parse-error
      (push (coerce (nreverse field-chars) 'string) fields))
    (values (and (null parse-error) (nreverse fields)) parse-error)))

(defun h871-db-parse-integer-field (value)
  (when (and (stringp value) (> (length (h871-db-trim value)) 0))
    (let ((clean (h871-db-trim value)))
      (when (every (lambda (character) (digit-char-p character)) clean)
        (parse-integer clean :junk-allowed nil)))))

(defun h871-db-parse-positive-number (value)
  ;; Safe decimal parser: digits with at most one decimal point; no READ/EVAL.
  (when (and (stringp value) (> (length (h871-db-trim value)) 0))
    (let* ((clean (h871-db-trim value))
           (dot-position (position (code-char 46) clean))
           (whole-text (if dot-position
                           (subseq clean 0 dot-position)
                         clean))
           (fraction-text (if dot-position
                              (subseq clean (+ dot-position 1))
                            "")))
      (when (and (> (length whole-text) 0)
                 (every #'digit-char-p whole-text)
                 (or (null dot-position)
                     (and (> (length fraction-text) 0)
                          (every #'digit-char-p fraction-text))))
        (let ((whole (parse-integer whole-text :junk-allowed nil)))
          (if dot-position
              (+ whole
                 (/ (parse-integer fraction-text :junk-allowed nil)
                    (expt 10 (length fraction-text))))
            whole))))))

(defun h871-db-field (fields index)
  (nth index fields))

(defun h871-db-validate-records (records)
  (let ((errors nil)
        (processes nil)
        (materials nil)
        (record-ids nil)
        (process-codes nil)
        (material-codes nil)
        (database-version nil)
        (schema-version nil))
    (dolist (fields records)
      (let* ((record-type (string-upcase (h871-db-field fields 0)))
             (record-id (h871-db-field fields 1))
             (process-code-text (h871-db-field fields 2))
             (process-name (h871-db-field fields 3))
             (material-code-text (h871-db-field fields 4))
             (material-name (h871-db-field fields 5))
             (density-text (h871-db-field fields 6))
             (density-status (string-upcase (h871-db-field fields 7)))
             (density-source (string-upcase (h871-db-field fields 8)))
             (density-reference (h871-db-field fields 9))
             (active-text (string-upcase (h871-db-field fields 10)))
             (db-version (h871-db-field fields 11))
             (schema (h871-db-field fields 12))
             (updated-date (h871-db-field fields 13))
             (updated-by (h871-db-field fields 14))
             (notes (h871-db-field fields 15))
             (process-code (h871-db-parse-integer-field process-code-text))
             (material-code (h871-db-parse-integer-field material-code-text))
             (density (if (h871-db-empty-p density-text)
                          nil
                        (h871-db-parse-positive-number density-text)))
             (active (cond ((equal active-text "TRUE") t)
                           ((equal active-text "FALSE") nil)
                           (t :invalid))))
        (declare (ignore updated-date updated-by notes))
        (unless (and (stringp record-id) (> (length (h871-db-trim record-id)) 0))
          (push "A record has a blank RECORD_ID." errors))
        (when (member record-id record-ids :test #'equal)
          (push (format nil "Duplicate RECORD_ID: ~A" record-id) errors))
        (push record-id record-ids)
        (if database-version
            (unless (equal database-version db-version)
              (push "DATABASE_VERSION is inconsistent across records." errors))
          (setf database-version db-version))
        (if schema-version
            (unless (equal schema-version schema)
              (push "SCHEMA_VERSION is inconsistent across records." errors))
          (setf schema-version schema))
        (unless (and (stringp db-version) (> (length db-version) 0)
                     (stringp schema) (> (length schema) 0))
          (push "DATABASE_VERSION and SCHEMA_VERSION are required." errors))
        (unless (member active '(t nil))
          (push (format nil "Invalid ACTIVE value in record ~A." record-id) errors))
        (cond
          ((equal record-type "PROCESS")
           (unless (and process-code (stringp process-name)
                        (> (length (h871-db-trim process-name)) 0))
             (push (format nil "Invalid PROCESS code/name in ~A." record-id) errors))
           (when (member process-code process-codes :test #'equal)
             (push (format nil "Duplicate PROCESS_CODE: ~A" process-code) errors))
           (push process-code process-codes)
           (unless (and (h871-db-empty-p material-code-text)
                        (h871-db-empty-p material-name)
                        (h871-db-empty-p density-text)
                        (h871-db-empty-p density-status)
                        (h871-db-empty-p density-source)
                        (h871-db-empty-p density-reference))
             (push (format nil "PROCESS record ~A contains MATERIAL/DENSITY fields." record-id) errors))
           (when (and process-code (not (eq active :invalid)))
             (push (list :code process-code :name process-name
                         :active active :record-id record-id)
                   processes)))
          ((equal record-type "MATERIAL")
           (unless (and material-code (stringp material-name)
                        (> (length (h871-db-trim material-name)) 0))
             (push (format nil "Invalid MATERIAL code/name in ~A." record-id) errors))
           (when (member material-code material-codes :test #'equal)
             (push (format nil "Duplicate MATERIAL_CODE: ~A" material-code) errors))
           (push material-code material-codes)
           (unless (and (h871-db-empty-p process-code-text)
                        (h871-db-empty-p process-name))
             (push (format nil "MATERIAL record ~A contains PROCESS fields." record-id) errors))
           (unless (member density-status '("APPROVED" "PENDING") :test #'equal)
             (push (format nil "Invalid DENSITY_STATUS in ~A." record-id) errors))
           (if (equal density-status "APPROVED")
               (unless (and density
                            (> density 0)
                            (member density-source '("REFERENCE" "USER") :test #'equal)
                            (not (h871-db-empty-p density-reference)))
                 (push (format nil "APPROVED density requires a positive value, USER/REFERENCE source and reference in ~A." record-id) errors))
             (when (or (not (h871-db-empty-p density-text))
                       (not (equal density-source "UNAPPROVED")))
               (push (format nil "PENDING density must be blank and source UNAPPROVED in ~A." record-id) errors)))
           (when (and material-code (not (eq active :invalid)))
             (push (list :code material-code :name material-name
                         :density density :density-status density-status
                         :density-source density-source
                         :density-reference density-reference
                         :active active :record-id record-id)
                   materials)))
          (t
           (push (format nil
             "Unsupported RECORD_TYPE '~A' in ~A. Store only PROCESS and MATERIAL rows; combinations are generated."
             record-type record-id) errors)))))
    (unless processes
      (push "No valid PROCESS records found." errors))
    (unless materials
      (push "No valid MATERIAL records found." errors))
    (unless (some (lambda (item) (getf item :active)) processes)
      (push "At least one active PROCESS record is required." errors))
    (unless (some (lambda (item) (getf item :active)) materials)
      (push "At least one active MATERIAL record is required." errors))
    (values (null errors)
            (nreverse processes)
            (nreverse materials)
            database-version schema-version
            (nreverse errors))))

(defun h871-db-build-combinations (processes materials)
  (let ((combinations nil))
    (dolist (process processes)
      (when (getf process :active)
        (dolist (material materials)
          (when (getf material :active)
            (push
              (list :process-code (getf process :code)
                    :process-name (getf process :name)
                    :material-code (getf material :code)
                    :material-name (getf material :name)
                    :label (format nil "~A-~A"
                             (getf process :name) (getf material :name))
                    :density-kg-m3 (getf material :density)
                    :density-status (getf material :density-status)
                    :material-active t)
              combinations)))))
    (nreverse combinations)))

(defun h871-db-read-file ()
  (let ((records nil)
        (line-number 0)
        (errors nil))
    (unless (probe-file *h871-db-csv-path*)
      (return-from h871-db-read-file
        (values nil nil nil nil nil
          (list (format nil "Database file not found: ~A"
                  (namestring *h871-db-csv-path*))))))
    ;; Creo Modeling 18.1 compatibility: avoid unsupported exception macros.
    ;; File existence is checked above; native
    ;; file I/O errors are allowed to surface with the runtime's own message.
    (with-open-file (stream *h871-db-csv-path* :direction :input)
      (loop for line = (read-line stream nil nil)
            while line do
        (incf line-number)
        (when (and (> (length line) 0)
                   (char= (char line (- (length line) 1)) (code-char 13)))
          (setf line (subseq line 0 (- (length line) 1))))
        (when (= line-number 1)
          (when (and (> (length line) 0)
                     (= (char-code (char line 0)) 65279))
            (setf line (subseq line 1))))
        (multiple-value-bind (fields parse-error)
            (h871-db-csv-parse-line line)
          (if parse-error
              (push (format nil "Line ~D: ~A" line-number parse-error) errors)
            (if (= line-number 1)
                (unless (equal fields *h871-db-expected-header*)
                  (push "CSV header does not exactly match schema v1.0." errors))
              (progn
                (unless (= (length fields) 16)
                  (push (format nil "Line ~D has ~D columns; expected 16."
                          line-number (length fields)) errors))
                (when (= (length fields) 16)
                  (push fields records))))))))
    (if errors
        (values nil nil nil nil nil (nreverse errors))
      (h871-db-validate-records (nreverse records)))))

(defun h871-db-write-report (status errors processes materials combinations version schema)
  (let ((report-path
          (merge-pathnames "H871_CENTRAL_DATABASE_CHECK.txt"
            (user-homedir-pathname))))
    (with-open-file (stream report-path
        :direction :output :if-exists :supersede :if-does-not-exist :create)
      (format stream "H871 CENTRAL DATABASE - VALIDATION REPORT~%")
      (format stream "Target: Creo Elements/Direct Modeling 18.1~%")
      (format stream "CSV: ~A~%" (namestring *h871-db-csv-path*))
      (format stream "Status: ~A~%" status)
      (format stream "Database version: ~A~%" (or version "N/A"))
      (format stream "Schema version: ~A~%~%" (or schema "N/A"))
      (format stream "Process records: ~D~%" (length processes))
      (format stream "Material records: ~D~%" (length materials))
      (format stream "Generated active combinations: ~D~%~%"
        (length combinations))
      (format stream "Density Approved: ~D~%"
        (count "APPROVED" materials :key (lambda (item) (getf item :density-status)) :test #'equal))
      (format stream "Density Pending: ~D~%~%"
        (count "PENDING" materials :key (lambda (item) (getf item :density-status)) :test #'equal))
      (when errors
        (format stream "ERRORS~%")
        (dolist (message errors)
          (format stream "- ~A~%" message)))
      (format stream "~%No CAD model properties were read or modified.~%"))
    report-path))

(defun h871-db-check (&optional (replace-cache nil))
  (multiple-value-bind (valid processes materials version schema errors)
      (h871-db-read-file)
    (let* ((combinations
             (if valid (h871-db-build-combinations processes materials) nil))
           (status (if valid "VALID" "INVALID"))
           (report (h871-db-write-report status errors
                     processes materials combinations version schema)))
      ;; Cache replacement is transactional: globals change only after the
      ;; complete file has passed all validation checks.
      (when (and valid replace-cache)
        (setf *h871-db-process-records* processes
              *h871-db-material-records* materials
              *h871-db-generated-combinations* combinations
              *h871-db-version* version
              *h871-db-schema-version* schema
              *h871-db-loaded-path* *h871-db-csv-path*
              *h871-db-last-status* "VALID"))
      (unless valid
        (setf *h871-db-last-status* "INVALID - CACHE NOT REPLACED"))
      (sd-display-message
        (format nil
          "H871 Central Database check complete.~%Status: ~A~%Processes: ~D~%Materials: ~D~%Generated combinations: ~D~%Report: ~A"
          status (length processes) (length materials)
          (length combinations) (namestring report)))
      (values valid (length processes) (length materials)
              (length combinations) report errors))))

(defun h871-db-reload ()
  (h871-db-check t))

(defun h871-db-status ()
  (sd-display-message
    (format nil
      "H871 Central Database in-memory status~%Status: ~A~%Database version: ~A~%CSV: ~A~%Processes: ~D~%Materials: ~D~%Generated combinations: ~D"
      *h871-db-last-status*
      (or *h871-db-version* "NOT LOADED")
      (if *h871-db-loaded-path*
          (namestring *h871-db-loaded-path*)
        "No valid database has been loaded")
      (length *h871-db-process-records*)
      (length *h871-db-material-records*)
      (length *h871-db-generated-combinations*)))
  (values *h871-db-last-status*
          (length *h871-db-generated-combinations*)))

(defun h871-db-processes ()
  (remove-if-not (lambda (item) (getf item :active))
    *h871-db-process-records*))

(defun h871-db-materials ()
  (remove-if-not (lambda (item) (getf item :active))
    *h871-db-material-records*))

(defun h871-db-find-process (process-code)
  (find process-code *h871-db-process-records*
    :key (lambda (item) (getf item :code)) :test #'equal))

(defun h871-db-find-material (material-code)
  (find material-code *h871-db-material-records*
    :key (lambda (item) (getf item :code)) :test #'equal))

(defun h871-db-combinations ()
  *h871-db-generated-combinations*)

(defun h871-db-find-combination (process-code material-code)
  (find-if
    (lambda (item)
      (and (equal process-code (getf item :process-code))
           (equal material-code (getf item :material-code))))
    *h871-db-generated-combinations*))

(defun h871-db-approved-density (material-code)
  (let ((material (h871-db-find-material material-code)))
    (when (and material
               (getf material :active)
               (equal (getf material :density-status) "APPROVED")
               (numberp (getf material :density))
               (> (getf material :density) 0))
      (getf material :density))))

(sd-defdialog 'h871_db_check
  :dialog-title "H871 Central Database - Check CSV"
  :variables nil
  :ok-action '(progn
                (h871-db-check nil)
                (sd-return-from-ok-action)))

(sd-defdialog 'h871_db_reload
  :dialog-title "H871 Central Database - Reload CSV"
  :variables nil
  :ok-action '(progn
                (h871-db-reload)
                (sd-return-from-ok-action)))

(sd-defdialog 'h871_db_status
  :dialog-title "H871 Central Database - In-Memory Status"
  :variables nil
  :ok-action '(progn
                (h871-db-status)
                (sd-return-from-ok-action)))



;; ============================================================================
;; AUTOMATIC INITIALIZATION
;; ============================================================================
;; Loading this Engine also initializes its CSV cache once. A successful
;; initialization sets status VALID. A missing/invalid CSV leaves the Engine
;; unavailable to dependent tools; the user can correct the CSV and run
;; H871_DB_RELOAD without reloading this source file.
(defun h871-db-auto-initialize ()
  (if (probe-file *h871-db-csv-path*)
      (h871-db-reload)
    (progn
      (setf *h871-db-last-status* "NOT LOADED - CSV NOT FOUND")
      (sd-display-error
        (format nil
          "H871 Central Database: CSV file not found.~%Expected path: ~A~%Place H871_CENTRAL_DATABASE.csv beside the Engine file, or set *h871-db-csv-path* and run H871_DB_RELOAD."
          (namestring *h871-db-csv-path*)))
      nil)))

;; Run once when this Lisp source is loaded.
(h871-db-auto-initialize)

;;; ============================================================================
;;; END H871 CENTRAL DATABASE ENGINE - PHASE 03 AUTO-INITIALIZE
;;; ============================================================================
