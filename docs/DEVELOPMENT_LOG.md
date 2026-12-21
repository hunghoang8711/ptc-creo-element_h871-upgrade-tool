# Development Log

Milestone history. Reusable technical findings are consolidated in `ENGINEERING_KNOWLEDGE_BASE.md` and `LESSONS_LEARNED.md`; Git history retains source revisions.

## 2026-11-13 – Part Filter foundation
- Targeted Creo Elements/Direct Modeling 18.1.
- Explored recursive Assembly scan and Density retrieval.
- Preserved diagnostic source separately.
- Established that actual Material-property retrieval was not verified.

## 2026-11-13 to 2026-11-14 – ver-01 baseline stabilized
User-confirmed:
- Results Graphical Browser opens and displays matching Part rows.
- Select All is available.
- Clicking an individual row selects that Part.
- Native Apply transfers selected Part(s) to Modeling selection.

Resolved:
- Fixed `sd-browser-set-status-text` keyword usage with `:value`.
- Removed custom Apply callback that broke selection hand-off.
- Restored standalone Graphical Browser after unified host-shell embedding failed.

## 2026-11-14 – ver-02 mapped-choice dialog
- Created ver-02 from the confirmed filter engine.
- Added Machining Process choices: CNC=1, KH=2, CG=3, COVER=4.
- Added Material convention choices: A6061=6061, SUS201=201, SUS304=304, SS400=400, POM=10, Bakelit=20, MC=30, MIKA=40, PU=50.
- Retained Density Instance + Density Base as the actual search properties.
- Default CNC + SUS304 (1/304).
- User reported the result was very good. Preserve ver-02 as its own version.
- Mapping is a convention only; no actual Material-property query was added.

## 2026-11-14 – Superseded ver-03 multi-browser experiment
- A prototype created a new Graphical Browser per search and used unique Browser/Tree names.
- It attempted to dock each browser as a tab in Creo's Browser Bar.
- This did not match the user's intended UI and is superseded. Do not load it as the intended ver-03.

## 2026-11-14 to 2026-11-15 – Corrected ver-03 specification
- User clarified that there must be one separate Results window with browser-like internal tabs.
- Same Density pair refreshes its existing page; a different pair creates a new page.
- Each page owns results and selection; Apply affects only the active page.
- No-match must not silently erase existing valid pages.
- The old multi-browser architecture was explicitly rejected.
- UICT Tab Control was identified as a research direction; 18.1 compatibility and real Part Apply hand-off were unverified.

## 2026-11-15 – Main-branch knowledge consolidation
- User requested `main` as the shared development/knowledge branch, with no branch per LISP version.
- Version-specific source folders and centralized AI handover/engineering knowledge docs are being established.
- Runtime claims remain limited to user-confirmed Creo tests.

## 2026-11-15 – Cross-chat Creo skill package
- Recovered earlier project context for the 2026-10-09 measurement/export request and 2026-10-16 Annotation frame investigation.
- Retrieved prior user-provided Library materials: Annotation sheet/frame macros (467 lines), BOM layout customization macros (580 lines), drawing sheet/view arrangement macros (311 lines), and Part Filter diagnostic prototype (3,389 bytes).
- Reviewed and distilled their technical patterns into `skills/creo-elements-direct-modeling/references/`.
- Added API Verification Register, User Reference Inventory and reusable skill instructions.
- Kept full CoCreate confidential legacy macro source out of public GitHub; only summaries and provenance metadata are committed.
- Did not find an accessible standalone official Creo Elements/Direct Modeling 18.1 Integration Kit PDF/manual in the Library inventory.
- Explicitly recorded that measurement/export APIs and Annotation frame catalogue registration remain unverified.

## 2026-11-16 – ver-03 internal-tab prototype implemented
- Added canonical source `src/part-filter/ver-03/H871_PART_FILTER_VER_03.lsp` on `main`.
- Integrated the ver-02 recursive Assembly scan, exact Density pair matching, ×1000 normalization and mapped Machining Process/Material dialog.
- Implemented one UICT Dialog Shell with one horizontal internal Tab Control and per-page List Controls.
- Implemented page identity by exact Density Instance + Density Base pair, same-pair refresh, new-pair tab creation and no-match preservation.
- Added per-page multi-selection, Select All, Clear Selection and selection count.
- Static checks: balanced parentheses and strings; no Creo runtime test was possible.
- PTC UICT signatures were researched in official 20.7/20.8 references. Exact Modeling 18.1 availability/signatures remain unverified.
- Native Apply hand-off is deliberately not connected because a safe 18.1 method to transfer UICT-selected real Part objects has not yet been proven.
- Updated project context, ver-03 README, API register, known issues, tests and implementation notes.
- ver-01 and ver-02 were not modified.

## Current status
- ver-01: user-confirmed baseline.
- ver-02: mapped-choice source preserved; user reported very good results.
- ver-03: UICT prototype implemented and static-checked; first runtime test in Modeling 18.1 pending; Apply hand-off pending.


## 2026-11-16 – ver-03.1 multi-column table and explicit Apply implementation
- User runtime-confirmed that the single Results window and internal tabs work, but identified concatenated text rows, nonfunctional row selection/Select All, and missing explicit Apply.
- Replaced per-page List Controls with Display Table Controls backed by independent logical tables.
- Added visible columns: Part Name, Density Instance, Density Base, Assembly Path; hidden untyped :part-object column retains the actual Part object.
- Enabled :multiple-rows selection; added page-scoped Select All, Clear Selection, Apply and selection count.
- Same-pair refresh updates the logical table in place and clears stale selection; other tabs remain untouched.
- Apply reads selected Part objects and routes them through a temporary Graphical Browser using the native :set-object-selection and :select-and-execute commands used by ver-02.
- PTC 20.7 references confirm Display Table/logical-table/multi-row selection APIs, but exact Modeling 18.1 compatibility is unverified.
- The ver-02 native Apply pattern is user-confirmed; the new hidden Display Table-to-BrowserNode bridge is not runtime-tested yet.
- ver-01 and ver-02 remain unchanged as regression baselines.


## 2026-11-16 – ver-03.2 logical-table refresh recovery
- User reported runtime error after choosing Process/Material and pressing OK: `A logical table with name "" does not exist`, followed by the generic result-table refresh error.
- Source review identified a stale in-memory page-record compatibility case: page registry globals survive LISP reloads, while older page entries may lack the `:logical-table` key.
- Refresh now derives the table name from the stable page ID, validates it, recreates missing logical tables, checks the Display Table binding, and restores the control if stale.
- Error message now includes the concrete logical-table name for further diagnosis.
- Committed to main; Modeling 18.1 retest pending. ver-01/ver-02 untouched.


## 2026-11-16 – ver-03.2 follow-up: empty-string truthiness
- User retested the previous recovery patch and reported the same empty logical-table error.
- Found the precise bug in the fallback: Common Lisp treats the empty string as truthy, so an OR expression does not replace an explicitly empty :logical-table value.
- Corrected the refresh path to accept the stored logical-table name only if it is a non-empty string; otherwise it derives the deterministic name from the page ID.
- Committed to main; runtime retest pending.


