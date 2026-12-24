# AI Start Here – H871 Creo Tools

This is the mandatory handover entry point for any new ChatGPT conversation or developer continuing this repository.

**Repository:** `hunghoang8711/ptc-creo-element_h871-upgrade-tool`  
**Canonical branch:** `main`  
**Target CAD application:** PTC Creo Elements/Direct Modeling 18.1 (not Creo Parametric)  
**Last consolidated:** 2026-12-21

## 1. Mandatory start-up procedure

1. Confirm this repository and use `main`.
2. Read `PROJECT_CONTEXT.md`.
3. Read `docs/ENGINEERING_PROJECT_AUDIT_STANDARD.md` for evidence, test, and change-control rules.
4. Before Part Filter changes, read `docs/PART_FILTER_EXPERIMENT_HISTORY.md`, `docs/VER03_IMPLEMENTATION_NOTES.md`, and the exact current source.
5. Before Mass Calculator changes, read `src/part-mass-calculator/README.md`, the relevant Stage plan/source, `docs/API_VERIFICATION_REGISTER.md`, and the density reference review.
6. For general platform/API work, consult `docs/ENGINEERING_KNOWLEDGE_BASE.md`, `docs/API_VERIFICATION_REGISTER.md`, `docs/TECHNICAL_DECISIONS.md`, `docs/KNOWN_ISSUES.md`, `docs/LESSONS_LEARNED.md`, and the relevant skill references.
6A. For anything about Modeling 18.1 system/customization files (commands, toolbars, Annotation/drawing config, browser filters, module hooks), start at `docs/ptc-personality/TASK_INDEX.md` and the CSV indexes there instead of asking the user to resend the install files.
7. Fetch the exact current source from GitHub `main` before editing. Do not assume an old chat path, commit, or code snippet is current.

## 2. Non-negotiable engineering rules

- Distinguish E0 proposal, E1 source inspected, E2 static check, E3 loaded, E4 runtime exercised, E5 user-confirmed, and E6 independently verified. See the Engineering Project Audit Standard.
- Never describe a feature as complete based only on source presence, successful loading, a non-NIL return, a trace, or a status message.
- Record the exact source path, commit SHA, target application version, command, test setup, actual output, exclusions, and remaining tests.
- Preserve known-good source and explicitly designated byte-for-byte baselines.
- Make one isolated change at a time. Static-check before asking for runtime testing.
- Do not assume later PTC releases are compatible with Modeling 18.1.
- Do not assume generic Common Lisp symbols or undocumented PTC APIs exist in the embedded environment.
- Use a disposable model copy for risky tests.
- Do not overwrite user data, CAD properties, local databases, configuration, or deployment state outside the approved scope.
- For destructive database actions: validate, back up, modify, reload/read back, and verify.
- Keep executable LISP and diagnostics under `src/`; written test plans under `tests/`.
- Work on `main` for this repository; routine work does not require a new branch.

## 2A. Cross-tool CAD Density API scaling rule

Every H871 tool that reads CAD Density Instance/Base from Creo Elements/Direct must have one clearly visible, easy-to-edit positive numeric multiplier near the top of its source/configuration section:
- `1000.0`: API values are 1000× the Part Properties display values.
- `1.0`: API values directly match the Part Properties display values.

Apply the same multiplier to both Instance and Base before exact Process–Material matching. This is strictly a CAD API acquisition/normalization factor. Never apply it to Geometry Volume, physical material density (kg/m³), calculated mass, or the mass formula. Keep each tool's multiplier independently configurable, reload after edits, and verify with a known Part in Modeling 18.1. Current references: Part Filter `*h871-pf-v03-density-api-multiplier*`; Mass Calculator V1.3 `*h871-pmc-s04-density-api-multiplier*`. See TD-016 and LL-035.

## 3. Source preservation and project boundaries

### Part Filter baselines

