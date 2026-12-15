# Changelog

## 2026-11-15 – Consolidate main branch knowledge
- Establish `main` as the single shared development and knowledge branch.
- Define version folders for ver-01, ver-02 and ver-03.
- Consolidate AI handover, project context, technical knowledge, compatibility rules, failure causes and test workflow.
- Correct the ver-03 requirement: one Results Browser window with internal tabs; previous multi-browser prototype is superseded.
- No new ver-03 implementation is claimed.

## 2026-11-14 – Stabilize ver-01 and preserve ver-02
- Confirmed Results Browser rows, Select All, individual row selection and native Apply in Modeling 18.1.
- Corrected status-text keyword usage and removed the Apply callback that broke native selection.
- Added mapped Machining Process and Material convention choices in ver-02.
- Preserved exact Density Instance + Base matching.

## 2026-11-13 – Establish Part Filter foundation
- Added initial Part property/Density investigation and diagnostic source.
- Implemented recursive Assembly scan and exact Density pair search.
- Added a BOM-like Graphical Browser result table.


## 2026-11-15 – Cross-chat Creo knowledge and skill package
- Added reusable `skills/creo-elements-direct-modeling/` skill with platform, language, Annotation, BOM, drawing, Part Filter, API and debugging references.
- Added API Verification Register and User Reference Inventory.
- Consolidated prior chats and user-provided Annotation macro sources from October 2026.
- Recorded unverified measurement/export APIs and frame catalogue registration as unresolved, not as implemented facts.
- Preserved source provenance and avoided mirroring confidential legacy source text into public GitHub.



## 2026-11-17 – Main branch consolidation

- Consolidated Part Filter experiment history and failure lessons in `docs/PART_FILTER_EXPERIMENT_HISTORY.md`.
- Preserved ver-02, ver-03 UICT and ver-03 native Browser rebuild source references.
- Retired ver-04/ver-05 experimental source files from the current main tree; ver-06/ver-07 lessons are documented rather than retained as code versions.
- Standardized executable LISP/test/diagnostic code location under `src/`.


## 2026-11-18 – Part Filter ver-03 Part Note / All Pages

- Added a separate ver-03 Part Note source with cross-page Select All, Clear All and Apply All controls.
- Preserved existing page-local selection/apply/note controls and the original ver-03-partnote baseline.
- User-confirmed in Modeling 18.1: Select All Pages works. Clear All Pages and Apply All Pages remain pending independent runtime confirmation.

## 2026-11-18 – Configurable Density API multiplier

- Added a single per-workstation Density API multiplier to Part Note All Pages (default 1000.0), re-applied on every file load.
- The multiplier is used consistently for both filter comparison and display normalization.
- Added diagnostic trace/report output for the active multiplier and expected raw API values.
- Static checks passed; Modeling 18.1 runtime verification pending.


## 2026-11-18 – H871 Ribbon integration starter

- Added a native Available Command definition for the existing Part Filter All Pages dialog.
- Added a PowerShell icon generator and first-install/runtime acceptance instructions.
- Preserved the Part Filter Lisp source unchanged; the initial Ribbon test requires manual LOAD of the core source.
- Modeling 18.1 runtime verification pending.


## 2026-11-18 – H871 Ribbon integration verified

- User successfully saved the H871 user-defined command in Modeling Customize / Commands; it appears in the custom `H871-TOOL` command group.
- User created the custom Ribbon group/tool and confirmed the Ribbon button is visible and launches the existing Part Filter dialog.
- Updated the Ribbon installation guide with the confirmed sequence: register the command first, then add it to a custom Ribbon group.
- Updated the package README and project context to distinguish confirmed runtime behavior from future startup-loading/deployment work.
- No Part Filter Lisp core changes were required.


## 2026-11-18 – H871 portable installer release 0.1