### 2026-11-16 – ver-03 numeric filter / caption correction
- Rechecked numeric search path against ver-02. `1` (Density Instance) + `304` (Density Base) is the actual CNC-SUS304 search pair; labels are presentation only.
- Corrected tab caption order and added numeric argument validation. Runtime diagnosis of the separate NIL/STRING error remains open.


### 2026-11-16 – ver-03 early tab callback NIL guard
- Reviewed full ver-03 initialization against known-good ver-02.
- Guarded tab-change/status callback against firing before the page registry and UI handles exist; prevent NIL from reaching Display Table selection APIs.
- Matched ver-02's null-safe Density Instance/Base check in the recursive filter. Runtime retest pending.


### 2026-11-16 – ver-03 partial UICT initialization recovery
- User confirmed the NIL-is-not-of-type-STRING error remained after the early tab-callback guard.
- Found a separate partial-initialization bug: shell, grid area and tab control were created under a single shell-existence check. If a previous failed run left only the shell alive, later runs skipped creation of missing child controls and tried to insert pages into an incomplete UI.
- Updated shell initialization to recover each layer independently with sd-control-p; changed tab callback binding to a function object as shown in PTC's official UICT examples.
- Density search logic and ver-01/ver-02 remain unchanged. Modeling 18.1 retest pending.


## 2026-11-16 – instrument ver-03 NIL/STRING failure (no speculative fix)

- User retested the previous callback guard and partial-UI recovery revision; the same `NIL is not of type STRING` error remains.
- The earlier callback and partial-shell explanations are therefore **not confirmed root causes** and must not be treated as resolved.
- Added a diagnostic trace writer to the canonical ver-03 source. It appends stage markers and relevant handle values to `H871_PART_FILTER_VER_03_TRACE.txt` in the Modeling user's home directory.
- Trace markers cover the run entry, collection/report completion, shell/grid/tab checks and creation, tab insertion, logical-table creation/check, text/display-table/button creation, current-tab activation, and logical-table refresh.
- The last `BEGIN` marker in the trace identifies the exact call being entered when the uncaught NIL/STRING error occurs. This allows the next fix to target the failing API argument rather than guessing.
- No filtering predicate or Density mapping was changed. CNC-SUS304 remains numeric Density Instance=1 and Density Base=304, with API values normalized by /1000. ver-01/ver-02 remain untouched.
- Commit: `8c0a1cd56f25f125958080b3ab6316e55827b141`.
- Runtime diagnosis is pending the user's next test and trace file.


## 2026-11-16 – ver-03 Results UI confirmed; Apply BrowserNode type mismatch

- User confirmed that after closing/reopening Modeling and loading the latest ver-03 source, the Results window appears, per-filter tabs are created, the table displays Part Name/Density columns, and the Apply button is present.
- Pressing Apply produces the exact runtime error: `#:NODE241 is not of type "BROWSERNODE"`.
- Compared the Apply source path: `h871-pf-v03-build-apply-tree` stores the direct return value from `sd-create-browsernode`; `h871-pf-v03-native-apply` passes that stored value to `:set-object-selection`.
- Runtime value `#:NODE241` is an uninterned symbol, not a BrowserNode structure. This localizes the failure to the Apply bridge's assumption that the creation return token is already a BrowserNode object.
- ver-02 obtains actual selected BrowserNodes via `sd-query-browser ... :get-selected-objects`; it does not use the direct creation return token as a BrowserNode.
- Next step: verify the exact Modeling 18.1 API for resolving a created node identifier to a BrowserNode structure, then pass only that structure to `:set-object-selection`. Do not invent a lookup API.
- Preserve the now-working Results UI, numeric Density Instance/Base matching, and ver-02 source. Apply remains unresolved until the exact 18.1 API is verified and user retests.

## 2026-11-16 – ver-03 Apply BrowserNode identifier resolution

- Exact user error: `#:NODE241 is not of type "BROWSERNODE"`.
- PTC official Graphical Browser documentation confirms `sd-create-browsernode` returns a symbolic node ID; `sd-get-browsernode-struct` resolves that ID to the BrowserNode structure required by BrowserNode-consuming commands.
- The ver-02 source already uses `sd-get-browsernode-struct` to resolve the root node.
- Updated only the ver-03 Apply tree builder: capture each creation ID, resolve it, and store the resulting BrowserNode structure before `:set-object-selection`.
- No changes to Density filter, Results UI, logical tables, tabs, or ver-01/ver-02.
- Modeling 18.1 runtime retest remains required; Apply is not marked resolved until user confirmation.

## 2026-11-16 – Emergency rollback after fatal exception

- User reported Modeling fatal exception `Oxc00000fd` immediately after pressing OK to Search; message warned that model data may have been damaged.
- Reviewed the two latest source diffs. They only changed `h871-pf-v03-build-apply-tree` and the early validation guard in `h871-pf-v03-native-apply`; they did not edit the Search dialog or `h871-pf-v03-run`. Cause of the Search-time fatal exception remains unknown.
- Emergency action: restored the active ver-03 source on `main` to the last source revision associated with user-confirmed Results UI appearance: `8c0a1cd56f25f125958080b3ab6316e55827b141`.
- This removes the unverified Apply fix. Do not represent Apply as fixed. The restored revision is a source rollback only; user must reload it in a disposable test session and verify Search before further use.
- Safety: do not test on or overwrite the original model. Preserve the exact crash report/log and diagnostic trace for investigation.


## 2026-11-16 – ver-03 Search stack-overflow mitigation

- User reported that Modeling remained operational after closing the Filter tab, but the Search action had previously triggered Windows fatal exception `0xC00000FD` before Results UI creation.
- Source inspection found recursive Assembly traversal in `h871-pf-v03-collect`: the function recursively called itself for every child and did not track visited object references.
- Replaced recursion with iterative depth-first traversal using a local `EQ` hash table to process each object reference once. Children are pushed in reverse order to preserve the former depth-first sibling ordering.
- Kept Density Instance/Base numeric comparison, `/1000.0` normalization, CNC=1 / SUS304=304 mapping, Results UI, tabs, logical tables and Apply implementation unchanged from the rollback revision.
- Static source check passed: balanced parentheses, no negative nesting, no unterminated strings, and no self-recursive call remains in the collector.
- This is a strong candidate mitigation for stack exhaustion, not a runtime-confirmed root-cause fix. Modeling 18.1 testing must use a separate disposable model copy; never test against or overwrite the original customer model.
- Apply remains unresolved. ver-01 and ver-02 remain unchanged.


## 2026-11-16 – Iterative traversal did not resolve Search fatal exception

- User retested the iterative collector intended to mitigate possible stack exhaustion. The same fatal exception `0xC00000FD` occurred.
- This disproves the claim that the collector's explicit self-recursion alone explains the crash; root cause remains unknown.
- Rolled active ver-03 source back to the last revision associated with user-confirmed Results UI appearance (`8c0a1cd56f25f125958080b3ab6316e55827b141`). The iterative traversal candidate is retained in Git history, not active.
- Updated Known Issues with a strict evidence requirement: obtain the trace file and use its last marker to localize the failing stage before making another code change.
- No runtime success is claimed. ver-01 and ver-02 remain untouched.



## 2026-11-16 – ver-04 single Graphical Browser multi-page diagnostic

