# H871 Central Database – Phase 02 Runtime Test Plan

**Target:** PTC Creo Elements/Direct Modeling 18.1  
**Status:** Pending user runtime validation  
**Do not load the draft into a production Part Filter or PMC workflow yet.**

## Test files

- Lisp draft: `src/central-database/H871_CENTRAL_DATABASE_ENGINE_PHASE02_DRAFT.lsp`
- Master CSV: `database/H871_CENTRAL_DATABASE.csv`
- Default local CSV path: `H871_CENTRAL_DATABASE.csv` in the current Windows user's Home directory.
- Validation report: `H871_CENTRAL_DATABASE_CHECK.txt` in the same Home directory.

The Engine does not download data from GitHub. Download/copy the master CSV into the Home directory before testing. If using another path, set `*h871-db-csv-path*` to that local path before running the commands.

## Test A – Baseline CSV validation

1. Load the draft Lisp file in Modeling 18.1.
2. Run `H871_DB_CHECK`.
3. Confirm the message and report show:
   - Status: VALID
   - Process records: 4
   - Material records: 9
   - Generated active combinations: 36
   - Density Approved: 4
   - Density Pending: 5
4. Confirm that no CAD properties or model objects were modified.

## Test B – Cache reload

1. Run `H871_DB_RELOAD`.
2. Confirm Status VALID and 36 generated combinations.
3. Confirm the existing Part Filter and PMC still run independently; they have not yet been integrated with this Engine.

## Test C – Add one material (use a COPY of the CSV)

1. Copy the CSV to a temporary test file; do not edit the master release file.
2. Add one MATERIAL record with a unique code and RECORD_ID. Example: code 100, name Copper, ACTIVE TRUE, DENSITY_STATUS PENDING, DENSITY_SOURCE UNAPPROVED, blank DENSITY_KG_M3.
3. Keep the 16-column header/order and update DATABASE_VERSION / UPDATED_DATE consistently on every row.
4. Point `*h871-db-csv-path*` to the test copy and run `H871_DB_RELOAD`.
5. Expected: 4 Process records, 10 Material records, 40 generated combinations, 4 Approved and 6 Pending.

## Test D – Reject malformed data

Use a separate test copy for each case:

- Duplicate a MATERIAL_CODE.
- Duplicate a RECORD_ID.
- Change one row to an unsupported RECORD_TYPE such as MAPPING.
- Put a non-numeric or zero density in an APPROVED row.
- Break the 16-column row structure.
- Make DATABASE_VERSION inconsistent between rows.

Expected: Status INVALID, a specific error in the report, and no replacement of the previously valid in-memory cache. Run `H871_DB_STATUS`; it should show `INVALID - CACHE NOT REPLACED` while retaining the previously loaded 36 combinations.

## Test E – CSV quoting

Use a test copy and add commas inside a quoted field, for example NOTES = `"Copper, test record"`. The parser should preserve the comma as part of the field. Doubled quote escapes (`""`) should also be preserved. Do not test embedded newlines inside quoted fields; they are explicitly unsupported in this draft.

## Acceptance boundary

Passing static source review is not equivalent to runtime acceptance. Phase 02 Engine is accepted only after the baseline, reload, dynamic material addition, invalid-data rejection and CSV quoting tests pass in the user's actual Creo Elements/Direct Modeling 18.1 session. No integration with Part Filter or PMC is authorized before that acceptance.
