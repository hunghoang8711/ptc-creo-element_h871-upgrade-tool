# H871 Part Mass Calculator

**Target:** PTC Creo Elements/Direct Modeling 18.1  
**Implementation:** Creo Lisp utility  
**Current release (2026-12-16):** V1.3 Auto Results Browser. User-confirmed in a newly opened Creo Elements/Direct Modeling 18.1 window: after the standard environment setup, running only `H871_PART_MASS_CALCULATOR` and selecting an Assembly opens the Results Browser automatically without the legacy Stage 06 completion popup. Full product acceptance remains scoped; see Section 15.

## 1. Purpose and scope

Calculate mass for Part occurrences under a selected Assembly when each occurrence has an exact valid Density Instance + Density Base mapping. Add manually entered mass for standard components or other items that must not receive inferred CAD material assignments.

This tool is separate from H871 Part Filter. Do not modify preserved Part Filter ver-02/ver-03 sources as part of Mass Calculator work.

## 2. Accepted calculation rules

- Traverse Part **occurrences**, not unique Part definitions. Count repeated instances separately.
- Include hidden Parts. Do not filter by viewport visibility or drawlist state.
- Automatic mass is allowed only when both Density Instance and Density Base match an exact supported mapping.
- Standard components, imported STEP Parts, and unmapped Parts are not assigned inferred material. Exclude them from automatic mass; enter manual values in `Other` when appropriate.
- CAD Density API normalization uses a configurable multiplier: `1000.0` when API values are 1000× Part Properties display values, or `1.0` when API values match the display values. It applies only to Density Instance/Base classification codes. Geometry Volume remains mm³; physical density remains kg/m³. Never apply this multiplier to either physical quantity or the mass formula.
- Physical material density is stored separately in kg/m³. Never write physical density into CAD Density Instance/Base fields.
- Per-occurrence formula:

`mass_kg = Volume_mm3 × density_kg_m3 / 1,000,000,000`

- Assembly total = sum of successfully calculated mapped CAD occurrence masses + sum of valid manual Other row totals.
- Any unresolved/excluded CAD occurrence keeps the overall result `INCOMPLETE`, even if the included subtotal is non-zero.
- Do not infer a density for an unknown material grade or product form.

## 3. Exact CAD mapping

Machining Process → Density Instance:

| Process | Density Instance |
|---|---:|
| CNC | 1 |
| KH | 2 |
| CG | 3 |
| COVER | 4 |

Material convention → Density Base:

| Material | Density Base |
|---|---:|
| A6061 | 6061 |
| SUS201 | 201 |
| SUS304 | 304 |
| SS400 | 400 |
| POM | 10 |
| Bakelit | 20 |
| MC | 30 |
| MIKA | 40 |
| PU | 50 |

The exact pair is required. A valid Process alone or Material alone is not enough.

## 4. Physical density approval database

Physical density is independent of CAD Density fields. Values below are project nominal references in kg/m³, not material-certificate measurements.

| Code | Material | Approved density | Evidence / qualification |
|---:|---|---:|---|
| 6061 | A6061 | 2700 | Aluminum Association nominal 2.70 g/cm³ |
| 201 | SUS201 | 7930 | JIS G 4310 grouped SUS201/SUS202 nominal reference |
| 304 | SUS304 | 7930 | Supplier material reference |
| 400 | SS400 | 7850 | JIS G3101 stock reference |
| 10 | POM | NIL | POM-C vs POM-H not resolved |
| 20 | Bakelit | NIL | Paper/cotton/fabric phenolic form not resolved |
| 30 | MC | NIL | Exact grade/supplier not confirmed |
| 40 | MIKA | NIL | Mineral vs bonded mica sheet/plate not resolved |
| 50 | PU | NIL | Cast polyurethane vs TPU / hardness not resolved |

Stage 08 approval command: `H871_PMC_APPROVE_COMMON_METAL_DENSITIES`. It edits only the separate Home-directory physical-density DB, backs up before writing, refuses to overwrite a different numeric approval, and does not modify CAD properties.

Stage 07 read-only audit command: `H871_PMC_DENSITY_APPROVAL_AUDIT`. Load Stage 04 before Stage 07. Latest user-confirmed post-deployment audit: metadata VALID, 4 active approved numeric densities, 5 pending NIL, 0 inactive.

## 5. Current runtime evidence

### Stage 02 – Volume unit