- Preserve `src/part-filter/ver-02/H871_PART_FILTER_VER_02.lsp` unchanged.
- Preserve `src/part-filter/ver-03/H871_PART_FILTER_VER_03.lsp` unchanged.
- Preserve `src/part-filter/ver-03/H871_PART_FILTER_VER_03_PARTNOTE.lsp` as its own Part Note baseline.
- Preserve `src/part-filter/ver-03/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES.lsp` as the Part Note / All Pages baseline.
- Canonical Part Filter baseline (user-confirmed on 2026-12-16): `src/part-filter/ver-03/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL.lsp`. This is the latest user-supplied Filter All source and supersedes the older PartNote/AllPages-only source as the active baseline. Preserve it unchanged; use a separate feature-branch draft for Central Database integration.
- Keep the native Browser rebuild separate from the UICT/internal-tab implementation.
- Rejected ver-04/ver-05/ver-06/ver-07 implementations are historical experiments; retain their reusable lessons in the experiment history, not as new canonical versions.

### Other projects

The H871 Engineering Knowledge Hub website is a separate repository: `hunghoang8711/engineering-knowledge-h871`. Never mix its frontend, Supabase schema/RLS, secrets, deployment, or user data with this Creo tools repository. Follow its own project history and approval boundaries. The user requires incremental changes, inspection of actual code, protection of existing website/database data and RLS, and no unapproved schema changes, deployment, or external costs.

## 4. Current Part Filter state

### Confirmed mappings and behavior

The filter uses an exact Density Instance AND Density Base pair.

Machining Process → Density Instance:
- CNC = 1
- KH = 2
- CG = 3
- COVER = 4

Material convention → Density Base:
- A6061 = 6061
- SUS201 = 201
- SUS304 = 304
- SS400 = 400
- POM = 10
- Bakelit = 20
- MC = 30
- MIKA = 40
- PU = 50

Historical API values can be 1000× the displayed Part Properties values. In the relevant Part Filter source, `*h871-pf-v03-density-api-multiplier*` defaults to 1000.0; use 1.0 only on a workstation where API values match the displayed values. This normalization applies to Density codes, not geometry Volume.

### Current canonical baseline

- Canonical Filter All source: `src/part-filter/ver-03/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL.lsp`.
- User supplied this exact source as the latest standard on 2026-12-16. GitHub `main` contains a byte-for-byte matching source (blob SHA `03a4a3514e59a9f706719cc6f6dc280097e7ac10`).
- User-confirmed in Modeling 18.1: Filter All works.
- User-confirmed: Results reset/lifecycle correction works when filtering a new Assembly after closing Results; the prior `The previous Results tab control still exists` failure is resolved in the tested workflow.
- The reset scans/reports the current Assembly, destroys the parent Results Dialog Shell and old per-page Logical Tables, then rebuilds pages for the current run.
- Keep the older `H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES.lsp` as a historical baseline; do not use it as the current starting point.
- Select All Pages was user-confirmed previously. Do not infer that Clear All Pages, Apply All Pages, no-match behavior, or all selection/Apply/Part Note regression cases have also passed unless separately confirmed.
- The native Browser rebuild remains a separate incomplete research path: only Part Name was reported visible despite four column definitions. Do not resume speculative lifecycle changes without targeted diagnostics.

### Part Filter runtime regression requirements

After relevant changes, test actual Modeling selection and native Apply, row selection, Select All/Clear Selection, cross-page controls, Edit Note, assembly switching, and no-match behavior as applicable. A trace or BrowserNode token is not proof that the actual viewport selection changed.

## 5. Current Part Mass Calculator state – 2026-12-05

**Current evidence is more recent than earlier historical handover notes below. Use this consolidated snapshot.**

### Design invariants

- Automatic CAD mass is calculated only for an exact valid Density Instance + Density Base mapping.
- Count Part occurrences, including hidden Parts; do not deduplicate occurrences and do not use viewport drawlist filtering.
- Standard components, imported STEP Parts, and unmapped Parts are not assigned inferred materials. They are excluded from automatic CAD mass and can be entered manually in `Other`.
- CAD Density API normalization ×1000 applies only to Density codes. Volume is mm³.
- Physical material density is a separate database value in kg/m³. Never write it into CAD Density Instance/Base properties.
- Per-occurrence mass: `mass_kg = Volume_mm3 × density_kg_m3 / 1,000,000,000`.
- Assembly total = successfully calculated mapped CAD mass + valid manual Other row totals.
- Any excluded CAD occurrence keeps overall status `INCOMPLETE`, even if the included mass subtotal is non-zero.
- Never guess a physical density for an ambiguous material or grade.

### Latest accepted runtime and report evidence