- Added a safe PowerShell installer for copying the canonical Part Filter Lisp, command reference and generated icon to a second workstation.
- Added timestamped backups for explicit replacement and fail-safe behavior when targets already exist.
- Added portable installation instructions and a scope/verification checklist.
- Kept command registration, Ribbon placement and startup LOAD outside installer automation to protect existing Modeling 18.1 user customization.


## 2026-11-23 – Part Filter Filter All extension

- Added a separate `H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL.lsp` derived from the canonical Part Note / All Pages source; the baseline file remains unchanged.
- Added an `ALL` choice to both Machining Process and Material selectors while preserving every existing individual choice and default.
- Added one-pass assembly traversal that buckets Parts by exact mapped Density Instance/Base pairs; supports ALL on either selector or both (up to 36 combinations).
- Results tabs are created/refreshed only for populated pairs. No-match searches leave existing tabs unchanged.
- Static delimiter/string/duplicate-function checks and selector-combination assertions passed. Creo Elements/Direct Modeling 18.1 runtime acceptance remains pending.


## 2026-11-23 – Filter All default selection

- Changed the default Machining Process and Material selections to `ALL` (`-1`) in the Filter All extension. Updated their display-only code defaults to `-1` as well, so the dialog starts with both selectors visibly and internally aligned to ALL.
- Existing individual choices and the single-pair filtering path are unchanged. Canonical Part Note / All Pages baseline remains untouched.
- User confirmed that the Filter All feature runs perfectly in Creo Elements/Direct Modeling 18.1. The later default-selection change is source-checked; verify the initial ALL+ALL display after reloading that specific revision.


## 2026-11-23 – Filter All runtime confirmation

- User explicitly confirmed: “Rất tốt. chạy hoàn hảo” for the Filter All implementation in Creo Elements/Direct Modeling 18.1.
- Record the Filter All behavior as user-confirmed runtime success, not merely static-checked: ALL expansion, pair grouping and populated-result behavior are accepted by the user.
- The subsequent change that makes both selectors default to ALL (`-1`) is a separate small revision. Its source values were statically verified; the initial dialog display should still be checked after reloading the latest revision.
- Preserve the canonical Part Note / All Pages baseline and the separate Filter All derivative. Do not fold this feature into the baseline without an explicit request.


## 2026-11-25 – Refresh Results on every Filter

- Updated the separate Filter All source so each successful new filter scan replaces the complete previous Results set, rather than refreshing only matching pages and retaining stale process/material tabs from the previous Assembly.
- The reset removes the old tab control and its page controls, destroys the previous per-page logical tables, clears the page registry/current-page state, and rebuilds pages only for populated pairs from the currently selected Assembly.
- The same refresh behavior applies to Filter All and a specific Process/Material pair. A no-match run now clears previous Results and leaves an empty Results window with a clear message.
- The Assembly scan and report are completed before destructive UI cleanup begins. If the cleanup APIs are unavailable or cleanup fails, the run stops with a diagnostic instead of proceeding as if the refresh succeeded.
- Static source validation only. User runtime test in Creo Elements/Direct Modeling 18.1 is required, especially for `sd-destroy-control` and `sd-destroy-logical-table` behavior in this version.

## 2026-11-25 – Part Filter Results reset lifecycle correction

- Fixed the reset strategy after the user reported that filtering after closing the Results window stopped with “The previous Results tab control still exists.”
- The Results close action uses `sd-hide-dialog-shell`, so closing the window hides the shell instead of destroying it. The reset now destroys the parent Results Dialog Shell (and its child Grid/Tab controls) before rebuilding the window.
- Old per-page Logical Tables are still destroyed separately. An orphaned Tab Control is handled as a fallback; the old post-destroy `sd-control-p` assertion was removed.
- Static source check passed. Creo Elements/Direct Modeling 18.1 runtime validation is still required.


## 2026-11-25 – Filter All Results refresh accepted in Modeling 18.1

