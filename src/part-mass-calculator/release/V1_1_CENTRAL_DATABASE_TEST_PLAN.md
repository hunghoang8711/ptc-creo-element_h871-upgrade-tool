# H871 Part Mass Calculator V1.1 – Central Database Integration Test Plan

**Target:** Creo Elements/Direct Modeling 18.1  
**Release:** `H871_PART_MASS_CALCULATOR_V1_1_CENTRAL_DATABASE.lsp`  
**Base:** V1.0 (preserved unchanged)  
**Status:** Static/source integration prepared; target runtime tests pending.

## 1. Purpose

Verify that Mass Calculator consumes the shared Central Database Engine/CSV used by Part Filter and automatically refreshes it before each Assembly calculation and Results Browser refresh. The test must not modify the user's saved Other DB, legacy density DB, CAD Density properties or known-good V1.0 source.

## 2. Pre-test safety

1. Back up the existing `H871_PMC_OTHER_MASS_DB.lsp` and record its row count/subtotal.
2. Do not delete or overwrite `H871_PMC_MATERIAL_DENSITY_DB.lsp`; V1.1 leaves it untouched.
3. Keep V1.0 available as rollback.
4. Use a known Assembly copy for the first run.
5. Confirm the shared Central Database CSV is v1.1.0/schema 1.1 with 4 active Processes and 9 active Materials.

## 3. Clean-session load test

1. Start a fresh Modeling 18.1 session.
2. Follow existing `sd_customize` order: load Central Database Engine, configure `*h871-db-csv-path*`, then load V1.1.
3. Do not load V1.0, RC01 or individual Stage files alongside V1.1.
4. Run `H871_DB_STATUS`; expected VALID / 4 Processes / 9 Materials / 36 combinations.
5. Run `H871_PART_MASS_CALCULATOR`.

Expected: no undefined function, package leakage, duplicate dialog or startup error; Assembly selection and Results Browser open.

## 4. Automatic database refresh

1. Run an Assembly calculation.
2. Change a non-destructive CSV field such as a Material NOTES value and save the CSV.
3. Run the Assembly calculation again without reloading V1.1.
4. Confirm the current CSV is reloaded before calculation.
5. Restore the original CSV after the test.

The Engine reload must occur at each calculation and Browser refresh, not on every Browser cell callback.

## 5. Catalog and mapping tests

Expected shared catalogs:
- Processes: CNC=1, KH=2, CG=3, COVER=4.
- Materials: A6061=6061, SUS201=201, SUS304=304, SS400=400, POM=10, Bakelit=20, MC=30, MIKA=40, PU=50.
- Generated combinations: 36.

Verify exact Density Instance AND Density Base matching. No independent hardcoded fallback is allowed.

## 6. Density approval tests

Central CSV expected baseline:
- A6061: 2700 kg/m³ APPROVED.
- SUS201: 7930 kg/m³ APPROVED.
- SUS304: 7930 kg/m³ APPROVED.
- SS400: 7850 kg/m³ APPROVED.
- POM, Bakelit, MC, MIKA, PU: blank/PENDING.

Expected:
- Approved active material + valid positive Volume => calculate mass.
- Pending material + valid pair => retain its Process/Material classification but status DENSITY_MISSING and no CAD mass contribution.
- Inactive/unknown Process or Material, or invalid pair => UNMAPPED.
- Never infer density or modify CAD Density Instance/Base properties.

## 7. Fail-closed tests

On a backed-up disposable CSV:
- temporarily insert a malformed row / invalid status, then invoke Mass Calculator;
- confirm calculation is blocked and error directs to `H871_DB_CHECK`;
- confirm Engine's previous valid cache is not replaced;
- restore valid CSV and confirm calculation resumes after successful reload.

Also test missing Engine and missing CSV path. V1.1 must stop without hardcoded or legacy density fallback.

## 8. Regression tests

Confirm existing workflows remain intact:
- Other ADD/LIST/EDIT/DELETE/CLEAR and persistence (disposable data only).
- Part Note interoperability with Part Filter.
- Results Browser grouping, refresh and diagnostics.
- CSV Export custom save location and overwrite confirmation.
- Assembly traversal, repeated/hidden Parts, nested Assemblies and INCOMPLETE status.
- No CAD Density property changes.

## 9. Density admin command behavior

- `H871_PMC_DENSITY_DB_CHECK` reports shared CSV status and approved/pending counts.
- `H871_PMC_DENSITY_DB_SETUP` does not create a second local catalog.
- `H871_PMC_APPROVE_COMMON_METAL_DENSITIES` is disabled; edit shared CSV under change control, then CHECK/RELOAD.
- Legacy local density DB is preserved and not modified.

## 10. Acceptance boundary

V1.1 is accepted only after clean-session load, auto-refresh, density approval, fail-closed and regression checks pass in Modeling 18.1. Static checks alone do not establish runtime compatibility. V1.0 remains the rollback release.