| Stage | Latest evidence | Status / limitation |
|---|---|---|
| Stage 02 | 100 × 100 × 100 mm cube; API Volume = built-in Volume = 1,000,000.0 | User-accepted mm³ |
| Stage 04 | 530 objects visited; 365 Part occurrences; 22 mapped; 343 unmapped; 0 Volume failures | Runtime PASS for tested Assembly |
| Stage 05 ADD/LIST/EDIT/DELETE | All tested; data persisted after Lisp reload | User-confirmed runtime PASS |
| Stage 05 CLEAR | Automatic unique backup before clearing non-empty DB; reload/read-back verification | Static check PASS; Modeling runtime still pending |
| Stage 07 audit | Metadata VALID; 4 active approved densities; 5 pending NIL; 0 inactive | User-confirmed runtime PASS after Stage 08 |
| Stage 08 deployment | Newly approved 4; already approved 0; 4 active numeric; 5 pending; backup created | User-confirmed Modeling 18.1 runtime PASS |
| Stage 06 non-zero mass | CAD mapped mass 98.637296 kg (22 occurrences); Other 1.000000 kg; total 99.637296 kg; density missing 0; unmapped 343; Volume failures 0; INCOMPLETE | User-confirmed runtime PASS for tested Assembly |
| Stage 06 report audit | All 22 mapped rows are SS400 at 7850 kg/m³; 343 unmapped; row recalculation subtotal 98.637295661 kg; Other 1 kg; total 99.637295661 kg | Report inspection and independent numerical verification PASS |

The report's `basse` row independently checks: Volume 5,315,309.9377363333 mm³ → 41.725183011230214 kg. The 343 unmapped occurrences correctly keep the overall result INCOMPLETE. Only SS400 was exercised by the non-zero report; the other approved metals have not yet been exercised by this report.

### Approved and pending physical density conventions

Approved project nominal references (kg/m³):
- A6061 / 6061 = 2700
- SUS201 / 201 = 7930 (grouped SUS201/SUS202 nominal reference; not a heat-specific certificate)
- SUS304 / 304 = 7930
- SS400 / 400 = 7850

Still pending NIL: POM, Bakelit, MC, MIKA, PU. Their grade or product-form identity is unresolved. Do not populate them using a generic candidate value.

### Manual Other database and immediate next action

The current manual Other database has one `kep-dien` row: quantity 2, unit mass 0.5 kg, row total/subtotal 1.0 kg. Stage 05 CLEAR has been hardened to create a unique backup before clearing non-empty data and reload/read-back verify the empty database. **CLEAR has not yet been runtime-tested.**

Next:
1. Protect the current `kep-dien` row. Run the positive CLEAR test only after confirming how to verify and restore its generated backup.
2. Verify the empty state using `H871_PMC_OTHER_LIST`, then restore the row if it is still required.
3. Record the exact Modeling 18.1 output and update the evidence status.
4. Continue broader acceptance: test the other approved metals and representative Assemblies/edge cases. Do not mark the entire Mass Calculator product fully accepted yet.

Relevant files:
- `src/part-mass-calculator/README.md`
- `src/part-mass-calculator/H871_PART_MASS_CALCULATOR_DESIGN.md`
- `src/part-mass-calculator/H871_PART_MASS_CALCULATOR_STAGE_04_MASS_ENGINE.lsp`
- `src/part-mass-calculator/H871_PART_MASS_CALCULATOR_STAGE_05_OTHER_MANUAL_MASS.lsp`
- `src/part-mass-calculator/H871_PART_MASS_CALCULATOR_STAGE_06_ASSEMBLY_TOTAL.lsp`
- `src/part-mass-calculator/H871_PART_MASS_CALCULATOR_STAGE_07_DENSITY_APPROVAL_AUDIT.lsp`
- `src/part-mass-calculator/H871_PART_MASS_CALCULATOR_STAGE_08_APPROVE_COMMON_METAL_DENSITIES.lsp`
- `src/part-mass-calculator/STAGE_07_PHYSICAL_DENSITY_REFERENCE_REVIEW.md`

## 6. Repository documentation and evidence locations

