

## M. Stage 01 first Assembly runtime report – 2026-12-02

The user ran `H871_PART_MASS_CALCULATOR_STAGE_01` in Creo Elements/Direct Modeling 18.1 after closing the prior result window and reloading the LISP. Runtime output:

```text
H871 PMC Stage 01 complete.
Mapped Parts with Volume: 22
Unmapped: 343
Volume failures: 0
Visited objects: 530
Report: C:/Users/TKG0106/H871_PART_MASS_CALCULATOR_STAGE_01.txt
```

Evidence classification: **User-confirmed runtime, initial Assembly test**.

Interpretation and limits:
- The Stage 01 command completed and produced a report.
- 22 recognized mapped Part occurrences returned Volume values; 343 detected Part occurrences were unmapped; there were zero Volume failures among the mapped Parts measured.
- 530 is the number of visited objects, not the number of Parts.
- This single run does not prove exhaustive hidden-Part collection or all repeated-instance traversal cases. Keep those as explicit acceptance tests.
- The raw Volume unit remains unverified. Compare a known 100 × 100 × 100 mm solid with Analysis > Part > Volume before enabling the mass formula.

## N. Mass Calculator eligibility and manual Other policy – 2026-12-02

**User-confirmed design decision:** automatic mass calculation is restricted to Parts with a valid exact Process–Material pair using the established Density Instance/Base mapping. Do not infer material for standard components, imported STEP Parts or other unmapped Parts. These are entered manually in the calculator's `Other` section.

Assembly Total is the sum of valid mapped-Part occurrence masses and valid manual Other row totals. The overall result must show **INCOMPLETE** whenever any collected Part occurrence is excluded because of missing/invalid mapping, missing physical-density data or Volume measurement failure. A manual Other row does not silently change the CAD-derived exclusion status.

CAD Density classification codes remain separate from the editable physical-density database. This decision affects the Mass Calculator only; do not change Part Filter source files.


## O. Mass Calculator Stage 02 and Stage 04 runtime confirmation – 2026-12-03

### Volume unit

User-tested a 100 × 100 × 100 mm cube in Creo Elements/Direct Modeling 18.1:
- Expected and built-in Analysis > Part > Volume: 1,000,000.
- API raw result: 1,000,000.0.
- Lisp type: LONG-FLOAT.
- No failures.

**Accepted conclusion:** Volume is mm³. Do not apply the Density API ×1000 factor to Volume.

### Stage 04 mass engine

After correcting a LOOP/DOLIST parenthesis-scope defect, user ran Stage 04 on Assembly `/05.cum-ve-sinh_do` and supplied the generated report:
- Traversal visited objects: 530.
- Mapped Part occurrences missing approved physical density: 22.
- Unmapped/incomplete Density occurrences: 343.
- Volume failures: 0.
- Calculated mapped masses: 0, because physical densities in the database remain NIL.
- Overall status: INCOMPLETE.

Evidence classification: **User-confirmed runtime PASS for traversal, mapping classification, Volume acquisition, exclusion reporting and status calculation.** Non-zero mass calculation remains pending approved numeric density data. The Stage 03 database checker output has not yet been confirmed.


## P. Stage 05 manual-entry Dialog Generator compatibility boundary – 2026-12-03

The Stage 05 manual-entry dialog uses `:value-type :integer`, `:number`, `:string` and `:boolean`. PTC Dialog Generator references for releases 20.6/20.8 document these types and examples. These references are later-release evidence only; they do not establish exact Creo Elements/Direct Modeling 18.1 compatibility.

Evidence classification: **Static implementation only; Modeling 18.1 runtime pending.**

Required test: load `H871_PART_MASS_CALCULATOR_STAGE_05_OTHER_MANUAL_MASS.lsp` in a disposable Modeling 18.1 session and run setup, add, list, edit, delete, clear, and reload/persistence tests. Stop on any dialog variable-type error and capture the exact message. Do not claim the UI is accepted until user confirmation.


