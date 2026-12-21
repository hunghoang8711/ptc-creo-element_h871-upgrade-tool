# Current authoritative handover – 2026-12-05

> This consolidated status supersedes earlier "Current next step" and pending-test statements later in this historical document where newer user-confirmed evidence exists. Historical entries are retained for provenance. For the mandatory session start and exact next actions, see [docs/AI_START_HERE.md](docs/AI_START_HERE.md).

## Current Mass Calculator acceptance snapshot

- Stage 02: 100 mm cube confirms Volume = 1,000,000 mm³.
- Stage 04: runtime PASS; 530 objects visited, 365 Part occurrences, 22 mapped, 343 unmapped, 0 Volume failures.
- Stage 05: ADD/LIST/EDIT/DELETE and persistence after Lisp reload runtime PASS. CLEAR has backup + read-back hardening but runtime remains pending. Existing `kep-dien` row (qty 2 × 0.5 kg = 1.0 kg) must be protected/restored during CLEAR testing.
- Stage 07: post-Stage08 read-only audit runtime PASS; metadata VALID, 4 active approved numeric densities, 5 pending NIL, 0 inactive.
- Stage 08: user-confirmed runtime PASS; approved A6061=2700, SUS201=7930, SUS304=7930, SS400=7850 kg/m³; local DB backup created.
- Stage 06: non-zero runtime PASS on the tested Assembly: 22 mapped occurrences = 98.637296 kg; Other = 1.000000 kg; total = 99.637296 kg; density missing 0; unmapped 343; Volume failures 0; status INCOMPLETE.
- Stage 06 report audit: all 22 mapped rows are SS400 at 7850 kg/m³. Independent recalculation gives CAD subtotal 98.637295661 kg; `basse` = 41.725183011230214 kg. Other + CAD = 99.637295661 kg. Report inspection and independent arithmetic verification PASS.
- The 343 unmapped occurrences correctly keep the overall status INCOMPLETE. Only SS400 has been exercised by the non-zero report; A6061/SUS201/SUS304 coverage remains open. POM/Bakelit/MC/MIKA/PU remain NIL pending exact grade/product-form identification.

**Next action:** test Stage 05 CLEAR in Modeling 18.1 with the automatic backup verified and a restoration plan for `kep-dien`; then continue broader material/Assembly acceptance. Do not claim the entire Mass Calculator product is complete.

## Current engineering evidence and change-control standard

Follow [docs/ENGINEERING_PROJECT_AUDIT_STANDARD.md](docs/ENGINEERING_PROJECT_AUDIT_STANDARD.md). In particular, distinguish proposals, source inspection, static checks, loaded source, runtime tests, user-confirmed results, and independent verification. Never promote a result beyond its actual evidence.

---

# H871 Upgrade Tools – Project Context

**Last consolidated:** 2026-11-25  
**Target application:** PTC Creo Elements/Direct Modeling 18.1  
**Canonical branch:** `main`  
**Repository:** `hunghoang8711/ptc-creo-element_h871-upgrade-tool`

## 1. Project purpose

Build reliable, reusable LISP tools for Creo Elements/Direct Modeling 18.1. This repository is both source control and the durable engineering knowledge base. New chats must use the documented API evidence and prior failure history instead of repeating experiments.

## 2. Canonical Part Filter source

| Source | Role | Preservation rule |
|---|---|---|
| `src/part-filter/ver-02/H871_PART_FILTER_VER_02.lsp` | Mapped Process/Material filter; native Graphical Browser selection and Apply baseline | Keep unchanged |
| `src/part-filter/ver-03/H871_PART_FILTER_VER_03.lsp` | UICT/internal-tab implementation reference | Keep unchanged; do not assume hidden Apply bridge works |
| `src/part-filter/ver-03/H871_PART_FILTER_VER_03_PARTNOTE.lsp` | Part Note baseline with page-local selection and Edit Note | Preserve unchanged |
| `src/part-filter/ver-03/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES.lsp` | Part Note extension with Select All Pages / Clear All Pages / Apply All Pages; Select All Pages confirmed in Modeling 18.1 on 2026-11-18 | Current tested extension; Clear All Pages and Apply All Pages still require independent runtime verification |
| `src/part-filter/ver-03/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL.lsp` | Separate Filter All extension with full Results replacement on each Filter run | Filter All and Results reset/lifecycle are user-confirmed in Modeling 18.1 on 2026-11-25; preserve as a separate derivative |
| `src/part-filter/ver-03-rebuild/H871_PART_FILTER_VER_03_REBUILD.lsp` | Stage 0 native Graphical Browser rebuild derived from ver-02 | Keep as a reference candidate; latest user test reports only Part Name visible |
| `src/part-filter/ver-01/` | Earlier numeric filter baseline | Preserve |

