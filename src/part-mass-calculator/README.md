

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
