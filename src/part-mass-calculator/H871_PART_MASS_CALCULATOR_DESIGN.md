# H871 Part Mass Calculator – Technical Design

**Target:** PTC Creo Elements/Direct Modeling 18.1  
**Implementation:** standalone Lisp tool  
**Status:** Stage 01 implementation committed; exact Volume API call pattern sourced from the user's working ADESIGN exporter; Volume units, Assembly occurrence traversal and hidden-Part inclusion still require runtime acceptance tests.

## 1. Scope and non-goals

The tool calculates the mass of mapped Part instances under one user-selected Assembly and adds manually entered equipment/items. It is independent of H871 Part Filter. It must not edit or replace Part Filter ver-02/ver-03 files.

Initial release is read-only with respect to CAD geometry and Density properties. User edits to the material database are stored by the tool, not written back to CAD Density fields.

## 2. User workflow

1. Start H871 Part Mass Calculator.
2. Select one Assembly.
3. Collect descendant Part occurrences.
4. Read Density Instance and Density Base for each occurrence.
5. Match the exact pair to the approved mapping table.
6. Measure Volume for each occurrence.
7. Resolve physical material Density from the tool's hybrid material database.
8. Calculate mass for each occurrence.
9. Display one Mass Calculation page, grouped into Process–Material sections.
10. Let the user add/edit/delete rows in the Other section.
11. Display the Assembly total.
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

Only exact recognized pairs are placed in the Process–Material sections. An unmapped or partially missing pair is reported separately and excluded from the total until resolved.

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
- count of measured, unmapped and failed instances.

Body:
- one page only;
- collapsible Process–Material sections such as CNC-SUS304, CNC-A6061, KH-SS400;
- each Part occurrence appears as its own row;
- columns: No., Part Name, Instance/Occurrence, Process, Material, Volume, Physical Density, Mass;
- Other section: Item/Equipment, Quantity (default 1), Unit Mass (kg), Total Mass (kg), Note, Add/Edit/Delete;
- Assembly Total = sum of valid mapped Part-instance masses + Other row totals.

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

## 8. Error and audit behavior

- Volume nil, nonnumeric or <= 0: mark row MEASURE_ERROR; exclude from total.
- Missing/unrecognized Density pair: mark UNMAPPED; exclude from total.
- Mapping exists but no physical density record: mark DENSITY_MISSING; exclude from total.
- User-added Other row must have a valid nonnegative mass; invalid rows are not included.
- Total should be marked INCOMPLETE if any instance is excluded due to measurement/mapping/density errors.
- Show counts and paths so excluded items can be corrected.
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

## 10. Stage 01 implementation

File: `H871_PART_MASS_CALCULATOR_STAGE_01_COLLECT_VOLUME.lsp`

Stage 01 currently implements:
- Assembly selection dialog;
- iterative traversal of descendant objects, with a 100,000-object safety limit;
- inclusion of hidden Parts (no viewport drawlist test);
- exact Density Instance + Density Base matching using the established Part Filter mapping and API multiplier;
- Volume measurement only for Parts whose pair is recognized;
- explicit-Part `GET_VOL_PROP` call copied from the working ADESIGN exporter;
- separate report sections for measured mapped occurrences, unmapped/incomplete Density occurrences, and Volume failures;
- report output to the user's home directory.

This is a first runtime-testable collection/measurement stage, not yet the finished mass-calculation UI. Physical-density lookup, mass calculation, grouped result window, Other rows and editable material-density tab remain subsequent stages. The Volume value is recorded as a raw API return and must not be used in the mass formula until its unit is verified.

## 11. Confirmed design decisions

**D-01 – Assembly visibility scope: CONFIRMED.** The collector must include **all descendant Part instances** in the selected Assembly, including hidden Parts and Parts absent from the active viewport drawlist. Do not call `sd-inq-vp-drawlist-member-p` as a collection filter. Visibility state must not affect the Assembly mass result.

This decision was explicitly confirmed by the user on 2026-12-02. The existing ADESIGN Export Volume viewport filter is not to be copied into the Mass Calculator.

**D-02 – Occurrence counting: CONFIRMED.** Count each Part occurrence/instance in the Assembly separately, including repeated instances that share the same underlying Part definition. Do not deduplicate by Part name or shared geometry.
