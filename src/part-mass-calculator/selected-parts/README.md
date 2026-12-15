# H871 PMC – Selected Parts Results Browser

**Target:** Creo Elements/Direct Modeling 18.1  
**Status:** Stage 02 Assembly Results Browser runtime-confirmed in Creo Elements/Direct Modeling 18.1 on a real Assembly; development-only, not production release.  
**Baseline:** RC01 compatibility-fix branch, with the user's confirmed RC01 runtime test set preserved.  
**Proposed command:** `H871_PMC_SELECTED_PARTS_MASS`

## 1. Objective

Add a second workflow to H871 Part Mass Calculator for calculating mass of selected Part occurrences within a user-selected Assembly. Keep the existing `H871_PART_MASS_CALCULATOR` Assembly Total workflow unchanged.

The new Results UI must present all populated Process–Material pairs in one user-facing Results window/page, with each pair represented as a distinct section/group. It must include Part Volume, approved physical Density, calculated Mass, per-group subtotals, a manual Other/equipment section, and the selected-result total. A separate Material Density page/window will expose the nine-material density database and approval status.

## 2. Existing calculation baseline to reuse

Do not rewrite or alter these verified rules:

- Target is Creo Elements/Direct Modeling 18.1, not Creo Parametric.
- Count Part occurrences, not unique Part definitions.
- A Part is eligible only when both Density Instance and Density Base match the exact agreed Process–Material mapping.
- Volume API returns mm^3. Do not apply the Density API multiplier to Volume.
- CAD Density API values are mapping codes; normalize the API values by the established ×1000 factor only for code comparison.
- Physical density is stored separately in kg/m^3. Never write physical density into CAD Density fields.
- `mass_kg = Volume_mm3 * density_kg_m3 / 1,000,000,000`.
- Unknown/unmapped material must not be inferred. A mapped Part with missing approved physical density or failed Volume read must not receive a fabricated mass.
- The current Other DB and CRUD/backup implementation are validated, but its data is global in the current RC01 design. Assembly-scoped versus global persistence for the new workflow remains an explicit product decision.

Current density approvals: A6061 2700, SUS201 7930, SUS304 7930, SS400 7850 kg/m^3. POM, Bakelit, MC, MIKA and PU remain pending.

## 3. Part Filter UI research and lessons

The following source files were inspected on 2026-12-11:

- `src/part-filter/ver-02/H871_PART_FILTER_VER_02.lsp` — native Graphical Browser BOM-style Results baseline.
- `src/part-filter/ver-03-rebuild/H871_PART_FILTER_VER_03_REBUILD.lsp` — separate native Browser rebuild based on ver-02.
- `src/part-filter/ver-03/README.md` and the ver-03 UICT source — historical UICT Display Table/tab implementation and its runtime findings.

### Reuse

- One dedicated, visible native Graphical Browser Results window.
- Browser Tree / BrowserNode row model.
- Store the actual Part object and all display/calculation values in BrowserNode client data; do not rely on row text as identity.
- Display columns through BrowserNode client-data callbacks.
- Use native Browser row selection and the ver-02 selection retrieval pattern (`sd-query-browser ... :get-selected-objects`).
- Use native Select All and Clear Selection Browser commands.
- Keep filtering/calculation logic independent from Results presentation.
- Recreate/reset the Browser Tree and Browser cleanly between runs; avoid stale Part references.
- Follow the ver-02 native Apply/selection hand-off only where a real Modeling selection action is required.

### Do not repeat

- Do not use the old ver-03 UICT Display Table / hidden Graphical Browser Apply bridge as the active implementation base. The repository records a fatal exception history and unresolved Apply bridge/runtime issues.
- Do not create hidden/offscreen Browser windows, multiple user-facing Results windows, Browser Bar tabs, or host-shell reparenting.
- Do not treat the symbolic return from `sd-create-browsernode` as a BrowserNode structure. Resolve it through the tree lookup API if an API requires the structure.
- Do not assume later PTC Integration Kit signatures are valid in Modeling 18.1 without runtime verification.
- Do not modify Part Filter ver-02, ver-03, ver-03-rebuild, or any canonical Part Filter source while developing PMC.

### UI architecture direction

Use one native Graphical Browser with a single hierarchy:
- Root: Selected Parts Mass Results.
- Group nodes: one node per populated exact Process–Material pair, ordered by the agreed process/material convention.
- Part occurrence nodes: child rows under their pair group.
- Each Part node retains the source Part occurrence reference, occurrence path, Volume, Density, Mass and calculation status in client data.
- Group node displays its pair identity and subtotal/row count; Part nodes display Part name, Volume, Density, Mass and status.
- Other/manual equipment is presented as a clearly separated group/section in the same Results experience. Its editable CRUD interaction must not be implemented by abusing CAD Part nodes.

This hierarchy is a design target, not yet a confirmed Modeling 18.1 UI result. Verify whether the custom Browser table mode displays the nested hierarchy as required. If it only exposes direct children of the selected table root, stop and run a minimal native Browser diagnostic rather than guessing or switching to the retired UICT approach.

## 4. Proposed Results content

### Header / run context
- Assembly name/path.
- Selected/calculated Part occurrence count.
- Mapped and successfully calculated count.
- Excluded/unmapped count.
- Density-missing and Volume-failure counts.
- Overall completeness status.

### Process–Material groups (one Results page)
For each populated exact pair:
- Group heading: e.g. `CNC – SS400`.
- Part occurrence rows: Part Name, Volume (mm^3), Physical Density (kg/m^3), Mass (kg), Status, Assembly Path.
- Group subtotal: sum only successful numeric Part masses.
- Keep repeated Part occurrences as separate rows.
- A missing density or failed Volume row remains visible in its mapped group with a clear status and no fabricated mass.

