

### Stage 06 runtime update – Assembly Total integration PASS (2026-12-05)

User executed `H871_PART_MASS_CALCULATOR_STAGE_06` in Creo Elements/Direct Modeling 18.1 on the test Assembly. The completion message reported:

- CAD mapped mass: 0.000000 kg (0 successfully calculated occurrences).
- Other mass: 1.000000 kg (1 row).
- Assembly total: 1.000000 kg.
- Density missing: 22.
- Unmapped: 343.
- Volume failures: 0.
- Overall status: INCOMPLETE.

This matches the expected result with all physical density records still NIL/unapproved and the saved Other database subtotal at 1.000000 kg. The 22 mapped occurrences are not counted in the zero calculated-mass occurrence count because their approved physical densities are missing. The 343 unmapped occurrences remain excluded. The correct INCOMPLETE status confirms manual Other mass does not clear CAD exclusions.

**Acceptance boundary:** Stage 06 integration and completion-message totals are runtime PASS. The full generated Stage 06 text report has not yet been inspected in this test, and non-zero CAD mass calculation remains untested until an approved physical density is entered and checked against a known geometry. Do not mark the complete Mass Calculator product as fully accepted.


## Stage 07 – Density Approval Audit and Reference Review (2026-12-05)

Source: `H871_PART_MASS_CALCULATOR_STAGE_07_DENSITY_APPROVAL_AUDIT.lsp`  
Command: `H871_PMC_DENSITY_APPROVAL_AUDIT`

Stage 07 is a read-only audit. Load Stage 04 first, then Stage 07. It checks the density DB against the exact nine-material catalog, duplicate/missing/unknown codes, exact material names, active flags, positive numeric density values, allowed source values, and non-empty reference/approval notes for numeric values. It does not edit the database or CAD properties.

Static parenthesis/string scan: PASS. GitHub source commit: `858e0fc1d64eec858f63653ceb00537e86f960d8`. Runtime status: PENDING in Modeling 18.1.

Research candidate values and their cautions are documented in [Stage 07 Physical Density Reference Review](STAGE_07_PHYSICAL_DENSITY_REFERENCE_REVIEW.md). These values are **not approved** and must not be copied into the live DB automatically. SUS201 is based on a grouped austenitic stainless reference; Bakelit, MIKA and PU are product-form/grade dependent; POM-C and POM-H differ.

Next runtime test: load Stage 04 then Stage 07; run `H871_PMC_DENSITY_APPROVAL_AUDIT`. With the current template DB, expected result is metadata VALID, 0 active approved numeric density records, 9 pending NIL records, and no DB edits.


## Stage 08 – Approve common metal densities (2026-12-05)

User instructed to proceed with the first four common engineering metals. The project density convention is:
- A6061 (6061): 2700 kg/m^3
- SUS201 (201): 7930 kg/m^3
- SUS304 (304): 7930 kg/m^3
- SS400 (400): 7850 kg/m^3

These values are stored with :source "REFERENCE" and a non-empty source URL/note. SUS201 uses a JIS G 4310 grouped specific-gravity reference for SUS201/SUS202; this is a nominal reference, not a heat-specific certificate. A6061 uses the Aluminum Association nominal 2.70 g/cm^3. SUS304 is directly listed at 7.93 g/cm^3. SS400 is listed at 7850 kg/m^3 for JIS G3101 stock.

Stage 08 source: `H871_PART_MASS_CALCULATOR_STAGE_08_APPROVE_COMMON_METAL_DENSITIES.lsp`  
Command: `H871_PMC_APPROVE_COMMON_METAL_DENSITIES`

The command changes only the separate Home-directory physical-density DB, creates a timestamped backup before writing, refuses to overwrite a different numeric approval, requires the four records to be active and correctly named, and leaves POM/Bakelit/MC/MIKA/PU unchanged. It never writes CAD Density fields.

Static parenthesis/string scan: PASS. Modeling 18.1 runtime: PENDING. After running Stage 08, run Stage 07 audit; expected 4 active approved numeric densities and 5 pending NIL records. Then run Stage 06 and independently verify a known Part mass.


### Stage 08 validation hardening (2026-12-05)
The first Modeling runtime attempt stopped with a generic validation message and no useful detail. Stage 08 was revised to return one property list from its target validator rather than depend on multiple-value propagation. On validation failure it now writes `H871_PMC_STAGE08_DIAGNOSTIC.txt` in the user's Home directory, including the four target record snapshots and exact validation errors. No DB write occurs before validation passes. Latest source commit: `40173390b54b4b888706d3bc113b661c85701402`. Static parenthesis/string scan PASS; Modeling runtime remains PENDING. Load this exact latest file and, if it stops, inspect/send the diagnostic report. Do not hand-edit the DB.


