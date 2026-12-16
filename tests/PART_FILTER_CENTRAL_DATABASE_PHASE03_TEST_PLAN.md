# Part Filter ver-03 Filter All – Central Database Integration Phase 03

**Target:** PTC Creo Elements/Direct Modeling 18.1  
**Branch:** `feature/part-filter-filter-all-central-db-phase03`  
**Status:** Phase 03 candidate loaded successfully in Modeling 18.1. User confirms the functions operate similarly to the canonical Filter All baseline. Dynamic Copper catalog-extension and CAD filtering test PASS (screenshot evidence, 2026-12-16). Remaining negative-database and full regression acceptance checks are still pending.

## Baseline and release protection

The canonical baseline is the user-supplied source:

`src/part-filter/ver-03/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL.lsp`

The integration candidate is a separate file:

`src/part-filter/ver-03/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL_CENTRAL_DB_DRAFT.lsp`

The canonical source must not be overwritten during Phase 03 development. The candidate uses its own Lisp function prefixes, dialog name, UI control names and trace file. The Part Note UDA name remains `H871_PART_FILTER_NOTE` so existing Part Notes remain readable and editable.

## Integration architecture

The Phase 02 Engine is included on this branch:

- `src/central-database/H871_CENTRAL_DATABASE_ENGINE_PHASE02_DRAFT.lsp`
- `database/H871_CENTRAL_DATABASE.csv`

The candidate consumes the Engine in package `CL-USER`:

- `h871-db-processes`
- `h871-db-materials`
- `h871-db-combinations`
- `h871-db-find-process`
- `h871-db-find-material`

Rules:

1. The Engine cache must have status `VALID`.
2. Process and Material dropdowns are populated at dialog activation by `sd-set-range`.
3. Both dropdowns contain `ALL` plus all active catalog records.
4. Filter pair generation uses the Engine-generated active combinations, not a new local Cartesian product.
5. The numeric CAD matching semantics remain unchanged: Density Instance = Process code; Density Base = Material code.
6. The Density API multiplier remains 1000.0.
7. Physical material density is not used in Part Filter. PENDING density does not disable code-based filtering.
8. Invalid Engine state or an inactive/invalid pair must stop before Assembly traversal. No hardcoded fallback is permitted.
9. Filter All behavior remains: one Assembly traversal, grouped results, only populated tabs, and replacement of the complete previous Results set.
10. Existing multi-column table, per-Part Note, Select All/Clear Selection, Select All Pages/Clear All Pages, Apply and Apply All Pages behavior must remain intact.

## Load order

Use a new Creo Modeling 18.1 session for the first test.

1. Keep the official CSV at `C:/Users/TKG0106/H871_CENTRAL_DATABASE.csv` unchanged.
2. Load `H871_CENTRAL_DATABASE_ENGINE_PHASE02_DRAFT.lsp`.
3. For the existing Copper test copy, switch the Engine path in the Creo command line:
   `(setf *h871-db-csv-path* "C:/Users/TKG0106/H871_CENTRAL_DATABASE_TEST.csv")`
4. Run `H871_DB_RELOAD`; expected: VALID, 4 Processes, 10 Materials, 40 generated combinations.
5. Run `H871_DB_STATUS` and confirm the same counts.
6. Load `H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL_CENTRAL_DB_DRAFT.lsp`.
7. Run `H871_PART_FILTER_VER_03_DB` and verify Copper appears in the Material dropdown.
8. After testing, restore the official path:
   `(setf *h871-db-csv-path* (merge-pathnames *h871-db-csv-filename* (user-homedir-pathname)))`
9. Run `H871_DB_RELOAD`; expected official state: VALID, 4 Processes, 9 Materials, 36 combinations.

Do not load the candidate over the canonical file. Do not load the older UICT ver-03 file and the candidate together in the first test session.

## Runtime test cases

### PF-01 – Engine dependency

- Start a clean session without loading the Engine and run the candidate command.
- Expected: the dialog is cancelled with a clear Central Database dependency message.
- Repeat with an Engine cache status other than VALID.
- Expected: no filtering or Assembly traversal occurs.

### PF-02 – Dynamic dropdowns

With the official v1.1.0 CSV loaded and Engine status VALID (official-catalog baseline):

- Process: ALL, CNC, KH, CG, COVER.
- Material: ALL, A6061, SUS201, SUS304, SS400, POM, Bakelit, MC, MIKA, PU.

Dynamic extension subtest: Copper was additionally observed in the Material dropdown from the local test CSV; see PF-05.
- Displayed numeric Process/Material codes must correspond to the selected labels.
- No catalog names/codes should be hardcoded in the candidate dialog.