A 100 × 100 × 100 mm cube produced API Volume = built-in Volume = 1,000,000.0. The accepted unit is mm³.

### Stage 04 – Assembly traversal and classification

User-confirmed test Assembly result:

- 530 objects visited.
- 365 Part occurrences.
- 22 mapped occurrences.
- 343 unmapped occurrences.
- 0 Volume failures.

Traversal is over occurrences and includes hidden Parts. The validated Volume API pattern is recorded in `docs/API_VERIFICATION_REGISTER.md`.

### Stage 05 – Other / manual mass

User-confirmed runtime PASS:
- ADD
- LIST
- EDIT
- DELETE
- Persistence after Lisp reload

Current saved manual row:
- Item: `kep-dien`
- Quantity: 2
- Unit mass: 0.5 kg
- Row total/subtotal: 1.0 kg

CLEAR has been hardened to create a unique backup before clearing a non-empty DB, then reload and verify the DB is empty. Static parenthesis/string scan passed; **Modeling 18.1 runtime is still pending**. Protect the `kep-dien` row: verify the generated backup exists and is readable before the positive CLEAR test, then restore it if it is still required. Verify the cleared state with `H871_PMC_OTHER_LIST`. Do not report CLEAR as passed until user-confirmed runtime output is available.

### Stage 06 – Non-zero Assembly mass

Latest user-confirmed Modeling 18.1 completion output on the test Assembly:

```text
CAD mapped mass: 98.637296 kg (22 occurrences)
Other mass: 1.000000 kg (1 rows)
Assembly total: 99.637296 kg
Density missing: 0
Unmapped: 343
Volume failures: 0
Status: INCOMPLETE
```

The full generated report was subsequently inspected:
- 22 mapped CAD occurrences have status OK.
- All 22 use SS400 at 7850 kg/m³.
- 343 occurrences remain unmapped.
- 0 mapped occurrences have missing approved density.
- 0 Volume failures.
- Independent recalculation of every reported row gives CAD subtotal 98.637295661 kg, matching the report.
- `basse`: Volume 5,315,309.9377363333 mm³ → 41.725183011230214 kg.
- Other subtotal = 1.000000000 kg.
- Assembly total = 99.637295661 kg.

The report arithmetic is independently verified for this Assembly. The status must remain INCOMPLETE because 343 CAD occurrences are unresolved. Only SS400 has been exercised by this non-zero report; the other three approved metals still need representative runtime coverage.

## 6. Current acceptance boundary and next actions

**Accepted for tested scope:** occurrence traversal/classification, Volume unit, Other ADD/LIST/EDIT/DELETE/persistence, Stage 07 density audit, Stage 08 four-metal deployment, Stage 06 non-zero calculation and report-level independent arithmetic.

**Still open:**
1. Stage 05 CLEAR runtime test and safe restoration of `kep-dien`.
2. Runtime coverage of A6061, SUS201 and SUS304 on known Parts.
3. Representative Assemblies and edge cases (repeated occurrences, hidden Parts, no mapped Parts, all-unmapped Assembly, zero/invalid Volume, missing or malformed mapping/density data).
4. Resolve actual material grade/product form before approving POM, Bakelit, MC, MIKA or PU.
5. Reassess the overall product acceptance after the above tests.

Do not mark the entire Mass Calculator product fully accepted until the open acceptance items are resolved or explicitly scoped out by the user.

## 7. Source files

| File | Role |
|---|---|
| `Export_Volume_RootPath_TH.lsp` | Existing Volume export reference |
| `H871_PART_MASS_CALCULATOR_STAGE_01_COLLECT_VOLUME.lsp` | Stage 01 collection |
| `H871_PART_MASS_CALCULATOR_STAGE_03_DENSITY_DATABASE.lsp` | Stage 03 physical-density DB |
| `H871_PART_MASS_CALCULATOR_STAGE_04_MASS_ENGINE.lsp` | Stage 04 mass engine / traversal |
| `H871_PART_MASS_CALCULATOR_STAGE_05_OTHER_MANUAL_MASS.lsp` | Stage 05 manual Other DB |
| `H871_PART_MASS_CALCULATOR_STAGE_06_ASSEMBLY_TOTAL.lsp` | Stage 06 Assembly total |
| `H871_PART_MASS_CALCULATOR_STAGE_07_DENSITY_APPROVAL_AUDIT.lsp` | Stage 07 read-only audit |
| `H871_PART_MASS_CALCULATOR_STAGE_08_APPROVE_COMMON_METAL_DENSITIES.lsp` | Stage 08 guarded approval deployment |

