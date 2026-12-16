# H871 Part Filter – Central Database Auto-Load Integration Test Plan

Target: PTC Creo Elements/Direct Modeling 18.1  
Branch: `feature/part-filter-central-engine-autoload`  
Candidate: `src/part-filter/ver-03/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL_CENTRAL_DB_AUTLOAD_CANDIDATE.lsp`

## Manual test setup (sd_customize is intentionally out of scope for this phase)

The agreed local folder layout is:

```text
C:/Users/TKG0106/Downloads/H871-TOOL/
  01_CENTRAL-DATABASE/
    H871_CENTRAL_DATABASE_ENGINE_PHASE02_DRAFT.lsp
    H871_CENTRAL_DATABASE.csv
  H871-PART-FILTER/
    H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL_CENTRAL_DB_AUTLOAD_CANDIDATE.lsp
```

For this phase, load the two Lisp modules manually in the Modeling 18.1 command line. Do not edit `sd_customize` yet.

Run these commands in order (change the root path only if the actual folder is elsewhere):

```lisp
;; 1. Load the shared Central Database Engine
(load "C:/Users/TKG0106/Downloads/H871-TOOL/01_CENTRAL-DATABASE/H871_CENTRAL_DATABASE_ENGINE_PHASE02_DRAFT.lsp")

;; 2. Point the Engine to the shared CSV
(setf cl-user::*h871-db-csv-path*
  (pathname "C:/Users/TKG0106/Downloads/H871-TOOL/01_CENTRAL-DATABASE/H871_CENTRAL_DATABASE.csv"))

;; 3. Validate the CSV and initialize/replace the cache
(cl-user::h871-db-reload)

;; 4. Confirm the Engine state
(cl-user::h871-db-status)
```

Expected before loading Part Filter:
- Status: `VALID`
- Processes: `4`
- Materials: `10`
- Generated active combinations: `40`
- CSV path points to `01_CENTRAL-DATABASE/H871_CENTRAL_DATABASE.csv`

Only after the expected Engine status is confirmed, load Part Filter:

```lisp
(load "C:/Users/TKG0106/Downloads/H871-TOOL/H871-PART-FILTER/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL_CENTRAL_DB_AUTLOAD_CANDIDATE.lsp")
```

Then run `H871_PART_FILTER_VER_03_DB`.

Important:
- Engine must be loaded before Part Filter.
- Do not load the Engine a second time during the same test session unless intentionally testing reload/recovery.
- Part Filter consumes the existing Engine cache; it must not load or reload the Engine itself.
- Do not test invalid CSV against the only working database file. Use a separate copy for negative tests.
- Automatic loading through `sd_customize` will be addressed only after manual data integration and functional tests pass.

## Acceptance tests

### PF-MAN-01 – Manual Engine initialization
1. Load the Engine manually.
2. Set the CSV path and run `H871_DB_RELOAD`.
3. Run `H871_DB_STATUS`.

Expected: `VALID`, 4 Processes, 10 Materials, 40 generated combinations, and the correct CSV path.

### PF-MAN-02 – Manual Part Filter load
1. After PF-MAN-01 passes, load the Part Filter candidate manually.
2. Run `H871_PART_FILTER_VER_03_DB`.

Expected: the dialog opens and its selectors are populated from the Engine cache.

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

Not yet tested in the user's Modeling 18.1 session. Manual Engine/cache integration is the current test phase; `sd_customize` auto-load is deferred. Static review cannot prove UICT compatibility, dynamic dialog range behavior, or Apply bridge behavior in Modeling 18.1.