### PF-03 – Single mapped pair

- Search CNC + SUS304.
- Compare Part count and selected Parts against the canonical Filter All source using the same assembly and specific pair.
- Verify tab caption and numeric Density Instance/Base matching remain unchanged.

### PF-04 – Filter All combinations

Test all four modes:

1. ALL Process + ALL Material.
2. CNC + ALL Material.
3. ALL Process + SUS304.
4. One specific Process + one specific Material.

Expected:

- Assembly is traversed once per Filter All run.
- Only active combinations from the Engine are considered.
- Only populated combinations create tabs.
- Tabs follow the Engine-generated combination order.
- Every new Filter All invocation removes previous result pages before presenting the new result set.
- A no-match run clears previous results and leaves an empty Results window.

### PF-05 – Dynamic catalog extension

Use the already-created local test copy `C:/Users/TKG0106/H871_CENTRAL_DATABASE_TEST.csv`; do not add Copper to the official production CSV just for this test.

Existing Copper test record:

- `RECORD_TYPE=MATERIAL`
- `RECORD_ID=MAT-100`
- `MATERIAL_CODE=100`
- `MATERIAL_NAME=Copper`
- `DENSITY_STATUS=PENDING`
- `DENSITY_SOURCE=UNAPPROVED`
- `DENSITY_KG_M3` blank
- `ACTIVE=TRUE`

Previously confirmed Engine result for this test copy: VALID, 4 Processes, 10 Materials, 40 generated combinations. The earlier duplicate-code negative test changed Copper's code to `6061`; Engine correctly returned `INVALID - CACHE NOT REPLACED` and retained the prior 40-combination cache. The test CSV was subsequently restored with Copper code 100.

- Set `*h871-db-csv-path*` to the test-copy path and run `H871_DB_RELOAD`.
- Reopen the Part Filter dialog (close the old dialog first if it remains open).
- Expected: Copper appears automatically in the Material dropdown without changing the Part Filter Lisp.
- Engine-generated combinations should include Copper with each of the four active Processes (4 additional combinations, total 40).
- Run Filter All. Copper tabs/parts appear only if Assembly Parts carry Density Base = 100 and matching Process Density Instance values; otherwise no Copper result tab is expected.

**Observed runtime result – PASS (2026-12-16):** User screenshot confirms Copper appears in the Material dropdown and the Results window contains a `CNC-Copper` tab. That tab contains one Part with Density Instance = 1 and Density Base = 100. The Part was created with the Copper mapping and successfully returned by Filter All. This proves dynamic Material catalog loading and actual CAD Part matching for Copper without editing the Part Filter Lisp.

- Restore the official CSV path and reload; verify 9 Materials and 36 combinations (restore step remains to be confirmed if not yet performed).

### PF-06 – Invalid database / cache preservation

**Safety:** Do not edit or overwrite the official CSV or the working Copper test CSV. Create a separate invalid copy.

1. Confirm the Engine currently has a valid Copper test cache: 4 Processes, 10 Materials, 40 combinations.
2. In Windows Explorer, make a copy of `C:/Users/TKG0106/H871_CENTRAL_DATABASE_TEST.csv` named `C:/Users/TKG0106/H871_CENTRAL_DATABASE_INVALID.csv`.
3. Open only the INVALID copy in a text editor. In the Copper MATERIAL row, change `MATERIAL_CODE` from `100` to `6061` while leaving the existing A6061 record unchanged. Save as plain CSV, preserving the 16-column header. This deliberately creates a duplicate MATERIAL_CODE.
4. In Creo command line, point the Engine to the invalid copy:
   `(setf *h871-db-csv-path* "C:/Users/TKG0106/H871_CENTRAL_DATABASE_INVALID.csv")`
5. Run `H871_DB_RELOAD`.
6. Expected Engine result: `INVALID - CACHE NOT REPLACED`; the report must identify the duplicate MATERIAL_CODE.
7. Run `H871_DB_STATUS`. Expected: last status is `INVALID - CACHE NOT REPLACED`, while the previous valid in-memory cache still reports 4 Processes, 10 Materials and 40 combinations. The loaded valid cache data must not be replaced by the invalid file.
8. Run `H871_PART_FILTER_VER_03_DB`. Expected: Part Filter refuses to open/run and displays the Central Database not VALID message. It must not start Assembly traversal or produce new result pages.
9. Restore the valid Copper test path:
   `(setf *h871-db-csv-path* "C:/Users/TKG0106/H871_CENTRAL_DATABASE_TEST.csv")`
