# H871 Part Mass Calculator

**Target:** PTC Creo Elements/Direct Modeling 18.1  
**Implementation:** Creo Lisp utility  
**Status as of 2026-12-05:** Core non-zero calculation and report arithmetic verified for one test Assembly. Stage 05 CLEAR runtime and broader material/Assembly acceptance remain open.

## 1. Purpose and scope

Calculate mass for Part occurrences under a selected Assembly when each occurrence has an exact valid Density Instance + Density Base mapping. Add manually entered mass for standard components or other items that must not receive inferred CAD material assignments.

This tool is separate from H871 Part Filter. Do not modify preserved Part Filter ver-02/ver-03 sources as part of Mass Calculator work.

## 2. Accepted calculation rules

- Traverse Part **occurrences**, not unique Part definitions. Count repeated instances separately.
- Include hidden Parts. Do not filter by viewport visibility or drawlist state.
- Automatic mass is allowed only when both Density Instance and Density Base match an exact supported mapping.
- Standard components, imported STEP Parts, and unmapped Parts are not assigned inferred material. Exclude them from automatic mass; enter manual values in `Other` when appropriate.
- CAD Density API normalization ×1000 applies only to Density codes. Geometry Volume is mm³.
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


## Selected Parts Mass Calculator – Results Browser (started 2026-12-11)

The new Selected Parts workflow is tracked separately from the existing Assembly Total tool. The agreed plan and source research are documented in `selected-parts/README.md`.

The UI will reuse the native Graphical Browser / Browser Tree approach researched in H871 Part Filter ver-02 and ver-03-rebuild. Part Filter source files remain protected and unchanged. The old UICT Display Table / hidden Browser bridge is not the active base.

Planned Results: one visible Results window/page with Process–Material group sections, Part occurrence rows (Volume, physical Density, Mass, status and path), group subtotals, Other/manual equipment and combined total. A separate Material Density view will show all nine material records and approval state.

**Current status:** plan and source audit saved on `feature/pmc-selected-parts-results`; no Selected Parts Results UI runtime claim yet. Confirm Part selection entry method and Other database scope before implementing those workflows.


## 10. Official release V1.0 – consolidated single-file tool (2026-12-15)

**Official source:** `release/H871_PART_MASS_CALCULATOR_V1_0.lsp`  
**Primary command:** `H871_PART_MASS_CALCULATOR`  
**Target:** PTC Creo Elements/Direct Modeling 18.1  
**Release lineage:** RC02 Candidate, including the integrated Assembly Results Browser, Other manager, Part Note integration and CSV export.

### User-facing command standard

- The only primary launch command is `H871_PART_MASS_CALCULATOR`. Keep this exact full command because it matches the tool name and is already the user-confirmed standalone entry point.
- Load the official V1.0 LISP once; do not load RC01 or individual Stage files alongside it.
- Supporting commands remain namespaced under `H871_PMC_*` for database maintenance, diagnostics and Results Browser actions. They are secondary maintenance commands, not alternative launchers.
- `H871_PMC_ASSEMBLY_RESULTS_BROWSER_TEST` and Stage self-test commands are test utilities, not normal production launch commands.

### Release scope and integrated features

- Single-file standalone load; RC01 is no longer a prerequisite.
- Exact Process–Material mapping and approved physical-density database.
- Full Assembly occurrence traversal, including repeated and hidden Part occurrences; no deduplication and no viewport drawlist filtering.
- CAD mapped mass + manually entered Other mass = Assembly total.
- Any unmapped occurrence, missing approved density, Volume failure or traversal safety stop results in `INCOMPLETE`.
- Native Graphical Browser with Process–Material groups, occurrence rows, subtotals, Other section, Assembly summary and diagnostics.
- Part Note read/write uses the shared `H871_PART_FILTER_NOTE` UDA on the Part Instance, filed in the Modeling file. This is interoperable with Part Filter ver-03-PARTNOTE.
- CSV export includes visible result rows and the Assembly Path column; CSV fields are quoted/escaped.
- The Results Browser's former unused left footer button is assigned to **Export CSV**; the file dialog requests a save location and confirms overwrite.

### Validation evidence

User-confirmed runtime PASS:
- RC02 loaded alone in a new Modeling window; no RC01 prerequisite.
- Main command `H871_PART_MASS_CALCULATOR` and Results Browser refresh.
- Assembly Results Browser layout and assembly-wide diagnostics.
- Other ADD/LIST/EDIT/DELETE/CLEAR, persistence and backup behavior.
- Part Note synchronization between PMC and Part Filter.
- CSV content export in the earlier default-path implementation.

Known test result on the reference Assembly after an additional Part was mapped:
- 23 mapped occurrences; 342 unmapped occurrences.
- CAD mapped mass 101.970121 kg; Other 0 kg; Assembly total 101.970121 kg.
- Density missing 0; Volume failures 0; status INCOMPLETE due to unmapped occurrences.

**Evidence boundary:** the latest save-location picker and Export CSV footer-button wiring in the V1.0 source were statically checked, but the exact interactive file-picker workflow (choose another folder/name and overwrite confirmation) has not yet been confirmed by a user runtime test in Modeling 18.1. Do not mark that specific interaction as runtime PASS until tested. This does not invalidate the previously confirmed CSV writing behavior.

### Engineering rules to preserve

1. Never write physical density into CAD Density Instance/Base fields; they are mapping codes.
2. Normalize Density API values by the configured ×1000 factor only for code comparison. Never multiply Volume.
3. Volume is mm³; physical density is kg/m³; mass formula is `Volume_mm3 * density_kg_m3 / 1,000,000,000`.
4. Count Part occurrences, not unique Part definitions. Include hidden Parts.
5. Do not infer materials for standard components, imported STEP Parts or unmapped Parts. Use Other for manual mass when appropriate.
6. Preserve INCOMPLETE status whenever any occurrence is excluded or calculation is unresolved.
7. Keep POM, Bakelit, MC, MIKA and PU density values NIL until exact grade/form is approved.
8. Preserve the RC01 production source as rollback and keep original Stage files as engineering references. Do not edit Part Filter ver-02/ver-03 baselines as part of PMC maintenance.

### Installation / launch

1. In a clean Modeling 18.1 session, LOAD only `H871_PART_MASS_CALCULATOR_V1_0.lsp`.
2. Run `H871_PART_MASS_CALCULATOR`.
3. Select the Assembly and review the Result Browser, status and diagnostics.
4. Use the Browser's **Export CSV** button to choose the destination path. Confirm the file opens correctly in Excel/WPS and test overwrite behavior.

For the official release source, see [H871_PART_MASS_CALCULATOR_V1_0.lsp](release/H871_PART_MASS_CALCULATOR_V1_0.lsp).
