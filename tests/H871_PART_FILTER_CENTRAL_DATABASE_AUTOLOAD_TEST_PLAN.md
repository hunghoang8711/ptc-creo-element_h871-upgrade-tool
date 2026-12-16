# H871 Part Filter – Central Database Auto-Load Integration Test Plan

Target: PTC Creo Elements/Direct Modeling 18.1  
Branch: `feature/part-filter-central-engine-autoload`  
Candidate: `src/part-filter/ver-03/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL_CENTRAL_DB_AUTLOAD_CANDIDATE.lsp`

## Manual test setup – Engine auto-initializes CSV

The agreed local folder layout is:

```text
C:/Users/TKG0106/Downloads/H871-TOOL/
  01_CENTRAL-DATABASE/
    H871_CENTRAL_DATABASE_ENGINE_PHASE02_DRAFT.lsp
    H871_CENTRAL_DATABASE.csv
  H871-PART-FILTER/
    H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL_CENTRAL_DB_AUTLOAD_CANDIDATE.lsp
```

The updated Engine now resolves `H871_CENTRAL_DATABASE.csv` beside its own loaded Lisp file and attempts one validation/cache initialization automatically during LOAD.

For the next runtime test, load only the Engine:

```lisp
(load "C:/Users/TKG0106/Downloads/H871-TOOL/01_CENTRAL-DATABASE/H871_CENTRAL_DATABASE_ENGINE_PHASE02_DRAFT.lsp")
```

Then run:

```lisp
(cl-user::h871-db-status)
```

Expected:
- Status: `VALID`
- CSV path: the CSV beside the loaded Engine in `01_CENTRAL-DATABASE`
- Process / Material / generated combination counts match the current CSV.
- No manual `setf *h871-db-csv-path*` or `H871_DB_RELOAD` is needed for normal startup.

Only after this passes, load Part Filter:

```lisp
(load "C:/Users/TKG0106/Downloads/H871-TOOL/H871-PART-FILTER/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL_CENTRAL_DB_AUTLOAD_CANDIDATE.lsp")
```

Then open `H871_PART_FILTER_VER_03_DB`.

Use `H871_DB_RELOAD` only after editing/replacing the CSV during the same Modeling session, or after correcting a missing/invalid CSV. Do not reload for each Part Filter run.

## Acceptance tests

### PF-INIT-01 – Automatic Engine initialization
1. Load the Engine Lisp file once.
2. Run `H871_DB_STATUS`.

Expected: automatic CSV initialization reports `VALID`, with counts matching the current CSV and the CSV path beside the Engine.

### PF-INIT-02 – Manual Part Filter load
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

The revised Engine auto-initialization is statically checked but not yet tested in the user's Modeling 18.1 session. `sd_customize` auto-load remains deferred. Static review cannot prove UICT compatibility, dynamic dialog range behavior, or Apply bridge behavior in Modeling 18.1.
