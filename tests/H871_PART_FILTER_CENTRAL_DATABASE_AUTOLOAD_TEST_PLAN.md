# H871 Part Filter – Central Database Auto-Load Integration Test Plan

Target: PTC Creo Elements/Direct Modeling 18.1  
Branch: `feature/part-filter-central-engine-autoload`  
Candidate: `src/part-filter/ver-03/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL_CENTRAL_DB_AUTLOAD_CANDIDATE.lsp`

## Intended sd_customize setup and runtime behavior

For deployment, `sd_customize` loads both Lisp modules and configures the shared CSV path. It does not need to reload the CSV at startup.

```lisp
;; H871-TOOL ROOT
(defparameter cl-user::*h871-tool-root*
  "C:/Users/TKG0106/Downloads/H871-TOOL/")

;; 1. Load Central Database Engine (defines API and commands only)
(load (concatenate 'string cl-user::*h871-tool-root*
  "01_CENTRAL-DATABASE/H871_CENTRAL_DATABASE_ENGINE_PHASE02_DRAFT.lsp"))

;; 2. Configure the one shared CSV path
(setf cl-user::*h871-db-csv-path*
  (pathname (concatenate 'string cl-user::*h871-tool-root*
    "01_CENTRAL-DATABASE/H871_CENTRAL_DATABASE.csv")))

;; 3. Load Part Filter (does not reload the CSV during LOAD)
(load (concatenate 'string cl-user::*h871-tool-root*
  "H871-PART-FILTER/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL_CENTRAL_DB_AUTLOAD_CANDIDATE.lsp"))
```

Runtime behavior:
- Starting Modeling loads the Engine and Part Filter definitions through `sd_customize`; it does not read the CSV yet.
- Each invocation of `H871_PART_FILTER_VER_03_DB` calls `H871_DB_RELOAD` once in the dialog precondition, validates the latest CSV, and replaces the cache only when valid.
- If the CSV is missing/invalid, the Part Filter dialog is blocked.
- Re-running Filter inside an already-open dialog does not trigger another database reload.
- `H871_DB_CHECK`, `H871_DB_RELOAD`, and `H871_DB_STATUS` remain available for manual administration.

For the immediate runtime test, the same sequence can be entered manually in the command line; no `sd_customize` edit is required yet.

## Acceptance tests

### PF-LIFE-01 – Engine and Part Filter module loading
1. Load Engine Lisp.
2. Set `*h871-db-csv-path*` to the shared CSV path.
3. Load Part Filter Lisp.
4. Run `H871_DB_STATUS` before invoking Part Filter; cache may still be `NOT LOADED`.

Expected: both modules load without trying to read CSV during LOAD.

### PF-LIFE-02 – Reload on command invocation
1. Invoke `H871_PART_FILTER_VER_03_DB`.
2. Confirm the dialog precondition reloads the CSV and the dialog opens with current dynamic selectors.
3. Change the CSV while Modeling remains open, then invoke Part Filter again.

Expected: each new command invocation reads the latest CSV once; invalid CSV blocks the dialog and does not replace the last valid cache.

### PF-MAN-03 – Engine status
Run `H871_DB_STATUS`.

Expected:
- Status is `VALID`.
- Loaded CSV path is the configured Central Database CSV.
- Process/Material/Combination counts match the active database.

### PF-MAN-04 – Dynamic Part Filter selectors
Run `H871_PART_FILTER_VER_03_DB`.

Expected:
- Process and Material choices are generated from the Engine cache.
- No hardcoded Process/Material catalog is used.
- `ALL` remains available for both selectors.

### PF-MAN-05 – Database unavailable or invalid
In a controlled test only, use a separate missing/invalid CSV path and restart or reload the Engine.

Expected:
- Engine reports INVALID / cache not replaced.
- Part Filter precondition blocks the dialog from starting.
- No assembly scan, Results window update, or Apply action occurs.

### PF-MAN-06 – Recovery
Restore the official CSV path and run `H871_DB_RELOAD`.

Expected:
- Status returns to `VALID`.
- Part Filter opens and dynamic selectors are restored.

### PF-MAN-07 – Functional regression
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

## User-confirmed test progress

- Manual Central Database Engine LOAD, CSV path configuration, reload, and status check: PASS (user-confirmed).
- Manual Part Filter candidate LOAD and dynamic Process/Material selectors: PASS (user-confirmed; Copper and Plastic were intentionally added to the CSV).
- Part Filter search/filter scenarios, including the ALL selectors: PASS (user-confirmed).
- Selection controls, Apply hand-off, and Part Note persistence: pending explicit runtime test.

## Runtime status

The revised lifecycle (module LOAD through sd_customize; CSV reload on Part Filter command invocation) is statically checked but not yet tested in the user's Modeling 18.1 session. Static review cannot prove UICT compatibility, dynamic dialog range behavior, or Apply bridge behavior in Modeling 18.1.
