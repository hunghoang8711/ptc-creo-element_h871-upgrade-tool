# H871 Central Engineering Database

**Status:** Phase 02 Engine baseline runtime-validated; Part Filter Phase 03 integration draft in development  
**Target consumer:** PTC Creo Elements/Direct Modeling 18.1  
**Database version:** 1.1.0  
**Schema version:** 1.1  
**Master file:** `H871_CENTRAL_DATABASE.csv`

## Purpose

This CSV is the single source of truth for shared H871 engineering conventions. It stores independent Process and Material catalogs plus physical material density approval metadata. The Database Engine generates Process–Material combinations dynamically; combination rows are not stored.

Phase 01 established the data baseline. Phase 02 now defines the generated-combination model and develops an independent CSV reader/Database Engine. The canonical Part Filter Filter All release source remains untouched. A separate Phase 03 candidate consumes this Engine. Part Mass Calculator remains untouched.

## Current baseline

### Process records

| Code | Process |
|---:|---|
| 1 | CNC |
| 2 | KH |
| 3 | CG |
| 4 | COVER |

Names are intentionally preserved as the existing tool labels. No expansion of KH/CG/COVER is assumed.

### Material records

| Code | Material | Density (kg/m³) | Status |
|---:|---|---:|---|
| 6061 | A6061 | 2700 | APPROVED |
| 201 | SUS201 | 7930 | APPROVED |
| 304 | SUS304 | 7930 | APPROVED |
| 400 | SS400 | 7850 | APPROVED |
| 10 | POM | blank | PENDING |
| 20 | Bakelit | blank | PENDING |
| 30 | MC | blank | PENDING |
| 40 | MIKA | blank | PENDING |
| 50 | PU | blank | PENDING |

The four numeric densities and their references are carried forward from the approved targets in the official PMC V1.0 source. The five unresolved materials deliberately remain blank/PENDING. Do not substitute assumed values.

### Generated Process–Material combinations

All active Process records are automatically combined with all active Material records by the Database Engine. No MAPPING rows are stored in the CSV.

For the current baseline, 4 active Processes × 9 active Materials = 36 generated combinations. Adding a new active Material requires one MATERIAL row only; the Engine will generate four new combinations automatically. Likewise, adding a Process generates one combination for every active Material.

A generated pair means that the classification codes are recognized. It does **not** mean that physical density is approved. Mass Calculator must still require an active Material record with an approved, positive numeric density.

## CSV schema

| Column | Meaning |
|---|---|
| RECORD_TYPE | PROCESS or MATERIAL |
| RECORD_ID | Unique record key |
| PROCESS_CODE / PROCESS_NAME | Process identifier and label |
| MATERIAL_CODE / MATERIAL_NAME | Material identifier and label |
| DENSITY_KG_M3 | Physical density in kg/m³; blank means no approved numeric value |
| DENSITY_STATUS | APPROVED or PENDING |
| DENSITY_SOURCE | REFERENCE, USER or UNAPPROVED |
| DENSITY_REFERENCE | Traceable evidence or pending reason |
| ACTIVE | TRUE/FALSE |
| DATABASE_VERSION | Master-data release |
| SCHEMA_VERSION | CSV structure version |
| UPDATED_DATE / UPDATED_BY | Data release metadata |
| NOTES | Record-specific qualification |

Blank fields are intentional and must not be interpreted as zero. The CSV is UTF-8 without BOM (ASCII-compatible text for schema v1.1), comma-delimited, with quoted fields where required. Save without embedded line breaks inside quoted fields; retain the header and 16-column order.

## Data integrity rules

1. The CSV header and every data row must contain exactly 16 columns.
2. RECORD_ID must be unique.
3. PROCESS_CODE and MATERIAL_CODE must each be unique within their record type.
4. Every active Process is paired with every active Material at runtime; do not add MAPPING rows.
5. Every Material must have a name, status, source and active flag.
6. APPROVED density requires a positive numeric DENSITY_KG_M3 and a traceable source/reference.
7. PENDING density must remain blank; it must never be used for automatic mass calculation.
8. Inactive records are excluded from generated combinations and selectable catalogs.
9. Database/schema versions must be consistent throughout the file.
10. A malformed or invalid database must be rejected as a whole by the Engine; consumers must not silently fall back to hardcoded values.

## Important engineering separation

- Process/Material codes are CAD classification conventions.
- CAD Density Instance/Base values are not physical density.
- The existing CAD Density API normalization factor (1000.0) applies only to the CAD code values.
- Physical density remains kg/m³.
- Volume remains mm³.
- Existing PMC mass calculation formula and incomplete-result rules remain unchanged.

## Change procedure

