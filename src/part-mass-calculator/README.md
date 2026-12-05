# H871 Part Mass Calculator

Target: **Creo Elements/Direct Modeling 18.1** (not Creo Parametric).

## Confirmed Volume API pattern

The user supplied the working source of ADESIGN Export Volume, which executes successfully in the target Modeling 18.1 environment. It uses:

```lisp
(sd-call-cmds
  (get_vol_prop :for_part :part part :volume)
  :failure nil)
```

Preserve this exact explicit-Part calling pattern. Do not replace it with an implicit current-Part query.

## Confirmed units and formula

User tested a 100 × 100 × 100 mm cube in Modeling 18.1:
- Built-in Analysis > Part > Volume: 1,000,000.
- API return: 1,000,000.0, type LONG-FLOAT.
- Expected geometric volume: 1,000,000 mm³.

The API matched exactly. Volume is accepted as mm³.

Physical density is stored separately in kg/m³. The Density API ×1000 normalization applies only to CAD Density codes, never to Volume.

`Mass_kg = Volume_mm3 × Density_kg_m3 / 1,000,000,000`

## Confirmed Mass Calculator rules

1. User selects an Assembly.
2. Traverse all descendant Part occurrences, including hidden Parts; count every occurrence and do not deduplicate by name/path/geometry.
3. Include all Parts under the Assembly; never filter by viewport drawlist/visibility.
4. Automatically calculate only exact valid Density Instance + Density Base Process–Material mapping pairs.
5. Standard components, imported STEP Parts and all other unmapped Parts are not auto-classified. Enter them manually in `Other`.
6. Assembly Total = valid mapped CAD occurrence masses + valid manual Other row totals.
7. If any CAD occurrence is excluded because mapping is missing/invalid, physical density is unavailable, or Volume fails, show `INCOMPLETE` and the exclusion counts. Other entries do not clear this status.
8. CAD Density mapping codes are separate from physical density values. Never write physical density back to CAD Density fields.

## Mapping

Process / Density Instance: CNC=1, KH=2, CG=3, COVER=4.

Material / Density Base: A6061=6061, SUS201=201, SUS304=304, SS400=400, POM=10, Bakelit=20, MC=30, MIKA=40, PU=50.

The API normalization multiplier is 1000.0 for Density only.

## Stage 01 – collection and Volume

File: `H871_PART_MASS_CALCULATOR_STAGE_01_COLLECT_VOLUME.lsp`

User-confirmed run on Assembly `/05.cum-ve-sinh_do`:
- 22 mapped Part occurrences with Volume.
- 343 unmapped Part occurrences.
- 0 Volume failures among mapped occurrences.
- 530 visited objects (objects, not Parts).

## Stage 02 – Volume unit verification

File: `diagnostics/H871_PMC_VOLUME_API_TEST.lsp`.

User-confirmed 100 mm cube test; API and built-in Volume both returned 1,000,000.0. Volume unit accepted as mm³. No further unit test is required to continue implementation.

## Stage 03 – physical density database

File: `H871_PART_MASS_CALCULATOR_STAGE_03_DENSITY_DATABASE.lsp`.

Commands:
- `H871_PMC_DENSITY_DB_SETUP`: creates the editable database if absent; never overwrites it.
- `H871_PMC_DENSITY_DB_CHECK`: validates the database and writes a report.

Nine material records are present. Physical density values were deliberately initialized to NIL / UNAPPROVED. Do not guess values. User edits approved positive kg/m³ values with source/reference. The checker output has not yet been confirmed by the user.

## Stage 04 – mass calculation engine

File: `H871_PART_MASS_CALCULATOR_STAGE_04_MASS_ENGINE.lsp`.

Command: `H871_PART_MASS_CALCULATOR_STAGE_04`.

**Runtime PASS confirmed by user** on Assembly `/05.cum-ve-sinh_do`:
- 530 objects visited.
- 22 mapped occurrences missing approved physical density.
- 343 unmapped occurrences.
- 0 Volume failures.
- 0 calculated masses because all nine database densities remain NIL.
- Overall status correctly INCOMPLETE.

This validates traversal, occurrence reporting, mapping classification, Volume acquisition and incomplete-status reporting. It does not yet validate a non-zero physical mass calculation because no approved density values have been entered.

### Important Stage 04 debugging lesson

