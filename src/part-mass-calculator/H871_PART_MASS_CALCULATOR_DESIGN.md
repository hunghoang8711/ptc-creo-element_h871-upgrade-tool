# H871 Part Mass Calculator – Technical Design

**Target:** PTC Creo Elements/Direct Modeling 18.1  
**Implementation:** standalone Lisp tool  
**Status:** Stage 01 collection prototype runtime-tested; Stage 02 Volume unit accepted by user (mm³); Stage 03 physical-density database prototype committed, pending runtime validation. Full Assembly occurrence traversal and hidden-Part inclusion still require acceptance tests.

## 1. Scope and non-goals

The tool calculates the mass of mapped Part instances under one user-selected Assembly and adds manually entered equipment/items. It is independent of H871 Part Filter. It must not edit or replace Part Filter ver-02/ver-03 files.

Initial release is read-only with respect to CAD geometry and Density properties. User edits to the material database are stored by the tool, not written back to CAD Density fields.

## 2. User workflow

1. Start H871 Part Mass Calculator.
2. Select one Assembly.
3. Collect descendant Part occurrences.
4. Read Density Instance and Density Base for each occurrence.
5. Match the exact pair to the approved mapping table.
6. Measure Volume only for mapped Part occurrences.
7. Resolve physical material Density from the tool's hybrid material database.
8. Calculate mass for each eligible occurrence only after Volume units are verified.
9. Display one Mass Calculation page, grouped into Process–Material sections.
10. Let the user add/edit/delete rows in the Other section for standard components, imported STEP Parts, and other objects not represented by a valid Process–Material pair.
11. Display the Assembly total and calculation completeness status.
12. Open the second Material Density page to inspect/edit/add physical density records.

## 3. CAD API adapter

### 3.1 Volume

Use the exact call from the user's working Modeling 18.1 ADESIGN Export Volume LISP:

```lisp
(sd-call-cmds
  (get_vol_prop :for_part :part part :volume)
  :failure nil)
```

Validation in the existing exporter is `(and (numberp volume) (> volume 0))`.

Never omit the explicit `:part part` argument. Never substitute the current Part implicitly.

### 3.2 Density mapping fields

The user's exporter reads the mapping values with:

```lisp
(sd-inq-part-density part :instance)
(sd-inq-part-density part :contents)
```

It converts them for display/export using:

```lisp
(sd-sys-to-user-units :density density)
```

Preserve these API semantics. In the existing CSV naming, `:instance` is DensityInstance and `:contents` is DensityBase. These are mapping codes, not physical kg/m³ material density.

### 3.3 Assembly traversal

Use the known Modeling object-tree primitives:
- `sd-inq-obj-children`
- `sd-inq-part-p`
- `sd-inq-assembly-p`
- `sd-inq-obj-basename`

The selected Assembly is the traversal root. The traversal must preserve occurrence identity and count every Part occurrence. Do not deduplicate by basename, shared definition, path string, or geometry identity without proving that doing so preserves occurrence count.

Use an iterative stack/queue or another bounded traversal strategy. Uncontrolled recursion is prohibited due to a prior stack-overflow failure in this Modeling 18.1 project. Stage 01 uses an explicit stack and a 100,000-object safety limit. It does not deduplicate by object name/path because every occurrence must be counted. Runtime tests must confirm that `sd-inq-obj-children` exposes every assembly occurrence as expected in Modeling 18.1.

### 3.4 Visibility policy

The collector includes all descendant Parts, including hidden/not-drawn Parts. It must not use `sd-inq-vp-drawlist-member-p` as a filter. This is explicitly confirmed by the user.

## 4. Mapping rules

Use exact Density Instance + Density Base pair matching, with AND semantics. Do not search the textual UI labels in CAD objects. Do not treat missing values as zero.

### Process / Density Instance

| Label | Code |
|---|---:|
| CNC | 1 |
| KH | 2 |
| CG | 3 |
| COVER | 4 |