1. Make a copy of the CSV before editing.
2. Add or update records without changing column names/order.
3. Update DATABASE_VERSION and UPDATED_DATE for a released data change.
4. Preserve record IDs where the logical record remains the same.
5. Do not reuse a retired code for a different meaning without an explicit migration decision.
6. Run the future `H871_DB_CHECK` validator before using the revised database.
7. Keep the previous approved CSV as a rollback copy.

## Engine Phase 02 draft

The standalone Lisp draft is `src/central-database/H871_CENTRAL_DATABASE_ENGINE_PHASE02_DRAFT.lsp`. It defaults to `H871_CENTRAL_DATABASE.csv` in the user's Home directory, matching the existing PMC data-file convention. Copy/download the master CSV to that location before running the commands, or set `*h871-db-csv-path*` to another local path before loading the engine.

- `H871_DB_CHECK` reads and validates the file and writes `H871_CENTRAL_DATABASE_CHECK.txt`; it does not replace the current in-memory cache.
- `H871_DB_RELOAD` validates the entire file and replaces the in-memory cache only on complete success.
- `H871_DB_STATUS` displays the current in-memory cache status and counts.
- An invalid file is rejected as a whole; an existing valid cache is preserved.
- This draft is not yet accepted for production. Runtime validation in Creo Elements/Direct Modeling 18.1 is still required, especially CSV character encoding and the command/dialog integration.

## Acceptance boundary

Phase 01 data baseline is prepared from the current GitHub source and recorded project decisions. It is **not yet validated in Creo Modeling 18.1**. The independent Engine draft and runtime validation are part of Phase 02.

User confirmed on 2026-12-15 that every active Process is to be combined with every active Material by default. The four carried-forward density approvals remain the current baseline pending any future material-reference review.


## Part Filter integration – Phase 03

A separate feature branch, `feature/part-filter-filter-all-central-db-phase03`, contains the first Part Filter integration draft. It is based on the user-supplied canonical Filter All source and consumes the Engine's active Process, Material and generated-combination APIs.

The integration draft does not modify this master database's business rules:

- All active Process × active Material combinations are generated by the Engine.
- Part Filter receives the numeric Process/Material codes and labels from the validated cache.
- Filter All uses the Engine-generated combinations as the pair source.
- Pending physical density does not prevent Part Filter from using a mapped Material code; Part Filter matches CAD Density Instance/Base codes and does not calculate mass.
- If Engine status is not VALID, the integration draft must refuse to open/run. No hardcoded catalog fallback is permitted.

The integration draft remains separate from the canonical Part Filter release until Modeling 18.1 runtime acceptance is complete.

## Runtime-accepted baseline – 2026-12-16

This update supersedes the earlier Phase 02/Phase 03 pending statements above.

The authoritative CSV is the 9-material file committed in this repository: v1.1.0/schema 1.1; 4 active Processes, 9 active Materials and 36 generated combinations. It contains 4 PROCESS + 9 MATERIAL records, no explicit MAPPING rows. Four metal densities are approved (A6061 2700, SUS201 7930, SUS304 7930, SS400 7850 kg/m³); POM, Bakelit, MC, MIKA and PU remain blank/PENDING.

The user confirmed CHECK, RELOAD and STATUS in Modeling 18.1 report VALID with counts 4/9/36. Reload defaults to silent operation; explicit status message is available with `(cl-user::h871-db-reload t)`. Invalid data is rejected as a whole and does not replace the last valid cache.

The user confirmed the Central Database Part Filter integration works. Release source: `src/part-filter/release/H871_PART_FILTER_VER_03_CENTRAL_DATABASE.lsp`. The consumer uses Engine catalogs and generated combinations; it preserves exact Density Instance AND Density Base matching. Pending density does not prevent Part Filter classification.

Deployment order: load Engine first, configure `*h871-db-csv-path*` from the existing single `sd_customize` root, then load Part Filter. Keep the historical Engine filename until local Customize is deliberately updated.

CSV caution: no blank physical lines/comma-only rows; exactly 16 fields per row; PROCESS/MATERIAL rows only; quoted commas supported, embedded newlines unsupported. Run CHECK before RELOAD.


## Mass Calculator shared Engine consumer – 2026-12-16

The Central Database is consumed by both Part Filter and Mass Calculator V1.1. Part Filter uses Process/Material codes and generated combinations. Mass Calculator additionally uses the Material record's physical density and approval metadata; only active APPROVED positive numeric values with USER/REFERENCE source are eligible for mass calculation. PENDING materials remain valid classification entries.

Mass Calculator V1.1 refreshes the shared CSV before each Assembly calculation and Results Browser refresh. The user's existing sd_customize must load the Engine first and configure the shared CSV path. V1.0 remains the rollback release; see `src/part-mass-calculator/README.md`.