Diagnostics are under `diagnostics/`. Stage plans and density reference research remain in this folder.

## 8. Required development workflow

1. Read `docs/AI_START_HERE.md` and `docs/ENGINEERING_PROJECT_AUDIT_STANDARD.md`.
2. Fetch exact current source from `main`; inspect related docs and history.
3. Identify the precise stage and expected behavior before editing.
4. Make one isolated change; preserve known-good versions and user data.
5. Static-check source and inspect API assumptions.
6. Ask the user to load the exact commit in Modeling 18.1.
7. Record exact output and evidence level; independently recalculate numeric results when possible.
8. Update this README, API register, known issues, lessons, and AI handover when status changes.

A successful load, trace, non-NIL return, or dialog message is not proof of the complete user workflow. Follow the evidence levels in `docs/ENGINEERING_PROJECT_AUDIT_STANDARD.md`.


## 9. Authoritative update – Stage 05 CLEAR accepted; consolidated RC01 created (2026-12-11)

This section supersedes the earlier Stage 05 CLEAR runtime-pending statements above.

### Stage 05 CLEAR runtime evidence

User completed a fresh disposable-data test in Creo Elements/Direct Modeling 18.1:
- Added one test row: TEST-CLEAR, quantity 2, unit mass 1.5 kg, note "Stage05 CLEAR retest".
- LIST before CLEAR returned one row and 3.0 kg subtotal.
- CLEAR completed successfully.
- LIST after CLEAR returned zero rows and 0.0 kg subtotal.
- User confirmed that a backup history file was created after CLEAR.

Evidence classification: **User-confirmed runtime PASS** for the positive CLEAR workflow and backup creation. The earlier ADD/LIST/EDIT/DELETE/persistence evidence remains valid. This test intentionally used disposable test data; it does not restore or recreate the earlier kep-dien row.

### Single-file integration candidate RC01

Created: `src/part-mass-calculator/release/H871_PART_MASS_CALCULATOR_RC01.lsp`.

RC01 consolidates Stage 03 density DB setup/check, Stage 04 calculation helpers, Stage 05 Other manager, Stage 06 Assembly Total, Stage 07 read-only audit and Stage 08 guarded common-metal approval into one loadable LISP source. The Stage 04 standalone diagnostic dialog is omitted; the Stage 06 Assembly selector is exposed as the main command `H871_PART_MASS_CALCULATOR`. Other, density setup/check, audit and approval dialogs remain available as commands in the same file.

Persistent data remains in separate Home-directory database files and backups; these are data files, not additional LISP modules that the user must LOAD. The original Stage files remain unchanged as development references and regression baselines.

Static integration checks on RC01: balanced parentheses (depth 0; no negative depth), no unterminated strings, 54 DEFUN definitions, no duplicate function names, 11 dialog definitions including the main command. **RC01 has not yet been loaded or runtime-tested in Modeling 18.1.** Do not treat it as production accepted until the user completes the single-file test plan in `release/RC01_TEST_PLAN.md`.

### Next acceptance gate

1. Load RC01 only (do not separately load Stage 03/04/05/06/07/08).
2. Run `H871_PART_MASS_CALCULATOR` on the previously tested Assembly.
3. Verify CAD subtotal, Other subtotal, total, occurrence counts, exclusions, INCOMPLETE status and report output.
4. Run the included Other LIST and Density Approval Audit commands from the same loaded file.
5. Confirm no duplicate command/dialog registration errors and no package leakage.

The previously inspected Stage 06 report for the tested Assembly used 22 SS400 occurrences and yielded 98.637295661 kg CAD subtotal. Because the Other DB was intentionally cleared during the CLEAR test, the expected Other subtotal for the RC01 first run is the current saved DB value (currently expected 0.0 kg unless the user separately adds rows). The 343 unmapped occurrences must continue to force INCOMPLETE status.

Do not yet mark the complete Mass Calculator product as production-ready. RC01 is an integration candidate pending target-application runtime acceptance and remaining material/edge-case coverage.


## 10. Authoritative update – RC01 runtime regression checks (2026-12-11)

This update supersedes the RC01 runtime-pending statements in Section 9.

