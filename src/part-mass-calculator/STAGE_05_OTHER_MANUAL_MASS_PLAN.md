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