The ver-03 UICT source and the ver-03 native Browser rebuild are different implementation paths. Do not conflate their runtime results or Apply behavior.

## 3. Current runtime status (2026-11-18)

- User reports that the current native Browser rebuild opens the Results window.
- The Results window displays only the Part Name column. Density Instance, Density Base and Assembly Path are not visible.
- The source contains four custom column definitions, but source presence is not proof that the custom table is active or rendered.
- The most recent change to table activation order did not improve the runtime result.
- The native Browser rebuild remains **not complete**. Do not make further speculative lifecycle-order changes. First add targeted runtime diagnostics for actual Browser mode, active table, table roots and table-definition/activation return values, and inspect the entire Results window including horizontal scroll state.
- Separately, the ver-03 Part Note UICT extension includes cross-page Select All / Clear All / Apply All. The user confirmed Select All Pages works in Modeling 18.1 on source revision 415481d0a62a744d3b09cb7b0cc697b623b14716. Clear All Pages and Apply All Pages remain pending separate runtime verification.
- Density API scaling is now configurable in the main Part Note All Pages source via `*h871-pf-v03-density-api-multiplier*` (a `defparameter`, re-applied whenever the LISP file is loaded) (default 1000.0). The new conversion code is static-checked but its runtime behavior has not yet been tested in Creo 18.1.
- Filter All extension is a separate source file. It adds ALL to both selectors, expands selected dimensions into existing process/material convention pairs, traverses the assembly once, and creates pages only for populated pairs. User-confirmed runtime success in Modeling 18.1.
- Row selection, Select All, Clear Selection and native Apply must be regression-tested after any change. Do not assume they still work merely because Results opens.

## 4. Filter mapping and invariant

The filter uses an exact Density Instance AND Density Base pair.

Machining Process → Density Instance:
- CNC=1, KH=2, CG=3, COVER=4.

Material convention → Density Base:
- A6061=6061, SUS201=201, SUS304=304, SS400=400,
- POM=10, Bakelit=20, MC=30, MIKA=40, PU=50.

Historical tested API values were 1000 times the Part Properties values:
- UI 1/304 ↔ API 1000/304000.
- UI 2/400 ↔ API 2000/400000.
- The Part Note All Pages source now uses `*h871-pf-v03-density-api-multiplier*` (a `defparameter`, re-applied whenever the LISP file is loaded) (default 1000.0): multiply filter inputs before comparing with raw API values, and divide only when displaying them. Set to 1.0 on a workstation where API values match Part Properties directly.

These labels are user-defined mappings; the Material selector does not read the Part's actual Material property. Never replace numeric filter inputs with labels such as CNC-SUS304. Never weaken the AND predicate or invent a missing Density Instance value.

Filter All selector sentinel: `-1` is reserved only for the dialog's `ALL` option and is not a valid Density code. `ALL + one specific value` expands only that dimension; `ALL + ALL` expands the 4×9 = 36 mapped combinations. The collector still requires exact Density Instance AND Density Base matches; pairs without Parts do not create result pages.

## 5. Product requirement

The intended product is one separate Results window with internal pages/tabs for unique Density pairs. Each page must show only its matching Parts, preserve page-local selection where feasible, and support direct row selection, Select All, Clear Selection and Apply. Native Apply must transfer only selected Parts to the actual Modeling selection.

Do not create one Browser per query, dock result windows in the Creo Browser Bar, use a hidden Browser bridge, or reparent the Browser into a custom host shell without a separately proven 18.1 API path.

## 6. Lessons and experiment history