User-confirmed Creo Elements/Direct Modeling 18.1 results after running the consolidated RC01 candidate:

**Main calculation (H871_PART_MASS_CALCULATOR):**
- CAD mapped mass: 98.637296 kg (22 occurrences).
- Other mass: 0.000000 kg (0 rows).
- Assembly total: 98.637296 kg.
- Density missing: 0.
- Unmapped: 343.
- Volume failures: 0.
- Status: INCOMPLETE.
- This agrees with the independently verified CAD subtotal for the same test Assembly. The empty Other subtotal is consistent with the disposable-data CLEAR test; the former kep-dien row was not restored.

**Included Other manager (H871_PMC_OTHER_LIST):**
- Other rows: 0.
- Subtotal: 0.000000 kg.
- Report created successfully.
- Evidence: user-confirmed runtime PASS for reading the empty persistent Other DB in the RC01 workflow.

**Included Density Approval Audit (H871_PMC_DENSITY_APPROVAL_AUDIT):**
- Metadata: VALID.
- Active approved densities: 4.
- Pending: 5.
- Inactive: 0.
- Report created successfully.
- Evidence: user-confirmed runtime PASS for the included read-only audit.

**RC01 acceptance boundary:** Main calculation, Other LIST and Density Approval Audit now have user-confirmed runtime evidence. This does not establish that every administrative command, every dialog, or every package transition has been tested in a clean session. Broader material and Assembly edge-case tests remain open. Do not mark the entire product production-ready yet.

 
## 10. Official release V1.0 – consolidated single-file tool (2026-12-15)

**Official source:** `release/H871_PART_MASS_CALCULATOR_V1_0.lsp`  
**Primary command:** `H871_PART_MASS_CALCULATOR`  
**Target:** PTC Creo Elements/Direct Modeling 18.1

### Command standard
- The sole primary launch command is `H871_PART_MASS_CALCULATOR`, matching the tool name.
- Load the official V1.0 LISP once. Do not load RC01 or individual Stage files alongside it.
- Supporting commands remain namespaced `H871_PMC_*` for Other mass, density maintenance, diagnostics and Browser actions. They are secondary utilities, not alternative launchers.
- Browser test and Stage self-test commands are for validation only.

### Integrated release scope
- Standalone single-file build; RC01 is not a prerequisite.
- Exact Process–Material mapping and separate approved physical-density DB.
- Full Assembly occurrence traversal, including repeated and hidden Parts; no deduplication or viewport drawlist filtering.
- Assembly total = mapped CAD mass + manual Other mass.
- Any unmapped occurrence, missing approved density, Volume failure or traversal safety stop => `INCOMPLETE`.
- Native Graphical Browser with Process–Material groups, Part occurrence rows, subtotals, Other section, Assembly summary and diagnostics.
- Part Note uses the shared `H871_PART_FILTER_NOTE` UDA on the Part Instance, filed in the Modeling file; interoperable with Part Filter ver-03-PARTNOTE.
- CSV export includes visible rows and Assembly Path, with CSV quoting/escaping.
- Results Browser left footer button is repurposed as **Export CSV**, opening a save-location dialog with overwrite confirmation.

### User-confirmed validation evidence
- RC02 loaded alone in a new Modeling window; no RC01 prerequisite.
- Main command `H871_PART_MASS_CALCULATOR` and Results Browser refresh.
- Assembly Results Browser layout and assembly-wide diagnostics.
- Other ADD/LIST/EDIT/DELETE/CLEAR, persistence and backup behavior.
- Part Note synchronization between PMC and Part Filter.
- CSV file content export in the initial default-path implementation.

Reference Assembly after an additional Part was mapped:
- 23 mapped occurrences; 342 unmapped occurrences.
- CAD mapped mass 101.970121 kg; Other 0 kg; Assembly total 101.970121 kg.
- Density missing 0; Volume failures 0; status INCOMPLETE due to unmapped occurrences.

**Outstanding runtime check:** the latest save-location picker and Export CSV footer-button wiring are statically checked, but selecting a custom folder/name and confirming overwrite have not yet been confirmed in Modeling 18.1. Do not mark this specific interaction runtime PASS until tested.