- Re-read the repository's AI handover, project context, skill package, API register, technical decisions, known issues and lessons before changing direction.
- Reconfirmed from the exact ver-02 source that the user-facing Results Graphical Browser itself owns row selection and native Apply. There is no separate Apply bridge in ver-02.
- Reconfirmed from ver-03 source that UICT Display Table selection is a different selection context. The hidden Browser bridge and its programmatic :select-and-execute attempts are not a valid replacement.
- Inspected PTC Graphical Browser API: one Browser Tree can hold multiple page roots; a table displays the children of its active table root; sd-browser-add-popup-entry can add dynamic popup submenus with string client data.
- Added diagnostic src/part-filter/ver-04/diagnostics/H871_PF_V04_SINGLE_BROWSER_PAGES_DIAG.lsp.
- Candidate architecture: one visible Graphical Browser, one table, one root per Density pair, page switching via Previous/Next and a dynamic Results Pages submenu, page-local selection path save/restore, and the Browser's unmodified native Apply.
- The diagnostic reuses existing ver-03 page data and hides the ver-03 UICT Results shell while the native Browser is displayed. It does not change ver-03 production source, search logic, mappings, normalization, or ver-02.
- Static validation: 471 lines; balanced parentheses (depth 0, minimum 0); no unterminated strings; all local h871-pf-v04-* calls resolve; native :okButtonLabel "Apply" is present and no :okButtonAction override is supplied.
- Runtime status: not loaded or functionally tested in Modeling 18.1. Horizontal tab UI is not yet implemented in this candidate. Native Apply must be verified by selecting actual Parts in the viewport.


## 2026-11-16 – ver-04 first Modeling 18.1 test and lifecycle recovery

- User confirmed the diagnostic hides the old UICT shell and opens exactly one native Graphical Browser Results window.
- The active ver-03 page's rows appeared in the Browser. The trace copied two page records: CNC-SS400 (8 Parts) and CG-SS400 (2 Parts).
- The user could select rows in the new Browser, but page navigation back to the old UICT window was not available through the attempted interaction.
- A second invocation failed with Browser Tree H871-PF-V04-SINGLE-RESULTS-TREE already exists. The trace stopped after DIAG/PAGES-COPIED, so page switching, selection restoration and native Apply have not yet been tested.
- Root cause: the diagnostic had no successful-run cleanup path for its named Browser/Tree objects. Hiding the Browser and preserving the old UICT shell were not enough to make the diagnostic re-entrant.
- Patched ver-04 to destroy the old Browser before its Tree before rebuilding; Close Results now invokes the same cleanup and restores ver-03 UICT. Added H871_PF_V04_RESTORE_UICT_RESULTS as a recovery command.
- Static check passed: balanced parentheses, no negative nesting, no unterminated strings.
- **Runtime status:** lifecycle patch committed but not yet retested in Creo 18.1. Native Apply and page switching remain unverified. ver-01/ver-02/ver-03 production sources and filter logic were not changed.


## 2026-11-16 – ver-04 persistent return path from UICT Results

- User confirmed the lifecycle patch: ver-04 opens the native Results Browser; Close Results returns to the existing ver-03 UICT Results window. The named Browser/Tree can now be reset and recreated.
- The new trace confirms the Browser Tree contains two page roots and ten Part nodes; the Results Pages popup entries are added; the active root is changed to page 2; one selected row is restored; and the page is marked active. This is evidence for page-root switching during initialization, not yet proof that the user-operated Previous/Next or popup navigation works.
- The trace's separate ver-03 Apply log includes one non-NIL `SELECT-AND-EXECUTE-SUCCESS-CONTEXT` containing an `ELAN::SEL_ITEM`. It is a stronger diagnostic signal but does not prove the user's 3D viewport selection changed.
- Implemented a persistent `Open Native Results` pushbutton in the ver-03 UICT shell. It is installed once in the existing shell grid and calls the ver-04 diagnostic entry point. After Close Results returns to UICT, the user can reopen the native Browser by clicking the button rather than typing the LISP command again.
- Added page navigation request/target trace markers to distinguish button callback execution from initial page activation.
- Static checks passed: balanced parentheses, no negative nesting and no unterminated strings. Source commit: 21ddfb945a40f2361cb09439522387f90f6fac54.
- Runtime verification pending: button creation/placement and callback, repeat close/reopen, Previous/Next and popup switching, and actual viewport Apply. No ver-03 production source, ver-02 baseline or Density filtering logic was changed.

## 2026-11-16 – ver-05 self-contained single Results Browser candidate

- Reaffirmed the user's unchanged product requirement: one Results window only, with ver-02's direct native row selection/Apply and ver-03's multiple Density-pair pages. ver-04 UICT switching and launcher are diagnostic-only and not the final workflow.
- Added `src/part-filter/ver-05/H871_PART_FILTER_VER_05.lsp`.
- Removed dependency on ver-03 UICT globals/page registry. ver-05 owns the Assembly search, Process/Material mapping, page registry, Browser Tree, Graphical Browser, page navigation and selection state.
- Preserved ver-02's recursive Assembly collector, numeric Instance/Base comparison, /1000 normalization and user mapping values. No filter predicate changes were introduced.
- One page root is created per Density pair; same-pair search refreshes that page; new pair adds a page; no-match leaves prior pages intact.
- Uses one named Graphical Browser and one named Browser Tree, with Previous/Next and a dynamic Results Pages popup. The native Apply button is left at its default action; no custom :okButtonAction and no hidden Apply bridge.
- Page-local selected paths are saved/restored when navigating. A successful new search rebuilds the named Browser/Tree from the in-memory page registry; no extra Results window or manual reopen action is intended.
- Static checks: 510 lines; balanced parentheses; no negative nesting; no unterminated strings; 40 local helper definitions; no unresolved local helper calls; no ver-03/UICT globals; exact mappings present; native Apply default retained.
- Runtime status: not loaded or functionally tested in Creo Elements/Direct Modeling 18.1. Native Apply, search lifecycle, page navigation, selection restore and no-match preservation require user test on a disposable model copy.
- Horizontal tab strip remains unimplemented; current same-window page navigation is Previous/Next + Results Pages popup.

### ver-05 refinement – horizontal page buttons in the single Browser

- Replaced the Previous/Next toolbar pair with a dynamic Graphical Browser `:modeMenu` row: one page button per stored Density pair.
- The active page's button name is supplied using `:modeMenuInitialButton`; each page button invokes the same Browser page activation function.
- Select All and Clear Selection remain in the Browser button menu. The Results Pages popup remains as an alternate same-window selector.
- The detailed PTC modeMenu reference is from a later release, so this is static-checked but not yet verified in Modeling 18.1. Do not claim a final tab strip until the user confirms button rendering and switching.



## 2026-11-16 – ver-05 critical table-root isolation fix

