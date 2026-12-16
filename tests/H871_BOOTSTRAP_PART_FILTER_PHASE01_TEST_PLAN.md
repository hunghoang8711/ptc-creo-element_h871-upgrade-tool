# H871 Bootstrap Loader – Part Filter Phase 01 Test Plan

Target: PTC Creo Elements/Direct Modeling 18.1  
Branch: `feature/part-filter-filter-all-central-db-phase03`  
Loader: `src/bootstrap/H871_BOOTSTRAP_PART_FILTER_PHASE01_DRAFT.lsp`

## Scope

Phase 01 adds a single Ribbon entry command, `H871_PART_FILTER`, which:

1. Loads the shared Central Database Engine only if its API is not already present.
2. Applies the configured CSV path from the loader's top-level PATH CONFIGURATION.
3. Runs the Engine's transactional `H871_DB_RELOAD`.
4. Stops if the CSV is missing or invalid.
5. Loads the Part Filter module only if its functions/command are not already present.
6. Opens the Phase 03 Part Filter dialog.

The loader does not modify the canonical Part Filter source. PMC is not included in this phase.

## Path configuration

Edit only the values at the top of the loader:

- `*h871-bootstrap-engine-file*`
- `*h871-bootstrap-csv-file*`
- `*h871-bootstrap-part-filter-file*`

The paths are absolute Windows paths. The default example paths must be replaced with the actual deployment folder before runtime testing.

## Runtime tests

### BL-01 – First startup in a fresh Modeling session

1. Start a fresh Creo Elements/Direct Modeling 18.1 session.
2. Load the Bootstrap LISP once (Ribbon configuration is outside this test).
3. Run `H871_PART_FILTER`.

Expected:
- Engine loads without manual loading.
- Configured CSV is read and validated.
- Database reports VALID and expected counts for the selected CSV.
- Part Filter module loads.
- Part Filter dialog opens.

**Runtime result (2026-12-16): PASS.** User confirmed that in a fresh Modeling session the Bootstrap validated the Central Database (`VALID`; 4 Processes, 10 Materials, 40 generated combinations), opened the Part Filter dialog after the interactive-launch fix, and the Part Filter was usable normally. This confirms the BL-01 startup path on the user's workstation.\n\n### BL-02 – Repeated Ribbon invocation in the same session

1. Close the Part Filter dialog.
2. Run `H871_PART_FILTER` again.

Expected:
- Engine and Part Filter are not loaded a second time.
- CSV is revalidated/reloaded from the configured path.
- Part Filter opens normally.

### BL-03 – CSV path moved

1. Copy the official CSV to a different folder.
2. Change only `*h871-bootstrap-csv-file*` at the top of the loader.
3. Reload the Bootstrap in a fresh Modeling session.
4. Run `H871_PART_FILTER`.

Expected:
- Engine reads the new configured path.
- No edit to the Engine source is required.

### BL-04 – Missing CSV

1. Temporarily set the configured CSV path to a nonexistent file.
2. Run `H871_PART_FILTER`.

Expected:
- Engine reports the missing file / INVALID status.
- Bootstrap stops before opening Part Filter.
- No Part Filter assembly scan starts.

### BL-05 – Invalid CSV

1. Point the configured path to a separate invalid test CSV.
2. Run `H871_PART_FILTER`.

Expected:
- Engine reports INVALID.
- Bootstrap stops before opening Part Filter.
- Existing valid cache is not replaced by the invalid data.

### BL-06 – Missing dependency

1. Temporarily set the Engine or Part Filter path to a nonexistent file in a fresh session.
2. Run `H871_PART_FILTER`.

Expected:
- Bootstrap identifies the missing dependency path.
- No attempt is made to start Part Filter without its required dependency.

## Static checks before runtime

- Parentheses and strings are balanced.
- All deployment paths are declared in the top PATH CONFIGURATION section.
- Loader uses the Engine API with explicit `cl-user::` package qualification.
- Part Filter is loaded only after the Engine has a VALID cache.
- The canonical Part Filter source and current candidate source are not modified by this loader commit.

## Acceptance boundary

This file is a draft until BL-01 through BL-06 are tested in the user's actual Modeling 18.1 environment. Static review cannot prove `sd-call-cmds` invocation behavior, dialog registration, or path handling on the target workstation.

PMC integration is explicitly out of scope for Phase 01. It will be added only after reviewing and migrating the current PMC density workflow to the shared Central Database Engine.
