# AI Start Here – H871 Creo Tools

This file is the mandatory entry point for any new ChatGPT conversation or developer continuing this repository.

## Mandatory reading order

1. Confirm repository `hunghoang8711/ptc-creo-element_h871-upgrade-tool` and work on `main`.
2. Read `PROJECT_CONTEXT.md`.
3. Read `docs/PART_FILTER_EXPERIMENT_HISTORY.md` before touching Part Filter.
4. Read `docs/ENGINEERING_KNOWLEDGE_BASE.md`, `docs/API_VERIFICATION_REGISTER.md`, `docs/TECHNICAL_DECISIONS.md`, `docs/KNOWN_ISSUES.md` and `docs/LESSONS_LEARNED.md`.
5. Fetch and inspect the exact current source on `main`; never rely on an old chat's paths or assumptions.

## Source preservation

- Preserve `src/part-filter/ver-02/H871_PART_FILTER_VER_02.lsp` unchanged.
- Preserve `src/part-filter/ver-03/H871_PART_FILTER_VER_03.lsp` unchanged.
- Preserve `src/part-filter/ver-03-rebuild/H871_PART_FILTER_VER_03_REBUILD.lsp` as a separate native Browser reference; do not confuse it with the UICT ver-03 source.
- Keep all executable LISP test/diagnostic code under `src/`. Keep written test plans under `tests/`.
- Rejected ver-04/ver-05/ver-06/ver-07 implementations are not canonical code. Their lessons belong in the experiment history, not in new permanent version folders.
- Work on `main`; do not create branches for routine experiments.

## Critical engineering rules

- Target PTC Creo Elements/Direct Modeling 18.1, not Creo Parametric.
- Preserve the exact Density Instance AND Density Base predicate, numeric mappings and tested /1000 normalization.
- Do not assume later-release PTC APIs work in 18.1.
- Preserve native Graphical Browser selection and Apply. Never use a hidden Browser bridge or custom Apply callback as a shortcut.
- A BrowserNode creation token is not a BrowserNode structure; resolve it, then verify actual viewport selection.
- A successful trace, status code or non-NIL return is not proof of Modeling selection.
- Use disposable model copies for risky runtime tests.
- Separate static checks from loaded, functionally tested and user-confirmed results.
- Before editing, identify the exact failing stage and change one isolated layer only. Do not repeat a previously failed experiment without new evidence.

## Current Part Filter state (2026-11-17)

The native Browser rebuild opens Results, but the user reports that only Part Name is visible even though four column definitions exist in source. The latest table activation-order change did not fix it. The rebuild is not complete. The next step is targeted runtime diagnostics of Browser mode, active table, table roots and table activation results—not another speculative order change.

See `docs/PART_FILTER_EXPERIMENT_HISTORY.md` for the full error catalogue and ver-04 through ver-07 lessons.


## Current Filter All derivative and Results refresh work (2026-11-25)

- Active user-tested Filter All derivative: `src/part-filter/ver-03/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL.lsp`.
- User confirmed the Filter All feature runs perfectly in Modeling 18.1. Do not overwrite the canonical `H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES.lsp` baseline.
- The user then reported stale Results tabs when switching Assemblies. The latest source change makes every Filter invocation replace the previous Results set; it applies to both ALL selectors and a single Process/Material pair. A no-match run should clear all previous pages.
- Before any further edit, fetch current `main` and read the 2026-11-25 entry in `docs/PART_FILTER_EXPERIMENT_HISTORY.md`.
- Latest Results-reset source uses `sd-destroy-control` and `sd-destroy-logical-table`, guarded by `fboundp`. These APIs are documented in later Integration Kit references, so Modeling 18.1 runtime validation is mandatory before accepting the reset behavior.
- Required user test: Assembly A (many pairs) → Assembly B (subset) → single pair → no-match Assembly; confirm no stale tabs/rows. Then regression-test selection, Apply, Edit Note and cross-page controls.

## Results reset correction (2026-11-25)

- Latest correction addresses the reported error when filtering a new Assembly after closing Results: `H871: The previous Results tab control still exists. Filter was stopped.`
- Results close action hides the named Dialog Shell; it does not destroy it. The reset now destroys the parent shell with `sd-destroy-dialog-shell`, then destroys the old per-page Logical Tables. An orphaned Tab Control has a guarded fallback cleanup.
- Do not revert to destroying only the Tab Control followed by a post-destroy `sd-control-p` assertion.
- Static syntax checks passed; do not claim Modeling 18.1 runtime success until the user tests Filter A → close Results → Filter B.


## Latest accepted Filter All state (2026-11-25)