- Re-read the latest ver-05 source and compare against the known-good ver-02 Apply architecture and the ver-03 page-local selection requirement.
- Found a critical page-switch defect: h871-pf-v05-activate-page set a new table root but did not clear the previous root. Graphical Browser can retain multiple table roots, so the table could show rows from more than one Density page; Select All and native Apply would no longer be safely page-scoped.
- Updated src/part-filter/ver-05/H871_PART_FILTER_VER_05.lsp: buffer redraw, clear Browser selection, clear all table roots, set only the requested page root, resume redraw, and trace :number-of-table-roots.
- Source commit: c510c7c76243f9ceed5430eee86e68111d183f3a.
- Static checks passed: balanced parentheses/strings; :clear-table-roots present; native :okButtonLabel "Apply" remains default with no :okButtonAction; all Density mappings unchanged.
- PTC 20.6 reference documents the command sequence. Modeling 18.1 runtime compatibility remains unverified.
- Remaining acceptance gaps: horizontal page button strip rendering and callback, root count exactly one after each switch, page-local selection save/restore, same-pair refresh, no-match preservation, Select All/Clear Selection, and actual 3D viewport Apply.


### ver-05 page-switch fail-safe refinement

- Added explicit return checks for :clear-table-roots and :change-table-root. If either operation fails, activation stops rather than risking a mixed-page table and unsafe Apply.
- Wrapped the :number-of-table-roots trace query in ignore-errors because it is diagnostic-only and its Modeling 18.1 availability is not independently verified.
- Latest source commit: 30d679156b879339cdefd1a922649feb4a937bd4.
- Static checks passed; Modeling 18.1 runtime remains pending.


### ver-05 page-caption order correction

- Rechecked the established ver-03 caption convention and found ver-05 had reversed it to MATERIAL-PROCESS.
- Corrected both new-page and same-pair-refresh caption generation to PROCESS-MATERIAL (e.g. CNC-SUS304, CG-SS400).
- Search values and Density mappings are unchanged.
- Source commit: 8a189bb6ec8e44234b5b6607deb8600af3541c0a.


## 2026-11-16 – ver-05 visible page-selector correction

- User reported ver-05 still looked like ver-02, with no multi-page UI and only Close Results.
- Re-read PTC Graphical Browser API documentation and found the UI placement mistake: modeMenu was used for page selectors, while buttonMenu is the visible horizontal button row. modeMenu is mapped to right-click popup entries for compatibility.
- Replaced the page-mode menu builder with a dynamic page-button builder and passed it through :buttonMenu. Each page button calls h871-pf-v05-activate-page. Select All and Clear Selection are appended to the same row.
- Removed the incorrect modeMenu page configuration and the redundant Results Pages popup installer call.
- Source commit: ca85cf158cdb345381f989f46f3e6cadbfe9bdc4.
- Static checks: balanced Lisp, page callback forms present, Select All/Clear Selection retained, native Apply default retained. Modeling 18.1 runtime test pending.


## 2026-11-16 – correction of modeMenu documentation interpretation

- Re-opened the complete PTC Graphical Browser reference and verified the exact parameter descriptions.
- Correct interpretation: modeMenu is a visible horizontal row of toggle buttons directly above buttonMenu. buttonMenu is another visible row above topMenu. Both are also mapped to right-click popup entries for compatibility.
- The earlier claim that modeMenu was popup-only was wrong. Reverted the temporary page-selector move to buttonMenu.
- Restored page navigation to modeMenu and added trace markers UI/MODE-MENU-SPEC, UI/INITIAL-MODE-BUTTON and UI/BROWSER-CREATED.
- Source commit: 7763d35f74850090a9853a059a5294edc27aaa47.
- Actual cause of the missing page buttons is still unknown; require trace and runtime observation.


## 2026-11-16 – Resume ver-03 and correct Apply node resolution

User feedback: the investigation had drifted from the accepted ver-03 UI into ver-05, which continued to resemble ver-02 and did not deliver the intended multi-tab Results interface. User reaffirmed ver-03 as the product direction: one Results window, internal Density-pair tabs, direct selection in each result list, and Apply to Modeling Parts.

Source audit found a mismatch between an earlier log entry and the actual ver-03 LISP: the source still stored raw `sd-create-browsernode` return IDs and passed them directly to `:set-object-selection`. Updated `src/part-filter/ver-03/H871_PART_FILTER_VER_03.lsp` so it resolves the root and each Part node ID through `sd-get-browsernode-struct`, stores only resolved BrowserNode structures, traces the conversion and checks that all selected Parts resolved before continuing.

Commit: `068ee4123b5aadf6cde5bce54321f1ee031ea064`.

Static verification: Lisp parentheses balanced (depth 0; no premature close; no unterminated string). Runtime status: NOT TESTED in Creo Elements/Direct Modeling 18.1. The hidden Browser hand-off is still the unresolved risk; only visible selection of the intended Part(s) in the Modeling viewport proves Apply.


## 2026-11-16 – correction: restore Stage 0 + ver-04 integration direction

The immediately preceding assistant change incorrectly resumed the obsolete UICT ver-03 Apply bridge. User objected that the project had already moved beyond this approach and that the UICT ver-03 path was associated with fatal exception `0xC00000FD`. The source commit `068ee4123b5aadf6cde5bce54321f1ee031ea064` only changed that obsolete bridge and must not be treated as the active candidate or loaded for testing.

Recovered project milestones:
- Stage 0 source `src/part-filter/ver-03-rebuild/H871_PART_FILTER_VER_03_REBUILD.lsp`: user-confirmed native Graphical Browser, direct row selection, Select All and Apply to actual Parts.
- ver-04 `src/part-filter/ver-04/diagnostics/H871_PF_V04_SINGLE_BROWSER_PAGES_DIAG.lsp`: user-confirmed page-root switching and row-selection restoration for `CG-SS400`. Apply trace status was `:SUCCESS`, but prior record does not establish actual viewport selection.
- ver-05 is the single-Browser integration candidate; page-selector UI is not yet confirmed in Modeling 18.1.

Correct next direction: preserve Stage 0 native Browser and Apply, integrate ver-04 page-root/page-selection algorithm into the same visible Browser, then verify page navigation in 18.1. No intermediate-window workflow, UICT Display Table/hidden bridge, Browser Bar docking, extra Browser per search, or host-shell reparenting.



## 2026-11-17 – Repository consolidation on main

- User requested one canonical main branch, all executable test/diagnostic LISP under `src/`, preservation of ver-02/ver-03 source, and retirement of ver-04/ver-05/ver-06/ver-07 implementation code while retaining their engineering lessons.
- Preserved ver-02 and the existing ver-03 UICT source unchanged. Copied the native Browser ver-03 rebuild reference from `rebuild/ver-03-stable-restart` into `src/part-filter/ver-03-rebuild/` without modifying its source text.
- Removed the current-main ver-04 diagnostic LISP and ver-05 candidate LISP/README. No ver-06/ver-07 implementation files were present in the inspected main tree; findings from the available project history and user reports are recorded in `docs/PART_FILTER_EXPERIMENT_HISTORY.md`.
- Rewrote the repository handover/index documents to identify `main` as canonical and distinguish UICT ver-03 from the native Browser ver-03 rebuild.
- All existing executable diagnostic/test LISP files remain under `src/part-filter/`; `tests/` contains written procedures only.
- Important current issue carried forward: user reports the native Browser rebuild opens Results but only Part Name is visible. Four source column definitions do not prove runtime table activation. The rebuild is not marked complete.
- Git history is retained. Experimental branch refs were not deleted by this cleanup; current working source and consolidated knowledge are on `main`.
- Runtime verification: not performed by this repository cleanup.


