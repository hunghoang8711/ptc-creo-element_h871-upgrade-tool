# H871 Part Mass Calculator

Target: **Creo Elements/Direct Modeling 18.1** (not Creo Parametric).

## Confirmed Volume API pattern

The user supplied the working source of ADESIGN Export Volume, which executes successfully in the target Modeling 18.1 environment. It uses:

```lisp
(sd-call-cmds
  (get_vol_prop :for_part :part part :volume)
  :failure nil)
```

The Mass Calculator must preserve this exact explicit-Part calling pattern. Do not replace it with an implicit current-Part query. The user's exporter accepts only numeric values greater than zero as valid measurements.

The user's CSV labels the output `Volume_mm3` and derives `Volume_cm3` as `(/ volume 1000.0d0)`. Its source comment explicitly asks the operator to verify that **Analysis > Part > Volume** displays mm3 before use. Therefore:

- Compatibility of the API call with the user's Modeling 18.1 environment is evidenced by the working exporter and Stage 01 runtime.
- The API return unit should still be confirmed against Modeling's built-in Part Volume measurement and a known geometry before mass calculation is enabled.
- Do not apply the Density API's ×1000 normalization factor to Volume.

## Stage 01 runtime snapshot – 2026-12-02

Latest run reported:
- Mapped Parts with Volume: **22**
- Unmapped: **343**
- Volume failures: **0**
- Visited objects: **530**

This confirms a successful initial collection/measurement run for the tested Assembly. It does not prove complete hidden-Part inclusion or every occurrence edge case. The 343 unmapped occurrences are excluded from automatic calculation; do not infer material or mass for them.

## Confirmed Mass Calculator workflow

1. User selects an Assembly.
2. The collector traverses all descendant Part occurrences, including hidden Parts; each occurrence is counted separately.
3. Only a Part with a valid exact Density Instance + Density Base pair from the established Process–Material mapping is eligible for automatic Volume and mass calculation.
4. Standard components, imported STEP Parts and all other unmapped Parts are not auto-classified. The user enters them manually in the **Other** section (item/equipment name, quantity, unit mass and note).
5. Assembly Total = sum of valid automatically calculated mapped-Part occurrence masses + valid Other row totals.
6. If any collected Part is excluded because its mapping is missing/invalid, physical density is unavailable, or Volume measurement fails, show **INCOMPLETE** and the excluded count. A manual Other entry must not silently mark the CAD-derived result as complete.
7. Keep CAD Density mapping codes separate from physical material density (kg/m³) in the calculator's own editable material database.

## Diagnostic

`diagnostics/H871_PMC_VOLUME_API_TEST.lsp` provides a selection dialog for one or more Parts. It uses the exact API call pattern from the working exporter and prints each Part's raw return value and Lisp type.

1. Save a disposable test model.
2. Create a solid cube measuring 100 × 100 × 100 mm.
3. Load the diagnostic LISP.
4. Run command `H871_PMC_VOLUME_API_TEST` (or select the dialog command in Modeling).
5. Select the cube and execute.
6. Compare the raw value with **Analysis > Part > Volume**.
7. Expected geometric volume: 1,000,000 mm³ = 1,000 cm³ = 0.001 m³.
8. Repeat with a second Part of a different known volume.
9. Select two distinct instances of the same shared Part in an Assembly, if the selection UI exposes them independently; otherwise validate the Assembly traversal in the next stage.

## Formula after units are verified

If Volume is mm³ and physical Density is kg/m³:

`Mass_kg = Volume_mm3 * Density_kgm3 / 1,000,000,000`

If Volume is cm³:

`Mass_kg = Volume_cm3 * Density_kgm3 / 1,000,000`

## Acceptance gates

- Volume call executes in Modeling 18.1 for selected Parts.
- Return value is numeric and greater than zero for solid Parts.
- Return type and unit are recorded.
- Two different Parts produce their own distinct expected values.
- Repeated instances are counted once per occurrence.
- The result agrees with a known geometry and built-in measurement within modeling tolerance.
- Mass remains disabled until both Volume units and physical Density units are confirmed.

## Stage 02 – Volume unit verification (accepted by user, 2026-12-02)

User tested a 100 × 100 × 100 mm cube in Modeling 18.1 and supplied the raw diagnostic output:
- Built-in Analysis > Part > Volume: **1,000,000**.
- Expected geometric volume: **1,000,000 mm³**.
- `get_vol_prop :for_part :part part :volume` returned **1,000,000.0**.
- Lisp return type: **LONG-FLOAT**.
- Diagnostic summary: **1 valid numeric result, 0 failures**.

**Conclusion:** The API value matches the expected volume in mm³ exactly (0% difference). The user confirmed that this verification step is accepted and instructed development to proceed. Use mm³ as the calculator Volume unit.

The diagnostic writes raw values and Lisp return types to `H871_PMC_VOLUME_API_TEST.txt` in the user's home directory and prints them to Lisp output.


## Stage 03 – Physical Density database prototype

File: \`H871_PART_MASS_CALCULATOR_STAGE_03_DENSITY_DATABASE.lsp\`

Commands:
- \`H871_PMC_DENSITY_DB_SETUP\`: creates \`H871_PMC_MATERIAL_DENSITY_DB.lsp\` in the user's home directory if it does not already exist. It never overwrites an existing database.
- \`H871_PMC_DENSITY_DB_CHECK\`: loads and validates the database and writes \`H871_PMC_DENSITY_DB_CHECK.txt\` to the user's home directory.

The generated database contains the nine known material codes/names (A6061, SUS201, SUS304, SS400, POM, Bakelit, MC, MIKA, PU), but all physical density values are deliberately \`NIL\` and marked \`UNAPPROVED\`. No density values are guessed. The user edits the database file in a text editor and enters approved positive values in kg/m³, along with source/reference information.

Stage 03 is a database foundation/prototype. It does not yet calculate mass, modify CAD properties, or provide the final in-Modeling density editor UI. Runtime validation in Modeling 18.1 is pending.


## Stage 04 – Mass calculation engine prototype

File: \`H871_PART_MASS_CALCULATOR_STAGE_04_MASS_ENGINE.lsp\`

Command: \`H871_PART_MASS_CALCULATOR_STAGE_04\`

The engine:
- selects an Assembly and iteratively traverses descendant objects;
- preserves each encountered Part occurrence (no name/path deduplication and no viewport visibility filter);
- matches the exact Density Instance + Density Base pair;
- reads the Stage 03 database from the user's home directory;
- calculates mass only when Volume is a positive number and the material record is active, has a positive physical density, and has source USER or REFERENCE;
- marks missing/unapproved physical density as DENSITY_MISSING;
- marks invalid Volume as VOLUME_FAILED and missing/unknown mapping as UNMAPPED;
- writes a detailed report to \`H871_PART_MASS_CALCULATOR_STAGE_04.txt\`;
- reports the mapped mass subtotal and overall COMPLETE/INCOMPLETE status.

The Stage 04 output is a mapped-CAD subtotal only. Manual Other rows, the final results window, and the in-Modeling material editor are not implemented yet. Since the generated database currently has NIL densities, mapped occurrences will correctly be reported as DENSITY_MISSING and no mapped mass will be calculated until approved values are entered.

Runtime testing in Modeling 18.1 is required before treating the engine as validated.
