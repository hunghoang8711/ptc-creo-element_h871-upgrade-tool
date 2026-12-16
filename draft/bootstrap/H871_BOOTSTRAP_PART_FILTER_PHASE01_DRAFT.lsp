;;; ============================================================================
;;; H871 BOOTSTRAP LOADER - PART FILTER ENTRY POINT - PHASE 01 DRAFT
;;; Target: PTC Creo Elements/Direct Modeling 18.1
;;;
;;; Ribbon command:
;;;   H871_PART_FILTER
;;;
;;; Purpose:
;;;   One-click startup for the H871 Part Filter dependency chain.
;;;   Loads the shared Central Database Engine, validates/reloads the CSV,
;;;   loads the Part Filter module, then opens the Part Filter dialog.
;;;
;;; IMPORTANT:
;;;   Edit the PATH CONFIGURATION section below when deploying to another PC
;;;   or moving the H871 folder. Do not edit the loader logic for path changes.
;;;   Keep the Central Database Engine and CSV as shared resources for future
;;;   tools such as Part Mass Calculator.
;;;
;;; This is a development draft. Runtime behavior must be confirmed in
;;; Creo Elements/Direct Modeling 18.1 before production deployment.
;;; ============================================================================

(in-package :oli)

;;; ============================================================================
;;; 1. PATH CONFIGURATION - EDIT THESE VALUES WHEN FILE LOCATIONS CHANGE
;;; ============================================================================
;;; Use absolute Windows paths. Forward slashes are recommended.
;;;
;;; The three paths are deliberately declared here, at the top of this file,
;;; so deployment changes do not require searching through loader functions.

(defparameter *h871-bootstrap-engine-file*
  "C:/Users/TKG0106/Downloads/H871-TOOL/01_CENTRAL-DATABASE/H871_CENTRAL_DATABASE_ENGINE_PHASE02_DRAFT.lsp")

(defparameter *h871-bootstrap-csv-file*
  "C:/Users/TKG0106/Downloads/H871-TOOL/01_CENTRAL-DATABASE/H871_CENTRAL_DATABASE.csv")

(defparameter *h871-bootstrap-part-filter-file*
  "C:/Users/TKG0106/Downloads/H871-TOOL/H871-PART-FILTER/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL_CENTRAL_DB_DRAFT.lsp")

;;; ============================================================================
;;; 2. BOOTSTRAP INTERNALS
;;; ============================================================================

(defun h871-bootstrap-file-ready-p (file-path description)
  (if (and (stringp file-path) (probe-file file-path))
      t
    (progn
      (sd-display-error
        (format nil
          "H871 Bootstrap: Required ~A file was not found:~%~A~%Check the PATH CONFIGURATION at the top of H871_BOOTSTRAP_PART_FILTER_PHASE01_DRAFT.lsp."
          description file-path))
      nil)))