### Other / Manual Equipment
- Show existing manual rows with Item, Quantity, Unit Mass (kg), Row Total (kg), Note.
- Provide ADD / EDIT / DELETE operations through the established Other data validation/persistence logic.
- Do not allow Other rows to conceal unresolved CAD mapping or density errors.
- Decide whether this database is global or scoped to Assembly/project before implementing persistence changes. Until decided, do not silently change current RC01 global DB semantics.

### Summary
- CAD mapped mass subtotal.
- Other/manual mass subtotal.
- Combined selected-result total.
- Excluded/unmapped/missing/failed counts and INCOMPLETE warning where applicable.
- Exportable text report should retain full-precision values and occurrence paths.

## 5. Material Density view

Provide a separate adjacent page/view for the nine-material physical-density database:
- Material name and Density (kg/m^3).
- Approval status (Approved / Pending / Inactive).
- Source/reference and note.
- Guarded edit/approval flow with backup before database mutation.
- Do not infer or auto-approve the five pending material grades.
- Reuse the existing Density DB schema, validation, approval audit and backup conventions.

## 6. Implementation phases

### Phase 0 – source audit and design lock
- [x] Inspect RC01 calculation/report data model.
- [x] Inspect Part Filter ver-02 native Browser baseline.
- [x] Inspect ver-03-rebuild native Browser lifecycle and known limitations.
- [x] Record prohibited/failed UI approaches and preserve Part Filter sources.
- [ ] Confirm how the user chooses the subset: select Parts in the viewport/Structure Browser before invoking the tool, or select rows in the Results Browser after Assembly selection.
- [x] Add a development-only Stage 01 grouped result-model helper consuming RC01 Stage 06 CAD rows and Stage 05 Other rows; static Lisp structure check passed. Runtime test is pending.
- [ ] Confirm Other persistence scope: global list or per Assembly/project.

### Phase 1 – Results data model
- [x] Add a separate Selected Parts result-model helper; RC01 Assembly Total source remains unchanged.
- [x] Group mapped Stage 06 occurrence rows by Process–Material labels while preserving first-seen group order and occurrence order.
- [x] Calculate group row count, successful calculation count, density-missing count, Volume-failure count and successful-mass subtotal.
- [x] Calculate CAD subtotal, Other subtotal, combined total and INCOMPLETE status.
- [ ] Extend/normalize source row identity and numeric mapping codes for the selected-occurrence workflow.
- [ ] Validate the model against representative runtime reports in Modeling 18.1.
- Preserve every Part occurrence and all exclusion diagnostics.

### Phase 2 – native Results Browser prototype
- Create one visible native Graphical Browser and Browser Tree.
- Render root, pair groups and Part occurrence rows.
- Implement display callbacks from BrowserNode client data.
- Add native Select All / Clear Selection and status count.
- Validate one row, multiple rows, repeated occurrences and empty results in Modeling 18.1.
- Do not integrate any UICT Display Table or hidden Browser bridge.

### Phase 3 – Other section
- Present manual Other rows in the same Results experience.
- Reuse validated Stage 05 CRUD/persistence functions.
- Add group subtotal and combined total.
- Implement the agreed global/per-Assembly persistence model only after the user decision.

### Phase 4 – Material Density view
- Display all nine materials, density, approval status and reference.
- Reuse existing DB validation/audit and guarded backup-before-write logic.
- Runtime-test edits and approval without touching CAD Density fields.

### Phase 5 – report/export and acceptance
- Export grouped results with full precision, Part paths, per-group subtotals, Other rows and final total.
- Regression-test existing `H871_PART_MASS_CALCULATOR` and all accepted RC01 functions.
- Test unmapped Parts, missing density, Volume failures, repeated occurrences, nested Assemblies, hidden Parts, empty selection and all-unmapped selection.
- Clean-session test using only the consolidated release file.
- Do not mark the new workflow production-ready until Modeling 18.1 runtime tests pass.

## 7. Safety / source boundaries

- Keep `H871_PART_MASS_CALCULATOR` Assembly Total unchanged during Selected Parts development.
- Keep Part Filter ver-02/ver-03 and rebuild sources byte-for-byte unchanged.
- Develop on a dedicated feature branch; do not merge into `main` until source audit and user runtime acceptance.
- Keep stage/prototype files as development artifacts; final delivery should be consolidated into one loadable PMC LISP file after validation.
- External Density and Other DB files remain persistent data, not extra modules to LOAD.

## 8. Progress record – 2026-12-11

- RC01 runtime tests 01–06 were user-confirmed PASS: Assembly calculation, Other LIST, Density Approval Audit, Density DB Check after removing unsupported `HANDLER-CASE`, Other ADD/EDIT/DELETE, persistence after LISP reload, CLEAR, CLEAR backup verification, and clean Modeling session.
- Main test Assembly output: CAD mapped mass 98.637296 kg from 22 occurrences; Other 0 kg; total 98.637296 kg; Density missing 0; Unmapped 343; Volume failures 0; status INCOMPLETE (correct because 343 occurrences remain unmapped).
- Density DB: metadata VALID; 4 approved numeric densities; 5 pending NIL; 0 inactive.
- Other CRUD test data was disposable and cleared; backup contains `RC01_PERSIST_TEST`, quantity 4, unit mass approximately 0.075 kg, row total 0.300 kg.
- RC01 compatibility fix is on the isolated branch `fix/pmc-rc01-no-handler-case`; Selected Parts work starts on `feature/pmc-selected-parts-results`.
- Added development-only source `H871_PMC_SELECTED_PARTS_STAGE_01_RESULT_MODEL.lsp` with six unique helpers for grouping and totals. Static parenthesis/string scan passed (balanced depth 0; no negative depth; no unterminated string).
- This is a data-model foundation only: no native Browser UI or selection workflow has yet been implemented or runtime-tested in Modeling 18.1.