- User confirmed that the latest Filter All Results refresh/lifecycle correction now works well in Creo Elements/Direct Modeling 18.1.
- The previously reported failure after closing Results (stale Results Dialog Shell / “previous Results tab control still exists”) is resolved in the user's runtime test.
- Mark the Results replacement lifecycle as user-confirmed runtime success, superseding the pending-verification notes in the earlier 2026-11-25 entries.
- Accepted behavior: each Filter run replaces the previous Results set; closing/hiding the Results window does not block the next Filter run. The reset occurs after the current Assembly scan/report.
- Active derivative remains separate from and must not overwrite the canonical Part Note / All Pages baseline.


## 2026-12-11 – Selected Parts Results Browser planning

- Started a separate Selected Parts Mass Calculator workflow; the existing `H871_PART_MASS_CALCULATOR` Assembly Total command is a protected regression baseline and is not being changed.
- Inspected H871 Part Filter ver-02, ver-03, and ver-03-rebuild sources to reuse the native Graphical Browser / Browser Tree / BrowserNode client-data pattern.
- Recorded the lessons: keep actual Part occurrence references in BrowserNode client data; use native Browser selection and Select All/Clear Selection; keep calculation separate from presentation; avoid the old UICT Display Table / hidden Browser bridge, multiple user-facing Browser windows, and speculative Modeling 18.1 APIs.
- Created `src/part-mass-calculator/selected-parts/README.md` with Results layout, Process–Material grouping, Other section, Material Density view, implementation phases, safety boundaries and current acceptance state.
- Development branch: `feature/pmc-selected-parts-results`, based on the RC01 `HANDLER-CASE` compatibility fix.
- Open design decisions before selection workflow implementation: whether Parts are selected in the viewport/Structure Browser before opening Results or selected within Results; whether Other data is global or Assembly/project-scoped.
- This is a planning/source-audit milestone only. Selected Parts Results UI has not yet been implemented or runtime-tested in Modeling 18.1.


## 2026-12-11 – Selected Parts Results data-model Stage 01

- Added development-only `src/part-mass-calculator/selected-parts/H871_PMC_SELECTED_PARTS_STAGE_01_RESULT_MODEL.lsp`.
- The helper consumes existing RC01 Stage 06 CAD occurrence rows and Stage 05 Other rows; it does not scan CAD or modify the existing Assembly Total command.
- Implemented Process–Material grouping, preserving first-seen group order and Part occurrence order, with per-group row/calculated/missing-density/Volume-failure counts and successful mass subtotal.
- Implemented aggregate CAD subtotal, Other subtotal, combined total and INCOMPLETE status.
- Static source validation passed: balanced parentheses (depth 0), no negative depth, no unterminated strings, six unique helper functions.
- No Modeling 18.1 runtime test has been performed for this development-only model yet. Native Results Browser implementation and selection workflow remain open.


## 2026-12-11 – Assembly-wide Results Browser decision

- User clarified the required workflow: select one Assembly and calculate the entire Assembly, not a selected subset of Part rows.
- Results must include every Part occurrence (including repeated and hidden/not-drawn occurrences), grouped by exact Process–Material pair, with exclusion diagnostics and Assembly completeness status.
- Confirmed Other / Manual Equipment remains a mandatory integrated feature: custom item name, quantity and unit mass, with ADD/LIST/EDIT/DELETE, persistence, backup, row totals and subtotal.
- Assembly Total remains `CAD Mapped Mass + Other / Manual Mass`; unresolved CAD occurrences continue to produce `INCOMPLETE`.
- Retain RC01's existing global Other database semantics for now; no Assembly-scoped migration is authorized.
- The native Graphical Browser work is now an Assembly Results presentation enhancement. No Selected-Part subset selection or selected-row subtotal workflow is required.
- Updated the feature plan. Existing RC01 Assembly Total behavior and all Part Filter source files remain protected.


## 2026-12-11 – Assembly Results Browser development Stage 02

