# H871 Part Filter – Central Database Auto-Load Integration Test Plan

Target: PTC Creo Elements/Direct Modeling 18.1  
Branch: `feature/part-filter-central-engine-autoload`  
Candidate: `src/part-filter/ver-03/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL_CENTRAL_DB_AUTLOAD_CANDIDATE.lsp`

## Startup sequence

The agreed local folder layout is:

```text
C:/Users/TKG0106/Downloads/H871-TOOL/
  01_CENTRAL-DATABASE/
    H871_CENTRAL_DATABASE_ENGINE_PHASE02_DRAFT.lsp
    H871_CENTRAL_DATABASE.csv
  H871-PART-FILTER/
    H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL_CENTRAL_DB_AUTLOAD_CANDIDATE.lsp
```

The Engine source defines the API and commands but does **not** automatically read the CSV merely because the file is loaded. Therefore `sd_customize` must load the Engine, set the CSV pathname, execute `H871_DB_RELOAD`, and only then load Part Filter.

Add this sequence to `sd_customize` (the root folder is defined once):

```lisp
;; H871-TOOL ROOT (define once; update only this path on another workstation)
(defparameter cl-user::*h871-tool-root*
  "C:/Users/TKG0106/Downloads/H871-TOOL/")

;; 1. Load shared Central Database Engine
(load (concatenate 'string cl-user::*h871-tool-root*
  "01_CENTRAL-DATABASE/H871_CENTRAL_DATABASE_ENGINE_PHASE02_DRAFT.lsp"))

;; 2. Configure shared CSV path
(setf cl-user::*h871-db-csv-path*
  (pathname (concatenate 'string cl-user::*h871-tool-root*
    "01_CENTRAL-DATABASE/H871_CENTRAL_DATABASE.csv")))

;; 3. Validate CSV and initialize in-memory cache
(cl-user::h871-db-reload)

;; 4. Load Part Filter only when the Engine has accepted the CSV
(if (and (boundp 'cl-user::*h871-db-last-status*)
         (equal cl-user::*h871-db-last-status* "VALID"))
    (load (concatenate 'string cl-user::*h871-tool-root*
      "H871-PART-FILTER/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL_CENTRAL_DB_AUTLOAD_CANDIDATE.lsp"))
  (oli:sd-display-error
    "H871 startup stopped: Central Database is not VALID. Part Filter was not loaded."))
```

Important:
- This is the agreed folder structure and recorded current Downloads path. If the actual `H871-TOOL` folder on the active workstation is elsewhere, change only `*h871-tool-root*`.
- The root variable is explicitly stored in `CL-USER` so it is visible regardless of the package active when `sd_customize` evaluates the block.
- Part Filter is loaded only when the Engine reports exactly `VALID`; invalid/missing CSV prevents the dependent module from loading.
- Confirm the Lisp runtime accepts the path construction and `pathname` expression in Modeling 18.1 before treating this snippet as production configuration.
- The Engine must be loaded once. Part Filter consumes its API and must not load/reload the Engine itself.
- Independent tools (Export STEP, Export Volume, Rename) can be loaded after this sequence; they do not depend on the Engine.

## Acceptance tests

### PF-AUTO-01 – Fresh Creo startup
1. Close all Modeling sessions.
2. Add the startup sequence above to `sd_customize`.
3. Start Modeling 18.1.

Expected:
- Engine functions are available.
- CSV reload reports `VALID`.
- Expected BL-01 database: 4 Processes, 10 Materials, 40 generated combinations.
- Part Filter module loads after the Engine.
- No manual Lisp load or reload is needed after startup.

### PF-AUTO-02 – Engine status
Run `H871_DB_STATUS`.

Expected:
- Status is `VALID`.
- Loaded CSV path is the configured Central Database CSV.
- Process/Material/Combination counts match the active database.

### PF-AUTO-03 – Dynamic Part Filter selectors
Run `H871_PART_FILTER_VER_03_DB`.

Expected:
- Process and Material choices are generated from the Engine cache.
- No hardcoded Process/Material catalog is used.
- `ALL` remains available for both selectors.

### PF-AUTO-04 – Database unavailable or invalid
In a controlled test only, use a separate missing/invalid CSV path and restart or reload the Engine.

Expected:
- Engine reports INVALID / cache not replaced.
- Part Filter precondition blocks the dialog from starting.
- No assembly scan, Results window update, or Apply action occurs.

### PF-AUTO-05 – Recovery
Restore the official CSV path and run `H871_DB_RELOAD`.

Expected:
- Status returns to `VALID`.
- Part Filter opens and dynamic selectors are restored.

### PF-AUTO-06 – Functional regression
Repeat the established Part Filter checks:
- CNC + SUS304 exact-pair filtering.
- ALL + SUS304, CNC + ALL, and ALL + ALL.
- Dynamic tabs only for populated pairs.
- Refresh same pair without duplicate tabs.
- Select All / Clear Selection per page.
- Select All Pages / Clear All Pages.
- Apply and Apply All Pages.
- Part Note edit, save, and display after refresh.
- Verify selection remains page-local and no stale Parts are applied.

## Static review

- The new candidate consumes Engine API only; it does not load the Engine.
- Part Filter blocks unless Engine status is VALID and a loaded CSV path exists.
- Process, Material and combination lists are sourced from Engine functions.
- No hardcoded catalog fallback is permitted.
- Canonical standalone Part Filter remains unchanged.

## Runtime status

Not yet tested in the user's Modeling 18.1 session. Static review cannot prove UICT compatibility, dynamic dialog range behavior, or Apply bridge behavior in Modeling 18.1.