## 9. User decision – Assembly-wide calculation and Other (2026-12-11)

This section supersedes the earlier open question about selecting a subset of Part rows.

The user confirmed the intended workflow:

1. The user selects one Assembly in Creo Elements/Direct Modeling 18.1.
2. The command calculates the **entire selected Assembly**, not a user-selected subset of Part rows.
3. Traverse all Part occurrences in the Assembly, including repeated occurrences and hidden/not-drawn Parts. Do not deduplicate occurrences or use the viewport drawlist as the traversal source.
4. Show the complete Assembly result in one Results experience, grouped by exact Process–Material pair.
5. Keep the **Other / Manual Equipment** feature fully integrated. The user must be able to add equipment/components with custom unit mass and quantity, then list, edit and delete rows. Row totals, Other subtotal and Assembly Total must recalculate.
6. Final total is:
   `Assembly Total = CAD Mapped Mass + Other / Manual Mass`.
7. Preserve all excluded/unmapped/missing-density/Volume-failure diagnostics. Any unresolved CAD occurrence keeps the overall status `INCOMPLETE`, even when the Other rows have valid mass.
8. Keep the existing `H871_PART_MASS_CALCULATOR` calculation semantics and RC01 runtime-accepted behavior as the regression baseline. The Results Browser is an enhancement to the whole-Assembly workflow, not a Selected-Part subset calculator.

### Other persistence decision

Retain the existing RC01 Other database schema, CRUD, persistence and backup semantics for this implementation. The current database is global in RC01. Do not introduce Assembly-scoped storage or migrate existing data without a separate explicit decision. The Results UI must expose the existing Other functionality rather than replacing it.

### Updated implementation direction

- Rename the feature concept in subsequent implementation notes from “Selected Parts” to “Assembly Results Browser” (the current branch/folder name can remain as development history until a safe rename is planned).
- Results hierarchy: Assembly root → populated Process–Material groups → every Part occurrence; include a distinct Other/manual equipment section and a final Assembly Summary.
- No row-selection workflow, selected-row subtotal, or selected-subset command is required.
- Keep the Material Density view and guarded approval/audit behavior.
- Validate the native Graphical Browser hierarchy and lifecycle in Modeling 18.1 before integrating it into the consolidated one-file production LISP.


## 10. Development progress – Stage 02 Assembly Results Browser prototype

- Updated Stage 01 result model to retain `:all-cad-rows` and `:unmapped-rows` in addition to Process–Material groups and totals. This ensures unmapped occurrences remain available for the Results view instead of being lost when groups are built.
- Added development-only `H871_PMC_ASSEMBLY_RESULTS_STAGE_02_BROWSER.lsp`.
- Test command: `H871_PMC_ASSEMBLY_RESULTS_BROWSER_TEST`.
- Prototype flow: select one Assembly → scan all Part occurrences → reuse RC01 density and Other database readers → build Stage 01 result model → open one visible native Graphical Browser.
- Browser uses the ver-02 Graphical Browser / Browser Tree / BrowserNode client-data and display-callback pattern.
- To avoid assuming Modeling 18.1 nested table hierarchy behavior, the prototype uses one flat native table with explicit `GROUP`, `PART`, `SUBTOTAL`, `OTHER`, `SUMMARY`, `TOTAL` and `DIAGNOSTIC` row types. Part occurrence rows are contiguous under their Process–Material group heading.
- Displays all Process–Material mapped occurrences, unmapped occurrences, per-pair subtotals, Other manual rows and subtotal, CAD subtotal, Other subtotal, Assembly Total, and INCOMPLETE/COMPLETE diagnostics.
- The prototype stores the actual Part occurrence reference in each Part BrowserNode client-data record. It does not use row text as Part identity.
- Other uses the unchanged RC01 global database. ADD/EDIT/DELETE/LIST/CLEAR remain the validated RC01 commands; after changing Other rows, close and rerun the Results Browser to reload the latest database.
- Static source checks: Stage 01 = balanced parentheses/string scan, 6 unique functions; Stage 02 = balanced parentheses/string scan, 19 unique functions; no negative nesting, unterminated strings or duplicate function definitions.
- No Creo Modeling 18.1 runtime test has been performed for Stage 02. Browser creation, table callbacks, refresh/close lifecycle, column rendering, and totals must be tested by the user before treating the UI as accepted.
- RC01 `H871_PART_MASS_CALCULATOR` and Part Filter source files remain unchanged. This prototype is isolated to the feature branch and is not a production release.


### Stage 02 deterministic self-test (added 2026-12-11)

- Added command: `H871_PMC_ASSEMBLY_RESULTS_STAGE_02_SELFTEST`.
- This self-test uses synthetic in-memory CAD result rows and one synthetic Other row. It does not access a live Assembly, modify CAD objects, or read/write the user's Other database.
- Expected test inputs: two Process–Material groups; two calculated occurrences; one density-missing occurrence; one unmapped occurrence; Other quantity 2 × 1.5 kg.
- Expected outputs:
  - CAD subtotal = 0.010550000 kg
  - Other subtotal = 3.000000000 kg
  - Assembly total = 3.010550000 kg
  - Status = INCOMPLETE
  - Display rows: 4 GROUP (two Process–Material groups, one unmapped group, one Other group), 4 PART (including the unmapped Part), 1 OTHER, and 1 TOTAL.