## Q. Stage 06 combined Assembly Total runtime confirmation – 2026-12-05

User ran `H871_PART_MASS_CALCULATOR_STAGE_06` in Modeling 18.1 and reported:
- CAD mapped mass: 0.000000 kg (0 successfully calculated occurrences).
- Other mass: 1.000000 kg (1 row).
- Assembly total: 1.000000 kg.
- Density missing: 22; unmapped: 343; Volume failures: 0.
- Status: INCOMPLETE.

Evidence classification: **User-confirmed runtime PASS for combined integration and completion-message totals.** “0 occurrences” means zero CAD occurrences with successfully calculated mass; it does not mean zero mapped occurrences. The 22 exact-mapped occurrences are excluded because no active approved physical density exists. Full report text inspection and non-zero CAD mass validation remain pending.

## R. Stage 07 density approval audit – source/static status

Source: `src/part-mass-calculator/H871_PART_MASS_CALCULATOR_STAGE_07_DENSITY_APPROVAL_AUDIT.lsp`; command `H871_PMC_DENSITY_APPROVAL_AUDIT`.

The read-only audit checks exact catalog membership, required material names, duplicate/missing/unknown codes, active flag, positive numeric density, allowed source, and reference note for numeric values. It reuses Stage 04's database loader. Static parenthesis/string scan passed. **Modeling 18.1 runtime pending.**

The density reference review contains sourced candidate values but explicitly does not approve them. No physical density values have been entered into the live DB based on this research. Runtime audit should first be run with all nine values still NIL; expected: valid metadata, 0 active approved densities, 9 pending records.


## S. Stage 07 audit runtime and Stage 08 density deployment – 2026-12-05

### Stage 07 read-only audit

User ran `H871_PMC_DENSITY_APPROVAL_AUDIT` in Creo Elements/Direct Modeling 18.1:
- Metadata VALID.
- Active approved densities 0; pending 9; inactive 0.
- Report lists the exact nine expected codes/names, all NIL / UNAPPROVED.
- Report explicitly confirms no DB or CAD properties were modified.

Evidence: **User-confirmed runtime PASS** for Stage 07 audit.

### Stage 08 approved nominal metal values

User instructed to deploy the first four common metal density references:
- A6061: 2700 kg/m^3 (Aluminum Association nominal 2.70 g/cm^3).
- SUS201: 7930 kg/m^3 (JIS G 4310 grouped specific-gravity reference).
- SUS304: 7930 kg/m^3 (Inoue / Nippon Steel references).
- SS400: 7850 kg/m^3 (JIS G3101 SS400 stock catalog).

Source: `src/part-mass-calculator/H871_PART_MASS_CALCULATOR_STAGE_08_APPROVE_COMMON_METAL_DENSITIES.lsp`; command `H871_PMC_APPROVE_COMMON_METAL_DENSITIES`.

Static syntax scan PASS. Runtime in Modeling 18.1 remains pending. Expected post-deployment Stage 07 audit: metadata VALID, 4 active approved numeric densities, 5 pending NIL, 0 inactive. The deployment modifies only the separate physical-density DB, creates a timestamped backup, refuses conflicting existing numeric approvals, and never writes CAD Density fields. Stage 06 non-zero mass verification remains pending.

### Stage 08 runtime acceptance (2026-12-05)
User-confirmed Modeling 18.1 runtime PASS. Output: Newly approved 4; already approved 0; total active numeric densities 4; pending NIL records 5. Database updated at `C:/Users/TKG0106/H871_PMC_MATERIAL_DENSITY_DB.lsp`; pre-update backup created at `C:/Users/TKG0106/H871_PMC_MATERIAL_DENSITY_DB_PRE_STAGE08_3816149780.lsp`. Next acceptance step: load Stage 04, load/run Stage 07 `H871_PMC_DENSITY_APPROVAL_AUDIT`, and confirm metadata VALID, 4 active approved numeric densities, 5 pending NIL, 0 inactive. Stage 06 non-zero CAD mass remains pending.