Read [Part Filter Experiment History](docs/PART_FILTER_EXPERIMENT_HISTORY.md) for consolidated ver-04 through ver-07 findings, exact reported errors, failed architectures, lifecycle lessons and the mandatory next workflow.

Read [Engineering Knowledge Base](docs/ENGINEERING_KNOWLEDGE_BASE.md), [API Verification Register](docs/API_VERIFICATION_REGISTER.md), [Known Issues](docs/KNOWN_ISSUES.md), [Lessons Learned](docs/LESSONS_LEARNED.md) and [Technical Decisions](docs/TECHNICAL_DECISIONS.md) before changing source.

## 7. API evidence discipline

- User-confirmed Modeling 18.1 behavior, source-observed behavior, later-release documentation and unverified proposals are separate evidence classes.
- PTC 20.6/20.7/20.8 documentation is not proof of 18.1 compatibility.
- Preserve exact tested API call patterns from ver-02.
- Do not assume `HANDLER-CASE` or `SEL_ITEM-P` exists; both were reported undefined.
- `sd-browser-set-status-text` requires `:value`.
- A BrowserNode creation symbol such as `#:NODE241` is not a BrowserNode structure. Resolve it before calling a BrowserNode-typed API, then verify actual viewport selection.
- A trace status or non-NIL return is not proof of Apply.

## 8. Repository workflow

- Work directly on `main`.
- Preserve ver-02 and ver-03 LISP source byte-for-byte unless explicitly authorized.
- Keep all executable LISP and test/diagnostic code under `src/`; keep written test plans under `tests/`.
- Do not keep rejected experimental versions as permanent code folders. Consolidate their reusable lessons in the experiment history.
- Before editing, inspect current `main` source and related docs.
- Make one isolated change at a time and record exact evidence.
- Static-check source before asking for runtime tests.
- Use a disposable model copy for risky tests; never use the original/customer model.
- Never claim a feature is complete until the user confirms it in Modeling 18.1.

## 9. Other Creo knowledge

The reusable skill package at `skills/creo-elements-direct-modeling/` preserves recovered knowledge beyond Part Filter, including Annotation sheet/frame macros, BOM layout customization, drawing arrangement, platform/language boundaries and debugging workflow. Do not copy confidential user-provided source dumps into this public repository; preserve technical summaries and provenance only.


## 10. H871 Ribbon integration (2026-11-18)

A first-phase native Ribbon integration package is available under `src/h871-ribbon/`.

### Confirmed Modeling 18.1 runtime state

The user has completed and confirmed the end-to-end UI workflow:

- The existing Part Filter Lisp source is loaded and works normally.
- The H871 user-defined command is saved in Modeling's Customize / Commands interface.
- The command appears in the custom command group `H871-TOOL`.
- The user created a custom Ribbon group/tool and placed the H871 command on it.
- The Ribbon button is visible and clicking it successfully opens the existing H871 Part Filter dialog.

This is user-confirmed runtime behavior in the target application, not merely a source-level or later-release documentation claim.

### Command configuration

- Existing dialog entry point: `H871_PART_FILTER_VER_03`.
- Available Command application: `SolidDesigner`.
- User-defined command: `H871 Part Filter - All Pages`.
- Display title: `H871 Part Filter`.
- User's Customize command group: `H871-TOOL`.
- Icon resource: `H871/part_filter`, generated as a 32×32 BMP by `src/h871-ribbon/tools/Generate-H871Icon.ps1`.
- The Ribbon wrapper calls the existing dialog; no Part Filter Lisp core rewrite was required.

### Installation and lifecycle boundary

- Follow `src/h871-ribbon/INSTALL_AND_TEST.md` for the detailed procedure.
- The process has two distinct UI stages: (1) save/register the user-defined command in Customize / Commands, then (2) create/select a Ribbon tab/group and add the saved command to it.
- The current workflow requires the Lisp source to have been loaded in the active Modeling session before clicking the Ribbon button.
- Automatic startup loading and multi-workstation deployment are not implemented yet.
- Successful Ribbon dispatch does not prove every Part Filter function. Regression-test Search, selection, Apply, Edit Note and cross-page controls separately after changes to the Lisp core.
- Preserve factory and existing user customization files. Never overwrite `sd_avail_cmds.cmd`, an existing `user_avail_cmds.cmd`, or unrelated Ribbon customization files.