- The source includes assertions for these totals, status counts, group count and display-row retention. The self-test has been added but has not yet been executed inside Modeling 18.1.


### Stage 02 diagnostic probes – 2026-12-11

- The first Modeling 18.1 run of `H871_PMC_ASSEMBLY_RESULTS_STAGE_02_SELFTEST` returned `NIL is not of type (OR RATIONAL FLOAT)` without a stack trace.
- Added isolated diagnostic file `H871_PMC_STAGE_02_DIAGNOSTIC.lsp` and command `H871_PMC_STAGE_02_DIAGNOSTIC`.
- The diagnostic executes four probes independently: Other subtotal arithmetic, Process–Material grouping, complete Stage 01 Result Model, and Stage 02 Display Rows construction.
- Each probe is wrapped with `ignore-errors`; the command reports PASS/FAIL and the condition text for the failing probe.
- It uses only synthetic in-memory rows and does not access an Assembly or modify either persistent database.
- Runtime diagnosis is pending user execution in Modeling 18.1. Do not mark the original Self-test or Browser as passed until the failing probe is resolved and rerun.


### Diagnostic withdrawal – 2026-12-11

- User ran the Stage 02 diagnostic command in Creo Elements/Direct Modeling 18.1 and the application raised Fatal exception `0xC00000FD` (stack overflow).
- The diagnostic LISP was withdrawn and deleted from this development branch to prevent further use.
- Do not rerun the diagnostic or the original Self-test in the current implementation. No root cause is confirmed; the failure may involve an unsupported/reentrant Modeling command or callback path.
- Stage 02 remains unverified and must be redesigned with smaller, non-dialog, non-condition-handler probes. First isolate pure data operations without calling `sd-display-message`, `sd-defdialog` actions, Browser APIs or exception-catching constructs in the probe path.


### Numeric validation hardening – 2026-12-11

- Hardened Stage 01 arithmetic so NIL or non-numeric values cannot silently enter mass subtotals.
- Successful CAD rows with status :ok must carry a numeric :mass; otherwise the model raises a field-specific error.
- Other rows must carry numeric :quantity and :unit-mass-kg; quantity must be a positive integer and unit mass must be non-negative.
- Group subtotals are checked before contributing to CAD subtotal.
- This is a source-level defensive change only. It has not been runtime-tested in Modeling 18.1 and does not establish the cause of the previous error or fatal exception.


### Follow-up source audit and numeric hardening – 2026-12-11

- Re-inspected the exact Stage 01 and Stage 02 source after the Modeling 18.1 Self-test returned a NIL numeric-type error.
- Stage 01 now validates every numeric operand before subtotal arithmetic. A successful CAD row must contain numeric :mass; each Other row must contain numeric :quantity and :unit-mass-kg, positive integer quantity, and non-negative unit mass. Invalid values raise a field-specific Lisp error instead of reaching arithmetic as NIL.
- Stage 02 Other display-row total now uses the same Stage 01 numeric guard before multiplication.
- Static source validation after the changes: Stage 01 has 7 unique functions; Stage 02 has 19 unique functions; both have balanced parentheses, no negative nesting, no unterminated strings and no duplicate function definitions.
- These are static source checks only. No Modeling 18.1 runtime test has been performed after the changes. The earlier Self-test and Browser are not marked PASS.
- The Stage 02 Diagnostic file remains withdrawn and must not be recreated or run in its previous form. The prior 0xC00000FD fatal exception remains unexplained; do not attribute it to a confirmed code path without runtime evidence.


### Group subtotal defect correction – 2026-12-11

- User runtime result identified `:subtotal-kg` as NIL for Process–Material group `KH / SS400` during Result Model construction.
- Reworked `h871-pmc-sp-group-cad-rows`: it now first gathers source groups, then maps each source group into a newly constructed final property list containing all required fields (`:rows`, `:row-count`, `:calculated-count`, `:density-missing-count`, `:volume-failed-count`, `:subtotal-kg`).
- This removes reliance on mutating a temporary group property list to establish fields consumed downstream.
- Static validation after correction: 7 unique functions, balanced parentheses and strings, no negative nesting or duplicate function definitions.
- Runtime retest in Modeling 18.1 is pending. No PASS is claimed until the user reruns the updated Stage 01 + Stage 02 self-test.


### Self-test expected GROUP count correction – 2026-12-11

- User ran the updated self-test in a fresh Modeling window. Numeric/model assertions passed up to the display-row GROUP-count assertion.
- The assertion incorrectly expected 3 GROUP rows. The actual display design intentionally creates a separate `UNMAPPED / EXCLUDED` group in addition to the two mapped Process–Material groups and the Other group.
- Correct expected GROUP count is therefore 4. PART count remains 4; OTHER count 1; TOTAL count 1.
- Updated the self-test assertion and corrected the documented expected display structure. This is a test-expectation correction, not a calculation-model change.


## 11. Runtime acceptance – Stage 02 Assembly Results Browser (2026-12-11)

The user confirmed both the deterministic Stage 02 self-test and the live Assembly Results Browser test in Creo Elements/Direct Modeling 18.1.

Observed live Assembly results:
- Total Part occurrences: 365.
- Mapped occurrences: 22 (CNC / SS400 = 18; CG / SS400 = 4).
- Unmapped occurrences: 343.
- Density missing: 0.
- Volume failures: 0.
- CNC / SS400 subtotal: 87.841329 kg.
- CG / SS400 subtotal: 10.795967 kg.
- CAD Mapped Mass: 98.637296 kg.
- Other / Manual Mass: 0.000000 kg.
- Assembly Total: 98.637296 kg.
- Overall status: INCOMPLETE, correctly reflecting the 343 unmapped occurrences.