- `PROJECT_CONTEXT.md`: project-wide context and architecture constraints.
- `docs/ENGINEERING_PROJECT_AUDIT_STANDARD.md`: evidence levels, test records, change control, and quality checklist.
- `docs/API_VERIFICATION_REGISTER.md`: exact API evidence and compatibility status.
- `docs/TECHNICAL_DECISIONS.md`: accepted design decisions and rationale.
- `docs/KNOWN_ISSUES.md`: unresolved defects and risks.
- `docs/LESSONS_LEARNED.md`: reusable findings from failed and successful experiments.
- `docs/DEVELOPMENT_LOG.md`: chronological development history.
- `docs/PART_FILTER_EXPERIMENT_HISTORY.md`: detailed Part Filter architecture and failure history.
- `skills/creo-elements-direct-modeling/`: reusable Creo platform knowledge and reference notes.

Historical entries may describe an earlier state. When they conflict with this current handover, use the latest dated, user-confirmed evidence and reconcile the focused project log; do not erase the historical record.

## 7. Required close-out for every future task

Before reporting completion:
- State exact files changed and commit SHA.
- State static-check result.
- State whether the file was loaded in Modeling 18.1.
- State the exact runtime test and user-observed output.
- State independent verification, if performed.
- List what remains untested and any exclusions.
- Update the relevant focused docs and this handover when the current next step/status changes.


## 8. Latest H871 Part Mass Calculator handover – 2026-12-11

This update supersedes the 2026-12-05 Mass Calculator pending-test notes above.

- Stage 05 CLEAR: user-confirmed Modeling 18.1 runtime PASS. Disposable TEST-CLEAR row (qty 2 × 1.5 kg) showed 1 row / 3.0 kg before CLEAR; after CLEAR LIST showed 0 rows / 0.0 kg. User confirmed a backup history file was created. Do not assume the old kep-dien row is restored; the CLEAR test data was disposable.
- Consolidated one-file candidate created: `src/part-mass-calculator/release/H871_PART_MASS_CALCULATOR_RC01.lsp`.
- RC01 includes Stage 03 density DB setup/check, Stage 04 mass helpers, Stage 05 Other manager, Stage 06 combined Assembly calculation, Stage 07 read-only audit and Stage 08 guarded density approval. Main command: `H871_PART_MASS_CALCULATOR`.
- User should LOAD only RC01, not the individual Stage files. Persistent DBs/reports/backups remain separate Home-directory data files.
- Original Stage source files are unchanged. Static scan passed: balanced parentheses, no unterminated strings, 54 DEFUNs with no duplicates, 11 dialog definitions.
- RC01 is **not runtime-accepted**. Follow `src/part-mass-calculator/release/RC01_TEST_PLAN.md` in Creo Elements/Direct Modeling 18.1. Never infer runtime compatibility from static checks.
- Part Filter ver-02/ver-03 baselines remain out of scope and must remain byte-for-byte unchanged.


## 9. RC01 runtime handover update – 2026-12-11

The consolidated H871 Part Mass Calculator RC01 now has user-confirmed Modeling 18.1 runtime evidence for three workflows:

1. Main Assembly calculation: CAD mapped mass 98.637296 kg (22 occurrences), Other 0.000000 kg (0 rows), total 98.637296 kg, density missing 0, unmapped 343, Volume failures 0, status INCOMPLETE.
2. Included Other LIST: 0 rows, subtotal 0.000000 kg; report generated.
3. Included Density Approval Audit: metadata VALID, 4 active approved densities, 5 pending, 0 inactive; report generated.

The CAD subtotal matches the previously independently recalculated 98.637295661 kg. The 343 unmapped occurrences correctly keep the Assembly status INCOMPLETE. The empty Other DB is expected after the disposable CLEAR test; do not assume the old kep-dien row exists.

This supersedes the RC01 runtime-pending statements in Section 8. RC01 is no longer static-only, but is still an integration candidate rather than a fully accepted production release. Remaining checks include fresh-session/load-only isolation if not yet confirmed, all admin commands/dialogs and package transitions, representative A6061/SUS201/SUS304 Parts, and Assembly/Volume/database edge cases. See src/part-mass-calculator/release/RC01_TEST_PLAN.md.

## 10. H871 Central Database – Phase 01 (2026-12-15)

A new shared master-data baseline has been added under `database/`:

- `database/H871_CENTRAL_DATABASE.csv` – single CSV master containing 4 Process records, 9 Material records and 36 explicit Process–Material mappings.
- `database/README.md` – schema, current values, data-integrity rules and update procedure.
- `database/CHANGELOG.md` – database-specific release history.