A missing close parenthesis left the report/message block inside the traversal loop. Modeling displayed a modal message on every iteration, and the report captured only a partial traversal. The final correction closed the loop before report generation. Always inspect lexical scope/parenthesis nesting around LOOP, DOLIST and MULTIPLE-VALUE-BIND; a balanced file alone is not sufficient. The corrected source was runtime-tested and produced the full 530 / 22 / 343 / 0 result once per run.

## Stage 05 – Other / Manual Mass

Design contract: `STAGE_05_OTHER_MANUAL_MASS_PLAN.md`.

Manual row fields:
- Item/equipment name.
- Quantity.
- Unit mass (kg).
- Optional note.
- Derived row total = quantity × unit mass.

Stage 05 first implements persistent manual-row management and validation. Final integration with the mapped CAD subtotal follows only after the Other UI/data path is tested. Manual rows must never change CAD classification or clear INCOMPLETE status.

## Runtime acceptance boundary

Source commits and static checks are not Modeling runtime verification. The user must load and test each new stage in Creo Elements/Direct Modeling 18.1. Preserve the existing Part Filter files; Mass Calculator work is isolated under `src/part-mass-calculator/`.


## Stage 05 – Other / Manual Mass manager (initial implementation)

File: `H871_PART_MASS_CALCULATOR_STAGE_05_OTHER_MANUAL_MASS.lsp`.

Commands:
- `H871_PMC_OTHER_SETUP`
- `H871_PMC_OTHER_ADD`
- `H871_PMC_OTHER_EDIT`
- `H871_PMC_OTHER_DELETE`
- `H871_PMC_OTHER_LIST`
- `H871_PMC_OTHER_CLEAR`

The module manages a separate persistent database in the user's home directory. Each row has ID, item name, positive integer quantity, unit mass (kg), and optional note. Row total is derived as quantity × unit mass. The list command writes a report and Other subtotal.

Static syntax scan passed (balanced parentheses, no unclosed string). Dialog value types `:integer`, `:number`, `:string`, and `:boolean` are informed by later PTC Dialog Generator references; exact Modeling 18.1 compatibility is pending runtime test. This stage does not yet integrate the Other subtotal with Stage 04 mapped CAD mass.

Follow `STAGE_05_OTHER_MANUAL_MASS_PLAN.md` for the exact disposable-model test sequence. Do not enter production rows until add/list/edit/delete/clear and persistence are confirmed in Modeling 18.1.


### Stage 05 compatibility correction

The first Add dialog runtime test returned `The keyword :KEY is not allowed.` The Stage 05 source used sequence `:KEY` arguments in ID generation, row lookup and deletion. These have been removed and replaced by explicit `DOLIST` / row-ID matching and `REMOVE-IF`. The corrected file passes static scan; Modeling 18.1 retest is pending.


### Stage 05 runtime update – ADD command PASS (2026-12-03)

User loaded the corrected Stage 05 source in Creo Elements/Direct Modeling 18.1 and confirmed that `H871_PMC_OTHER_ADD` successfully saved a manual row:
- Returned ID: 2.
- Row total: 0.750000 kg.
- Database path: `C:/Users/TKG0106/H871_PMC_OTHER_MASS_DB.lsp`.
- Test arithmetic: quantity 3 × unit mass 0.25 kg = 0.75 kg.

This confirms the corrected Add/ID-generation/save path works at runtime. The returned ID 2 is preserved as observed; do not assume ID 1 is absent or reset the sequence without inspecting the database. Runtime acceptance is still partial: LIST, EDIT, DELETE, CLEAR confirmation, and persistence after reload/restart remain to be tested. Other subtotal integration with mapped CAD mass is not yet complete.


### Stage 05 runtime update – LIST command PASS (2026-12-03)

User ran `H871_PMC_OTHER_LIST` in Creo Elements/Direct Modeling 18.1. The report successfully read two persisted rows from `C:/Users/TKG0106/H871_PMC_OTHER_MASS_DB.lsp`:
- ID 1: kep-dien, quantity 2, unit mass 0.500000 kg, row total 1.000000 kg.
- ID 2: kep-dien, quantity 3, unit mass 0.250000 kg, row total 0.750000 kg.
- Rows: 2; Other subtotal: 1.750000 kg.

This confirms LIST/report reading and subtotal arithmetic at runtime. It also explains why the preceding Add returned ID 2: an ID 1 row already existed. EDIT, DELETE, CLEAR confirmation, and persistence after Lisp reload/restart remain pending runtime tests.


### Stage 05 runtime update – EDIT command PASS (2026-12-03)

