

## LL-026 – Distinguish mapped CAD occurrences from successfully calculated mass occurrences (2026-12-05)

**Observed in Stage 06 runtime test:** The completion message showed `CAD mapped mass: 0.000000 kg (0 occurrences)` alongside `Density missing: 22` and `Unmapped: 343`.

**Interpretation:** The “0 occurrences” count is the number of CAD Part occurrences with a successfully calculated mass, not the number of Parts whose Density pair matched the Process–Material mapping. The 22 exact-mapped occurrences were found, but all lacked approved physical density values, so none could contribute to the CAD mass subtotal.

**Validation:** Other subtotal 1.000000 kg plus CAD subtotal 0.000000 kg produced Assembly total 1.000000 kg. The command retained INCOMPLETE because 22 mapped occurrences lacked density and 343 occurrences were unmapped. This confirms Other/manual rows do not resolve CAD exclusions.

**Prevention / UI clarity:** In future UI revisions, label this count explicitly as “CAD occurrences with calculated mass” or show both “mapped occurrences” and “calculated occurrences” to avoid ambiguity. Do not describe the zero count as “no mapped Parts.”


## LL-027 – Keep researched material density separate from approved project density (2026-12-05)

**Context:** Stage 07 research found nominal density values for the nine labels, but several labels cover multiple grades or product forms. Examples include POM-C vs POM-H, paper/cotton phenolic laminates, bonded mica sheet vs mineral mica, and cast PU vs TPU.

**Rule:** A published candidate value is not automatically the user's actual stock material density. Keep the live DB at NIL / UNAPPROVED until the grade/product form is confirmed and the user approves the selected value. Record source and reference/approval note with every numeric density.

**Implementation:** Stage 07 audit is read-only and checks exact catalog membership, duplicate/missing records, names, active flag, positive numeric density, source status and reference note. It does not populate values or alter CAD properties.

**Prevention:** Do not silently choose a midpoint or generic value for an ambiguous material label. For mass calculations, an explicit unresolved material is safer than a plausible but incorrect density.


## LL-028 – Guard physical-density DB deployment with backup and conflict checks (2026-12-05)

**Context:** Stage 07 confirmed the local density DB was structurally valid and all nine densities were NIL/UNAPPROVED. The user then instructed deployment of four common metal nominal values.

**Rule:** Do not edit a local user DB remotely or overwrite an existing numeric approval. Deliver a Modeling-side command that validates exact code/name/active state, accepts only NIL/UNAPPROVED or the exact same already-approved value, creates a timestamped backup before writing, and preserves all non-target material records.

**Implementation:** Stage 08 updates only A6061=2700, SUS201=7930, SUS304=7930 and SS400=7850 kg/m^3 with :source "REFERENCE" and source notes. POM, Bakelit, MC, MIKA and PU remain NIL. No CAD Density Instance/Base property is modified.

**Acceptance:** Static syntax scan passed. Runtime is not accepted until the user runs Stage 08 in Creo Elements/Direct Modeling 18.1 and confirms Stage 07 reports 4 active approved numeric densities and 5 pending NIL records.
 

## LL-029 – Do not rely on multiple-value return behavior for Stage 08 validation (2026-12-05)

**Observed:** Stage 08 in Modeling 18.1 repeatedly stopped with a generic validation message and no displayed error details, despite the earlier DOLIST scope correction.

**Hardening:** Replace the validator's multiple-value return and caller's `multiple-value-bind` with one property-list result. Persist a diagnostic text report containing each target's name, current density, source, reference-present flag, active flag, and validation errors whenever validation fails.

**Safety:** Validation must finish before backup/write begins. A failed validation must not modify the database. Static syntax scan is not runtime acceptance; user confirmation in Modeling is still required.