### Portable installer – release 0.1 (2026-11-18)

- Installer: src/h871-ribbon/portable/Install-H871.ps1.
- Instructions: src/h871-ribbon/portable/README_INSTALL.txt.
- Scope and acceptance: src/h871-ribbon/portable/INSTALLER_SCOPE.md.
- It copies the canonical Part Note / All Pages Lisp, copies the Available Command reference, generates the 32×32 icon in a user-selected personal customization directory, and writes LOAD_H871_PART_FILTER.txt.
- It stops on existing targets by default. The explicit -Force switch backs up existing target files to a timestamped backup folder before replacement.
- It never writes to user_avail_cmds.cmd, sd_avail_cmds.cmd, Ribbon customization files or startup files.
- On a new workstation, user still needs to LOAD the Lisp, register the user-defined command in Customize / Commands, and add it to a Ribbon tab/group. These are intentional safety boundaries, not completed automation.
- Verification status: installer source committed; Windows PowerShell execution and second-workstation Modeling 18.1 acceptance remain pending. Do not claim one-click deployment.


## 2026-11-25 – Part Filter Filter All Results refresh update

- Accepted Filter All source remains `src/part-filter/ver-03/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL.lsp`; the canonical `H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES.lsp` remains unchanged.
- User previously confirmed the Filter All feature runs perfectly in Modeling 18.1. A new issue was then reported: when filtering a different Assembly, pages belonging only to the previous Assembly remained in Results.
- The Filter All derivative now implements a full Results replacement on every Filter invocation, for both ALL-range and single-pair searches. It scans/reports first, then removes the previous tab control/pages and per-page logical tables, resets the page registry, and rebuilds only the current run's populated pairs.
- A no-match run is intended to clear previous pages and leave an empty Results window rather than preserve stale data.
- New cleanup uses `sd-destroy-control` and `sd-destroy-logical-table`, guarded by `fboundp` and return checks. These APIs are documented in later PTC Integration Kit references; exact Modeling 18.1 behavior is not yet user-confirmed.
- Runtime acceptance pending: test Assembly A → Assembly B with fewer pairs, ALL → one specific pair, and a no-match Assembly. Then regression-test selection, Apply, Part Note and cross-page controls.

## 2026-11-25 – Results reset lifecycle correction

- User reported that filtering a new Assembly after closing the Results window stopped with `H871: The previous Results tab control still exists. Filter was stopped.`
- The Results Shell close action is `sd-hide-dialog-shell`; closing it hides the shell instead of destroying it.
- The active Filter All derivative now resets the parent Results Dialog Shell using `sd-destroy-dialog-shell`, removes per-page Logical Tables, and uses `sd-destroy-control` only as a fallback for an orphaned Tab Control. The incorrect post-destroy Tab Control existence assertion was removed.
- Updated source is committed after the previous Results refresh revision. Static syntax checks pass; Modeling 18.1 runtime validation remains pending.
- Required test: Filter Assembly A → close Results → Filter Assembly B; then repeat with Results left open and with a no-match Assembly. Regression-test selection, Apply and Part Note controls.


## 2026-11-25 – Filter All Results refresh accepted

- User confirmed that the latest Filter All Results refresh/lifecycle correction works in Creo Elements/Direct Modeling 18.1.
- Filtering after closing the Results window no longer stops with the previous Tab Control lifecycle error.
- Reset design: complete Assembly scan/report first; destroy the parent Results Dialog Shell (and child Grid/Tab controls); explicitly destroy old per-page Logical Tables; rebuild pages for the current run only.
- Treat this tested lifecycle as user-confirmed runtime behavior, not pending static-only work. The no-match and broader selection/Apply/Part Note regression cases remain independently tracked unless separately confirmed.
- Keep the Filter All source separate. Do not overwrite the canonical `H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES.lsp` baseline.


## 11. H871 Part Mass Calculator (updated 2026-12-05)

Dedicated source folder: `src/part-mass-calculator/`. This work is separate from Part Filter; do not modify the preserved Part Filter ver-02/ver-03 files.