10. Run `H871_DB_RELOAD`; expected: VALID, 4 Processes, 10 Materials, 40 combinations. Confirm Part Filter opens again and Copper remains available.
11. When all Copper testing is complete, restore the official path:
   `(setf *h871-db-csv-path* (merge-pathnames *h871-db-csv-filename* (user-homedir-pathname)))`
   Then run `H871_DB_RELOAD`; expected official state: VALID, 4 Processes, 9 Materials, 36 combinations.

**Observed runtime result – PARTIAL PASS (2026-12-16):** User ran `H871_DB_RELOAD` against the deliberately invalid CSV. Engine reported `Status: INVALID`, 4 parsed Processes, 10 parsed Materials, and 0 generated combinations for the invalid attempt. `H871_DB_STATUS` then reported `INVALID - CACHE NOT REPLACED`, Database Version 1.1.0, last valid CSV path `C:/Users/TKG0106/H871_CENTRAL_DATABASE_TEST.csv`, and retained in-memory counts of 4 Processes, 10 Materials, 40 combinations. This confirms invalid reload does not replace the previous valid cache. Still required: run the Part Filter command while status is invalid and confirm it is blocked; then reload the valid Copper test CSV and confirm recovery.

**Observed Part Filter guard result – PASS (2026-12-16):** With Engine status `INVALID - CACHE NOT REPLACED`, user ran `H871_PART_FILTER_VER_03_DB`. Part Filter refused to start and displayed: `H871 Part Filter: Central Database Engine is not loaded or its cache is not VALID. Load the Engine, run H871_DB_RELOAD, then start Part Filter.` This confirms the candidate checks the current Engine status and blocks execution while the database is invalid. Together with the retained 4 Process / 10 Material / 40 combination cache reported above, the invalid-state rejection and cache-preservation portions of PF-06 pass. **Recovery result – PASS (2026-12-16):** User restored a valid CSV path, reloaded the Engine, and confirmed the Part Filter Lisp is operating normally again. This completes the PF-06 recovery check.

**Acceptance:** PF-06 passes only if the invalid reload changes the status to INVALID, preserves the previous valid cache contents, blocks Part Filter, and a subsequent valid reload restores normal operation. **PF-06 overall: PASS**, based on invalid reload, preserved cache, Part Filter guard, and user-confirmed recovery.

### PF-07 – Results and selection regression

**Observed runtime result – PASS (2026-12-16):** User confirms PF-07 now works normally after the Apply command-name correction. The root cause was a mismatch between the registered Dialog Generator command `h871_pf_db_v03_apply_action` and the command string queued by the callbacks (`H871_PF_V03_APPLY_ACTION`), which omitted `DB`. Both automatic queue call sites were corrected to `H871_PF_DB_V03_APPLY_ACTION` in the Phase 03 draft Lisp (commit `3280bf83b808b7cd7eca34bca221d6dec78b267e`). The user verified that manually entering the correctly named command opens the Apply dialog and selects Parts normally. The subsequent runtime trace confirms `APPLY/USER-ACTION-ENTER`, one Part passed to `APPLY/NATIVE-BEGIN`, one BrowserNode built, `APPLY/SELECTED-COUNT = 1`, `APPLY/SELECT-AND-EXECUTE-STATUS = :SUCCESS`, and `APPLY/USER-ACTION-RESULT = T`. After the source correction, the user confirmed automatic Apply works normally. PASS coverage includes single-row Apply, Double-click Apply, multiple selected Parts, Apply per page, and Apply All Pages. The previously passing Results window/tabs, Part Note, page-local Select All/Clear Selection, and cross-page Select All Pages/Clear All Pages remain confirmed PASS. PF-07 overall: PASS.



Verify:

- One Results window with internal tabs.
- Correct per-pair labels and columns.
- Part Note read/write persists.
- Select All / Clear Selection works on active page.
- Select All Pages / Clear All Pages works across pages.
- Apply works on active page.
- Apply All Pages applies selected Parts across pages.
- Double-click Apply behavior is preserved.
- Re-running Filter All replaces the entire previous result set.

## Static checks

Static source validation is required before runtime:

- Balanced parentheses and strings.
- No duplicate defun names.
- No hardcoded Process/Material code catalogs in candidate dialog.
- No production symbol/UI handle collision with canonical source.
- Every Engine call uses explicit `cl-user::` package qualification.

## Acceptance boundary

Static validation does not prove Creo Modeling 18.1 runtime compatibility. The exact `sd-set-range` behavior is documented in PTC Dialog Generator references for later releases, but must be confirmed in the user's Modeling 18.1 installation.

Do not promote the candidate or overwrite the canonical Filter All source until PF-01 through PF-07 pass. PF-07 is now user-confirmed PASS; overall Phase 03 promotion remains gated by the status of all other test items and final review.
