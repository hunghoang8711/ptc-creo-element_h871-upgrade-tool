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


## 2026-12-11 – H871 Part Mass Calculator RC01 runtime regression

- User confirmed the consolidated RC01 main calculation in Creo Elements/Direct Modeling 18.1: CAD mapped mass 98.637296 kg (22 occurrences), Other 0.000000 kg (0 rows), Assembly total 98.637296 kg, density missing 0, unmapped 343, Volume failures 0, status INCOMPLETE.
- User confirmed the included Other LIST command: 0 rows and 0.000000 kg subtotal; report generated.
- User confirmed the included Density Approval Audit: metadata VALID, 4 active approved densities, 5 pending, 0 inactive; report generated.
- The CAD subtotal agrees with the prior independent recalculation. INCOMPLETE remains correct because 343 occurrences are unmapped.
- Updated the Mass Calculator README, RC01 test plan, API Verification Register and AI handover with exact evidence and remaining acceptance limits.
- RC01 is runtime-verified for these three workflows, not yet fully production accepted. Broader material, dialog/package and Assembly edge-case tests remain open.

## 2026-12-15 – H871 Central Database Phase 01 baseline

- Added `database/H871_CENTRAL_DATABASE.csv` as the initial shared engineering master-data file.
- Added database schema/data governance documentation and database-specific changelog.
- Seeded 4 Process records, 9 Material records and 36 explicit Process–Material pair records.
- Carried forward the four approved PMC V1.0 physical-density values; retained five unresolved materials as blank/PENDING.
- No Part Filter or Mass Calculator release source was modified. CSV parser/Engine and Creo 18.1 runtime validation remain Phase 02 work.


## 2026-12-16 – Central Database / Part Filter integration release

- Selected the feature-branch 9-material CSV as the repository master: v1.1.0/schema 1.1; 4 Processes, 9 Materials, 36 generated combinations.
- User-confirmed Engine runtime in Modeling 18.1: CHECK, RELOAD and STATUS VALID with 4/9/36 counts.
- Recorded silent-by-default reload and transactional cache replacement behavior.
- Promoted the user-tested Part Filter integration source to `src/part-filter/release/H871_PART_FILTER_VER_03_CENTRAL_DATABASE.lsp`.
- Preserved the non-DB Filter All baseline and versioned Part Filter sources unchanged.
- Moved obsolete diagnostic/test Lisp and non-selected bootstrap/Central Database drafts into `draft/`; written test plans remain in `tests/`.
- Added the Central Database / Part Filter integration handover and refreshed AI start, database and lessons documentation.
- Merged feature history into `main` with a two-parent merge commit, retaining the main-only commit history.


## 2026-12-16 – H871 Part Mass Calculator V1.1 Central Database integration

- Created a separate V1.1 release derivative from official V1.0; V1.0 remains unchanged.
- Active Process/Material lookup and exact generated pairs now come from the shared Central Database Engine.
- Every Assembly calculation and Results Browser refresh silently reloads and validates the shared CSV.
- Physical density is used only when CSV status is APPROVED, value is positive, record is active and source is USER/REFERENCE.
- PENDING materials remain classifiable but are excluded from automatic mass calculation.
- Legacy PMC density DB is preserved but disconnected from V1.1; local density approval write command is disabled to prevent divergence.
- Other/manual mass database and V1.0 UI/report/Part Note/CSV Export source sections are retained.
- Added the V1.1 Modeling 18.1 runtime acceptance plan. Runtime acceptance remains pending.


## 2026-12-16 – Mass Calculator V1.2 local data storage

- Added `H871_PART_MASS_CALCULATOR_V1_2_CENTRAL_DATABASE_LOCAL_DATA.lsp` as a separate derivative of V1.1; V1.0 and V1.1 remain unchanged.
- Default Stage reports, audit/diagnostic reports and CSV export now resolve beside the loaded calculator LISP file under H871-TOOL.
- Other database, Other report and pre-CLEAR backups resolve under `OTHER MASS DATA/` beside the calculator LISP.
- The Other data directory is created on demand. The new source contains no `user-homedir-pathname` references and does not silently fall back to the Windows user Home directory.
- V1.2 does not migrate, delete or overwrite legacy Home-directory files. Runtime path and persistence tests are pending in Modeling 18.1.
- Test plan: `src/part-mass-calculator/release/V1_2_LOCAL_DATA_STORAGE_TEST_PLAN.md`.

## 2026-12-16 – Mass Calculator V1.2 self-initializing optional Other database

- Added `H871_PART_MASS_CALCULATOR_V1_2_CENTRAL_DATABASE_SELF_INITIALIZING.lsp`, based on V1.1; V1.0 and V1.1 remain unchanged.
- Missing `H871_PMC_OTHER_MASS_DB.lsp` is now created as a valid empty database on first read. Stage 06 and Results Browser refresh share this read path and should continue with Other = 0 kg / 0 rows.
- A one-time notice explains the automatic empty initialization and that deleted manual rows cannot be recovered.
- Existing valid data is read without modification. An existing structurally invalid DB is not replaced.
- Existing Windows user Home directory storage is retained. The earlier V1.2 local-data-storage derivative is not the selected release for this behavior.
- Central Database Engine/CSV remains mandatory and fail-closed; CAD density and mass calculation logic are unchanged.
- Added runtime test plan: `src/part-mass-calculator/release/V1_2_SELF_INITIALIZING_OTHER_DATABASE_TEST_PLAN.md`.
- Static source verification completed; Modeling 18.1 runtime acceptance pending.


## 2026-12-21 – H871 Quick Command Core V0.2 native command wrapper

- Updated `src/quick-command/H871_QUICK_COMMAND_CORE_V02.lsp` with public Modeling command `H871_QUICK_COMMAND` using the established `SD-DEFDIALOG` pattern.
- Added a query string field. Exact command name/alias dispatches; prefix/empty query displays suggestions only; unknown query displays no-match feedback.
- Replaced user-facing console-only output with Modeling message/error APIs and changed the safe `HQC` self-test to show a visible confirmation.
- Preserved global key uniqueness, validation-before-mutation, exact-only dispatch and Lisp-function-only action support.
- Corrected registry replacement ordering and revalidated action binding before dispatch.
- Static check passed; Modeling 18.1 runtime acceptance remains pending. V0.1 baseline unchanged.
- Updated the architecture plan and cross-tool engineering records.