The displayed subtotals sum to the displayed CAD Mapped Mass. The Browser visibly retains individual occurrence rows, including repeated Part names, the UNMAPPED / EXCLUDED section, the Other section, final summary and diagnostics.

**Accepted scope:** This is runtime confirmation of the Stage 02 whole-Assembly calculation/results presentation. It is not acceptance of in-Browser Other CRUD, Material Density management, export, or production consolidation. RC01 and Part Filter files remain protected.

### Next implementation increment – Other section interaction

- Keep the existing global Other database schema and Stage 05 validation, persistence and backup behavior.
- Add a separate development-only interaction layer for ADD / EDIT / DELETE from the Assembly Results experience, reusing the validated RC01 Stage 05 functions rather than duplicating database logic.
- After a successful change, refresh/rebuild the Results data from the database and recalculate Other subtotal and Assembly Total.
- Do not add destructive CLEAR to the Results Browser; retain the existing guarded RC01 CLEAR workflow.
- Keep the current Stage 02 runtime-accepted file as the baseline and do not modify RC01 or Part Filter source.


## 12. Stage 03 – Other actions menu prototype (2026-12-11)

- Added development-only `H871_PMC_ASSEMBLY_RESULTS_STAGE_03_OTHER_MENU.lsp`.
- Load order: RC01 → Stage 01 Result Model → Stage 02 Assembly Results Browser → Stage 03 Other Menu.
- Stage 03 creates the same one-window native Graphical Browser and adds a top-level `Other / Manual Mass` menu.
- Menu actions invoke the existing RC01 Stage 05 dialogs: ADD, EDIT, DELETE and LIST. Stage 03 does not duplicate the database CRUD, validation, persistence or backup code.
- CLEAR is deliberately not exposed in the Browser; retain the guarded RC01 CLEAR command.
- After ADD / EDIT / DELETE, use `Refresh Results (reselect Assembly)` to reopen the Assembly selector, reload the persisted Other DB, rescan the Assembly and rebuild all totals. This explicit reselect/rebuild avoids assuming an undocumented Browser table refresh API or destroying/recreating the Browser from its own menu callback.
- Stage 03 has a separate runner and Browser constructor; it does not temporarily replace Stage 02 function bindings.
- Static source validation after correction: balanced parentheses (depth 0), no negative nesting, no unterminated strings, 2 unique function definitions.
- **Runtime status: NOT TESTED in Modeling 18.1.** In particular, verify that Browser `:topMenu` entries can launch the existing RC01 dialog commands, and that the refresh dialog rebuilds the Browser successfully. Stage 02 remains the accepted runtime baseline; do not treat Stage 03 as accepted until user testing.


### Stage 03 load-time scope defect – corrected (2026-12-15)

The first Stage 03 prototype had an unmatched form boundary in the Browser constructor's `:topMenu` / `sd-create-graphical-browser` form. The Stage 03 runner was therefore nested inside the preceding function body instead of being defined at top level. The refresh dialog could open, but its OK action failed with `OLI::H871-PMC-SBR-STAGE03-RUN is undefined`.

Corrected the closing delimiters so both `h871-pmc-sbr-stage03-open-browser` and `h871-pmc-sbr-stage03-run` are independent top-level function definitions. Rebalanced the runner's closing delimiters accordingly.

Static validation after correction: whole file delimiter depth 0; minimum nesting depth 0; no unterminated strings; runner begins at top-level and closes at top-level.

**Runtime status:** corrected source has not yet been reloaded or tested in Modeling 18.1. Reload Stage 03 only, then retry `H871_PMC_ASSEMBLY_RESULTS_REFRESH`. Do not reload RC01 or Stage 02.


### Stage 03 refresh runner workaround – 2026-12-15

The user confirmed `(fboundp 'oli::h871-pmc-sbr-stage03-run)` returned NIL after loading Stage 03. The refresh dialog therefore no longer calls this Stage 03-specific runner. It now delegates directly to the already runtime-verified Stage 02 function `h871-pmc-sbr-run`, isolating the refresh command from the undefined function.

This is a targeted stability workaround. It reopens the accepted Stage 02 Assembly Results Browser and does **not yet enable the Stage 03 Other menu**; the Stage 03 Browser constructor / menu integration remains unaccepted and must be addressed separately after the refresh command is stable.

Static validation: balanced parentheses, no negative nesting, no unterminated strings. Runtime retest pending.


### Stage 03 menu integration revision – 2026-12-15

After the user confirmed the Stage 03 Refresh dialog successfully reopened the Stage 02 Assembly Results Browser with the expected live totals, the menu integration was simplified.

Stage 03 no longer defines a second Assembly calculation runner. It now redefines only the existing Stage 02 hook `h871-pmc-sbr-open-browser`, adding the native `Other / Manual Mass` top menu. The unchanged, runtime-verified Stage 02 runner `h871-pmc-sbr-run` still performs Assembly traversal, density/volume evaluation, model construction, and totals, then dynamically calls the overridden Browser-opening hook.

Load order remains RC01 → Stage 01 → Stage 02 → Stage 03. The Stage 03 menu itself is not yet runtime-verified; test by loading Stage 03 and running `H871_PMC_ASSEMBLY_RESULTS_REFRESH`. Expected: the familiar result table plus the `Other / Manual Mass` top menu. The existing RC01 ADD/EDIT/DELETE/LIST dialogs are reused. CLEAR remains excluded.