### Material / Density Base

| Label | Code |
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

Only exact recognized pairs are included in automatic Process–Material calculation sections. Any unmapped or partially missing pair is reported as excluded and is not assigned an inferred material or a zero mass.

## 5. Physical material density database

Physical Density is a separate property from the CAD Density mapping codes.

Suggested record:
- `material_code` (unique key)
- `material_name`
- `physical_density_kg_m3` (positive number)
- `source` = REFERENCE or USER
- `is_user_edited` (boolean)
- `active` (boolean)
- `updated_at` (optional timestamp)

Hybrid behavior:
- preload reference values only when their provenance and units are clear;
- allow user edits and user-added records;
- visibly mark edited/custom values;
- never silently overwrite user edits during an update;
- do not treat preliminary values as approved defaults until the user confirms the material standard and unit.

## 6. Results UI

### Tab 1 – Mass Calculation

Header:
- selected Assembly name/path;
- refresh/recalculate action;
- counts of mapped/measured, unmapped/excluded and failed instances;
- overall status: COMPLETE or INCOMPLETE.

Body:
- one page only;
- collapsible Process–Material sections such as CNC-SUS304, CNC-A6061, KH-SS400;
- each mapped Part occurrence appears as its own row;
- columns: No., Part Name, Instance/Occurrence, Process, Material, Volume, Physical Density, Mass;
- Other section for manual items: Item/Equipment, Quantity (default 1), Unit Mass (kg), Total Mass (kg), Note, Add/Edit/Delete;
- Other is the intended manual route for standard components, imported STEP Parts and other unmapped objects. Do not automatically identify or assign material to these objects;
- Assembly Total = sum of valid mapped Part-instance masses + valid Other row totals.

### Tab 2 – Material Density

Columns:
- Material Code
- Material Name
- Physical Density (kg/m³)
- Source
- Modified/Custom marker
- Active

Actions:
- edit density;
- add material;
- deactivate material;
- restore reference value (confirmation required).

Density changes trigger recalculation of the current result set; they do not modify CAD Density mapping fields.

## 7. Mass calculation and unit gate

Only enable calculation after Volume and physical Density units are confirmed.

If Volume is mm³ and physical Density is kg/m³:

`mass_kg = volume_mm3 * physical_density_kg_m3 / 1,000,000,000`

If Volume is cm³ and physical Density is kg/m³:

`mass_kg = volume_cm3 * physical_density_kg_m3 / 1,000,000`

Do not apply the Density API's ×1000 normalization factor to Volume.

## 8. Error, exclusion and audit behavior

- Volume nil, nonnumeric or <= 0: mark row MEASURE_ERROR; exclude from automatic total.
- Missing/unrecognized Density pair: mark UNMAPPED; exclude from automatic total; do not guess a material.
- Mapping exists but no physical density record: mark DENSITY_MISSING; exclude from automatic total.
- Standard components, imported STEP Parts and unmapped items may be represented by user-created Other rows. Manual entry is explicit and does not change the CAD mapping.
- User-added Other row must have a valid nonnegative quantity and unit mass; invalid rows are not included.
- Total should be marked INCOMPLETE if any collected Part occurrence is excluded due to mapping, measurement or physical-density errors, even if a corresponding item is manually entered in Other. This avoids presenting a manually estimated amount as a verified CAD-derived calculation.
- Show counts and paths so excluded items can be corrected or manually accounted for.
- Recalculate must rebuild the current Assembly result; do not append duplicate rows from prior runs.

## 9. Runtime verification plan

1. A 100 × 100 × 100 mm solid: expected 1,000,000 mm³.
2. A second known solid with a different volume.
3. Same Part definition instantiated twice: two occurrence rows and twice the individual mass.
4. Nested Assembly: every eligible descendant Part occurrence appears exactly once.
5. One Part for each mapping pair plus unknown/missing Density cases.
6. Add Other item and verify Assembly total.
7. Edit one material density and verify recalculation.
8. Re-run on a different Assembly and verify old result rows are cleared.
9. Verify hidden Parts are included.