### Confirmed design invariants
- Automatic mass calculation requires an exact valid Density Instance + Density Base pair.
- Standard components, imported STEP Parts and unmapped Parts are not assigned inferred materials; they belong in manual `Other`.
- Count every Part occurrence, include hidden Parts, do not deduplicate, and do not use viewport drawlist filtering.
- CAD Density API normalization ×1000 applies only to Density codes. Volume is mm³.
- Physical material density is independent data in kg/m³. Do not write it to CAD Density fields.
- Assembly total = valid mapped CAD occurrence masses + valid Other row totals.
- Any excluded CAD occurrence keeps overall status INCOMPLETE, regardless of Other entries.

### Runtime evidence
- Stage 02: user-confirmed 100 × 100 × 100 mm cube; API Volume = built-in Volume = 1,000,000.0; accepted unit mm³.
- Stage 04: user-confirmed runtime PASS on `/05.cum-ve-sinh_do`: 530 objects visited, 22 mapped occurrences missing approved physical density, 343 unmapped, 0 Volume failures, overall INCOMPLETE. Non-zero mass calculation remains untested.
- Stage 05: user-confirmed ADD, LIST, EDIT, DELETE and persistence after Lisp reload. Current Other DB contains one row subtotal 1.000000 kg. CLEAR remains untested.
- Stage 06: user-confirmed runtime integration PASS. CAD subtotal 0.000000 kg (0 calculated occurrences), Other subtotal 1.000000 kg (1 row), Assembly total 1.000000 kg; density missing 22, unmapped 343, Volume failures 0, status INCOMPLETE. Full generated report text has not yet been inspected.
- Stage 07 read-only density approval audit: user-confirmed Modeling 18.1 runtime PASS (metadata VALID, 0 approved, 9 pending, 0 inactive; read-only).
- Stage 07 research: candidate physical density references documented, but values are explicitly NOT APPROVED and have not been copied into the live DB.

### Current next step
1. Load Stage 04, then Stage 07 and run `H871_PMC_DENSITY_APPROVAL_AUDIT`. Expected initial state: metadata VALID, 0 active approved numeric densities, 9 pending NIL densities.
2. Review `STAGE_07_PHYSICAL_DENSITY_REFERENCE_REVIEW.md`. Resolve material ambiguity for SUS201, Bakelit, MIKA, PU and POM grade before approving values.
3. Stage 08 deployment command is committed for the user-approved nominal values A6061=2700, SUS201=7930, SUS304=7930, SS400=7850 kg/m^3. Run it in Modeling 18.1; it backs up the local DB and updates only these four exact records.
4. Run Stage 07 audit; expected 4 active approved numeric densities and 5 pending NIL records.
5. Run Stage 06 on a known test Assembly and independently verify a non-zero CAD mass against a known Part geometry/material.

Do not guess density values, overwrite the live database, or mark the full Mass Calculator accepted until non-zero mass and report-level validation pass.


### Stage 08 density approval deployment (2026-12-05)

The user instructed deployment of the first four common metal values. Project nominal references: A6061 2700, SUS201 7930, SUS304 7930, SS400 7850 kg/m^3. Stage 08 is guarded and local-only: timestamped backup, exact code/name/active checks, no overwriting a different numeric value, and no CAD property writes. POM/Bakelit/MC/MIKA/PU remain NIL. Static syntax scan PASS; Modeling 18.1 runtime pending.


### Stage 08 validation hardening (2026-12-05)
The prior Modeling test still stopped with only the generic `Stage 08 stopped; database was NOT changed.` message. Stage 08 was hardened again: the validator now returns a single property list (not multiple values), and a failed validation writes `H871_PMC_STAGE08_DIAGNOSTIC.txt` in the user's Home directory with target record snapshots and exact errors. No database changes occur on validation failure. Latest Stage 08 source commit: `40173390b54b4b888706d3bc113b661c85701402`. Static parenthesis/string scan PASS; runtime still PENDING. User must load the latest file from `main`; if it fails, share the diagnostic report before further changes.