### Stage 03 integration correction – 2026-12-15

A source review against the known-good Part Filter ver-02 Browser implementation confirmed that the native `:topMenu` / `:contents` / `:push` structure used by Stage 03 follows the established Modeling 18.1 pattern.

The review also found and corrected three stale `return-from` block names left after Stage 03's Browser-opening function was renamed to `h871-pmc-sbr-open-browser`. All three now target the actual function block. This affects error/early-exit paths; the normal success path was not changed.

Important correction to earlier notes: the previous hypothesis that an unmatched parenthesis caused the undefined Stage 03 runner was not established and should not be treated as the confirmed root cause. The runner was subsequently removed from the design. Current Stage 03 has one top-level function, `h871-pmc-sbr-open-browser`, which overrides the Stage 02 Browser hook only.

Static checks on the latest Stage 03 source: parentheses balanced (depth 0), no negative nesting, no unterminated strings, one top-level `defun`, and all three `return-from` targets match the function name. Runtime menu validation remains pending.


### Stage 03 menu visibility follow-up – 2026-12-15

User runtime check confirmed `(fboundp 'oli::h871-pmc-sbr-open-browser)` is true after loading Stage 03, but the resulting Browser screenshot still showed no visible Other menu. This narrows the issue: the Stage 03 hook is defined, but menu visibility/invocation is not yet proven.

Compared Stage 03 against the working Part Filter ver-02 native Browser setup. Stage 03 now defines both `:buttonMenu` and `:topMenu`, and explicitly sets `:buttonMenuOffObjectOnly nil`, mirroring the proven native Browser configuration. Both menu surfaces expose ADD, EDIT, DELETE, LIST and Refresh; CLEAR remains excluded.

Static validation passed: balanced parentheses, no negative nesting, no unterminated strings. Runtime test pending. This is a menu-visibility experiment only; Stage 02 scan/calculation code and the accepted Assembly baseline are unchanged.


### Stage 03 menu behavior – PTC Integration Kit documentation verified (2026-12-15)

PTC's official Creo Elements/Direct Modeling Integration Kit Graphical Browser documentation states that `:buttonMenu`, `:modeMenu`, and `:topMenu` (when supplied) are mapped to right-click popup menu entries for compatibility reasons. The `:buttonMenu` appears directly above the `:topMenu` in that popup. Therefore, these options do not imply a persistent visible menu bar in the Browser title/header area.

For Stage 03 verification, the user must right-click inside the Assembly Results Graphical Browser to inspect the popup. The current Stage 03 source defines both `:buttonMenu` and `:topMenu`; it also sets `:buttonMenuOffObjectOnly nil`. The expected popup actions are ADD, EDIT, DELETE, LIST and Refresh. CLEAR is intentionally excluded.

Source: PTC Creo Elements/Direct Modeling Integration Kit – Graphical Browsers:
https://support.ptc.com/help/creo_elements_direct/r20.6.0.0/advanced_documentation/integration_kit/reference/gbrowser.html

Modeling 18.1 runtime validation of the popup contents/actions is still pending. No LISP code or accepted Stage 02 calculation logic was changed for this clarification.


### Stage 03 native menu runtime acceptance – 2026-12-15

User tested the Stage 03 Assembly Results Browser in Creo Elements/Direct Modeling 18.1 and confirmed that right-clicking inside the results table displays the configured popup menu entries: Add Other Item, Edit Other Item, Delete Other Item, List Other Items, and Refresh Results.

**Runtime PASS:** native Graphical Browser menu visibility and command entries.

**Still pending:** execute ADD / EDIT / DELETE, verify saved Other DB persistence, refresh/recalculate Assembly totals, and confirm the final total returns to the accepted baseline after deleting the test row. Do not mark Stage 03 fully accepted until these data/action tests pass.

Accepted baseline before Other test data: 365 Part occurrences; 22 mapped (18 CNC/SS400 + 4 CG/SS400); 343 unmapped; density missing 0; volume failures 0; CAD mass 98.637296 kg; Other mass 0.000000 kg; Assembly total 98.637296 kg; INCOMPLETE.


### Stage 03 dialog invocation safety – 2026-12-15

User invoked ADD from the Browser popup and reported RC01 validation message `Invalid row: item required; quantity positive integer; unit mass >= 0.`. Closing the dialog with its window X then caused the PTC window/session to hang and reopen its tab. The user confirmed this is an isolated test file/environment.

Inspection of the validated RC01 source shows that ADD rejects blank item, non-positive/non-integer quantity, negative/non-numeric unit mass, or non-string note. Its existing validation is intentional and was not weakened.

Stage 03 menu actions previously used direct function-form `:push (h871_pmc_other_add)` to invoke an `sd-defdialog` command inside the Browser popup callback. To avoid opening a nested interactive dialog synchronously from the Browser callback, the menu actions were changed to string commands (e.g. `:push "H871_PMC_OTHER_ADD"`), which are submitted through the Modeling command buffer. The same applies to EDIT, DELETE, LIST and Refresh.

Static validation passed: balanced parentheses, no negative nesting, no unterminated strings. Runtime status of the queued-command approach is pending. Do not modify RC01 validation or Stage 02 calculation logic.


### Stage 03 ADD runtime acceptance – 2026-12-15

User confirmed successful ADD through the Stage 03 Browser popup using the queued-command invocation:
`Other row added. ID 1; total 0.123000 kg.`
Database path reported by Modeling: `C:/Users/TKG0106/H871_PMC_OTHER_MASS_DB.lsp`.

**Runtime PASS:** Stage 03 → Browser popup → Add Other Item → RC01 Stage 05 dialog → validation → persistent database write returned success and assigned ID 1.

