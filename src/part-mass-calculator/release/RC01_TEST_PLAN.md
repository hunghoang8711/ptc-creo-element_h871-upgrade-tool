# H871 Part Mass Calculator RC01 – Modeling 18.1 Runtime Test Plan

**Target:** PTC Creo Elements/Direct Modeling 18.1  
**Candidate:** `H871_PART_MASS_CALCULATOR_RC01.lsp`  
**Main command:** `H871_PART_MASS_CALCULATOR`  
**Evidence state before test:** static integration only; not yet loaded/runtime-tested.

## 1. Purpose

Verify that the consolidated single-file candidate can be loaded once and run without separately loading Stage 03/04/05/06/07/08. The original Stage files remain development references and must not be changed during this test.

## 2. Safety and preparation

1. Save work in Creo and use a known test Assembly or a disposable copy.
2. Do not delete, rename, or overwrite either Home-directory database:
   - `H871_PMC_MATERIAL_DENSITY_DB.lsp`
   - `H871_PMC_OTHER_MASS_DB.lsp`
3. If either database is missing, use the included matching setup command. Setup must not overwrite an existing file.
4. Record the current Other database row count/subtotal before testing.
5. Start a clean Modeling 18.1 session if practical so stale Stage function definitions cannot mask missing definitions in RC01.

## 3. Single-file load test

1. LOAD only `H871_PART_MASS_CALCULATOR_RC01.lsp`.
2. Do not LOAD individual Stage 03/04/05/06/07/08 files.
3. Confirm no load error, package error, duplicate dialog error, or undefined-function error.
4. Run `H871_PART_MASS_CALCULATOR`.

Expected: the Assembly selection dialog opens.

## 4. Main calculation test

Select the previously tested Assembly `/05.cum-ve-sinh_do` (or the exact same saved test Assembly if its path/name has changed).

Known previous evidence for this Assembly:
- 530 objects visited.
- 22 mapped occurrences with valid mass, all SS400 at 7850 kg/m³.
- CAD mass subtotal independently recalculated as 98.637295661 kg.
- 343 unmapped occurrences.
- 0 mapped density-missing occurrences.
- 0 Volume failures.
- Previous Other subtotal was 1.0 kg before the disposable CLEAR retest; the current Other database was intentionally cleared by that retest and is expected to be empty unless new rows have been entered.

Expected for the current empty Other DB:
- CAD mapped mass approximately 98.637296 kg (22 occurrences).
- Other rows 0; Other subtotal 0.000000 kg.
- Assembly total approximately 98.637296 kg.
- Density missing 0.
- Unmapped 343.
- Volume failures 0.
- Overall status INCOMPLETE.
- Report created at `C:/Users/<user>/H871_PART_MASS_CALCULATOR_STAGE_06_ASSEMBLY_TOTAL.txt` (actual home path shown by the program).

Do not require the CAD subtotal to match if the test Assembly geometry or density properties have intentionally changed. If values differ, preserve the report and compare occurrence rows before changing source.

## 5. Included Other manager command test

From the same loaded RC01 file:
- Run `H871_PMC_OTHER_LIST`; confirm it reads the existing Other database.
- Do not run CLEAR during this RC01 integration test.
- If ADD/EDIT/DELETE is tested, use a disposable row and record the starting DB state so the user's data can be restored.

## 6. Included density audit test

Run `H871_PMC_DENSITY_APPROVAL_AUDIT`.

Expected from the latest accepted database state:
- Metadata VALID.
- Active approved numeric densities: 4.
- Pending NIL: 5.
- Inactive: 0.

This is read-only and must not modify the density DB.

## 7. Acceptance criteria

RC01 integration runtime PASS requires:
- One file LOAD succeeds in a clean Modeling 18.1 session.
- Main command opens and calculates successfully without separately loaded Stage modules.
- Stage 06 report and summary reconcile.
- Other LIST reads the persistent Other DB.
- Density audit returns the expected metadata.
- No errors caused by package transitions or duplicate dialog definitions.

## 8. Not covered by RC01 first-load test

The following remain separate product-acceptance items:
- Runtime coverage of A6061, SUS201 and SUS304 on representative Parts.
- Repeated Part occurrences, nested Assemblies, hidden Parts, no mapped Parts, all-unmapped Assembly, zero/invalid Volume, malformed/missing databases.
- Material identity and density approval for POM, Bakelit, MC, MIKA and PU.
- Full UI usability and final production packaging.

A successful RC01 load/test does not by itself mark the complete Mass Calculator product production-ready.


## 9. Runtime results – 2026-12-11

The following checks were completed by the user in Creo Elements/Direct Modeling 18.1 using the consolidated RC01 workflow.

### Main calculation

User-observed output:

```text
CAD mapped mass: 98.637296 kg (22 occurrences)
Other mass: 0.000000 kg (0 rows)
Assembly total: 98.637296 kg
Density missing: 0
Unmapped: 343
Volume failures: 0
Status: INCOMPLETE
```

Assessment: **User-confirmed runtime PASS** for the tested Assembly calculation. The CAD subtotal agrees with the independently recalculated 98.637295661 kg from the prior full Stage 06 report. Other = 0 is consistent with the disposable CLEAR test; no old manual row is assumed to have been restored. INCOMPLETE is expected because 343 occurrences remain unmapped.

### Included Other LIST

User-observed output:

```text
Other rows: 0
Subtotal: 0.000000 kg
```

Assessment: **User-confirmed runtime PASS** for reading the current empty Other DB. The report was generated successfully.

### Included Density Approval Audit

User-observed output:

```text
Metadata: VALID
Active approved densities: 4
Pending: 5
Inactive: 0
```

Assessment: **User-confirmed runtime PASS** for the read-only density audit. The report was generated successfully.

### Remaining acceptance items

- Confirm the RC01 test was performed after loading RC01 alone in a fresh Modeling 18.1 session, if that isolation condition has not already been explicitly checked.
- Exercise all retained administrative commands/dialogs and check for package leakage or duplicate registration.
- Runtime test representative A6061, SUS201 and SUS304 Parts.
- Test repeated occurrences, nested Assemblies, hidden Parts, no mapped Parts, all-unmapped Assembly, zero/invalid Volume, and missing/malformed DB cases.
- Resolve material grade/product form before approving POM, Bakelit, MC, MIKA or PU.

These results advance RC01 beyond static integration, but do not constitute full product acceptance.
