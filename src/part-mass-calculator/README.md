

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