### Engineering rules to preserve
1. CAD Density Instance/Base are mapping codes, not physical density values. Never write physical density into CAD fields.
2. Apply the configured Density API ×1000 normalization only to code comparison; never multiply Volume.
3. Volume unit = mm³; physical density = kg/m³; `mass_kg = volume_mm3 * density_kg_m3 / 1,000,000,000`.
4. Count Part occurrences, including repeated instances and hidden Parts.
5. Do not infer material for standard components, imported STEP Parts or unmapped Parts; use Other for manual mass when appropriate.
6. Keep status INCOMPLETE whenever any occurrence is excluded or unresolved.
7. Keep POM, Bakelit, MC, MIKA and PU density NIL until exact grade/form is approved.
8. Preserve RC01 as rollback and Stage files as engineering references. Do not modify Part Filter ver-02/ver-03 baselines during PMC maintenance.

### Installation
1. In a clean Modeling 18.1 session, LOAD only `H871_PART_MASS_CALCULATOR_V1_0.lsp`.
2. Run `H871_PART_MASS_CALCULATOR` and select the Assembly.
3. Review results, status and diagnostics.
4. Click **Export CSV**, choose the destination and verify the file in Excel/WPS; test overwrite confirmation.

Official source: [H871_PART_MASS_CALCULATOR_V1_0.lsp](release/H871_PART_MASS_CALCULATOR_V1_0.lsp).


---

## 11. Official release V1.1 – shared Central Database integration

**Release source:** `release/H871_PART_MASS_CALCULATOR_V1_1_CENTRAL_DATABASE.lsp`  
**Base:** Official V1.0, preserved unchanged  
**Target:** Creo Elements/Direct Modeling 18.1  
**Status:** Source integration prepared; Modeling 18.1 runtime acceptance required.

### Architecture

V1.1 uses the same Central Database Engine and CSV as Part Filter. It does not maintain its own Process or Material master catalog.

- Process labels and active Process codes come from `h871-db-processes`.
- Material labels, active Material codes, physical density, approval status, source and reference come from `h871-db-materials`.
- A Part is mapped only when its normalized Density Instance AND Density Base pair exists in the Engine-generated active combinations.
- Only records with `DENSITY_STATUS=APPROVED`, a positive numeric density, an active flag and a USER/REFERENCE source are eligible for mass calculation.
- PENDING density remains a recognized classification Material but produces `DENSITY_MISSING` for mass calculation.
- Every Assembly calculation and Results Browser refresh silently reloads/validates the CSV before reading catalogs. Invalid data cannot replace the last valid Engine cache; V1.1 fails closed when status is not VALID.
- The user's Other/manual mass database is unchanged.

### Deployment contract

The current `sd_customize` configuration must load the shared Engine before V1.1 and set `*h871-db-csv-path*` to the same `01-CENTRAL-DATABASE/H871_CENTRAL_DATABASE.csv` used by Part Filter.

1. LOAD the Central Database Engine (existing shared setup).
2. Configure the shared CSV path.
3. LOAD `H871_PART_MASS_CALCULATOR_V1_1_CENTRAL_DATABASE.lsp`.
4. Run `H871_PART_MASS_CALCULATOR`.

No separate PMC physical-density DB is needed by V1.1. The old `H871_PMC_MATERIAL_DENSITY_DB.lsp`, if present, is preserved but is no longer read or written by V1.1. Density Setup directs users to the shared CSV. The old Stage 08 approval action is disabled to prevent edits to a disconnected legacy DB. Update approved density values in the shared CSV, validate with `H871_DB_CHECK`, then reload.

### Runtime acceptance requirements

See `release/V1_1_CENTRAL_DATABASE_TEST_PLAN.md`. Verify clean-session load order, auto-refresh, 4/9/36 catalogs, approved and pending densities, fail-closed behavior, Other CRUD/persistence, Part Note, Results Browser and CSV export. V1.0 remains the rollback release. Do not delete or overwrite existing local data files during deployment.


---

## 12. Superseded V1.2 local-storage experiment (not the selected release)

**Release source:** `release/H871_PART_MASS_CALCULATOR_V1_2_CENTRAL_DATABASE_LOCAL_DATA.lsp`  
**Base:** V1.1 Central Database integration; V1.0 and V1.1 remain unchanged rollback sources.  
**Target:** Creo Elements/Direct Modeling 18.1  
**Status:** Superseded experiment; do not deploy for the current V1.2 acceptance. The selected V1.2 release retains Home-directory storage and self-initializes a missing optional Other database.

### Storage layout

V1.2 captures the directory of the loaded calculator LISP file and stores default data relative to that installation folder. It does not silently fall back to the Windows user Home directory.