- Updated the development result model to preserve all CAD occurrence rows and expose unmapped rows separately, so excluded occurrences can be displayed rather than omitted from grouped Results.
- Added development-only `src/part-mass-calculator/selected-parts/H871_PMC_ASSEMBLY_RESULTS_STAGE_02_BROWSER.lsp`.
- The test command accepts one Assembly and scans the entire Assembly using the RC01 iterative traversal and density/volume calculation helpers. It does not filter to selected Part rows.
- Added one visible native Graphical Browser using the ver-02 Browser Tree / BrowserNode client-data / table display-callback approach.
- The prototype presents flat grouped rows (Process–Material group heading, each Part occurrence, group subtotal), unmapped occurrences, Other manual rows and subtotal, CAD subtotal, Other subtotal, Assembly Total and completeness diagnostics.
- The actual Part occurrence reference is retained in BrowserNode client data. Repeated occurrences are not deduplicated.
- Other remains connected to the existing RC01 global database and CRUD commands; after a database edit, rerun the Results Browser to reload the current values.
- Static checks passed: Stage 01 has 6 unique functions and balanced parentheses/strings; Stage 02 has 19 unique functions and balanced parentheses/strings; no duplicate function definitions or negative delimiter depth.
- Modeling 18.1 runtime validation remains pending. This is a development prototype only; no claim is made that the Browser APIs or table rendering have passed runtime testing.
- RC01 Assembly Total source and all Part Filter source files remain unchanged.


### Stage 02 deterministic self-test

- Added `H871_PMC_ASSEMBLY_RESULTS_STAGE_02_SELFTEST`, a synthetic in-memory test of the grouped result model and Browser display-row builder.
- Expected result: CAD 0.010550000 kg + Other 3.000000000 kg = Assembly 3.010550000 kg; unresolved density and unmapped rows force INCOMPLETE.
- Expected display counts: 3 GROUP, 4 PART (including unmapped), 1 OTHER, 1 TOTAL.
- Self-test source assertions are present; execution in Creo Modeling 18.1 is still pending because this development environment does not host the target CAD application.


## 2026-12-11 – Stage 02 diagnostic probes

- After the user ran `H871_PMC_ASSEMBLY_RESULTS_STAGE_02_SELFTEST`, Modeling 18.1 returned `NIL is not of type (OR RATIONAL FLOAT)` without a stack trace.
- Added `src/part-mass-calculator/selected-parts/H871_PMC_STAGE_02_DIAGNOSTIC.lsp` with command `H871_PMC_STAGE_02_DIAGNOSTIC`.
- The diagnostic isolates four stages: Other subtotal arithmetic, Process–Material grouping, complete Result Model construction, and Browser Display Rows construction.
- Each probe reports PASS/FAIL and captures the condition text; only synthetic in-memory fixtures are used. No live Assembly or persistent database is accessed.
- Runtime diagnosis is pending. The original Stage 02 Self-test and Browser remain unaccepted until the failing stage is fixed and retested in Creo Elements/Direct Modeling 18.1.


## 2026-12-11 – Withdraw Stage 02 diagnostic after Modeling fatal exception

- User ran `H871_PMC_STAGE_02_DIAGNOSTIC` in Creo Elements/Direct Modeling 18.1; the application raised Fatal exception `0xC00000FD` (stack overflow).
- Deleted the diagnostic LISP from the feature branch to prevent further use. Do not rerun it.
- Stage 02 and its original Self-test remain unverified. No root cause is claimed from the screenshot alone.
- Next investigation must avoid dialog/message callbacks and exception-catching constructs in the first pure-data probes; verify Modeling 18.1-compatible language/runtime features against known-good source before adding diagnostics.


## 2026-12-11 – Stage 01/02 numeric arithmetic hardening

- Re-audited the Stage 01 Result Model and Stage 02 Assembly Results Browser after the user observed a NIL numeric-type error in the original Self-test.
- Stage 01 now rejects non-numeric operands with a field-specific error before CAD/Other subtotal arithmetic. Other quantity must be a positive integer; unit mass must be non-negative.
- Stage 02 Other display-row multiplication now validates quantity and unit mass through the Stage 01 numeric guard.
- Static checks passed: Stage 01 = 7 unique functions, Stage 02 = 19 unique functions; balanced parentheses/strings, no duplicate function names.
- No runtime PASS is claimed. Both stages still require validation in Creo Elements/Direct Modeling 18.1. The diagnostic that triggered Fatal exception 0xC00000FD remains withdrawn and its cause is unconfirmed.