- Active derivative: `src/part-filter/ver-03/H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES_FILTER_ALL.lsp`.
- User-confirmed in Creo Elements/Direct Modeling 18.1: Filter All works, and the latest Results reset/lifecycle correction works after closing the Results window and filtering again.
- The previous `The previous Results tab control still exists` stop condition is resolved in the user's tested workflow.
- Reset lifecycle: scan/report current Assembly first; destroy parent Results Dialog Shell and child controls; destroy old per-page Logical Tables; rebuild only the current run's populated pair pages.
- This runtime confirmation supersedes the pending-verification notes in earlier 2026-11-25 handover entries. Do not label this lifecycle correction as untested.
- Preserve canonical `H871_PART_FILTER_VER_03_PARTNOTE_ALLPAGES.lsp`; do not merge the derivative into the baseline without explicit instruction.
- No-match and broader selection/Apply/Part Note regression tests remain separate acceptance items unless the user confirms them.


## H871 Part Mass Calculator handover (updated 2026-12-05)

Before continuing Mass Calculator work, read:
- `src/part-mass-calculator/README.md`
- `src/part-mass-calculator/STAGE_06_ASSEMBLY_TOTAL_PLAN.md`
- `src/part-mass-calculator/STAGE_07_PHYSICAL_DENSITY_REFERENCE_REVIEW.md`
- `src/part-mass-calculator/H871_PART_MASS_CALCULATOR_STAGE_07_DENSITY_APPROVAL_AUDIT.lsp`
- `docs/API_VERIFICATION_REGISTER.md` (Mass Calculator runtime section)
- `docs/TECHNICAL_DECISIONS.md` and `docs/LESSONS_LEARNED.md`

Current status:
- Stage 02 Volume unit accepted as mm³ using a 100 mm cube.
- Stage 04 traversal/classification/Volume reporting runtime PASS.
- Stage 05 ADD/LIST/EDIT/DELETE and persistence after Lisp reload runtime PASS; CLEAR remains untested.
- Stage 06 combined Assembly Total integration runtime PASS: CAD subtotal 0 kg from 0 successfully calculated occurrences; Other subtotal 1 kg from 1 row; Assembly total 1 kg; 22 density missing; 343 unmapped; 0 Volume failures; INCOMPLETE.
- Stage 07 read-only density approval audit: user-confirmed Modeling 18.1 runtime PASS (metadata VALID, 0 approved, 9 pending, read-only).
- Stage 08 now contains a guarded deployment command for the user-approved nominal values A6061 2700, SUS201 7930, SUS304 7930 and SS400 7850 kg/m^3. Its Modeling 18.1 runtime test is pending. POM/Bakelit/MC/MIKA/PU remain NIL.
- Non-zero CAD mass calculation and full Stage 06 report inspection remain pending.

Runtime evidence and interpretation are recorded in `src/part-mass-calculator/README.md` and `docs/API_VERIFICATION_REGISTER.md`.


## Stage 08 – common metal density deployment (2026-12-05)

Load `H871_PART_MASS_CALCULATOR_STAGE_08_APPROVE_COMMON_METAL_DENSITIES.lsp`, run `H871_PMC_APPROVE_COMMON_METAL_DENSITIES`, then load/run Stage 07 audit. Stage 08 backs up the local density DB, refuses to overwrite a different existing approval, updates only four exact records, and never changes CAD Density properties. Expected Stage 07 result after successful execution: 4 active approved numeric densities, 5 pending NIL records, metadata VALID. Runtime is pending user confirmation.

### Stage 08 runtime acceptance (2026-12-05)
User-confirmed Modeling 18.1 runtime PASS. Output: Newly approved 4; already approved 0; total active numeric densities 4; pending NIL records 5. Database updated at `C:/Users/TKG0106/H871_PMC_MATERIAL_DENSITY_DB.lsp`; pre-update backup created at `C:/Users/TKG0106/H871_PMC_MATERIAL_DENSITY_DB_PRE_STAGE08_3816149780.lsp`. Next acceptance step: load Stage 04, load/run Stage 07 `H871_PMC_DENSITY_APPROVAL_AUDIT`, and confirm metadata VALID, 4 active approved numeric densities, 5 pending NIL, 0 inactive. Stage 06 non-zero CAD mass remains pending.


### Mass Calculator continuation update (2026-12-05)

- Latest Stage 06 full report has now been inspected and independently recalculated: 22 mapped occurrences, all SS400; CAD mass 98.637295661 kg; Other mass 1 kg; Assembly total 99.637295661 kg; 343 unmapped; no density-missing or Volume-failure mapped occurrences; status INCOMPLETE. The report's `basse` row also matches an independent hand calculation.
- Stage 05 CLEAR was hardened on `main`: automatic unique backup before clearing non-empty data, followed by reload/read-back verification. Static parenthesis/string scan PASS. Runtime is still pending.
- Preserve the current manual `kep-dien` row. During the CLEAR test, verify the backup exists and restore it afterward if the row is still required.
- The next step is to test the updated Stage 05 CLEAR command in Modeling 18.1, then verify with `H871_PMC_OTHER_LIST`. Do not claim CLEAR or the full calculator accepted until the user confirms runtime output.