### Stage 08 runtime acceptance (2026-12-05)
User-confirmed Modeling 18.1 runtime PASS. Output: Newly approved 4; already approved 0; total active numeric densities 4; pending NIL records 5. Database updated at `C:/Users/TKG0106/H871_PMC_MATERIAL_DENSITY_DB.lsp`; pre-update backup created at `C:/Users/TKG0106/H871_PMC_MATERIAL_DENSITY_DB_PRE_STAGE08_3816149780.lsp`. Next acceptance step: load Stage 04, load/run Stage 07 `H871_PMC_DENSITY_APPROVAL_AUDIT`, and confirm metadata VALID, 4 active approved numeric densities, 5 pending NIL, 0 inactive. Stage 06 non-zero CAD mass remains pending.


### Stage 07 post-deployment audit and Stage 06 non-zero mass acceptance (2026-12-05)

After Stage 08, the user reran `H871_PMC_DENSITY_APPROVAL_AUDIT` in Modeling 18.1. Output: Metadata VALID; 4 active approved densities; 5 pending; 0 inactive. **Stage 07 post-deployment audit runtime PASS.**

The user then reran `H871_PMC_STAGE_06` on the test Assembly. Output:

- CAD mapped mass: 98.637296 kg (22 occurrences)
- Other mass: 1.000000 kg (1 row)
- Assembly total: 99.637296 kg
- Density missing: 0
- Unmapped: 343
- Volume failures: 0
- Status: INCOMPLETE

**Stage 06 non-zero mass runtime PASS for the 22 exact-mapped occurrences.** The CAD subtotal plus Other subtotal equals the reported Assembly total (98.637296 + 1.000000 = 99.637296 kg). All 22 mapped occurrences received density and Volume successfully; the 343 unmapped occurrences remain excluded, so INCOMPLETE is the correct status. The full Stage 06 text report has not yet been inspected, and an independent single-Part hand calculation against a known Volume/material has not yet been completed. Do not claim the entire Mass Calculator product fully accepted until those checks and remaining Stage 05 CLEAR test are addressed.


### Stage 06 full-report inspection and independent mass verification (2026-12-05)

The user supplied the complete Stage 06 report after the non-zero mass run. Report-level checks:

- 22 mapped CAD occurrences have status OK; all 22 are mapped to material SS400 at 7850 kg/m^3.
- 343 occurrences remain unmapped; 0 mapped occurrences have missing density; 0 Volume failures.
- Independently recalculating every reported row with `mass_kg = Volume_mm3 × 7850 / 1,000,000,000` gives a CAD subtotal of 98.637295661 kg, matching the report's row sum and subtotal.
- Example `basse`: Volume 5,315,309.9377363333 mm^3 gives 41.725183011230214 kg, matching the report.
- Other subtotal = 1.000000000 kg; Assembly total = 99.637295661 kg. The arithmetic reconciles exactly.
- Overall status remains INCOMPLETE because 343 CAD occurrences are unresolved. This is correct; Other rows do not resolve unmapped CAD Parts.

**Acceptance update:** Stage 06 report inspection and independent numerical verification PASS for this test Assembly. The verified mapped material in this report is SS400 only; A6061, SUS201 and SUS304 are approved in the DB but have not yet been exercised by this report. The full Mass Calculator product is not yet accepted because Stage 05 CLEAR runtime behavior and broader material/assembly coverage remain open.

### Stage 05 CLEAR safety hardening (2026-12-05)

The Stage 05 `H871_PMC_OTHER_CLEAR` path has been hardened before its first destructive runtime test. When confirmation is true and the DB contains rows, the command now creates a uniquely named text backup `H871_PMC_OTHER_MASS_DB_PRE_CLEAR_<timestamp>_<suffix>.lsp` before replacing the DB with an empty list. It then reloads the DB and verifies that it is empty before reporting success. If confirmation is false, it reports cancellation and preserves the rows. An already-empty DB does not create an unnecessary backup.

Source commit: `124bdbb533c1b18c563e734aae841c2979c2a400`. Static parenthesis/string scan: PASS. Modeling 18.1 runtime: PENDING. Existing live row `kep-dien` must be protected: before the positive CLEAR test, confirm that the automatically generated backup is present and readable; then restore the original DB from that backup after verifying the empty state if the user wants to retain the row. Do not mark CLEAR runtime PASS until the user reports the actual result.