## 2026-12-11 – Fix missing Process–Material group subtotal

- User reported Stage 02 Self-test error: group `("KH" "SS400")` had NIL `:subtotal-kg`.
- Reworked Stage 01 group construction to explicitly construct each completed group plist, including row counts, status counts and numeric subtotal.
- Static checks passed: 7 unique functions; balanced parentheses/strings; no duplicate definitions.
- Runtime verification in Creo Elements/Direct Modeling 18.1 remains pending.


## 2026-12-11 – Correct Stage 02 self-test GROUP row expectation

- User runtime test reached the display-row assertion and reported `Display must include two CAD groups and one Other group`.
- The self-test expected count was wrong: display construction includes two mapped Process–Material groups, one explicit UNMAPPED / EXCLUDED group, and one Other group.
- Corrected expected GROUP count from 3 to 4 and updated the README. This does not change production display generation or mass calculations.


## 2026-12-11 – Stage 02 Assembly Results Browser runtime acceptance

- User confirmed `H871_PMC_ASSEMBLY_RESULTS_STAGE_02_SELFTEST` PASS in Creo Elements/Direct Modeling 18.1.
- User ran `H871_PMC_ASSEMBLY_RESULTS_BROWSER_TEST` on a real Assembly and provided Browser screenshots.
- Runtime output: 365 Part occurrences; 22 mapped (18 CNC/SS400 and 4 CG/SS400); 343 unmapped; 0 density missing; 0 Volume failures.
- Group subtotals: CNC/SS400 87.841329 kg; CG/SS400 10.795967 kg.
- CAD Mapped Mass 98.637296 kg; Other/Manual Mass 0.000000 kg; Assembly Total 98.637296 kg.
- Overall INCOMPLETE status is correct because 343 Part occurrences are unmapped.
- Confirmed the flat native Graphical Browser displays occurrence rows, repeated names as separate rows, mapped groups and subtotals, UNMAPPED/EXCLUDED, Other, summary and diagnostics.
- Stage 02 is now runtime-verified as a development prototype, not a production release. RC01 and Part Filter sources remain unchanged.
- Next increment: add a separate Results-experience Other ADD/EDIT/DELETE interaction layer that calls the validated RC01 Stage 05 functions, then refreshes/recalculates the Results. Keep CLEAR in the existing guarded RC01 workflow.


## 2026-12-11 – Stage 03 Other actions menu prototype

- Added development-only `src/part-mass-calculator/selected-parts/H871_PMC_ASSEMBLY_RESULTS_STAGE_03_OTHER_MENU.lsp`.
- Added a native Graphical Browser top menu for Other / Manual Mass with ADD, EDIT, DELETE, LIST and Refresh Results actions.
- Reuses existing RC01 Stage 05 dialogs and CRUD functions; no duplicate database logic or schema changes.
- Refresh explicitly reselects the Assembly, reloads the saved Other database, rescans the Assembly and rebuilds totals. No undocumented Browser refresh API is assumed.
- CLEAR is not exposed; the guarded RC01 CLEAR workflow remains unchanged.
- Static LISP delimiter/string validation passed after correcting one unmatched closing parenthesis.
- Modeling 18.1 runtime verification is pending. Stage 02 remains runtime-accepted; Stage 03 is development-only until Browser menu command invocation and refresh behavior are tested.


## 2026-12-15 – Stage 03 undefined runner defect fixed

