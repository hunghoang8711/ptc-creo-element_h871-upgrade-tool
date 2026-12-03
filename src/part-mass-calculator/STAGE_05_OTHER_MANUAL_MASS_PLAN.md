# Stage 05 – Other / Manual Mass data model and UI plan

Target: PTC Creo Elements/Direct Modeling 18.1.

## Purpose

Provide a persistent manual-entry section for items that are intentionally excluded from automatic CAD material inference: standard components, imported STEP Parts, unmapped Parts and non-CAD equipment/items.

This stage is deliberately separated from the CAD traversal engine. Do not weaken the exact Process–Material mapping rule to make these items appear automatically.

## Manual row schema

Each Other row contains:
- `item`: descriptive item/equipment name (required, non-empty).
- `quantity`: positive number (required).
- `unit-mass-kg`: non-negative mass per item in kg (required).
- `note`: optional text.
- `row-total-kg`: derived as quantity × unit-mass-kg; do not store an independently editable total.

All mass values are in kg. Do not add volume or material density fields to manual rows.

## Persistence

- Store the manual rows in a dedicated editable data file in the user's home directory, separate from the physical material density database.
- Setup must create a template only when the file is absent; never overwrite existing entries.
- Add/edit/delete/clear actions must preserve other rows and validate input before saving.
- A failed or malformed database load must stop the calculation; never silently treat it as an empty Other list.
- Do not store manual rows in CAD Density fields or modify model properties.

## Calculation and status invariants

`Other subtotal = sum(quantity × unit-mass-kg)`.

The final Assembly total is:
`mapped CAD mass subtotal + Other subtotal`.

Other rows are supplementary manual mass only. They do not resolve or reclassify any CAD Part occurrence. If any CAD occurrence is UNMAPPED, DENSITY_MISSING, or VOLUME_FAILED, the final overall status remains INCOMPLETE and the report must show the exclusion counts. A valid Other subtotal can still be included in the numeric total while status remains INCOMPLETE.

## UI implementation sequence

1. Add one manual row through a Modeling 18.1 dialog.
2. List and verify saved rows and derived row totals.
3. Edit and delete a selected row without disturbing other entries.
4. Clear all rows only through an explicit confirmation step.
5. Reopen Modeling / reload LISP and verify persistence.
6. Integrate the validated Other subtotal into the final Assembly mass report in the next integration stage.

## Acceptance tests

- Empty database is distinguishable from missing/corrupt database.
- Reject blank item names, zero/negative quantity, negative/non-numeric unit mass.
- Verify quantity 3 × unit mass 0.25 kg = row total 0.75 kg.
- Verify multiple rows sum correctly.
- Verify edit/delete affects only the intended row.
- Verify rows survive LISP reload and Modeling restart.
- Verify manual rows never change CAD mapping or CAD Density fields.
- Verify INCOMPLETE remains when CAD exclusions exist, even if Other rows are valid.

## Evidence boundary

This document records the agreed implementation contract, not a completed or runtime-verified UI. Verify every dialog control and persistence operation in Creo Elements/Direct Modeling 18.1 before accepting Stage 05.


## Current implementation – initial LISP committed

File: `H871_PART_MASS_CALCULATOR_STAGE_05_OTHER_MANUAL_MASS.lsp`.

Commands:
- `H871_PMC_OTHER_SETUP`
- `H871_PMC_OTHER_ADD`
- `H871_PMC_OTHER_EDIT`
- `H871_PMC_OTHER_DELETE`
- `H871_PMC_OTHER_LIST`
- `H871_PMC_OTHER_CLEAR`

The implementation stores rows in `H871_PMC_OTHER_MASS_DB.lsp` under the user's home directory and writes the list/subtotal report to `H871_PMC_OTHER_MASS_REPORT.txt`. Row IDs are stable across edits/deletes; row total is derived from quantity × unit mass.

Static parenthesis/string scan: PASS (depth 0, no negative depth, no unclosed string). This is not a Lisp compiler check and is not Modeling 18.1 runtime verification.

### Important compatibility boundary

The dialog uses `:value-type :integer`, `:number`, `:string` and `:boolean`. PTC Dialog Generator references for later releases show these value types, but that is not proof of exact Modeling 18.1 behavior. Test by loading the file in a disposable Modeling 18.1 session before entering real data.

### First runtime test sequence

1. Back up any existing `H871_PMC_OTHER_MASS_DB.lsp`; the setup command must not overwrite an existing database.
2. Load the Stage 05 LISP.
3. Run `H871_PMC_OTHER_SETUP`; verify an empty database file is created.
4. Run `H871_PMC_OTHER_ADD`; enter item `TEST-BRACKET`, quantity 3, unit mass 0.25 kg, note `Stage 05 test`.
5. Run `H871_PMC_OTHER_LIST`; verify one row and subtotal 0.750000 kg in `H871_PMC_OTHER_MASS_REPORT.txt`.
6. Edit the row by ID 1 and verify only that row changes.
7. Delete row ID 1 and verify the report is empty and subtotal is zero.
8. Add a disposable row, run CLEAR without checking confirmation (must preserve it), then with confirmation (must clear it).
9. Reload the LISP and verify the database persists.
10. Do not use customer/production values until all tests pass.

If a dialog variable type is rejected, capture the exact Modeling error and stop. Do not replace it with an unverified type or modify Stage 04 to work around the UI issue.


## Compatibility correction – 2026-12-03

The first user runtime test of `H871_PMC_OTHER_ADD` reported `The keyword :KEY is not allowed.` Source inspection found three uses of sequence `:KEY` arguments. They have been replaced with explicit `DOLIST` / row-ID search and `REMOVE-IF` logic. Reload the corrected LISP from the current `main` source and repeat the Add test before testing Edit/Delete. This fix is committed but not yet user-runtime-verified.