Test row expected in database: Item `TEST_STAGE03`, quantity 1, unit mass 0.123 kg, note `Stage03 runtime test` (as entered by user). Verify with LIST next.

**Pending:** LIST confirms row, Refresh recomputes Other subtotal and Assembly total to 98.760296 kg while CAD subtotal remains 98.637296 kg; then EDIT and DELETE test row, verify persistence, and return to baseline 98.637296 kg. Do not mark complete until these checks pass.


### Stage 03 ADD → LIST → Refresh integration runtime PASS – 2026-12-15

User confirmed the Stage 03 ADD test row appears in the refreshed Assembly Results Browser and contributes to the Assembly total.

Observed row:
- ID 1, item `TEST_STAGE03` (displayed as `#1 TEST_STAGE03 (Qty 1)`)
- Quantity 1
- Unit mass 0.123000 kg
- Row total 0.123000 kg
- Note: `Stage03 runtime test`

LIST output:
- Other rows: 1
- Other subtotal: 0.123000 kg
- Report: `C:/Users/TKG0106/H871_PMC_OTHER_MASS_REPORT.txt`

Refreshed Assembly Results:
- CAD Mapped Mass: 98.637296 kg
- Other / Manual Mass: 0.123000 kg
- Assembly Total: 98.760296 kg
- Status: INCOMPLETE
- Existing CAD baseline remains unchanged (365 Part occurrences; 22 mapped; 343 unmapped; density missing 0; volume failures 0).

**Runtime PASS:** ADD → LIST → database persistence/readback → Refresh → Other subtotal integration → Assembly total recomputation.

Next test: EDIT the existing ID 1 row (do not ADD a second row) and verify changed Other subtotal and Assembly total. Then DELETE ID 1 and verify Other subtotal returns to 0 and Assembly total returns to 98.637296 kg. Stage 03 is not fully accepted until EDIT/DELETE and final baseline restoration are confirmed.


### Stage 03 EDIT runtime acceptance – 2026-12-15

User confirmed successful EDIT of existing Other row ID 1 through Stage 03 menu / RC01 dialog.

Observed result:
- `Other row 1 updated. Total 0.250000 kg.`
- Database: `C:/Users/TKG0106/H871_PMC_OTHER_MASS_DB.lsp`
- Browser shows one row: `#1 TEST_STAGE03 (Qty 1)`
- Unit mass and row total: 0.250000 kg
- Note: `Stage03 edit test`
- Other subtotal: 0.250000 kg
- CAD Mapped Mass: 98.637296 kg
- Assembly Total: 98.887296 kg
- Status: INCOMPLETE

**Runtime PASS:** EDIT → DB write → Refresh/readback → Other subtotal and Assembly total recalculation. CAD baseline remains unchanged.

Next and final CRUD acceptance step: DELETE existing row ID 1, run LIST and Refresh, verify Other rows = 0, Other subtotal = 0.000000 kg, Assembly total returns to 98.637296 kg, status remains INCOMPLETE. Do not clear the database using CLEAR; delete only test row ID 1.


### Stage 03 DELETE runtime acceptance and next verification – 2026-12-15

User confirmed the DELETE feature works normally through the Stage 03 Other menu. This closes the CRUD action test set at the command/action level:
- ADD: PASS (ID 1, 0.123 kg)
- LIST: PASS (readback 1 row, subtotal 0.123 kg)
- EDIT: PASS (ID 1 updated to 0.250 kg; refreshed Assembly total 98.887296 kg)
- DELETE: PASS (user confirmed action works normally)

Do not claim the final zero-row/baseline restoration check as PASS yet: the user has not supplied the post-DELETE LIST/Refresh output. The next acceptance step is a clean-session persistence test:
1. Close the Assembly Results Browser and exit/reopen Creo Elements/Direct Modeling 18.1.
2. Load RC01 → Stage 01 → Stage 02 → Stage 03 in that order.
3. Run `H871_PMC_OTHER_LIST`; expect zero rows and subtotal 0.000000 kg after deletion.
4. Run `H871_PMC_ASSEMBLY_RESULTS_REFRESH`; expect Other = 0.000000 kg and Assembly total = 98.637296 kg, with CAD baseline unchanged (365 occurrences, 22 mapped, 343 unmapped, density missing 0, volume failures 0, INCOMPLETE).

Then test safe cancellation of ADD using the dialog's Cancel control (not the window X), verify DB row count and subtotal remain unchanged, and confirm Modeling remains responsive. The prior X-close hang was observed only in the test environment; the queued-command menu invocation fixed successful ADD but cancel behavior still needs explicit validation.

No RC01 or Stage 02 source changes are planned. Do not promote Stage 03 into the production RC01 release until clean-session persistence, baseline restoration, and cancel behavior pass.


### Stage 03 clean-session acceptance and consolidated development bundle – 2026-12-15

User confirmed the workflow continues to operate normally after the previous clean-session / reload and cancellation checks. Together with earlier live evidence, Stage 03 acceptance status is:
- Native right-click menu: PASS
- ADD / LIST / EDIT / DELETE: PASS
- Refresh and Other subtotal / Assembly total recalculation: PASS
- Persistence across Modeling restart: user confirmed normal operation
- Cancel / UI responsiveness: user confirmed normal operation
- Baseline CAD calculation unchanged: 98.637296 kg; 365 occurrences; 22 mapped; 343 unmapped; density missing 0; volume failures 0; INCOMPLETE.