- User reported `OLI::H871-PMC-SBR-STAGE03-RUN is undefined` after selecting Assembly and pressing OK.
- Root cause identified in Stage 03 source: missing close parenthesis in the Browser constructor's top-menu form caused the runner definition to be nested within the Browser constructor rather than loaded as a top-level function.
- Corrected Browser constructor and runner form delimiters. Static validation confirms balanced source and top-level runner definition.
- Reload corrected Stage 03 only and retest the Refresh command. Runtime acceptance remains pending.


## 2026-12-15 – Stage 03 refresh runner workaround

- User confirmed Stage 03 runner symbol is undefined at runtime despite loading the file.
- Changed the Refresh dialog OK action to call the proven Stage 02 `h871-pmc-sbr-run` directly, removing dependency on the undefined Stage 03 runner for the refresh command.
- This deliberately restores the known-good Stage 02 Browser behavior first; it does not claim the Stage 03 Other menu is operational.
- Static delimiter/string validation passed. Runtime retest pending.


## 2026-12-15 – Stage 03 menu integration revision

- User confirmed Refresh now runs the accepted Stage 02 pipeline and reproduces the live Assembly results (365 Part occurrences, 22 mapped, 343 unmapped, CAD total 98.637296 kg, Other 0 kg, Assembly total 98.637296 kg, INCOMPLETE).
- Removed the separate Stage 03 calculation runner, which had been undefined in the user's runtime.
- Stage 03 now overrides only `h871-pmc-sbr-open-browser` and adds the Other / Manual Mass native top menu. The Stage 02 runner and calculation pipeline are unchanged.
- Static validation passed (balanced parentheses, no negative nesting, no unterminated strings). Stage 03 menu runtime test pending.


## 2026-12-15 – Stage 03 Browser hook correction

- Compared the Stage 03 native menu construction with the known-good Part Filter ver-02 Browser. The `:topMenu` / `:contents` / `:push` pattern matches the established native implementation.
- Corrected three stale `return-from h871-pmc-sbr-stage03-open-browser` references to the renamed `h871-pmc-sbr-open-browser` block.
- Stage 03 now contains one top-level function that extends the Stage 02 Browser-opening hook; it does not define a separate calculation runner.
- Clarification: the earlier unmatched-parenthesis explanation for the undefined runner was not proven. Do not retain it as the confirmed root cause.
- Static checks passed; Stage 03 menu runtime validation remains pending.


## 2026-12-15 – Stage 03 menu visibility follow-up

- User confirmed Stage 03 Browser hook is defined at runtime, but screenshot showed the Browser without a visible Other menu.
- Compared against the working Part Filter ver-02 Graphical Browser configuration.
- Added the same native `:buttonMenu` and `:buttonMenuOffObjectOnly nil` setup alongside the existing `:topMenu`. ADD, EDIT, DELETE, LIST and Refresh are available in both menu surfaces; CLEAR remains excluded.
- Stage 03 source static validation passed. Runtime visibility and menu-action tests pending. No Stage 02 calculation or baseline changes.


## 2026-12-15 – PTC Graphical Browser menu behavior verified

- Consulted PTC official Integration Kit Graphical Browser documentation.
- Confirmed `:buttonMenu`, `:modeMenu`, and `:topMenu` are mapped to right-click popup menu entries for compatibility; `:buttonMenu` appears directly above `:topMenu`.
- This explains why the Browser screenshot has no persistent visible top menu bar. The next runtime check is right-clicking inside the Assembly Results Browser and inspecting the popup entries.
- Stage 03 popup contents/actions remain pending Modeling 18.1 runtime validation. No code or Stage 02 baseline was changed in this documentation update.
- Reference: https://support.ptc.com/help/creo_elements_direct/r20.6.0.0/advanced_documentation/integration_kit/reference/gbrowser.html


## 2026-12-15 – Stage 03 native menu runtime PASS

