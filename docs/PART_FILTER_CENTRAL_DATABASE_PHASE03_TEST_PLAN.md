# H871 Part Filter – Central Database Integration (Phase 03)

**Branch:** `feature/part-filter-central-db-phase03`  
**Target:** PTC Creo Elements/Direct Modeling 18.1  
**Status:** Integration draft prepared; actual Creo runtime validation pending.

## Scope and release protection

This phase integrates Central Database Engine Phase 02 with the ver-03 Part Filter.

- Production `main` is not modified.
- Existing `H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES.lsp` remains unchanged.
- Existing Part Filter functions, state variables, dialog name, UI control handles, and callbacks are isolated from this draft by a Phase 03-specific prefix and command name.
- Part Filter ver-02 and the current ver-03 production baseline remain rollback references.
- This draft does not integrate or modify Part Mass Calculator.

## Files

1. Engine: `src/central-database/H871_CENTRAL_DATABASE_ENGINE_PHASE02_DRAFT.lsp`
2. Part Filter draft: `src/part-filter/ver-03/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_DB_PHASE03_DRAFT.lsp`
3. Official master data: `database/H871_CENTRAL_DATABASE.csv`

## Integration design

The Engine owns the Process and Material catalogs. Part Filter consumes only the Engine APIs:

- `cl-user::h871-db-processes`
- `cl-user::h871-db-materials`
- `cl-user::h871-db-find-process`
- `cl-user::h871-db-find-material`
- `cl-user::h871-db-find-combination`

The Engine returns validated numeric Process/Material codes and catalog names. The Part Filter adapter converts those records into dialog ranges at dialog activation.

The Process and Material dropdowns use runtime `sd-set-range` calls; no catalog values are embedded as hardcoded choices in the Phase 03 dialog. The official Engine cache must be `VALID` before the dialog can open.

Before assembly traversal, the Part Filter verifies that the requested Process–Material pair exists in the active generated combinations. Invalid/unavailable pairs are rejected before CAD assembly objects are scanned.

The existing CAD search semantics remain unchanged:

- Density Instance = Process code.
- Density Base = Material code.
- Existing workstation API multiplier remains 1000.0.
- Display labels are presentation only; numeric codes drive matching.
- Physical material density (kg/m³) is not used by Part Filter.

## Load order and command

Use a clean Creo Modeling 18.1 session for the first runtime test to avoid mixing old loaded command definitions.

1. Load the official CSV into the Home directory:
   `C:/Users/TKG0106/H871_CENTRAL_DATABASE.csv`
2. Load `H871_CENTRAL_DATABASE_ENGINE_PHASE02_DRAFT.lsp`.
3. Run `H871_DB_RELOAD`.
4. Run `H871_DB_STATUS`; confirm VALID, 4 Processes, 9 Materials, 36 combinations, and the official CSV path.
5. Load `H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_DB_PHASE03_DRAFT.lsp`.
6. Run the new command:
   `H871_PART_FILTER_VER_03_DB`

Do not load the draft over the existing production Lisp file. The draft is a separate file and has a separate command identity.

## Runtime acceptance tests

### Test PF-01 – Engine dependency

- Start Part Filter with Engine not loaded, or with an invalid cache.
- Expected: Part Filter refuses to open and displays an explicit Engine/VALID status message.
- No hardcoded catalog fallback is allowed.

### Test PF-02 – Dynamic official catalog

- Load the official CSV and reload the Engine.
- Open the Phase 03 Part Filter dialog.
- Expected Process choices: CNC, KH, CG, COVER.
- Expected Material choices: A6061, SUS201, SUS304, SS400, POM, Bakelit, MC, MIKA, PU.
- Displayed Process Code and Material Code must match the selected catalog values.

### Test PF-03 – Baseline filtering

- Search CNC + SUS304.
- Search KH + A6061.
- Verify result counts and matching Parts against the existing ver-03 baseline for the same assembly.
- Verify labels are read from the database, while numeric CAD Density Instance/Base matching remains unchanged.

### Test PF-04 – Results UI regression

Verify all existing ver-03 functions remain intact:

- One Results window with internal tabs.
- Re-running a pair refreshes its existing tab rather than creating a duplicate.
- No-match search preserves existing tabs.
- Multi-column result table and Part Note column.
- Select All / Clear Selection.
- Select All Pages / Clear All Pages.
- Apply / Apply All Pages.
- Edit Note persistence.

### Test PF-05 – Dynamic catalog update

Use a separate copy of the CSV; never modify the official master for this test.

- Add one active test Material record (e.g. Copper code 100, PENDING, blank density).
- Point the Engine to the test copy and run `H871_DB_RELOAD`.
- Close and reopen the Part Filter dialog.
- Expected: Copper appears automatically in the Material dropdown and Process Code choices remain unchanged.
- Do not expect CAD Parts to match Copper unless model Density Base values are actually assigned that code.
- Restore the official CSV path and reload before normal work.

### Test PF-06 – Invalid cache rejection

- Load a valid cache, then point the Engine at an invalid CSV and run `H871_DB_RELOAD`.
- Expected Engine status: `INVALID - CACHE NOT REPLACED`.
- Part Filter must refuse to open while Engine status is invalid, even though the previous cache data remains in memory. This is deliberate fail-closed behavior.

## Static checks completed

- Phase 03 draft has balanced parentheses.
- No unterminated string literals detected by the static scan.
- Static Process/Material dropdown mappings have been removed from the Phase 03 dialog.
- Dialog and Lisp symbol prefixes are isolated from the production ver-03 source.
- Engine calls use the Phase 02 API in the `CL-USER` package.

## Acceptance boundary

This is a development draft, not a production release. The static checks do not prove compatibility with the user's Modeling 18.1 runtime. Do not replace the current Part Filter production Lisp until PF-01 through PF-06 pass in the actual installation.