- Beside the calculator LISP: Stage 04/06 reports, density audit/diagnostic reports and default CSV export.
- `OTHER MASS DATA/`: `H871_PMC_OTHER_MASS_DB.lsp`, Other report and pre-CLEAR backups.
- The Other data directory is created automatically when first needed.
- If the LISP load directory cannot be determined, the tool stops with an explicit error rather than writing to an unexpected location.
- User-selected custom CSV destinations remain supported; the save dialog now starts in the calculator folder.

### Deployment

1. Keep V1.1 and existing data files as rollback; do not load V1.1 and V1.2 together.
2. Place V1.2 in the deployed Mass Calculator folder under H871-TOOL.
3. LOAD V1.2 from that installed location (not from a temporary Downloads folder).
4. Run `H871_PART_MASS_CALCULATOR`; verify Stage 06 report is beside the LISP.
5. Run `H871_PMC_OTHER_SETUP`; verify the folder `OTHER MASS DATA` is created beside the LISP and the database is created inside it.
6. Add a disposable Other row, LIST it, reload the LISP and LIST again to confirm persistence.
7. Open Results Browser and export CSV without choosing a custom location; verify the default CSV is beside the LISP. Also test custom save location.

### Migration safety

V1.2 does not delete, move or overwrite the former Home-directory files. Existing Other database content must be copied manually into the new `OTHER MASS DATA/H871_PMC_OTHER_MASS_DB.lsp` only after backup and path verification. Do not run setup over an existing file. The user's current Other DB was recreated empty after the earlier deletion; V1.2 does not restore the lost row automatically.

### Acceptance boundary

Static source checks do not prove Windows path creation or Creo Modeling 18.1 runtime behavior. User confirmation is required for directory creation, ADD/LIST/EDIT/DELETE/CLEAR, persistence, Stage 06 report path, Results Browser CSV default path and custom CSV save path.

## 13. Official release V1.2 – self-initializing optional Other database

**Release source:** `release/H871_PART_MASS_CALCULATOR_V1_2_CENTRAL_DATABASE_SELF_INITIALIZING.lsp`  
**Base:** V1.1 Central Database integration; V1.0 and V1.1 remain unchanged rollback sources.  
**Target:** Creo Elements/Direct Modeling 18.1  
**Status:** Source prepared; runtime acceptance pending.

V1.2 preserves the established Windows user Home directory storage locations. It changes only the missing-file behavior for the optional Other / Manual Mass database:

- If `H871_PMC_OTHER_MASS_DB.lsp` is absent, the read function creates a valid empty database, reloads it and continues.
- The first automatic initialization displays a notice that the database was missing and initialized empty. Any rows in a deleted file cannot be recovered by the tool.
- Stage 06 and `H871_PMC_ASSEMBLY_RESULTS_REFRESH` both use the same read function, so neither should stop solely because the optional Other DB is absent.
- Other subtotal is 0.0 kg / 0 rows until manual entries are added.
- Existing valid Other DB data is preserved and loaded normally.
- Existing files with invalid row structures are not overwritten; the tool reports an error.
- Central Database Engine and CSV remain mandatory and fail-closed. No changes to density approval or CAD mass rules.
- `H871_PMC_OTHER_SETUP` remains available, but is no longer required before calculation or Results Refresh.

The earlier `V1_2_CENTRAL_DATABASE_LOCAL_DATA.lsp` is a separate local-storage experiment and is **not** the V1.2 release selected here. Do not deploy it for this test. Follow `release/V1_2_SELF_INITIALIZING_OTHER_DATABASE_TEST_PLAN.md`.


---

## 14. V1.2 runtime update – shared Central Database table synchronization (2026-12-16)

This section supersedes the V1.2 runtime-pending statement in Section 13 for the specific tested workflows below.

**Selected release:** `release/H871_PART_MASS_CALCULATOR_V1_2_CENTRAL_DATABASE_SELF_INITIALIZING.lsp`  
**Source blob at time of verification:** `154a1871d7488c17bdf45f192e54ef04cecad437`  
**Target:** PTC Creo Elements/Direct Modeling 18.1

### User-confirmed runtime evidence

The user tested the Mass Calculator and confirmed that its data table updates according to the shared Central Database CSV. This is E5 user-confirmed runtime evidence for shared-table synchronization in the tested installation.