- User confirmed that right-clicking inside the Assembly Results Graphical Browser displays the configured popup menu entries: Add Other Item, Edit Other Item, Delete Other Item, List Other Items, and Refresh Results.
- Marked native Graphical Browser popup menu visibility and command entries as runtime PASS on Creo Elements/Direct Modeling 18.1.
- ADD/EDIT/DELETE actions, persistence, and Assembly total recalculation remain pending runtime tests.
- Baseline remains 365 occurrences; 22 mapped; 343 unmapped; CAD 98.637296 kg; Other 0 kg; total 98.637296 kg; INCOMPLETE.


## 2026-12-15 – Stage 03 dialog invocation safety

- User reported the RC01 ADD validation message `Invalid row: item required; quantity positive integer; unit mass >= 0.` when using ADD from the Browser popup. Closing the dialog with the window X then hung/reopened the PTC tab.
- Reviewed RC01 Stage 05: the validation message is expected when item is blank, quantity is not a positive integer, unit mass is invalid/negative, or note is not a string. The validation logic itself remains unchanged.
- Changed Stage 03 Browser menu `:push` actions from direct function calls to command-buffer strings for ADD, EDIT, DELETE, LIST and Refresh. This is intended to avoid launching nested interactive `sd-defdialog` commands synchronously inside the Browser popup callback.
- Static source validation passed. Runtime validation of the command-buffer invocation and dialog cancel behavior is pending. RC01 and Stage 02 remain unchanged.


## 2026-12-15 – Stage 03 ADD runtime PASS

- User successfully added an Other row from the Stage 03 Browser menu.
- Modeling returned: `Other row added. ID 1; total 0.123000 kg.`
- Database path: `C:/Users/TKG0106/H871_PMC_OTHER_MASS_DB.lsp`.
- This validates the queued command invocation, ADD dialog, RC01 validation and database write path in the test environment.
- Next: run LIST to confirm the saved row, then Refresh and verify Other = 0.123000 kg and Assembly Total = 98.760296 kg. Continue EDIT/DELETE and verify return to the baseline 98.637296 kg.


## 2026-12-15 – Stage 03 ADD / LIST / Refresh integration runtime PASS

- User confirmed the refreshed Assembly Results Browser displays Other row ID 1, `TEST_STAGE03`, Qty 1, unit mass 0.123000 kg, row total 0.123000 kg, note `Stage03 runtime test`.
- LIST reported 1 row and subtotal 0.123000 kg, with report at `C:/Users/TKG0106/H871_PMC_OTHER_MASS_REPORT.txt`.
- Refreshed results show CAD 98.637296 kg + Other 0.123000 kg = Assembly Total 98.760296 kg, status INCOMPLETE.
- Existing CAD occurrence counts and CAD subtotal remain at the accepted baseline.
- Marked ADD → LIST → DB readback → Refresh → Assembly total integration as runtime PASS.
- Next: EDIT existing ID 1, then DELETE ID 1, verify persisted updates and restore baseline total 98.637296 kg.


## 2026-12-15 – Stage 03 EDIT runtime PASS

- User successfully edited existing Other row ID 1 through Stage 03.
- Modeling reported: `Other row 1 updated. Total 0.250000 kg.`
- Browser confirms one row `TEST_STAGE03`, Qty 1, unit mass/row total 0.250000 kg, note `Stage03 edit test`.
- Other subtotal 0.250000 kg; CAD subtotal 98.637296 kg; Assembly total 98.887296 kg; status INCOMPLETE.
- Marked EDIT → database write → refreshed result readback → Assembly total recalculation as runtime PASS.
- Next: DELETE only ID 1, verify LIST reports zero rows and Refresh restores baseline total 98.637296 kg.


## 2026-12-15 – Stage 03 DELETE runtime PASS and clean-session gate

- User confirmed DELETE works normally through the Stage 03 menu.
- CRUD action status: ADD PASS; LIST PASS; EDIT PASS; DELETE PASS.
- Final post-DELETE zero-row readback and restoration of Assembly total to 98.637296 kg have not yet been evidenced; do not mark that check complete.
- Next gate: close/reopen Creo Modeling, load RC01 → Stage 01 → Stage 02 → Stage 03, run LIST and Refresh, verify Other = 0 and Assembly total = 98.637296 kg with unchanged CAD baseline.
- Then test ADD dialog cancellation using its Cancel control (avoid title-bar X during this test) and verify no DB change and no PTC hang.
- No RC01 or Stage 02 code changes. Stage 03 remains development-only until these final acceptance checks pass.