### Stage 08 runtime acceptance (2026-12-05)
User-confirmed Modeling 18.1 runtime PASS. Output: Newly approved 4; already approved 0; total active numeric densities 4; pending NIL records 5. Database updated at `C:/Users/TKG0106/H871_PMC_MATERIAL_DENSITY_DB.lsp`; pre-update backup created at `C:/Users/TKG0106/H871_PMC_MATERIAL_DENSITY_DB_PRE_STAGE08_3816149780.lsp`. Next acceptance step: load Stage 04, load/run Stage 07 `H871_PMC_DENSITY_APPROVAL_AUDIT`, and confirm metadata VALID, 4 active approved numeric densities, 5 pending NIL, 0 inactive. Stage 06 non-zero CAD mass remains pending.


### Mass Calculator update – Stage 06 report verified; Stage 05 CLEAR hardened (2026-12-05)

- Stage 06 full report was inspected after the 22-occurrence non-zero run. All 22 mapped rows use SS400 / 7850 kg/m^3. Independent recalculation of all 22 reported Volumes matches the report subtotal: 98.637295661 kg. `basse` independently checks at 41.725183011230214 kg.
- Other subtotal 1.000000000 kg + CAD subtotal 98.637295661 kg = Assembly total 99.637295661 kg. 343 unmapped CAD occurrences keep the status correctly INCOMPLETE; no mapped density or Volume failures.
- Stage 06 report-level arithmetic verification is PASS for this Assembly. Only SS400 is exercised in this report; the other approved metals are not yet validated against actual Parts.
- Stage 05 CLEAR source was hardened to create a unique backup before clearing a non-empty DB and verify the saved DB is empty after reload. Source commit `124bdbb533c1b18c563e734aae841c2979c2a400`. Static syntax scan PASS; Modeling 18.1 runtime PENDING. Preserve/restore the existing `kep-dien` row via the automatic backup if it is still required.
- Next runtime test: load the updated Stage 05 file, run `H871_PMC_OTHER_CLEAR` with confirmation enabled, verify the backup path and success message, then run `H871_PMC_OTHER_LIST` and confirm 0 rows / 0.000000 kg. Restore the original DB from the generated backup if retaining the current manual item is desired. Also test cancellation with confirmation disabled on a disposable/controlled test state.
- Do not mark the full Mass Calculator product complete: CLEAR runtime, additional material coverage and resolution of the 343 unmapped occurrences remain outstanding.


## Authoritative H871 Part Mass Calculator update – 2026-12-11

This update supersedes earlier statements in this file that Stage 05 CLEAR runtime was pending.

### Stage 05 final runtime result

User tested a disposable row (TEST-CLEAR, quantity 2, unit mass 1.5 kg): LIST before CLEAR showed 1 row / 3.0 kg; CLEAR succeeded; LIST after CLEAR showed 0 rows / 0.0 kg. User confirmed that a backup history file was created. Stage 05 CLEAR and backup creation are now **user-confirmed Modeling 18.1 runtime PASS**. The test data was disposable and was not restored. Do not assume the earlier kep-dien row is currently present.

### Consolidated single-file candidate

Created `src/part-mass-calculator/release/H871_PART_MASS_CALCULATOR_RC01.lsp` (RC01). It consolidates Stage 03, 04, 05, 06, 07 and 08 functionality. Main entry dialog/command: `H871_PART_MASS_CALCULATOR`. Other manager, density DB setup/check, density audit and guarded approval commands are also included in the same LISP file. User data files and backups remain external in the Home directory; users should not need to LOAD separate Stage LISP modules.

The source Stage files remain unchanged. Static integration scan: balanced parentheses, no unterminated strings, 54 DEFUNs, no duplicate function names, 11 dialogs. RC01 is **not yet loaded or runtime-tested** in Modeling 18.1. Next action is user runtime acceptance following `src/part-mass-calculator/release/RC01_TEST_PLAN.md`. Do not call RC01 production-ready before this test.

### Current immediate test

Load RC01 alone, then run `H871_PART_MASS_CALCULATOR` on the previously tested Assembly. Verify the report and totals. Since the disposable CLEAR test left the Other DB empty, expect the Other subtotal to match its current saved DB (expected 0.0 kg unless rows have since been added). The known Assembly previously produced CAD subtotal 98.637295661 kg for 22 SS400 occurrences, 343 unmapped occurrences and INCOMPLETE status. Recheck rather than assume identical runtime output from the consolidated file.

 
---

