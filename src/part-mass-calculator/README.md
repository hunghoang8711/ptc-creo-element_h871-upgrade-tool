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
