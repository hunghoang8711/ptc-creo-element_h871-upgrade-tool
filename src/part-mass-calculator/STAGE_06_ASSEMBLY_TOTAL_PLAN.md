

## Runtime result – first Modeling 18.1 integration test (2026-12-05)

User executed Stage 06 and reported:

```text
H871 PMC Stage 06 complete.
CAD mapped mass: 0.000000 kg (0 occurrences)
Other mass: 1.000000 kg (1 rows)
Assembly total: 1.000000 kg
Density missing: 22
Unmapped: 343
Volume failures: 0
Status: INCOMPLETE
```

**Runtime PASS:** The combined command successfully read the Other database, traversed/classified CAD Part occurrences, calculated the combined subtotal and retained INCOMPLETE status. The result matches the expected values with all physical density entries still NIL and Other subtotal 1.000000 kg.

Interpretation: “0 occurrences” means zero CAD occurrences with a successfully calculated mass; it does not mean there were no mapped occurrences. There were 22 mapped occurrences, all excluded from mass calculation because approved physical density is missing.

**Still pending:** Inspect the generated report file `H871_PART_MASS_CALCULATOR_STAGE_06_ASSEMBLY_TOTAL.txt` for row-level integrity and report formatting. Also test non-zero CAD mass after approved material density values are entered from verified sources. Do not infer or populate density values just to force a non-zero test.