# Authoritative Central Database / Part Filter state – 2026-12-16

This section supersedes older Central Database Phase 02/03 pending statements.

- Master CSV: `database/H871_CENTRAL_DATABASE.csv`, version 1.1.0 / schema 1.1.
- Catalog: 4 active Processes × 9 active Materials = 36 generated combinations.
- Process codes: CNC=1, KH=2, CG=3, COVER=4.
- Material codes: A6061=6061, SUS201=201, SUS304=304, SS400=400, POM=10, Bakelit=20, MC=30, MIKA=40, PU=50.
- Approved physical densities: A6061 2700, SUS201 7930, SUS304 7930, SS400 7850 kg/m³. POM/Bakelit/MC/MIKA/PU remain blank/PENDING.
- User confirmed Engine CHECK/RELOAD/STATUS are VALID in Modeling 18.1 with 4/9/36 counts.
- User confirmed Central Database integration for Part Filter works in Modeling 18.1.
- Release consumer: `src/part-filter/release/H871_PART_FILTER_VER_03_CENTRAL_DATABASE.lsp`.
- Regression baseline: `src/part-filter/ver-03/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL.lsp`, unchanged.
- Deployment order: one root path in `sd_customize`; load Engine; configure `*h871-db-csv-path*`; load Part Filter consumer. Keep Engine filename PHASE02_DRAFT until local Customize is deliberately updated and tested.
- Diagnostic Lisp and non-selected drafts are archived under `draft/`; written test plans remain in `tests/`.
- Full procedure: `docs/CENTRAL_DATABASE_PART_FILTER_INTEGRATION.md`.


---

## H871 Part Mass Calculator – V1.1 Central Database integration (2026-12-16)

V1.0 remains unchanged. New integration source:
`src/part-mass-calculator/release/H871_PART_MASS_CALCULATOR_V1_1_CENTRAL_DATABASE.lsp`.

V1.1 uses the shared Engine already used by Part Filter: active Process catalog, active Material catalog, generated Process × Material combinations, and physical density value/approval/source/reference metadata. Before each Assembly calculation / Results Browser refresh, V1.1 silently calls Engine RELOAD. It fails closed if the Engine is not loaded/configured or CSV validation is not VALID. It never falls back to the former hardcoded catalogs or legacy PMC density LISP DB.

Density calculation requires an active Material with `DENSITY_STATUS=APPROVED`, positive numeric kg/m³ and USER/REFERENCE source. PENDING materials remain classified but contribute no automatic mass. The Other/manual mass DB remains independent and unchanged.

Legacy `H871_PMC_MATERIAL_DENSITY_DB.lsp` is preserved on disk but is no longer read or written by V1.1. The old local density approval command is disabled; update the shared CSV under change control, then CHECK/RELOAD. V1.0 remains the rollback release.

**Evidence boundary:** source integration and static checks only; Modeling 18.1 runtime acceptance is pending. Follow `src/part-mass-calculator/release/V1_1_CENTRAL_DATABASE_TEST_PLAN.md`.


## Superseded Mass Calculator V1.2 local storage experiment

V1.2 is a separate derivative of V1.1. It captures the directory of the loaded calculator LISP and routes default reports/CSV to that folder, while Other DB/report/pre-CLEAR backups go to `OTHER MASS DATA/`. It contains no Home-directory fallback. It does not migrate or delete former Home-directory data. Runtime acceptance pending; see `src/part-mass-calculator/release/V1_2_LOCAL_DATA_STORAGE_TEST_PLAN.md`. V1.0 and V1.1 remain rollback baselines.

## Mass Calculator V1.2 – self-initializing Other database (2026-12-16)

New selected test release: `src/part-mass-calculator/release/H871_PART_MASS_CALCULATOR_V1_2_CENTRAL_DATABASE_SELF_INITIALIZING.lsp`, based on V1.1. V1.0/V1.1 are unchanged rollback sources. Existing Home-directory storage is retained.