## 10. Stage 01 implementation and latest runtime result

File: `H871_PART_MASS_CALCULATOR_STAGE_01_COLLECT_VOLUME.lsp`

Stage 01 implements:
- Assembly selection dialog;
- iterative traversal of descendant objects, with a 100,000-object safety limit;
- no viewport/drawlist visibility filter;
- exact Density Instance + Density Base matching using the established Part Filter mapping and a separate Density API multiplier;
- Volume measurement only for Parts whose pair is recognized;
- explicit-Part `GET_VOL_PROP` call copied from the working ADESIGN exporter;
- separate report sections for measured mapped occurrences, unmapped/incomplete Density occurrences, and Volume failures;
- report output to the user's home directory.

**Latest user runtime result (2026-12-02):**
```text
H871 PMC Stage 01 complete.
Mapped Parts with Volume: 22
Unmapped: 343
Volume failures: 0
Visited objects: 530
```

Interpretation:
- 22 mapped Part occurrences returned a valid numeric Volume.
- 343 detected Part occurrences did not match a recognized Process–Material pair and were excluded from Volume measurement.
- No Volume read failures occurred among the mapped Parts measured.
- 530 objects were visited in total; this is not the same as 530 Parts.
- This run is evidence that the collector and Volume call completed on the tested Assembly. It does not yet prove that every hidden Part or every repeated occurrence is always exposed by the traversal API.
- The report's Volume values are still raw API returns. Do not enable mass calculation until a known-size solid is compared with Analysis > Part > Volume and the units are confirmed.

This is a first runtime-tested collection/measurement stage, not yet the finished mass-calculation UI. Physical-density lookup, mass calculation, grouped result window, Other rows and editable material-density tab remain subsequent stages.

## 11. Confirmed design decisions

**D-01 – Assembly visibility scope: CONFIRMED.** The collector must include **all descendant Part instances** in the selected Assembly, including hidden Parts and Parts absent from the active viewport drawlist. Do not call `sd-inq-vp-drawlist-member-p` as a collection filter. Visibility state must not affect the Assembly mass result.

**D-02 – Occurrence counting: CONFIRMED.** Count each Part occurrence/instance in the Assembly separately, including repeated instances that share the same underlying Part definition. Do not deduplicate by Part name or shared geometry.

**D-03 – Automatic calculation eligibility: CONFIRMED 2026-12-02.** Only Parts with a valid exact Process–Material Density Instance/Base pair are eligible for automatic Volume/mass calculation. Standard components, imported STEP Parts and all other unmapped Parts are not auto-classified; the user enters their quantities and masses manually in the `Other` section. Never infer material from a Part name, geometry, file type or default Density value.

**D-04 – Total and completeness: CONFIRMED 2026-12-02.** Assembly Total is the sum of valid mapped-Part occurrence masses and valid manual Other row totals. If any collected Part is excluded due to unmapped Density, missing physical density or measurement failure, display INCOMPLETE and the excluded count. A manual Other entry does not silently convert an excluded CAD Part into a verified mapped calculation.

**D-05 – Separate density domains: CONFIRMED.** CAD Density Instance/Base values are classification codes only. Physical density in kg/m³ belongs to the calculator's own editable material-density database and must never be written back into CAD Density fields.

## 12. Stage 02 – Volume unit verification (accepted, 2026-12-02)

The user tested a 100 × 100 × 100 mm cube in Creo Elements/Direct Modeling 18.1
and supplied the raw diagnostic output:
```text
Built-in Analysis > Part > Volume: 1000000
Expected geometric volume: 1000000 mm^3
Raw Volume: 1000000.0
Return type: LONG-FLOAT
Valid numeric results: 1
Failed/invalid results: 0
```

