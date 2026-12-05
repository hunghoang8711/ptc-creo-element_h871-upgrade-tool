

## LL-026 – Distinguish mapped CAD occurrences from successfully calculated mass occurrences (2026-12-05)

**Observed in Stage 06 runtime test:** The completion message showed `CAD mapped mass: 0.000000 kg (0 occurrences)` alongside `Density missing: 22` and `Unmapped: 343`.

**Interpretation:** The “0 occurrences” count is the number of CAD Part occurrences with a successfully calculated mass, not the number of Parts whose Density pair matched the Process–Material mapping. The 22 exact-mapped occurrences were found, but all lacked approved physical density values, so none could contribute to the CAD mass subtotal.

**Validation:** Other subtotal 1.000000 kg plus CAD subtotal 0.000000 kg produced Assembly total 1.000000 kg. The command retained INCOMPLETE because 22 mapped occurrences lacked density and 343 occurrences were unmapped. This confirms Other/manual rows do not resolve CAD exclusions.

**Prevention / UI clarity:** In future UI revisions, label this count explicitly as “CAD occurrences with calculated mass” or show both “mapped occurrences” and “calculated occurrences” to avoid ambiguity. Do not describe the zero count as “no mapped Parts.”