## 2026-11-18 – ver-03 Part Note: Select All Pages

- Started from the exact ver-03-partnote baseline at main commit 4f84371351c4fdf3f1961873f7870d2a553b2f74; the original source was preserved.
- Added a separate H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES.lsp source with Select All Pages, Clear All Pages and Apply All Pages while retaining page-local controls and Edit Note.
- Resolved the UICT callback unbound-variable error by using a list-form :pushAction with an explicit nil argument and an optional callback parameter. The user confirmed Select All Pages works in Modeling 18.1.
- Runtime status: Select All Pages confirmed; Clear All Pages and Apply All Pages still require independent user verification. Do not treat a trace status as proof of actual 3D selection.
- Exact runtime-confirmed source commit: 415481d0a62a744d3b09cb7b0cc697b623b14716.

## 2026-11-18 – Make Density API multiplier configurable

- Recovered the historical confirmed scale mismatch: Part Properties 1/304 -> API 1000/304000; 2/400 -> 2000/400000.
- Replaced the hard-coded /1000.0 normalization in the main Part Note All Pages source with one top-level setting: (defparameter *h871-pf-v03-density-api-multiplier* 1000.0), so editing the value and reloading the file updates the active setting.
- Filter input values are now multiplied by the setting before comparison with raw API density values. Display values are divided by the same setting.
- Added the active factor and expected raw Instance/Base values to the trace and result report for easier per-machine diagnosis.
- Static Lisp check: balanced parentheses, no premature close, no unterminated string.
- Initial commit: 925248a95f5a4317298491fd8039c07378ac05f8; reload/validation correction: 15240e673769a6dedbbfce33149c1eb383f50ee9.
- Runtime verification of the new configurable setting is pending in Creo Elements/Direct Modeling 18.1.


## 2026-11-18 – H871 native Ribbon integration starter

- Inspected the exact current Part Note All Pages source and confirmed its public command entry is `h871_part_filter_ver_03`; no Part Filter logic was modified.
- Added `src/h871-ribbon/` with an Available Command definition snippet, installation/acceptance procedure, and a PowerShell script that generates a 32×32 BMP icon in the Modeling customization icon folder.
- Chosen first action: call the existing dialog command after the core Lisp file has been loaded. This isolates Ribbon dispatch from automatic Lisp startup loading.
- PTC later-release Integration Kit documentation describes the Available Commands mechanism, action strings, icon lookup and user customization storage. Fluent UI was introduced in Modeling 18.0.
- Static review only. No Modeling 18.1 load, command registration, icon rendering or Ribbon click test has been performed. Automatic startup loading remains deferred.


## 2026-11-18 – H871 Ribbon command and tool confirmed in Modeling 18.1

- User confirmed that the existing Part Filter Lisp source had already been loaded and was working normally.
- User saved the H871 user-defined command through Modeling's Customize / Commands interface.
- The command appeared in the newly created custom command group `H871-TOOL`.
- User then created the Ribbon group/tool in the Modeling UI and confirmed that the Ribbon button is present and works.
- Clicking the Ribbon button successfully launches the existing H871 Part Filter dialog.
- This is direct user runtime confirmation of command registration, Ribbon placement and command dispatch in the target Modeling 18.1 installation.
- Updated `src/h871-ribbon/INSTALL_AND_TEST.md` with a detailed two-stage procedure: register/save the user-defined command first, then place it into a custom Ribbon tab/group.
- Updated `src/h871-ribbon/README.md` and project status to remove the obsolete "runtime test pending" statement.
- Scope remains unchanged: the Ribbon button calls the existing Lisp dialog; the Lisp source must already be loaded in the current session. Automatic startup loading and multi-workstation deployment are future work.
- No Part Filter Lisp source was modified for this Ribbon documentation update.


## 2026-11-18 – H871 portable installer release 0.1

- Inspected canonical main branch at 0b576ff8bb1f5c7f22b8bdaff0f8065095a6c5eb before implementation.
- Added a Windows PowerShell installer under src/h871-ribbon/portable/.
- Installer copies the canonical Part Note / All Pages Lisp source and Available Command reference, calls the existing icon generator for a user-selected Modeling customization directory, and writes a LOAD instruction file with the resolved install path.
- Existing destinations stop installation by default. Explicit -Force backs up existing files into a timestamped folder before replacement.
- Deliberately does not modify user_avail_cmds.cmd, sd_avail_cmds.cmd, Ribbon customization or startup files. Command registration and Ribbon placement remain manual in Modeling 18.1 because cross-machine import/export behavior has not been verified for this version.
- Added portable installation guide and scope/acceptance checklist. No Part Filter Lisp core was modified.
- Verification boundary: repository content and installer logic reviewed; Windows PowerShell execution and second-workstation Modeling 18.1 runtime test remain pending. Do not describe this as a one-click Ribbon installer yet.


## 2026-11-23 – Part Filter Filter All extension

- Re-fetched the canonical `main` source and confirmed its blob SHA `013ed4d5d4db751a0753b1f2d7cbfd489a69ff0e` before editing. The canonical Part Note / All Pages file was not modified.
- Created a separate Filter All source derived from that baseline. The two selectors now include an `ALL` option using the reserved numeric sentinel `-1`; existing process/material codes and defaults are preserved.
- Added Cartesian pair expansion for the selected dimensions and a single recursive assembly traversal that assigns each Part to its exact mapped Density Instance + Density Base pair. This avoids rescanning the full assembly for each of up to 36 pairs.
- Only non-empty pair buckets create or refresh Results tabs. Pair order follows the existing convention table. Existing tabs are left unchanged for pairs with no match.
- Static checks: balanced parentheses, no negative nesting, no unterminated strings, no duplicate DEFUN names; 4 selector combination cases checked (ALL/SUS304 = 4 pairs, CNC/ALL = 9, ALL/ALL = 36, KH/SS400 = 1).
- Not tested in Creo Elements/Direct Modeling 18.1. Runtime acceptance is required for dialog range handling, 1/36-page UI behavior, page refresh, row selection, Apply, Edit Note and cross-page controls.


## 2026-11-23 – Filter All default selection

- Changed the default Machining Process and Material selections to `ALL` (`-1`) in the Filter All extension. Updated their display-only code defaults to `-1` as well, so the dialog starts with both selectors visibly and internally aligned to ALL.
- Existing individual choices and the single-pair filtering path are unchanged. Canonical Part Note / All Pages baseline remains untouched.
- Static source check only; user previously confirmed the Filter All feature runs successfully. Verify the initial dialog display once after loading this update in Modeling 18.1.


## 2026-11-23 – Filter All user runtime acceptance and default follow-up

