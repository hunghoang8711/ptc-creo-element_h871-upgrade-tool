

## T. Stage 07 post-deployment audit and Stage 06 non-zero mass runtime – 2026-12-05

### Stage 07 post-Stage08 audit

User reran `H871_PMC_DENSITY_APPROVAL_AUDIT` in Creo Elements/Direct Modeling 18.1 after the Stage 08 deployment. Output:
- Metadata: VALID
- Active approved densities: 4
- Pending: 5
- Inactive: 0

Evidence classification: **User-confirmed runtime PASS** for the post-deployment read-only audit. This confirms the four approved metal records and five pending NIL records are recognized by the audit.

### Stage 06 non-zero mass integration

User reran `H871_PMC_STAGE_06` on the test Assembly `/05.cum-ve-sinh_do`. Output:

```text
H871 PMC Stage 06 complete.
CAD mapped mass: 98.637296 kg (22 occurrences)
Other mass: 1.000000 kg (1 rows)
Assembly total: 99.637296 kg
Density missing: 0
Unmapped: 343
Volume failures: 0
Status: INCOMPLETE
```

Evidence classification: **User-confirmed Modeling 18.1 runtime PASS** for non-zero CAD mass calculation and Stage 06 Assembly Total integration.

Interpretation:
- All 22 mapped occurrences were calculated; none were excluded for missing physical density.
- No Volume failures occurred.
- 343 unmapped occurrences remain excluded and correctly keep the overall status at INCOMPLETE.
- Other subtotal is 1.000000 kg; Assembly total reconciles exactly: 98.637296 + 1.000000 = 99.637296 kg.

Acceptance boundary: the command summary is confirmed, but the full generated Stage 06 report has not yet been inspected. Independently hand-check at least one mapped Part using its reported Volume in mm^3 and approved material density: mass_kg = volume_mm3 × density_kg_m3 / 1,000,000,000. Also verify Stage 05 CLEAR separately. Do not mark the entire Mass Calculator product fully accepted yet.


## U. Stage 06 full report and independent calculation; Stage 05 CLEAR hardening – 2026-12-05

### Stage 06 report-level verification

The user supplied the full generated report from the non-zero Stage 06 run. Inspection found 22 `OK` mapped occurrences, all using SS400 at 7850 kg/m^3; 343 unmapped occurrences; 0 missing approved densities among mapped occurrences; and 0 Volume failures. Independent recalculation of all 22 rows using `Volume_mm3 × 7850 / 1,000,000,000` produced 98.637295661 kg, matching the report subtotal. The `basse` row independently recalculates to 41.725183011230214 kg from 5,315,309.9377363333 mm^3. Other subtotal is 1.000000000 kg and the Assembly total is 99.637295661 kg. The report correctly remains INCOMPLETE because 343 CAD occurrences are unmapped.

Evidence classification: **Report inspection and independent numerical verification PASS** for this Assembly and its SS400 mapped Parts. This does not test the other three approved metals or clear the unmapped exclusions.

### Stage 05 CLEAR safety hardening

Source `H871_PART_MASS_CALCULATOR_STAGE_05_OTHER_MANUAL_MASS.lsp` was updated on `main` to back up a non-empty Other DB before clearing it, then reload and verify the DB is empty. A false confirmation cancels without modifying rows. Backup names are unique timestamp/suffix paths. Source commit: `124bdbb533c1b18c563e734aae841c2979c2a400`. Static parenthesis/string scan PASS; Modeling 18.1 runtime PENDING. The positive CLEAR test must confirm the backup exists before any restoration decision. The current `kep-dien` row should be restored from that backup if it is still needed.
