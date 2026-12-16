# PTC Creo Elements/Direct Modeling – H871 Upgrade Tools

Engineering workspace for custom tools targeting **PTC Creo Elements/Direct Modeling 18.1**.

## Current repository state

- **Canonical branch:** `main`.
- **Preserved Part Filter references:** ver-02, ver-03 UICT reference and ver-03 native Browser rebuild.
- **Experimental ver-04/ver-05/ver-06/ver-07 source:** removed from the current working tree; their reusable findings are consolidated in [Part Filter Experiment History](docs/PART_FILTER_EXPERIMENT_HISTORY.md).
- **All executable LISP and diagnostic/test code:** stored under `src/`.
- **Written test procedures:** stored under `tests/`.

The latest native Browser rebuild opens Results, but the user reports that only Part Name is visible. It is not a completed or runtime-accepted replacement.

## Start here

1. [AI Start Here](docs/AI_START_HERE.md)
2. [Project Context](PROJECT_CONTEXT.md)
3. [Part Filter Experiment History](docs/PART_FILTER_EXPERIMENT_HISTORY.md)
4. [Engineering Knowledge Base](docs/ENGINEERING_KNOWLEDGE_BASE.md)
5. [API Verification Register](docs/API_VERIFICATION_REGISTER.md)
6. [Technical Decisions](docs/TECHNICAL_DECISIONS.md), [Known Issues](docs/KNOWN_ISSUES.md), [Lessons Learned](docs/LESSONS_LEARNED.md)

## Repository map

- `src/part-filter/ver-02/` – preserved mapped-choice baseline.
- `src/part-filter/ver-03/` – preserved UICT/internal-tab reference source.
- `src/part-filter/ver-03-rebuild/` – preserved native Graphical Browser rebuild reference.
- `src/part-filter/` – shared commands and diagnostic/test LISP files.
- `src/h871-ribbon/` – native Modeling Available Command / Ribbon integration starter for H871 tools.
- `docs/` – engineering knowledge, API evidence, decisions and history.
- `tests/` – written regression procedures and sanitized test assets.
- `skills/creo-elements-direct-modeling/` – reusable cross-chat Creo skill package.

## Main-branch policy

- Work directly on `main`; do not create a branch for every experiment.
- Preserve ver-02 and ver-03 source files unchanged unless the user explicitly authorizes a baseline revision.
- Experimental code is temporary. Once an experiment is rejected, keep its lessons, not another permanent version folder.
- Never claim runtime success from static inspection or a trace marker.
- Keep customer models, proprietary drawings, credentials and personal data out of this public repository.


## H871 Part Mass Calculator

The Mass Calculator is developed separately under `src/part-mass-calculator/`. See [Mass Calculator README](src/part-mass-calculator/README.md), [Stage 06 integration plan](src/part-mass-calculator/STAGE_06_ASSEMBLY_TOTAL_PLAN.md), and [Stage 07 density reference review](src/part-mass-calculator/STAGE_07_PHYSICAL_DENSITY_REFERENCE_REVIEW.md).

- Stage 02 Volume unit: user-confirmed mm³ using a 100 mm cube.
- Stage 04: user-confirmed runtime PASS for traversal/classification/Volume acquisition on the tested Assembly (530 objects, 22 mapped occurrences, 343 unmapped, 0 Volume failures).
- Stage 05 Other manager: ADD/LIST/EDIT/DELETE and persistence after Lisp reload are user-confirmed runtime PASS.
- Stage 06 combined Assembly Total: user-confirmed runtime PASS for integration; output 1.000000 kg (CAD 0 + Other 1.000000), 22 density-missing, 343 unmapped, 0 Volume failures, status INCOMPLETE.
- Non-zero CAD mass calculation remains pending approved physical densities and a known-part comparison.
- Stage 07 read-only density approval audit is user-confirmed runtime PASS (metadata VALID, 0 approved, 9 pending, read-only). Stage 08 guarded deployment is committed for the user-approved nominal values A6061=2700, SUS201=7930, SUS304=7930 and SS400=7850 kg/m^3; Modeling 18.1 runtime test is pending. POM/Bakelit/MC/MIKA/PU remain NIL.


- Stage 08 source: [Approve Common Metal Densities](src/part-mass-calculator/H871_PART_MASS_CALCULATOR_STAGE_08_APPROVE_COMMON_METAL_DENSITIES.lsp). Run in Modeling 18.1, then rerun Stage 07 audit; expected 4 active approved numeric densities and 5 pending NIL records.
## Current release state – 2026-12-16

The Central Database + Part Filter integration is the active, user-tested development line. The master CSV is v1.1.0/schema 1.1 with 4 Processes, 9 Materials and 36 generated combinations. The integrated consumer is `src/part-filter/release/H871_PART_FILTER_VER_03_CENTRAL_DATABASE.lsp`; the original Filter All source remains unchanged as a regression baseline. See [integration handover](docs/CENTRAL_DATABASE_PART_FILTER_INTEGRATION.md).
