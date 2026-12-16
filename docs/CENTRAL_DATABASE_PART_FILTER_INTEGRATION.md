# H871 Central Database + Part Filter Integration

**Date:** 2026-12-16 | **Target:** Creo Elements/Direct Modeling 18.1 | **Status:** user-confirmed runtime integration

## Authoritative files

- Master CSV: `database/H871_CENTRAL_DATABASE.csv`
- Engine: `src/central-database/H871_CENTRAL_DATABASE_ENGINE_PHASE02_DRAFT.lsp`
- Part Filter release: `src/part-filter/release/H871_PART_FILTER_VER_03_CENTRAL_DATABASE.lsp`
- Non-DB Filter All regression baseline: `src/part-filter/ver-03/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL.lsp`

## Master data snapshot

Database 1.1.0 / schema 1.1. Four active Processes (CNC=1, KH=2, CG=3, COVER=4) and nine active Materials (A6061=6061, SUS201=201, SUS304=304, SS400=400, POM=10, Bakelit=20, MC=30, MIKA=40, PU=50) generate 36 combinations. CSV stores PROCESS and MATERIAL rows only. Approved densities: 2700, 7930, 7930 and 7850 kg/m³ for A6061/SUS201/SUS304/SS400. The other five remain blank/PENDING.

This 9-material CSV is the selected repository master. Do not substitute a workstation-local 11-material variation without explicit approval and a versioned data change.

## Architecture and invariants

The Engine parses and validates the 16-column CSV, owns Process/Material catalogs and generates active Process × active Material combinations. Part Filter consumes those catalogs and generated pairs; it does not keep a second hardcoded master catalog. It continues exact Density Instance AND Density Base matching. Physical density is not a CAD classification code: PENDING materials remain usable in Part Filter, but not for automatic mass calculation.

Before opening the dialog, the Part Filter precondition reloads and validates the CSV. Invalid Engine/CSV state blocks the tool; no hardcoded fallback is allowed.

## Modeling 18.1 load order

The user's deployment uses one H871-TOOL root path in `sd_customize`.

1. Configure the root path.
2. LOAD `01_CENTRAL-DATABASE/H871_CENTRAL_DATABASE_ENGINE_PHASE02_DRAFT.lsp`.
3. Set `*h871-db-csv-path*` to `01_CENTRAL-DATABASE/H871_CENTRAL_DATABASE.csv`.
4. LOAD the Part Filter integration release.
5. Run the Part Filter command.

The Engine filename retains PHASE02_DRAFT for compatibility with the user's existing LOAD configuration. Do not rename until Customize is updated and tested.

## Engine behavior

- CHECK validates and reports without replacing cache.
- RELOAD validates then atomically replaces cache; silent by default.
- STATUS reports current cache state.
- `(cl-user::h871-db-reload t)` requests an explicit status message.
- Invalid CSV retains the previous valid cache and reports `INVALID - CACHE NOT REPLACED`.

## CSV editing checklist

- Exactly 16 fields in the header and every physical row.
- No blank trailing lines or comma-only rows.
- One record per physical line; quoted commas supported, embedded newlines unsupported.
- Only PROCESS and MATERIAL record types.
- Unique record IDs and codes.
- PENDING density stays blank, never zero.
- Run CHECK before RELOAD and keep a rollback copy.

## Evidence boundary

User-confirmed Modeling 18.1 Engine CHECK/RELOAD/STATUS: VALID, 4 Processes, 9 Materials, 36 combinations. User confirmed the Central Database update for Part Filter works. This does not automatically certify unrelated untested UI edge cases; preserve the original Filter All source as the regression baseline.


## Mass Calculator consumer – V1.1 integration

The shared Central Database Engine also supplies the Mass Calculator V1.1 release:

- Consumer: `src/part-mass-calculator/release/H871_PART_MASS_CALCULATOR_V1_1_CENTRAL_DATABASE.lsp`.
- The consumer refreshes the shared CSV before every Assembly calculation and Results Browser refresh.
- It uses Engine Process/Material catalogs and generated combinations, and reads physical density only when the CSV record is active, APPROVED, positive and traceable.
- PENDING density is valid classification metadata but is excluded from automatic mass.
- The legacy PMC density DB is preserved but no longer read/written by V1.1. Other/manual mass remains separate.
- V1.0 is preserved as rollback. See the V1.1 runtime test plan in the Mass Calculator release folder.

V1.1 source integration is not runtime-accepted until the user completes the Modeling 18.1 test plan.


## Mass Calculator consumer – V1.2 runtime confirmation (2026-12-16)

This update supersedes the V1.1-only consumer note above for the selected V1.2 workflow.

- Selected consumer: `src/part-mass-calculator/release/H871_PART_MASS_CALCULATOR_V1_2_CENTRAL_DATABASE_SELF_INITIALIZING.lsp`.
- V1.2 is derived from the V1.1 shared Central Database integration and retains the same Engine/CSV dependency.
- The user tested the Mass Calculator in Creo Elements/Direct Modeling 18.1 and confirmed that its data table updates according to the shared Central Database CSV. Evidence: E5 user-confirmed runtime PASS for table synchronization in the tested installation.
- The user also confirmed V1.2 missing-Other-DB auto-initialization, Results Browser refresh, Other ADD/LIST, inclusion of the manual Other row in refreshed Results totals, and inclusion of Other mass in Stage 06.
- The shared CSV remains the single source for Process, Material, generated active Process–Material combinations and approved physical-density metadata. PMC Other/manual mass remains a separate Home-directory database.
- V1.0 and V1.1 source files remain unchanged rollback releases. The V1.2 local-storage experiment is not selected.

**Remaining boundary:** Controlled CSV mutation/reload regression, invalid/missing CSV fail-closed tests, representative material coverage and Assembly edge cases are still open. Use a disposable CSV copy for refresh tests; do not edit the production master just to test synchronization.