The initial density values preserve the four approved PMC V1.0 references (A6061 2700, SUS201 7930, SUS304 7930, SS400 7850 kg/m³). POM, Bakelit, MC, MIKA and PU remain blank/PENDING. No density has been inferred.

**Important boundary:** Phase 01 is a data/schema baseline only. No Part Filter or PMC release source has been changed. Do not integrate consumers until Phase 02 has implemented and validated the CSV reader, schema checks and lookup API in Creo Elements/Direct Modeling 18.1. Preserve the existing release sources and their known-good runtime behavior.

Before Phase 02, confirm that all 36 Process–Material pairs are intended to remain valid and that the four carried-forward density approvals are still the intended master values.



### Central Database integration – Phase 03 (2026-12-16)

- The Phase 02 Central Database Engine was user-tested in Modeling 18.1: `H871_DB_CHECK`, `H871_DB_RELOAD`, and `H871_DB_STATUS` returned VALID with 4 Processes, 9 Materials and 36 generated combinations.
- A separate branch, `feature/part-filter-filter-all-central-db-phase03`, contains the integration draft based on the canonical Filter All source.
- Candidate command: `H871_PART_FILTER_VER_03_DB`.
- Candidate source: `src/part-filter/ver-03/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL_CENTRAL_DB_DRAFT.lsp`.
- The branch includes the Phase 02 Engine and v1.1.0 CSV. It dynamically populates Process/Material ranges and obtains Filter All pairs from Engine-generated active combinations.
- Static checks pass; Modeling 18.1 integration runtime tests are pending. Do not promote or overwrite the canonical source until the dedicated Phase 03 test plan passes.

## 2026-12-16 – Central Database / Part Filter accepted baseline

This section is the current authoritative status and supersedes earlier Phase 02/03 pending notes.

- Master CSV: `database/H871_CENTRAL_DATABASE.csv`, database 1.1.0 / schema 1.1.
- Catalog: 4 active Processes × 9 active Materials = 36 generated combinations. CSV stores only PROCESS and MATERIAL rows.
- Approved densities: A6061 2700, SUS201 7930, SUS304 7930, SS400 7850 kg/m³. POM, Bakelit, MC, MIKA and PU remain blank/PENDING.
- The 9-material feature-branch CSV is deliberately selected as the repository master. Do not replace it with a local 11-material variation without an explicit data revision.
- User-confirmed Modeling 18.1 Engine runtime: CHECK, RELOAD and STATUS VALID with 4 Processes, 9 Materials and 36 generated combinations.
- Engine reload is silent by default; explicit message can be requested with `(cl-user::h871-db-reload t)`. Invalid CSV must not replace the last valid cache.
- User confirmed the Central Database Part Filter update works in Modeling 18.1. Release consumer: `src/part-filter/release/H871_PART_FILTER_VER_03_CENTRAL_DATABASE.lsp`.
- Existing deployment order: one root path in `sd_customize`; load Engine first; set `*h871-db-csv-path*`; load Part Filter. Keep the Engine's historical PHASE02_DRAFT filename until local Customize is updated and tested.
- CSV reader lesson: remove blank physical rows/comma-only rows; every record must have exactly 16 fields. Only PROCESS and MATERIAL records are valid; combinations are generated.
- Diagnostics and non-selected drafts are archived under `draft/`; written test plans remain in `tests/`.
- Detailed operational handover: `docs/CENTRAL_DATABASE_PART_FILTER_INTEGRATION.md`.

## Operational load order

1. Configure the single H871-TOOL root path in `sd_customize`.
2. LOAD `01_CENTRAL-DATABASE/H871_CENTRAL_DATABASE_ENGINE_PHASE02_DRAFT.lsp`.
3. Set `*h871-db-csv-path*` to the CSV in that same folder.
4. LOAD the Central Database Part Filter release.
5. Run the Part Filter command; its precondition validates/reloads and fails closed on invalid database state.

Keep the Engine filename unchanged until the local Customize LOAD path is deliberately updated and tested.


## H871 Part Mass Calculator V1.1 Central Database integration – 2026-12-16