- User explicitly reported that the Filter All implementation runs perfectly in Creo Elements/Direct Modeling 18.1 (“Rất tốt. chạy hoàn hảo”). This is direct user runtime confirmation of the feature, superseding the earlier pending-runtime notes written before the test.
- Accepted source remains the separate derivative: `src/part-filter/ver-03/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL.lsp`.
- The canonical `H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES.lsp` remains unchanged. Keep the derivative separate to protect the known-good baseline.
- The subsequent commit `9fefe722e7ddfb9a2e09db64cd45b417dcd7cd1f` changed four dialog defaults to `-1`: selected Process, Process display code, selected Material and Material display code. This makes the initial intended state ALL + ALL while retaining the individual selector options and their numeric mappings.
- Static verification of the default revision passed: all four defaults are `-1`; parentheses are balanced; no negative nesting or unterminated string was found. The user's earlier runtime acceptance confirms the Filter All feature, but does not by itself prove the latest dialog's initial ALL + ALL display. Verify that small UI detail after reloading the latest source.
- Future changes should preserve the exact Density Instance AND Density Base matching rule, the one-pass assembly bucketing approach, the non-empty-pair-only result tabs, and the single-pair route through the established original filter function.


## 2026-11-25 – Refresh Results when filtering a new Assembly

- User reported that after filtering a different Assembly, old Results tabs remained visible. The Filter All collector updated only the pages corresponding to populated pairs in the new Assembly; pages for pairs absent from the new Assembly were retained and caused confusion.
- Confirmed source cause: `h871-pf-v03-run-filter-all` reused `*h871-pf-v03-pages*` and refreshed/created only populated pairs; the no-match branch explicitly kept existing tabs unchanged. The single-pair path also refreshed one existing pair without clearing other pages.
- Implemented `h871-pf-v03-reset-results-pages` in the Filter All derivative. It destroys the old tab control (and child page controls), destroys each previous page's logical table, then clears the page registry and current-page pointer.
- Both Filter All and single-pair filter paths now call the reset only after the current Assembly scan and report generation complete. They then recreate the Results shell/tab control and add only pages with Parts from the current Assembly.
- No-match behavior changed intentionally: all previous Results pages are removed and the current run leaves an empty Results window. This avoids stale rows even when the new Assembly has no matching Parts.
- Preserved Density mapping, `-1` ALL sentinel expansion, exact Density Instance AND Density Base predicate, one-pass pair grouping, Part Note storage, row selection and Apply callbacks. The canonical Part Note / All Pages baseline was not modified.
- Cleanup APIs `sd-destroy-control` and `sd-destroy-logical-table` are documented in later PTC Integration Kit references. The implementation checks `fboundp` before calling them and verifies that the tab control is gone; exact Modeling 18.1 runtime behavior still requires user acceptance.
- Static checks are recorded separately from runtime acceptance. Do not claim the new reset behavior works in Modeling 18.1 until the user tests it.

## 2026-11-25 – Correct Results cleanup after closing the window

**User-reported error:** After filtering, closing the Results window, and filtering a new Assembly, Creo reported: `H871: The previous Results tab control still exists. Filter was stopped.`

**Source diagnosis:**
- `h871-pf-v03-create-shell` creates a persistent named Dialog Shell and its child Grid/Tab Control.
- The Dialog Shell's `:closeAction` is `sd-hide-dialog-shell`; the window's close button therefore hides the shell rather than destroying it.
- The previous reset attempted to destroy only the child Tab Control and then used `sd-control-p` as a post-destroy assertion. This lifecycle strategy was too narrow for the parent-owned UI tree and caused the reset to stop.

**Correction:**
- `h871-pf-v03-reset-results-pages` now destroys the parent Results Dialog Shell using `sd-destroy-dialog-shell`, which removes the window and its child controls together.
- The previous per-page Logical Tables are still explicitly destroyed after the UI shell is removed.
- If an orphaned Tab Control remains from a partial/older UI creation, the helper tries `sd-destroy-control` as a fallback.
- Removed the old post-destroy check that generated the reported “tab control still exists” error.
- Assembly scan/report still completes before any destructive cleanup starts. Density matching, Filter All grouping, single-pair filtering, Part Note data and Apply callbacks are not intentionally changed.

**Verification:** Balanced parentheses and string checks passed on the updated LISP source. This is static verification only. The target Modeling 18.1 runtime behavior of `sd-destroy-dialog-shell` and `sd-destroy-logical-table` must be tested by the user.


## 2026-11-25 – Filter All Results lifecycle runtime-confirmed

- User tested the latest Filter All derivative in Creo Elements/Direct Modeling 18.1 and confirmed: “Đã hoạt động tốt”.
- This confirms the previously corrected Results reset lifecycle in the user's actual 18.1 installation, including the scenario that previously failed after the Results window was closed/hidden.
- The active reset destroys the parent Results Dialog Shell (thereby removing its child Grid/Tab controls), explicitly destroys old per-page Logical Tables, and then allows the current Filter run to rebuild its populated result pages.
- The reset is invoked only after the current Assembly scan/report has completed; do not move destructive cleanup ahead of collection.
- Verification classification: user-confirmed runtime success in Modeling 18.1. This supersedes the runtime-pending status recorded immediately after the source correction.
- Preserve the canonical `src/part-filter/ver-03/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES.lsp`; continue development only in the separate `H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL.lsp` derivative unless explicitly instructed otherwise.


## 2026-12-16 – Mass Calculator V1.1 shared Central Database integration

- Inspected official Mass Calculator V1.0 and preserved it unchanged as rollback.
- Created V1.1 derivative at `src/part-mass-calculator/release/H871_PART_MASS_CALCULATOR_V1_1_CENTRAL_DATABASE.lsp`.
- V1.1 calls the shared Engine's silent RELOAD before Assembly calculation and Results Browser refresh.
- Process/Material names and active classification come from Engine APIs; exact pairs must exist in generated active combinations.
- Approved physical density, status, source and reference come from Central CSV. Only APPROVED positive active densities with USER/REFERENCE provenance are used.
- PENDING materials remain classified but yield DENSITY_MISSING and no automatic mass.
- Legacy PMC density LISP DB is preserved but disconnected from V1.1; legacy setup/check dialogs are redirected to shared CSV and local Stage 08 write action is disabled.
- Other/manual mass DB and existing calculation, Results Browser, Part Note and CSV Export source sections are preserved.
- Static scan: balanced parentheses (0 unmatched), no unterminated strings. Target Modeling 18.1 runtime remains pending.
- Runtime test plan: `src/part-mass-calculator/release/V1_1_CENTRAL_DATABASE_TEST_PLAN.md`.


## 2026-12-16 – PMC V1.2 local storage source prepared

- Based on V1.1 Central Database integration; V1.0/V1.1 preserved as rollback sources.
- Captures the loaded LISP directory using `*load-truename*` during LOAD. Missing load location fails explicitly; no Home-directory fallback.
- Main reports and default CSV path to the calculator folder. Other DB, Other report and CLEAR backup path to `OTHER MASS DATA/`.
- Added V1.2 runtime test plan. Static review completed; Windows directory creation and Modeling 18.1 runtime acceptance remain pending.

## 2026-12-16 – PMC V1.2 self-initializing Other database