The following V1.2 workflows were also previously confirmed by the user:
- Missing optional Other DB auto-initializes empty; Results Browser refresh proceeds.
- Other item ADD/LIST returns the expected item and subtotal.
- Results Browser refresh includes the manual Other item and updates the subtotal/Assembly total.
- Stage 06 includes the manual Other mass correctly.

### Shared data ownership

- Shared Central Database CSV + Engine: Process catalog, Material catalog, generated active Process–Material combinations, physical density and approval metadata.
- PMC V1.2 reads/reloads the shared database; it does not maintain a separate Process/Material master catalog.
- Other/manual mass remains a separate persistent Home-directory database and is added to the Assembly total independently.
- V1.0 and V1.1 remain unchanged rollback sources. The superseded V1.2 local-storage experiment is not the selected release.

### Acceptance boundary

**Accepted for the tested scope:** shared CSV-backed Mass Calculator table synchronization and the four V1.2 workflow checks listed above.

**Still not established by this update:** every CSV mutation scenario, invalid/missing Central CSV handling in the current session, representative runtime coverage for A6061/SUS201/SUS304, and all Assembly/database/Volume edge cases. Do not mark the entire Mass Calculator product fully accepted.

### Next test

Use a disposable copy of the Central CSV for a controlled valid catalog change, run Engine CHECK/RELOAD, then refresh the PMC table and verify the changed catalog appears exactly once. Preserve the production CSV and existing user data.


## 15. Official release V1.3 – automatic Results Browser (2026-12-16)

**Official source:** `release/H871_PART_MASS_CALCULATOR_V1_3_AUTO_RESULTS_BROWSER.lsp`  
**Source blob:** `8f6302e2be2f56b10e84c6218a4299947608292f`  
**Primary command:** `H871_PART_MASS_CALCULATOR`  
**Target:** PTC Creo Elements/Direct Modeling 18.1  
**Branch:** `main`

### Released behavior

The primary command now runs the integrated Results Browser workflow directly. After selecting an Assembly and confirming, the interactive Assembly Results Browser opens automatically; the legacy Stage 06 completion message window is not shown.

The V1.3 source was already committed to `main` before this final runtime confirmation. This update records the final acceptance evidence and makes V1.3 the current release. V1.2 and earlier sources remain historical rollback versions; V1.0 remains the preserved original consolidated baseline.

### User-confirmed clean-session runtime evidence (E5)

On 2026-12-16, after replacing the invalid Central Database CSV with the canonical repository CSV, the user:
1. Opened a new PTC Creo Elements/Direct Modeling window.
2. Ran only `H871_PART_MASS_CALCULATOR` (no manual loading of the PMC LISP in that new window was needed for the tested configured environment).
3. Selected the Assembly.
4. Confirmed that the Results Browser appeared directly.

**Result: PASS** for the primary command → Assembly selection → automatic Results Browser workflow in the tested clean Modeling window. The legacy completion popup did not interrupt the workflow.

### Central Database diagnostic lesson

A prior V1.3 attempt stopped with a Central Database invalid-CSV message. Engine CHECK reported 4 Processes and 11 Materials but `Status: INVALID`; Engine STATUS consequently showed `INVALID - CACHE NOT REPLACED`, no loaded version/path and zero cached records. Replacing the CSV with the canonical file from `database/H871_CENTRAL_DATABASE.csv` resolved the issue, and the new-window runtime test passed.

Operational rule: when `H871_DB_CHECK` reports INVALID, inspect `H871_CENTRAL_DATABASE_CHECK.txt` and restore/compare against the canonical repository CSV. Do not treat `H871_DB_STATUS` showing an empty cache as proof that the Engine source code is defective. `H871_DB_CHECK` validates without replacing cache; `H871_DB_RELOAD` performs validation and cache replacement. Confirm CHECK=VALID, then RELOAD and STATUS before debugging the PMC adapter.

### Current installation / command rule

- Keep the shared Central Database Engine and its CSV path configured by the existing Modeling startup customization.
- In an already configured new Modeling window, the primary user workflow is simply `H871_PART_MASS_CALCULATOR`.
- Select the target Assembly; the Results Browser opens automatically.
- Do not load V1.2, V1.0, RC01 or individual Stage sources alongside V1.3.
- Supporting `H871_PMC_*` commands remain available for manual Other mass, audit and Browser operations.

### Version cleanup policy