- V1.0 remains unchanged as rollback baseline.
- V1.1 source: `src/part-mass-calculator/release/H871_PART_MASS_CALCULATOR_V1_1_CENTRAL_DATABASE.lsp`.
- V1.1 consumes Process, Material, generated combinations and density approval metadata from the shared Central Database Engine used by Part Filter.
- Every Assembly calculation and Results Browser refresh silently reloads/validates the CSV. Missing Engine or invalid CSV blocks execution; no hardcoded/local density fallback.
- Four approved metals remain 2700/7930/7930/7850 kg/m³; POM/Bakelit/MC/MIKA/PU remain PENDING.
- Other/manual mass DB remains separate and unchanged.
- Legacy PMC density DB is preserved but V1.1 no longer reads/writes it. Density setup points to Central CSV; local Stage 08 approval is disabled.
- Runtime test plan: `src/part-mass-calculator/release/V1_1_CENTRAL_DATABASE_TEST_PLAN.md`.
- Source integration is not yet Modeling 18.1 runtime accepted. Do not replace deployed V1.0 until runtime tests pass.


## Superseded Mass Calculator V1.2 – local storage experiment (do not deploy for current acceptance)

- Latest source: `src/part-mass-calculator/release/H871_PART_MASS_CALCULATOR_V1_2_CENTRAL_DATABASE_LOCAL_DATA.lsp`.
- Data root is the folder containing the loaded calculator LISP file; deploy/load it from the final H871-TOOL Mass Calculator folder.
- Stage reports, audit/diagnostic files and default CSV are stored beside the LISP. Other database/report/CLEAR backups are stored in `OTHER MASS DATA/`.
- No default Home-directory storage or automatic legacy-file migration. Existing Home files are not deleted or modified.
- V1.2 runtime acceptance pending; use `src/part-mass-calculator/release/V1_2_LOCAL_DATA_STORAGE_TEST_PLAN.md` before promoting it to accepted release.

## Mass Calculator V1.2 – self-initializing optional Other database

- Selected test source: `src/part-mass-calculator/release/H871_PART_MASS_CALCULATOR_V1_2_CENTRAL_DATABASE_SELF_INITIALIZING.lsp`.
- Based on V1.1 Central Database integration; V1.0 and V1.1 remain unchanged rollback sources.
- Keeps the existing Windows user Home directory storage paths.
- Missing optional `H871_PMC_OTHER_MASS_DB.lsp` is automatically created as an empty valid database on first read. Both Stage 06 and `H871_PMC_ASSEMBLY_RESULTS_REFRESH` share this path.
- Expected Other subtotal on a fresh machine / after DB deletion: 0.0 kg, 0 rows. A notice explains that prior manual rows cannot be recovered from a deleted file.
- Existing valid DB content is preserved. Existing structurally invalid DB content is not overwritten and should produce an error.
- Central Database Engine/CSV remains required and fail-closed.
- Earlier `V1_2_CENTRAL_DATABASE_LOCAL_DATA.lsp` is a separate storage experiment; do not load it for this acceptance test.
- Runtime test plan: `src/part-mass-calculator/release/V1_2_SELF_INITIALIZING_OTHER_DATABASE_TEST_PLAN.md`.
- Static verification complete; Modeling 18.1 runtime acceptance pending.


## 2026-12-16 – PMC V1.2 shared Central Database runtime confirmation

**Current selected PMC source:** `src/part-mass-calculator/release/H871_PART_MASS_CALCULATOR_V1_2_CENTRAL_DATABASE_SELF_INITIALIZING.lsp`  
**Source blob:** `154a1871d7488c17bdf45f192e54ef04cecad437`

The user has now tested the Mass Calculator table in Creo Elements/Direct Modeling 18.1 and confirmed that it updates according to the shared Central Database CSV. Record this as **E5 user-confirmed runtime PASS for table synchronization in the tested installation**.

Previously confirmed V1.2 workflows remain:
- Missing optional Other DB auto-initializes empty and Results Browser refresh proceeds.
- Other ADD/LIST displays the new manual item and expected subtotal.
- Results Browser refresh includes the manual item and updates totals.
- Stage 06 includes the Other mass correctly.

**Data ownership:** PMC uses the same Central Database Engine/CSV as Part Filter for Process, Material, generated active Process–Material combinations and approved physical-density metadata. The Other/manual mass DB remains separate in the Windows user Home directory.

**Do not overstate acceptance:** this does not prove all CSV edits, invalid/missing CSV fail-closed cases, all approved metals, or all Assembly edge cases. The entire PMC product is not yet fully accepted.