- Inspected V1.1 and V1.2 local-storage derivative. Confirmed both treated a missing Other DB as a fatal dependency in `h871-pmc-s05-read-db`; Stage 06 and Results Refresh both abort on that returned error.
- Created a new V1.2 release derivative from V1.1 at `src/part-mass-calculator/release/H871_PART_MASS_CALCULATOR_V1_2_CENTRAL_DATABASE_SELF_INITIALIZING.lsp`.
- The shared Other DB read function now creates a valid empty DB only when the file is absent, then loads and validates it. Existing data is not overwritten. Existing invalid row structures return an error and are not auto-reset.
- Because Stage 06 and Results Browser refresh both call this function, both paths receive the same missing-file recovery.
- Kept the established Windows user Home directory storage. No default data-path relocation is included in this release.
- V1.0/V1.1 and the earlier local-storage experiment are preserved.
- Added `V1_2_SELF_INITIALIZING_OTHER_DATABASE_TEST_PLAN.md`. Static source verification completed; runtime acceptance remains pending.


## 2026-12-16 – PMC V1.2 shared Central Database table synchronization confirmed

- User tested the selected `H871_PART_MASS_CALCULATOR_V1_2_CENTRAL_DATABASE_SELF_INITIALIZING.lsp` in Creo Elements/Direct Modeling 18.1 and confirmed that the Mass Calculator table updates according to the shared Central Database CSV.
- Recorded as E5 user-confirmed runtime PASS for table synchronization in the tested installation.
- This is the runtime confirmation that PMC V1.2 is consuming the same shared Process/Material master data as Part Filter; no separate PMC Process/Material master catalog should be introduced.
- Previously confirmed V1.2 workflows remain: missing Other DB auto-initialization, Results Browser refresh, Other ADD/LIST, Other row inclusion in Results Browser totals, and Other mass inclusion in Stage 06.
- Other/manual mass remains a separate Home-directory data store; it is not part of the Central CSV.
- V1.0/V1.1 rollback sources and Part Filter baselines remain unchanged.
- Remaining validation: controlled valid CSV change on a disposable copy, invalid/missing CSV fail-closed regression, representative approved-material coverage, and Assembly/database/Volume edge cases.
- No LISP source change was required for this user-reported acceptance result; this commit updates documentation/evidence only.


## 2026-12-21 – Quick Command V0.2 cross-tool review and native wrapper update

- Reviewed the current `main` handover, audit standard, lessons, technical decisions, known issues, API register, platform skill references and the current Part Filter, Part Mass Calculator, Central Database, Volume Export and Ribbon sources.
- Reconfirmed reusable 18.1 patterns: public Modeling commands use `SD-DEFDIALOG`; string inputs use `:value-type :string`; dialogs use `:start-variable` / `:ok-action` / `SD-RETURN-FROM-OK-ACTION`; visible feedback uses `SD-DISPLAY-MESSAGE` / `SD-DISPLAY-ERROR`.
- Identified and corrected the previous V0.2 design gap: `DEFUN` functions alone did not expose a public Modeling command. The earlier instruction to type Lisp forms into User Input Line was incorrect and is withdrawn.
- Updated `src/quick-command/H871_QUICK_COMMAND_CORE_V02.lsp` with public command `H871_QUICK_COMMAND`, a string query dialog, exact name/alias dispatch, prefix/empty suggestions, visible feedback and a harmless `HQC` self-test.
- Hardened same-name replacement to preserve the order of surviving registry entries and added a run-time check that the registered action remains bound.
- Static scan: 220 lines, 14 DEFUNs, one SD-DEFDIALOG, balanced parentheses, no unterminated strings, no duplicate DEFUN names.
- Evidence is E2 only. Modeling 18.1 load, public command invocation, dialog interaction and self-test remain pending.
- Updated Quick Command README/plan and project AI handover, lessons, API register, technical decisions and known issues. V0.1 remains unchanged.


## 2026-12-21 – Quick Command V0.2 first Modeling 18.1 runtime confirmation

- User loaded `H871_QUICK_COMMAND_CORE_V02.lsp` and invoked the public command `H871_QUICK_COMMAND`.
- Entering alias `HQC` and confirming displayed the exact expected message: `H871 Quick Command V0.2 self-test PASS: native command wrapper reached the registered Lisp action.`
- Entering prefix `H` and confirming displayed one suggestion: `H871-QC-SELFTEST | DIAGNOSTIC | Internal test command; displays a visible confirmation message`.
- These are direct user-reported runtime results: E5 for source load/public wrapper/dialog/OK action/self-test dispatch and prefix-suggestion display.
- Prefix query did not execute the diagnostic action; no execution side-effect was reported.
- Empty query, unknown query, registry integrity, same-name replacement, invalid action rejection, cancel/reopen/repeated invocation, and model selection/geometry non-interference remain untested.
- Next: test empty query and an unknown query; verify both display feedback/suggestions without executing any action. Then proceed to registry integrity tests.


### 2026-12-21 – Quick Command V0.2 empty and unknown query tests

- User-confirmed in Creo Elements/Direct Modeling 18.1 (E5): submitting an empty query displays the registered command list, currently `H871-QC-SELFTEST | DIAGNOSTIC | Internal test command; displays a visible confirmation message`.
- User-confirmed in Creo Elements/Direct Modeling 18.1 (E5): submitting `ZZZ_NOT_A_COMMAND` displays `H871 Quick Command: no matches for 'ZZZ_NOT_A_COMMAND'.`
- Together with the earlier E5 exact alias `HQC` self-test and prefix `H` suggestion, the basic query-routing matrix (exact alias, prefix, empty, unknown) is user-confirmed.
- No action execution was reported for prefix, empty or unknown queries.
- Registry integrity and UI robustness tests remain pending; do not yet integrate production H871 actions.


## 2026-12-21 – H871 Quick Command V0.3 Command Finder candidate

- Studied the user's File Tab screenshot and PTC UI documentation. Search for Command is distinct from Settings and Recent Files: users enter a command name, select a result, and start the command.
- Search-match details in secondary guide material are inconsistent (command-name wildcard matching versus command-description matching). V0.3 therefore uses provisional case-insensitive substring matching on command names and H871 aliases only; exact parity must be checked in the user's Modeling 18.1 installation.
- Created src/quick-command/H871_QUICK_COMMAND_CORE_V03.lsp as a separate candidate. V0.2 is unchanged.
- V0.3 adds an independent registry, substring search, dynamically updated selectable result range, metadata labels, and a harmless self-test action.
- Added a catalog-only registration path for PTC-native Action Routines / UDCs. Such entries are searchable but blocked from execution until their exact Modeling 18.1 dispatch path is verified.
- PTC Integration Kit docs for later releases show sd-call-cmds is scoped to Action Routine calls inside a User Action and cannot launch interactive nested actions. Later Dialog Generator docs show :after-input, :range and sd-set-range for dynamic result choices. These are research references, not proof of Modeling 18.1 compatibility.
- Only H871-QC-V03-SELFTEST is registered. No production H871 catalog or complete PTC native command list has been imported.
- Static check: 215 lines, 10 DEFUNs, one SD-DEFDIALOG; balanced parentheses, no negative depth, no unterminated strings, no duplicate DEFUN names. Evidence E2 only.
- Next: user loads V0.3 in Modeling 18.1 and verifies dialog, dynamic range, selection, safe self-test, lowercase query, no-match behavior and cancel/reopen stability. Do not enable native PTC dispatch or claim complete catalog coverage yet.


## 2026-12-21 – V0.3 first Modeling 18.1 runtime confirmation

