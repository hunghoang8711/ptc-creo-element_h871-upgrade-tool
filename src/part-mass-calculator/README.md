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

- Compatibility of the API call with the user's Modeling 18.1 environment is evidenced by the working exporter.
- The API return unit should still be confirmed against Modeling's built-in Part Volume measurement and a known geometry before mass calculation is enabled.
- Do not apply the Density API's ×1000 normalization factor to Volume.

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

## Mass Calculator technical decisions

- Separate standalone tool; do not modify Part Filter ver-02/ver-03 sources.
- Assembly is selected explicitly by the user.
- Count **each Part instance occurrence** separately; never deduplicate by shared Part definition/name.
- Traverse the selected Assembly hierarchy and collect Part instances. Use a safe traversal strategy; avoid uncontrolled recursion because stack overflow has occurred in this Modeling 18.1 environment.
- Apply the established Part Filter mapping by exact Density Instance/Base pair. The known mapping values are mapping codes, not physical material density.
- The exporter's API uses `:instance` and `:contents` in `sd-inq-part-density`; keep those semantics and conversion behavior when reading the mapping pair.
- Group recognized Parts on one results page into Process–Material sections (e.g. CNC-SUS304). Unmapped Parts must be reported separately and excluded from the calculated total until mapped.
- Add an editable Other section for manually entered equipment/item masses.
- A second tab holds a hybrid material-density table: preloaded reference values, user-editable values, and user-added materials. Store physical density separately from Density Instance/Base mapping codes.
- Sum all instance masses plus Other item masses for the Assembly total.
- Do not assume viewport visibility filtering from ADESIGN Export Volume applies to the Mass Calculator. The exporter explicitly filters through `sd-inq-vp-drawlist-member-p`; Assembly mass needs a deliberate all-components vs visible-components policy.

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