**Conclusion:** The API value matches the known geometric volume in mm³
exactly for this test cube (0% difference). The user confirmed this verification
step is accepted and instructed development to proceed. Use mm³ as the
calculator Volume unit.

For mm³ Volume and physical Density in kg/m³, use:
`mass_kg = volume_mm3 * physical_density_kg_m3 / 1,000,000,000`

Do not apply the Density API's ×1000 normalization factor to Volume. Physical
Density values and their units must still be approved/verified separately;
do not invent default material-density values.


## 13. Stage 03 – Physical Density database prototype (2026-12-02)

Implementation:
\`H871_PART_MASS_CALCULATOR_STAGE_03_DENSITY_DATABASE.lsp\`

The Stage 03 prototype creates and validates a separate editable physical
material-density database. It is deliberately independent of CAD Density
Instance/Base fields.

### Commands

- \`H871_PMC_DENSITY_DB_SETUP\`: creates
  \`H871_PMC_MATERIAL_DENSITY_DB.lsp\` in the user's home directory, only if
  the file does not already exist. Existing user data is never overwritten.
- \`H871_PMC_DENSITY_DB_CHECK\`: loads the data file, validates its records and
  writes \`H871_PMC_DENSITY_DB_CHECK.txt\` in the user's home directory.

### Record structure

Each record contains:
- \`:code\`: material Density Base code (unique key)
- \`:name\`: material name
- \`:density-kg-m3\`: positive numeric value in kg/m³, or NIL while pending
- \`:source\`: USER, REFERENCE or UNAPPROVED
- \`:reference\`: text identifying the material standard/source
- \`:active\`: T/NIL activation flag

The setup template includes the nine mapped material codes/names:
A6061 (6061), SUS201 (201), SUS304 (304), SS400 (400), POM (10),
Bakelit (20), MC (30), MIKA (40), PU (50). Physical density values are
intentionally NIL and marked UNAPPROVED. No material density is guessed.

### Current limitations and safety

- User edits the generated database LISP file in a text editor and enters
  approved positive kg/m³ values and source/reference details.
- The checker validates the database structure, unique/known material codes,
  source labels, reference text and positive numeric densities.
- This prototype does not yet provide an in-Modeling density table editor.
- It does not calculate mass and does not modify any CAD Density property.
- Runtime validation in the user's Modeling 18.1 installation is pending.
- Do not proceed to production mass totals until the database checker passes
  and the user has approved the physical density values for the actual
  material standards/grades in use.


## 14. Stage 04 – Mass calculation engine prototype (2026-12-03)

Implementation: \`H871_PART_MASS_CALCULATOR_STAGE_04_MASS_ENGINE.lsp\`

Command: \`H871_PART_MASS_CALCULATOR_STAGE_04\`

The engine uses the accepted Volume unit mm³ and physical density kg/m³:
\`mass_kg = volume_mm3 * density_kg_m3 / 1,000,000,000\`.

It selects an Assembly, uses bounded iterative traversal, does not filter by viewport visibility, and does not deduplicate Part occurrences. It matches the exact Process–Material Density Instance/Base pair, loads the Stage 03 database, and calculates an occurrence mass only when:
- Volume is numeric and greater than zero;
- a matching material-code record exists and is active;
- physical density is numeric and greater than zero; and
- the record source is USER or REFERENCE.

Rows are classified as OK, DENSITY_MISSING, UNMAPPED or VOLUME_FAILED. Any excluded row or traversal safety-limit condition makes the report INCOMPLETE. The report includes the mapped CAD mass subtotal and is written to \`H871_PART_MASS_CALCULATOR_STAGE_04.txt\` in the user's home directory.

**Scope limitation:** This stage currently outputs a diagnostic text report and mapped mass subtotal only. The Other/manual-entry section, combined Assembly Total, graphical results window and in-Modeling density editor remain future work. The generated database currently contains NIL densities, so a DENSITY_MISSING result is expected until the user enters approved values. Runtime test in Modeling 18.1 is pending.