- User reported the exact V0.3 safe self-test PASS message twice, confirming the selectable-result dispatch path reaches the registered H871 Lisp action.
- User also reported "H871 QC V0.3: no command selected." for a no-selection case. The guard correctly did not dispatch an action.
- User closed and reopened; no error occurred.
- Evidence: E5 user-confirmed for selected-result safe dispatch (two runs), no-selection guard and reopen stability.
- Still pending: lowercase substring search, visible no-match range for an unknown query, explicit Cancel, and explicit confirmation that model selection/geometry remains unchanged.
- PTC-native Action Routine / UDC dispatch remains blocked. Do not import production actions until remaining UI/registry verification is complete.


## 2026-12-21 – V0.3 lowercase search and unknown-query runtime confirmation

- User reported that lowercase query `selftest` returns the matching command in Creo Elements/Direct Modeling 18.1. This confirms the case-insensitive search path (E5).
- User reported the unknown-query / Not Found test result. Record no-match behavior as E5 user-confirmed; no exact message text is reproduced here, so none is fabricated.
- Together with the earlier V0.3 runtime evidence, safe selected-result dispatch (twice), lowercase search, unknown-query no-match, no-selection guard and close/reopen stability are now user-confirmed.
- Remaining acceptance checks: explicit Cancel, model selection/geometry non-interference, and registry integrity (duplicate name/alias rejection, invalid/unbound action rejection, same-name replacement ordering).
- PTC-native Action Routine / UDC dispatch remains blocked. Do not integrate production H871 commands until the remaining checks pass.
- Documentation-only update; V0.2 and V0.3 LISP sources are unchanged.


## 2026-12-21 – V0.3 registry source review

- Inspected the current V0.3 registration and catalog-only registration functions after recording the user-confirmed search tests.
- E1 finding: proposed aliases are checked against the existing registry, but not against earlier aliases in the same incoming list after normalization. This permits duplicate aliases within a single new entry.
- Confirmed that V0.3 does not implement same-name replacement; duplicate keys are rejected. Replacement-order testing is therefore not applicable to this version.
- No LISP source was changed. Record the issue as KI-021 and prepare an isolated follow-up source candidate to validate alias uniqueness within each registration list in both registration functions.
- Preserve the currently user-tested V0.3 source. Do not add production commands until the validation gap is corrected and tested.


## 2026-12-21 – Quick Command V0.3.1 isolated registry-validation candidate

- Preserved the user-tested V0.3 source unchanged.
- Created `src/quick-command/H871_QUICK_COMMAND_CORE_V031.lsp` as an isolated candidate with a separate registry/function namespace and public command `H871_QUICK_COMMAND_V031`.
- Added intra-request duplicate-alias detection to both H871 Lisp registration and catalog-only registration paths. Alias comparisons use normalized uppercase values and a local `seen-aliases` list.
- Static scan: 222 lines, 10 DEFUNs, one SD-DEFDIALOG; balanced parentheses, no unterminated strings, no duplicate DEFUN names; both registration paths contain the duplicate-alias guard; no stale V0.3 function namespace references.
- Added `src/quick-command/V031_TEST_PLAN.md`.
- Evidence: E2 static check PASS only. No Modeling 18.1 LOAD or runtime test has been performed.
- Do not replace V0.3 or integrate production commands until the isolated candidate passes the V031 test plan.


## 2026-12-21 – Quick Command V0.3.2 registry-validation candidate

- Reviewed the V0.3.1 source before proceeding. Found its command names contained an inconsistent `V0311` suffix while the test plan documented `V031`; V0.3.1 was not user-tested. Kept that source unchanged for audit and created a new isolated V0.3.2 candidate.
- Added `src/quick-command/H871_QUICK_COMMAND_CORE_V032.lsp`, with independent V0.3.2 registry/function namespace and public command `H871_QUICK_COMMAND_V032`.
- Extracted a non-mutating alias validator used by both normal H871 registration and catalog-only registration. It rejects empty aliases, alias/name equality, duplicates within one request after uppercase normalization, and collisions against the existing registry.
- Added a safe selectable diagnostic `H871-QC-V032-SELFTEST` (aliases `HQC32`, `QC-V032`). It checks duplicate-alias validation for both registration categories, existing-alias collision, undefined action rejection, and registry snapshot preservation. It does not mutate the registry or model.
- Static scan: 253 lines, 13 DEFUNs, one SD-DEFDIALOG; balanced parentheses (depth 0, minimum 0), no unterminated strings, no duplicate DEFUN names, correct command identifiers, shared validator used in both registration paths, no EVAL or HANDLER-CASE.
- Added `src/quick-command/V032_TEST_PLAN.md`.
- Evidence: E2 static check PASS only. Modeling 18.1 LOAD/runtime tests remain pending.
- Preserve V0.2 and user-tested V0.3 unchanged. Do not enable PTC-native dispatch or add production H871 commands until V0.3.2 runtime checks are user-confirmed.


## 2026-12-21 – Quick Command V0.3.2 registry self-test confirmed in Modeling 18.1

- User ran the V0.3.2 safe diagnostic in the target application and reported the exact expected PASS message: `H871 Quick Command V0.3.2 self-test PASS: duplicate-alias, catalog-only, collision, invalid-action and registry-preservation checks passed.`
- Record E5 user-confirmed runtime PASS for the diagnostic's duplicate-alias validation across both registration categories, existing-alias collision check, undefined-action predicate and registry snapshot preservation.
- This is evidence for the safe diagnostic and its underlying validation checks, not blanket acceptance of all registration error paths or the full Quick Command UI.
- Remaining: explicit Cancel, close/reopen stability, unknown-query/no-match and explicit model selection/geometry non-interference.
- PTC-native Action Routine / UDC dispatch remains disabled. Do not add production H871 catalog entries until remaining acceptance checks pass.


## 2026-12-21 – Quick Command V0.3.2 Cancel runtime check

- User-tested in Creo Elements/Direct Modeling 18.1.
- Result: pressing Cancel closes the dialog normally; no additional message or error appears.
- Assessment: E5 user-confirmed PASS for Cancel closure and absence of visible action output/error.
- The result does not claim model selection/geometry non-interference.
- Next isolated check: close and reopen `H871_QUICK_COMMAND_V032` and verify normal dialog creation.


## 2026-12-21 – Quick Command V0.3.2 close/reopen PASS

- User-confirmed in Creo Elements/Direct Modeling 18.1: after closing the V0.3.2 dialog, invoking `H871_QUICK_COMMAND_V032` again reopened the dialog successfully.
- Assessment: E5 PASS for the tested close/reopen path.
- Remaining checks: unknown-query/no-match behavior and explicit model selection/geometry non-interference.
- Next: test an unknown query and confirm no-match feedback without dispatch.


## 2026-12-21 – Quick Command V0.3.2 unknown-query PASS

- User supplied screenshot from Creo Elements/Direct Modeling 18.1.
- Search query: `NOT_EXIST_987` (unknown token).
- Matching commands: `No match`.
- Exact message: `H871 QC V0.3.2: no command selected.`
- Assessment: E5 PASS for unknown-query/no-selection guard behavior; no command result was selected.
- Remaining check: explicit model selection/geometry non-interference.