- V1.3 is the current release.
- Preserve V1.2 self-initializing, V1.1 and V1.0 as historical rollback sources.
- Preserve RC01 and individual Stage sources as engineering history/regression references.
- Remove only the superseded V1.2 local-storage experiment and its dedicated test plan; it is not a supported release and must not be deployed.
- Keep the shared Central Database CSV as the sole Process/Material/density master data source. Other/manual mass remains a separate persistent user database.

### Remaining acceptance boundaries

This E5 result confirms the clean-session primary launch and automatic Results Browser behavior only. It does not independently verify every calculation edge case, all approved material runtime coverage, invalid/missing CSV recovery, every Other command, or custom CSV save/overwrite behavior. Maintain the existing acceptance boundaries in Sections 5–8 and 10–14; do not label the entire product fully accepted.


## 16. Density API multiplier – workstation configuration (2026-12-19)

The V1.3 source exposes one machine-specific setting near the beginning of Stage 04:

```lisp
(defparameter *h871-pmc-s04-density-api-multiplier* 1000.0)
```

Change only the numeric value:
- `1000.0`: use when the Modeling software/API reports CAD Density Instance/Base values scaled for the kg-unit configuration.
- `1.0`: use when the Modeling software/API reports those values directly for the mg-unit configuration.

The multiplier normalizes both CAD Density Instance (Process code) and Density Base (Material code), exactly as the Part Filter ver-03 configurable pattern does. It does **not** multiply Geometry Volume (mm³) or physical density (kg/m³). A non-positive or non-numeric setting is rejected by the mapping functions rather than used for division.

**Exact source location:** `H871_PART_MASS_CALCULATOR_V1_3_AUTO_RESULTS_BROWSER.lsp`, approximately lines 254–263, under the comment `MACHINE-SPECIFIC DENSITY API SCALE`. After changing the value, reload the updated PMC LISP in Creo Modeling before running the calculator. The current committed default remains `1000.0`.

**2026-12-19 source update:** configurable multiplier and positive-value guard committed to `main`; source blob `f43f884513281977d09c9bd7d9e849f9e8e16687`. The Part Filter source was inspected and its corresponding setting is `*h871-pf-db-v03-density-api-multiplier*` in `src/part-filter/release/H871_PART_FILTER_VER_03_CENTRAL_DATABASE.lsp`. No Part Filter source was changed.


## 11. V1.1 candidate – bulk deletion and reusable Other IDs

Development candidate: `release/H871_PART_MASS_CALCULATOR_V1_1_CANDIDATE.lsp` on branch `feature/pmc-other-bulk-delete`. V1.0 remains the official production release until V1.1 passes Modeling 18.1 runtime tests.

### Requested behavior implemented in the candidate

- Other Delete dialog accepts multiple IDs separated by semicolons, e.g. `1;2;5;6`.
- A separate `Delete ALL Other Items` checkbox clears all rows.
- The complete ID list is validated before writing. If any requested ID does not exist or the input is malformed, the operation is cancelled without partially deleting rows.
- A backup of the current Other database is created before deletion.
- The saved database is read back and checked to verify that the requested IDs are absent.
- New ID allocation starts at 1 and selects the lowest currently unused positive ID. Existing IDs are skipped. Example: IDs 1, 3, 4 exist → next new ID is 2; after 2 is filled, next is 5. Deleted IDs may be reused.

### Runtime test plan (pending)

1. Use a disposable copy of the Other database or add test rows with IDs 1 through 6.
2. Run `H871_PMC_OTHER_DELETE`, enter `1;2;5;6`, leave Delete ALL unchecked, and verify only those four IDs are removed.
3. Run `H871_PMC_OTHER_LIST` and confirm IDs 3 and 4 remain.
4. Add a new row and verify the lowest free ID is assigned (expected 1 after the above deletion).
5. Test a mixed valid/missing list, e.g. `1;999`; confirm no rows are deleted.
6. Test malformed input and an empty ID field; confirm safe cancellation.
7. Test Delete ALL on disposable rows; verify the database is empty and a pre-delete backup exists.
8. Test an empty database with Delete ALL; expect a safe no-op message.
9. Reload the LISP and verify existing rows and ID allocation remain correct.

**Evidence boundary:** source implementation is committed to the feature branch. Modeling 18.1 runtime validation is pending; do not replace V1.0 or claim V1.1 PASS until the user confirms the test results.