**Next focused action:** perform a controlled catalog-change test using a disposable CSV copy; validate/reload with the Engine, refresh the PMC table, and confirm the changed catalog appears exactly once. Keep the production master CSV untouched.


## 11. H871 Quick Command – current handover (2026-12-21)

**Latest V0.3 runtime evidence:** User confirmed safe selected-result dispatch twice, lowercase `selftest` search, unknown-query Not Found behavior, the no-selection guard message, and close/reopen without error in Modeling 18.1. See `src/quick-command/V03_TEST_PLAN.md` and Sections AB–AC of `docs/API_VERIFICATION_REGISTER.md`.

### Stable baseline
- V0.2 source: src/quick-command/H871_QUICK_COMMAND_CORE_V02.lsp
- Public Modeling command: H871_QUICK_COMMAND
- V0.2 basic query-routing matrix is E5 user-confirmed in Modeling 18.1: load, public dialog, exact alias HQC, prefix H, empty query and unknown query.
- Preserve V0.2 unchanged as the known-good baseline. Do not type Lisp forms into User Input Line; use the public Modeling command.

### Current development candidate
- V0.3 source: src/quick-command/H871_QUICK_COMMAND_CORE_V03.lsp
- Public Modeling command: H871_QUICK_COMMAND_V03
- Test plan: src/quick-command/V03_TEST_PLAN.md
- README: src/quick-command/README.md
- V0.3 is a separate candidate. Modeling 18.1 runtime checks are E5 user-confirmed: selected-result safe dispatch twice, lowercase search, unknown-query Not Found, no-selection guard and close/reopen without error.
- V0.3 uses provisional case-insensitive substring search on command names and H871 aliases, with a dynamic selectable Dialog Generator range.
- Safe diagnostic: H871-QC-V03-SELFTEST (alias HQC3).
- PTC-native Action Routine / UDC entries can be indexed as catalog-only but are blocked from execution until the exact Modeling 18.1 dispatch mechanism is verified.
- No production H871 tools or complete PTC native command catalog have been imported yet.

### Research and compatibility boundary
- The supplied screenshot is the File Tab Search for Command feature, separate from Settings and Recent Files. PTC UI documentation confirms type a command name, select a result, and start it.
- Secondary guide references disagree about whether the native search matches only command names or also descriptions. Compare both query types in the installed Modeling 18.1 UI before claiming exact search parity.
- Later PTC Integration Kit manuals document :after-input, :range and sd-set-range for dynamic result lists. V0.3 uses this pattern, and the user has confirmed the dynamic result/search/selection/dispatch path in Modeling 18.1 for the tested cases; untested edge cases are not implied.
- Later PTC documentation says sd-call-cmds is intended for Action Routine calls inside a User Action and nested calls cannot become interactive. Do not use it as a generic interactive command launcher.
- No public Modeling 18.1 Lisp API for extracting the complete internal Command Finder catalog has been verified. Do not claim full PTC command coverage.

### Next action
Do not repeat the already-confirmed V0.3 checks: safe selected-result dispatch, lowercase `selftest`, unknown-query Not Found, no-selection guard, and close/reopen stability.

Remaining focused checks in Modeling 18.1:
1. Exercise explicit Cancel and then reopen the dialog.
2. Confirm model selection and geometry are unchanged by the self-test and Cancel path.
3. Before registry runtime tests, address KI-021 in a separate candidate: V0.3 currently does not detect duplicate aliases within the same incoming registration list. Same-name replacement is not implemented and should not be tested as if it were supported.
4. After the isolated validation correction and static check, test duplicate alias/name rejection, invalid/unbound action rejection, and confirm rejected registration leaves the registry unchanged.

Only after these checks should we proceed to production H871 command catalog integration. Keep PTC-native Action Routine / UDC dispatch blocked until its exact 18.1 invocation mechanism is independently verified. V0.2 remains unchanged.


## H871 Quick Command – latest V0.3.1 candidate handover (2026-12-21)