The root cause was confirmed in source: `h871-pmc-s05-read-db` returned a fatal error when the Other DB file was absent; both Stage 06 and Results Browser refresh abort on this error. V1.2 now creates a valid empty Other DB only when the file is absent, then loads/validates it. Both workflows can continue with Other = 0 kg / 0 rows. A notice warns that old rows from a deleted file cannot be recovered. Existing valid DB data is preserved; structurally invalid existing DBs are not overwritten. Central Database Engine/CSV remains mandatory and fail-closed.

Earlier `H871_PART_MASS_CALCULATOR_V1_2_CENTRAL_DATABASE_LOCAL_DATA.lsp` remains a separate local-storage experiment and is not the selected V1.2 release. Static verification completed; runtime test pending. Test plan: `src/part-mass-calculator/release/V1_2_SELF_INITIALIZING_OTHER_DATABASE_TEST_PLAN.md`.


---

# Current authoritative update – PMC V1.2 shared database runtime status (2026-12-16)

This update supersedes the earlier V1.2 runtime-pending statements for the specific user-confirmed workflows below. Historical records are retained.

- Selected source: `src/part-mass-calculator/release/H871_PART_MASS_CALCULATOR_V1_2_CENTRAL_DATABASE_SELF_INITIALIZING.lsp`.
- Source blob SHA at verification: `154a1871d7488c17bdf45f192e54ef04cecad437`.
- User confirmed in Creo Elements/Direct Modeling 18.1 that the Mass Calculator table updates according to the shared Central Database CSV (E5).
- User had also confirmed: missing optional Other DB auto-initialization; Results Browser refresh; Other ADD/LIST; manual Other item reflected in refreshed Results Browser totals; Stage 06 includes Other mass.
- Shared data ownership: Central Database Engine/CSV supplies Process, Material, generated active Process–Material combinations and approved physical-density metadata to both Part Filter and PMC. PMC Other/manual mass remains a separate Home-directory DB.
- V1.0 and V1.1 remain unchanged rollback releases. The V1.2 local-storage experiment is superseded and must not be deployed as the selected V1.2.
- Acceptance boundary: E5 applies to the table synchronization and listed workflows only. Controlled CSV-change testing, invalid/missing CSV fail-closed regression, representative material coverage and Assembly edge cases remain open.
- Next action: use a disposable CSV copy for a controlled valid catalog change, run Engine CHECK/RELOAD, refresh PMC and verify the new table state appears exactly once. Do not modify the production master CSV for this test.

See `src/part-mass-calculator/README.md` and `src/part-mass-calculator/release/V1_2_SELF_INITIALIZING_OTHER_DATABASE_TEST_PLAN.md` for the focused record.


---

# Current authoritative update – H871 Quick Command V0.2 (2026-12-21)

**Current source:** `src/quick-command/H871_QUICK_COMMAND_CORE_V02.lsp`  
**Public Modeling command:** `H871_QUICK_COMMAND`  
**Source commit:** `d60ca6772dc95e8e05dbd1409a39f3bbfad36bc5`  
**Source blob SHA:** `3071dc2b08a916d0a1d51f1da7edbe161fa6c65f`

The V0.2 engine now includes a public `SD-DEFDIALOG` wrapper, query field, exact name/alias dispatch, prefix/empty suggestions, visible message feedback and safe `HQC` self-test. V0.1 remains unchanged.

Important invocation rule: load by the user's established drag-and-drop method, then enter `H871_QUICK_COMMAND` in the Modeling User Input Line. Do not enter arbitrary Lisp forms there as if it were a REPL.

Static check: 220 lines, 14 DEFUNs, one SD-DEFDIALOG, balanced parentheses, no unterminated strings and no duplicate DEFUN names (E2 only). Modeling 18.1 runtime acceptance remains pending.

Next test: invoke `H871_QUICK_COMMAND`, enter `HQC`, confirm the expected visible self-test message, then test prefix `H`, empty query and unknown query. No production H871 command registration until this safe test passes.

See `src/quick-command/README.md`, `src/quick-command/ARCHITECTURE_AND_VERIFICATION_PLAN.md`, `docs/LESSONS_LEARNED.md` and `docs/API_VERIFICATION_REGISTER.md`.