Created `H871_PMC_ASSEMBLY_RESULTS_DEV_BUNDLE.lsp` as a consolidated development add-on containing Stage 01, Stage 02, and Stage 03 in dependency order. RC01 remains a separate prerequisite and is not modified. The bundle intentionally contains two definitions of `h871-pmc-sbr-open-browser`: Stage 02 establishes the baseline Browser hook; Stage 03 redefines it to add the tested Other popup menu. This single intentional override was checked.

Static validation: 27 defun forms; exactly one duplicate symbol and it is the intentional Stage 03 override of `h871-pmc-sbr-open-browser`; balanced parentheses, no negative nesting, no unterminated strings. The bundle has not yet been runtime-tested as a single file.

Next test:
1. Start a clean Modeling session.
2. Load RC01 only.
3. Load the consolidated development bundle once.
4. Do not separately load Stage 01, Stage 02, or Stage 03 in that session.
5. Run `H871_PMC_ASSEMBLY_RESULTS_REFRESH`, confirm menu and baseline totals.
6. Run `H871_PMC_OTHER_LIST` and confirm Other database is empty after test-row deletion.

Do not replace RC01 or promote the bundle to production until this single-file load test passes.


### RC02 single-file integration candidate created – 2026-12-15

User confirmed the two-file workflow (RC01 + consolidated Stage 01–03 development bundle) runs normally and all tested functions work in Creo Elements/Direct Modeling 18.1. Marked the two-file integration runtime PASS.

Next integration step completed in source: created `src/part-mass-calculator/release/H871_PART_MASS_CALCULATOR_RC02_CANDIDATE.lsp` on the development branch by combining the validated RC01 source with the runtime-tested development bundle. The original RC01 production file on `main` remains unchanged.

Source review before merge found:
- RC01: 54 unique defuns, 16 variables, 11 dialog definitions.
- Development bundle: 27 defun forms, 26 unique defuns (one intentional duplicate `h871-pmc-sbr-open-browser` for Stage 03 to override Stage 02), 6 variables, 3 dialogs.
- No overlap between RC01 and bundle defun names, variables, or dialog names.
- Merged candidate: 81 defun forms / 80 unique names, one intentional Browser-hook override, 14 dialog definitions, no duplicate dialog names.
- Static syntax checks: balanced parentheses (depth 0), no negative nesting, no unterminated strings.

**RC02 is only a candidate; it has NOT been runtime-tested.** Next test in an isolated clean Modeling session:
1. Close the current Modeling session.
2. Load only `H871_PART_MASS_CALCULATOR_RC02_CANDIDATE.lsp` (do not separately load RC01 or Stage 01/02/03).
3. Run the standard RC01 command `H871_PART_MASS_CALCULATOR` and verify its original workflow.
4. Run `H871_PMC_ASSEMBLY_RESULTS_REFRESH`, verify Browser/menu, mapped subtotal 98.637296 kg, Other 0 kg, Assembly total 98.637296 kg, 365 occurrences, 343 unmapped, INCOMPLETE.
5. Verify Other ADD/LIST/EDIT/DELETE and refresh behavior.
6. Confirm all RC01 density audit/approval and Other database commands remain available.
Only after full runtime acceptance may RC02 replace the production RC01 release.


### RC02 clean-window runtime test – core calculation and Results Refresh PASS – 2026-12-15

User clarified that RC02 Candidate was loaded by itself in a new PTC Modeling window/session (not layered over a separately loaded RC01 or Stage 01/02/03 files).

Confirmed from user runtime output:
- Command `H871_PART_MASS_CALCULATOR` completed Stage 06 successfully.
- CAD mapped mass: 98.637296 kg (22 occurrences)
- Other mass: 0.000000 kg (0 rows)
- Assembly total: 98.637296 kg
- Density missing: 0
- Unmapped: 343
- Volume failures: 0
- Status: INCOMPLETE
- Report: `C:/Users/TKG0106/H871_PART_MASS_CALCULATOR_STAGE_06_ASSEMBLY_TOTAL.txt`
- Command `H871_PMC_ASSEMBLY_RESULTS_REFRESH` also opened/ran normally in the same new-window RC02-only test.

**Runtime PASS:** RC02 standalone load in a fresh PTC window; original RC01 Stage 06 calculation command; integrated Assembly Results Refresh command.

**Still pending before RC02 release acceptance:** verify right-click Other menu in this RC02-only session, then invoke ADD/LIST/EDIT/DELETE from that menu and verify refresh recalculation. Density Audit/Approval and standalone Other dialogs should also be smoke-tested in RC02 if they are part of the release checklist. Production RC01 on `main` remains unchanged.


### RC02 standalone integrated functionality runtime acceptance – 2026-12-15

User confirmed that all integrated RC02 functions continue to work as they did when loading the individual Stage files. Combined with the prior clean-window test, this confirms:
- RC02 loaded by itself in a new PTC Modeling window.
- Original `H871_PART_MASS_CALCULATOR` / Stage 06 calculation works and returns CAD 98.637296 kg (22 occurrences), Other 0 kg (0 rows), Assembly total 98.637296 kg, density missing 0, unmapped 343, volume failures 0, INCOMPLETE.
- `H871_PMC_ASSEMBLY_RESULTS_REFRESH` works.
- User confirms integrated functions behave normally as in individual Stage loading, including the Stage 03 Other menu and operations previously runtime-tested individually.

**RC02 integrated runtime acceptance: PASS based on user confirmation.**

Release preparation policy: do not overwrite the known-good RC01 file on `main` immediately. First prepare a separate release candidate / backup and compare the exact source checksum, preserve RC01 as rollback. Only after explicit final confirmation should RC02 be promoted to the production path. Current RC02 candidate remains on the development branch until release packaging is complete.