- Preserve user-tested V0.3: `src/quick-command/H871_QUICK_COMMAND_CORE_V03.lsp`.
- Isolated registry-validation candidate: `src/quick-command/H871_QUICK_COMMAND_CORE_V031.lsp`.
- Public command: `H871_QUICK_COMMAND_V031`.
- Test plan: `src/quick-command/V031_TEST_PLAN.md`.
- V0.3.1 fixes the source-reviewed KI-021 gap by detecting duplicate aliases within one incoming registration list in both registration functions.
- Static E2 PASS: balanced parentheses/strings; 10 DEFUNs; one dialog; no duplicate DEFUN names; both guards present; no stale V0.3 function namespace references.
- V0.3.1 has **not** been loaded or runtime-tested in Modeling 18.1. Do not treat it as accepted or overwrite V0.3.
- Next: test the V0.3.1 safe self-test and registry rejection/preservation cases in a disposable Modeling 18.1 session, following the dedicated test plan.


## H871 Quick Command – latest V0.3.2 candidate handover (2026-12-21)

- Preserve user-tested V0.3: `src/quick-command/H871_QUICK_COMMAND_CORE_V03.lsp`.
- Preserve V0.3.1 as an audit candidate; it was not runtime-tested. Its source contains an identifier suffix inconsistency, so do not use it as the next test candidate.
- Latest isolated candidate: `src/quick-command/H871_QUICK_COMMAND_CORE_V032.lsp`.
- Public command: `H871_QUICK_COMMAND_V032`.
- Safe test result: `H871-QC-V032-SELFTEST`; aliases `HQC32`, `QC-V032`.
- Test plan: `src/quick-command/V032_TEST_PLAN.md`.
- V0.3.2 uses a shared, non-mutating alias validator in both registration paths. The safe diagnostic checks duplicate aliases after case normalization, collision with an existing alias, undefined action rejection and registry snapshot preservation. It does not mutate the registry or model.
- Static verification: E2 PASS, 253 lines, 13 DEFUNs, one SD-DEFDIALOG; balanced parentheses, no unterminated strings, no duplicate DEFUN names, both registration paths use the shared validator, no EVAL or HANDLER-CASE.
- Modeling 18.1 LOAD and safe registry self-test: E5 user-confirmed PASS (2026-12-21). The user reported the exact expected PASS message for duplicate-alias, catalog-only, collision, invalid-action and registry-preservation checks.
- Remaining V0.3.2 checks: explicit Cancel, close/reopen, unknown-query/no-match and explicit model selection/geometry non-interference.
- Do not treat the remaining UI checks as passed; follow `src/quick-command/V032_TEST_PLAN.md`.
- V0.2 and V0.3 remain unchanged. Do not add production H871 commands or enable PTC-native Action Routine / UDC dispatch yet.


## Quick Command V0.3.2 latest runtime handover – 2026-12-21

- Source: `src/quick-command/H871_QUICK_COMMAND_CORE_V032.lsp`; public command `H871_QUICK_COMMAND_V032`.
- User-confirmed E5 PASS: safe registry self-test displayed the exact expected PASS message (duplicate-alias validation in normal/catalog-only paths, alias collision, invalid-action predicate and registry preservation).
- User-confirmed E5 PASS: pressing Cancel closes the dialog normally and no additional message or error appears; this confirms the tested Cancel/no-visible-dispatch behavior.
- Still pending: close/reopen stability, unknown-query/no-match behavior and explicit model selection/geometry non-interference.
- Preserve V0.2/V0.3 baselines. Do not promote V0.3.2 or register production commands until its remaining acceptance tests are complete.
- User's workflow instruction: when a reported test result matches the stated expected behavior, record it and proceed directly to the next isolated test without asking for redundant approval.


## Quick Command V0.3.2 latest runtime handover – close/reopen update – 2026-12-21

- User-confirmed E5 PASS: after closing the V0.3.2 dialog, invoking `H871_QUICK_COMMAND_V032` again reopened the dialog successfully.
- Already E5 PASS: registry diagnostic and Cancel closure without additional message/error.
- Still pending: unknown-query/no-match behavior and explicit model selection/geometry non-interference.
- Next isolated test: search a clearly unknown token and verify no-match feedback with no action dispatch.


## Quick Command V0.3.2 latest runtime handover – unknown query PASS – 2026-12-21

- User-confirmed E5 PASS: an unknown query (`NOT_EXIST_987`) produced `Matching commands: No match` and the message `H871 QC V0.3.2: no command selected.`
- This confirms the tested no-match/no-selection guard path; no result was selected in this test.
- Remaining V0.3.2 UI check: explicitly confirm current model selection and geometry are unchanged.