User confirmed `H871_PMC_OTHER_EDIT` successfully updated the existing ID 2 row in the persistent Other database:
- ID 1: kep-dien, quantity 2, unit mass 0.500000 kg, row total 1.000000 kg, note `abc`.
- ID 2: tool-cobot, quantity 3, unit mass 2.000000 kg, row total 6.000000 kg, note `nothing`.
- Rows: 2; recalculated Other subtotal: 7.000000 kg.

The reported subtotal matches 2 × 0.5 + 3 × 2.0 = 7.0 kg. This confirms EDIT updates the stored row and LIST/report reflects the edited values and recalculated subtotal. Stage 05 runtime acceptance remains partial: DELETE, CLEAR confirmation, and persistence after Lisp reload/restart remain pending. Other subtotal integration with mapped CAD mass is not yet complete.


### Stage 05 runtime update – DELETE command PASS (2026-12-03)

User confirmed `H871_PMC_OTHER_DELETE` successfully deleted only the selected ID 2 test row and preserved ID 1:
- Remaining row: ID 1, item `kep-dien`, quantity 2, unit mass 0.500000 kg, row total 1.000000 kg, note `abc`.
- Rows: 1; Other subtotal: 1.000000 kg.

This confirms the DELETE path and post-delete LIST/report totals at runtime. ADD, LIST, EDIT and DELETE are now runtime PASS. CLEAR confirmation and persistence after closing/reloading Lisp remain untested. The Stage 05 manager is not yet fully accepted, and Other subtotal integration with mapped CAD mass remains a later step.


### Stage 05 runtime update – persistence after Lisp reload PASS (2026-12-05)

After the reload/persistence check, the user ran `H871_PMC_OTHER_LIST` and the database still contained:
- ID 1: `kep-dien`, quantity 2, unit mass 0.500000 kg, row total 1.000000 kg, note `abc`.
- Rows: 1; Other subtotal: 1.000000 kg.
- Database: `C:/Users/TKG0106/H871_PMC_OTHER_MASS_DB.lsp`.

This confirms the remaining manual row survives the Lisp reload check. Runtime PASS is now confirmed for ADD, LIST, EDIT, DELETE and persistence after reload. The `CLEAR` command/confirmation path remains untested. Integration of the Other subtotal with the mapped CAD mass engine is still a separate future stage; do not mark the full Mass Calculator complete.


## Stage 05 final runtime status (2026-12-05)

User confirmed that after reloading the Lisp module, `H871_PMC_OTHER_LIST` still returned the saved row ID 1 (`kep-dien`, quantity 2, unit mass 0.500000 kg, row total 1.000000 kg) and subtotal 1.000000 kg. Runtime PASS is confirmed for ADD, LIST, EDIT, DELETE and persistence after reload. CLEAR remains untested. This confirms the tested persistence path, not every possible crash/restart scenario.

## Stage 06 – Assembly Total Integration (2026-12-05)

Source: `H871_PART_MASS_CALCULATOR_STAGE_06_ASSEMBLY_TOTAL.lsp`

Command: `H871_PART_MASS_CALCULATOR_STAGE_06`

Plan: `STAGE_06_ASSEMBLY_TOTAL_PLAN.md`

Stage 06 is a separate integration module. It requires Stage 04 and Stage 05 to be loaded first, then checks that their required helper functions are available. It reuses Stage 04's exact mapping, density approval and Volume functions, traverses every Part occurrence under the selected Assembly, reads Stage 05's validated persistent Other rows, and produces a combined report with separate CAD mapped subtotal, Other subtotal and Assembly total.

The report keeps CAD exclusions visible and marks the overall result INCOMPLETE when any Part is unmapped, missing approved physical density, has a Volume failure, or the traversal safety limit is reached. Other/manual rows do not resolve CAD exclusions. No CAD Density properties or source databases are modified.

Static parenthesis/string scan: PASS (balanced depth 0, no negative depth, no unclosed string). GitHub source commit: `ab11e3a03db9c300a2daf0a01f98123fd2a36599`.

**Runtime status: PENDING.** User must test in Creo Elements/Direct Modeling 18.1. On the known unchanged Assembly `/05.cum-ve-sinh_do`, with all physical densities still NIL and the current Other database containing ID 1 = 1.000000 kg, expected results are: 22 mapped occurrences missing density, 343 unmapped, 0 Volume failures, 530 visited objects, CAD subtotal 0.000000 kg, Other subtotal 1.000000 kg, Assembly total 1.000000 kg, status INCOMPLETE. This expectation assumes the model and databases have not changed.