(defun h871-bootstrap-engine-ready-p ()
  (and
    (fboundp 'cl-user::h871-db-reload)
    (fboundp 'cl-user::h871-db-status)
    (boundp 'cl-user::*h871-db-csv-path*)
    (boundp 'cl-user::*h871-db-last-status*)))

(defun h871-bootstrap-part-filter-ready-p ()
  (and
    (fboundp 'h871-pf-db-v03-run-filter)
    (fboundp 'h871_part_filter_ver_03_db)))

(defun h871-bootstrap-load-engine ()
  ;; Load the shared Engine only when its API is not already present.
  (unless (h871-bootstrap-engine-ready-p)
    (unless (h871-bootstrap-file-ready-p
              *h871-bootstrap-engine-file* "Central Database Engine")
      (return-from h871-bootstrap-load-engine nil))
    (load *h871-bootstrap-engine-file*))

  (unless (h871-bootstrap-engine-ready-p)
    (sd-display-error
      "H871 Bootstrap: Central Database Engine did not register the required API.")
    (return-from h871-bootstrap-load-engine nil))

  ;; Always apply the configured CSV path. This allows the CSV to move without
  ;; editing the Engine source file or depending on the Windows Home directory.
  (setf cl-user::*h871-db-csv-path*
    *h871-bootstrap-csv-file*)
  t)

(defun h871-bootstrap-load-part-filter ()
  ;; Avoid reloading the UI module on every Ribbon click in the same session.
  (unless (h871-bootstrap-part-filter-ready-p)
    (unless (h871-bootstrap-file-ready-p
              *h871-bootstrap-part-filter-file* "Part Filter")
      (return-from h871-bootstrap-load-part-filter nil))
    (load *h871-bootstrap-part-filter-file*))

  (unless (h871-bootstrap-part-filter-ready-p)
    (sd-display-error
      "H871 Bootstrap: Part Filter module did not register the expected command/functions.")
    (return-from h871-bootstrap-load-part-filter nil))
  t)

(defun h871-bootstrap-start ()
  (sd-display-message "H871 Bootstrap: checking shared modules and database...")

  ;; Step 1 - shared Engine.
  (unless (h871-bootstrap-load-engine)
    (return-from h871-bootstrap-start nil))

  ;; Step 2 - validate CSV and replace the in-memory cache only when valid.
  ;; H871_DB_RELOAD is transactional: an invalid CSV cannot replace valid data.
  (multiple-value-bind (valid process-count material-count combination-count report errors)
      (cl-user::h871-db-reload)
    (declare (ignore process-count material-count combination-count report errors))
    (unless valid
      (sd-display-error
        (format nil
          "H871 Bootstrap stopped: Central Database CSV is INVALID.~%File: ~A~%Review H871_CENTRAL_DATABASE_CHECK.txt, correct the CSV, then run H871_PART_FILTER again."
          *h871-bootstrap-csv-file*))
      (return-from h871-bootstrap-start nil)))

  ;; Step 3 - load Part Filter after the shared Engine is ready.
  (unless (h871-bootstrap-load-part-filter)
    (return-from h871-bootstrap-start nil))

  ;; Step 4 - queue the interactive Part Filter dialog.
  ;; The dialog requires the user to select an Assembly. Do not execute it
  ;; through sd-call-cmds here: that executes without the interactive input
  ;; context and causes "Select Assembly is not specified".
  ;; sd-put-buffer queues the native Modeling command after this Bootstrap
  ;; action returns, allowing the dialog to request its Assembly interactively.
  (sd-display-message "H871 Bootstrap: database VALID. Opening Part Filter...")
  (sd-put-buffer "H871_PART_FILTER_VER_03_DB")
  t)

;;; ============================================================================
;;; 3. RIBBON ENTRY COMMAND
;;; ============================================================================
;;; Configure the existing Ribbon button to call:
;;;   H871_PART_FILTER
;;;
;;; This wrapper is intentionally small. All file paths remain in section 1.

(sd-defdialog 'h871_part_filter
  :dialog-title "H871 - PART FILTER"
  :variables nil
  :ok-action
    '(progn
       (h871-bootstrap-start)
       (sd-return-from-ok-action)))

;;; ============================================================================
;;; 4. DEPLOYMENT NOTES
;;; ============================================================================
;;; Required files for this Phase 01 deployment:
;;;   1. H871_BOOTSTRAP_PART_FILTER_PHASE01_DRAFT.lsp  (this file)
;;;   2. H871_CENTRAL_DATABASE_ENGINE_PHASE02_DRAFT.lsp
;;;   3. H871_CENTRAL_DATABASE.csv
;;;   4. H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL_CENTRAL_DB_DRAFT.lsp
;;;
;;; The Part Filter uses the shared Engine cache. It does not read the CSV
;;; independently. PMC is not yet wired into this Bootstrap; its integration
;;; will be a separate phase after its current source and density workflow
;;; have been reviewed.
;;;
;;; No canonical Part Filter source is modified by this Bootstrap draft.
;;; ============================================================================