## 2026-12-15 – Stage 03 clean-session PASS and consolidated development bundle

- User confirmed the workflow continues to operate normally after the clean-session / reload and cancellation checks.
- Stage 03 acceptance: native popup menu, ADD/LIST/EDIT/DELETE, Refresh/recalculation, restart persistence and cancel/UI responsiveness confirmed by user.
- Created `src/part-mass-calculator/selected-parts/H871_PMC_ASSEMBLY_RESULTS_DEV_BUNDLE.lsp`, combining Stage 01 → Stage 02 → Stage 03 into one add-on file. RC01 remains a separate prerequisite and was not modified.
- The only duplicate function definition is intentional: Stage 03 overrides Stage 02 `h871-pmc-sbr-open-browser` to add the accepted menu.
- Static checks: 27 defun forms; expected single override only; parentheses balanced; no negative nesting; no unterminated strings.
- Single-file bundle runtime test is pending. Load RC01, then the bundle only; do not additionally load individual Stage 01/02/03 files. Confirm Refresh, menu, baseline totals and empty Other DB.


## 2026-12-15 – Two-file integration PASS and RC02 candidate

- User confirmed RC01 + the consolidated Stage 01–03 development bundle work normally in Creo Modeling 18.1 and all tested functions operate.
- Created `src/part-mass-calculator/release/H871_PART_MASS_CALCULATOR_RC02_CANDIDATE.lsp` on the development branch, merging RC01 with the validated Assembly Results bundle into a single candidate file.
- Production RC01 on `main` remains unchanged.
- Source collision audit: no overlap between RC01 and bundle defun names, variables, or dialog names. The bundle's one internal duplicate `h871-pmc-sbr-open-browser` is the intentional Stage 03 override of Stage 02.
- RC02 candidate static checks: 81 defun forms / 80 unique names; 14 dialog definitions with no duplicates; balanced parentheses; no negative nesting; no unterminated strings.
- RC02 has not yet been runtime-tested. Next gate: load only RC02 in a clean Modeling session and test both the original RC01 workflow and the integrated Assembly Results / Other functions. Do not replace RC01 until this passes.


## 2026-12-15 – RC02 standalone runtime PASS (Stage 06 + Results Refresh)

- User confirmed RC02 Candidate was loaded by itself in a new PTC Modeling window/session.
- `H871_PART_MASS_CALCULATOR` completed Stage 06 successfully: CAD mapped 98.637296 kg (22 occurrences), Other 0.000000 kg (0 rows), total 98.637296 kg, density missing 0, unmapped 343, volume failures 0, INCOMPLETE.
- Stage 06 report: `C:/Users/TKG0106/H871_PART_MASS_CALCULATOR_STAGE_06_ASSEMBLY_TOTAL.txt`.
- `H871_PMC_ASSEMBLY_RESULTS_REFRESH` also operated normally in that same RC02-only fresh window.
- Marked RC02 standalone load, original Stage 06 command and integrated Results Refresh as runtime PASS.
- Remaining release checks: Other popup menu and CRUD from RC02-only session; optionally smoke-test density audit/approval and standalone Other dialogs. Main-branch RC01 unchanged.


## 2026-12-15 – RC02 integrated functionality runtime PASS

- User confirmed all RC02 integrated functions continue to work as they did when the individual Stage files were loaded.
- Together with the clean-window test, RC02 standalone load, original Stage 06 calculation, and Assembly Results Refresh have already passed.
- Marked RC02 integrated functionality as runtime PASS based on user confirmation.
- Preserve RC01 as rollback. Prepare release package separately; do not overwrite main-branch RC01 until the final release/rollback procedure is approved.
