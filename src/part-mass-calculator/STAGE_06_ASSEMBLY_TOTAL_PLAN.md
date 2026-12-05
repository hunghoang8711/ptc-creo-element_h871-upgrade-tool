# Stage 06 – Assembly Total Integration Plan

## Purpose

Combine the verified Stage 04 mapped CAD mass calculation with the verified Stage 05 persistent Other/manual mass database without modifying either module or its data.

## Source

`H871_PART_MASS_CALCULATOR_STAGE_06_ASSEMBLY_TOTAL.lsp`

Command: `H871_PART_MASS_CALCULATOR_STAGE_06`

## Load order

1. Load `H871_PART_MASS_CALCULATOR_STAGE_04_MASS_ENGINE.lsp`.
2. Load `H871_PART_MASS_CALCULATOR_STAGE_05_OTHER_MANUAL_MASS.lsp`.
3. Load `H871_PART_MASS_CALCULATOR_STAGE_06_ASSEMBLY_TOTAL.lsp`.
4. Run `H871_PART_MASS_CALCULATOR_STAGE_06` and select the target Assembly.

Stage 06 checks required helper functions before calculation. If Stage 04 or Stage 05 is not loaded, it reports the missing dependency and stops before writing a result.

## Calculation contract

- CAD mapped subtotal: re-traverse every Part occurrence under the selected Assembly using Stage 04's mapping, density approval and Volume helpers.
- Other subtotal: read all validated rows from the Stage 05 database; row total remains quantity × unit mass.
- Assembly total: CAD mapped subtotal + Other subtotal.
- Never infer CAD material or Process mapping for unmapped Parts.
- Never write to CAD Density fields or either database.
- A manual Other row does not resolve a missing/invalid CAD mapping, missing physical density or Volume failure.
- Preserve occurrence counting; do not deduplicate repeated Part definitions.
- Include hidden Parts; no viewport drawlist filtering.
- Safety limit: 100,000 visited objects. Reaching it marks the result INCOMPLETE.

## Output

`H871_PART_MASS_CALCULATOR_STAGE_06_ASSEMBLY_TOTAL.txt` in the user home directory.

The report separates:
- CAD mapped Part occurrence details and mapped subtotal.
- Other/manual rows and Other subtotal.
- Assembly total.
- Counts for calculated CAD occurrences, missing approved density, unmapped occurrences and Volume failures.
- Overall COMPLETE / INCOMPLETE status.

The total is the sum of successfully calculated CAD mapped mass and manually entered Other rows. If excluded CAD occurrences remain, the report explicitly warns that the total is partial and marks it INCOMPLETE.

## Runtime acceptance checklist

Run in Creo Elements/Direct Modeling 18.1:

1. Confirm current Other DB is readable and contains the expected saved rows.
2. Confirm density DB exists; NIL/unapproved densities are valid inputs but produce density-missing exclusions.
3. Load in the exact order above.
4. Run on the known test Assembly `/05.cum-ve-sinh_do`.
5. Compare Stage 06 CAD counts with Stage 04 baseline: 22 mapped, 343 unmapped, 0 Volume failures, 530 visited objects (assuming unchanged model and DB).
6. With all physical densities still NIL and current Other row ID 1 = 1.0 kg, expected Other subtotal is 1.0 kg; CAD mapped mass is 0.0 kg; Assembly total is 1.0 kg; status must be INCOMPLETE.
7. Inspect report to ensure Other is separate and no unmapped Part is silently counted as zero/known mass.
8. Later, enter approved physical densities and test a non-zero CAD mass with a known geometry/material; do not guess densities for this test.

## Current acceptance status

Source committed and static parenthesis/string scan passed. Runtime validation in Modeling 18.1 is pending. Stage 06 must not be called runtime PASS until the user executes it and provides the resulting message/report.
