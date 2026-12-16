# H871 Engineering Project Audit and Evidence Standard

**Version:** 1.0  
**Established:** 2026-12-05  
**Applies to:** H871 engineering tools, Creo Elements/Direct Modeling 18.1 Lisp utilities, and related engineering software projects.

This document defines how project knowledge, source code, decisions, tests, and handovers are recorded. It is intended to prevent regressions, repeated failed experiments, stale instructions, and unsupported claims.

## 1. Source-of-truth hierarchy

Use sources in this order, while preserving their distinct roles:

1. **Current canonical source on GitHub `main`** – exact code and current project files.
2. **Current project status / handover documents** – current accepted behavior, open tests, and next action.
3. **Engineering evidence records** – API verification, test reports, decisions, known issues, and lessons.
4. **Chat history** – useful for recovering intent and user-reported observations; reconcile it into the repository.
5. **External references** – supporting evidence only; they do not override target-version runtime tests or explicit user decisions.

A newer chat statement does not silently change code. A GitHub source file does not prove that the code ran successfully in the target application.

## 2. Evidence classification

Every meaningful technical claim must be classified:

| Level | Meaning | Permitted wording |
|---|---|---|
| E0 – Proposed | Idea or design not implemented | proposed, planned |
| E1 – Source inspected | Code/document exists; behavior not established | present in source |
| E2 – Static checked | Syntax, delimiters, structure or static checks passed | static check PASS |
| E3 – Loaded | Exact source loaded in target application | load PASS |
| E4 – Runtime exercised | Command/function executed; output captured | runtime test PASS for named case |
| E5 – User accepted | User confirms expected behavior in the target environment | user-confirmed PASS |
| E6 – Independently verified | Output independently recalculated or cross-checked against a known reference | independent verification PASS |

Never promote evidence implicitly. A non-NIL return, trace message, successful load, or generated report is not by itself proof of the end-user workflow. Scope every PASS to the exact version, test model, material, and scenario tested.

## 3. Required test record

For each runtime test, record:

- Date and target application/version.
- Exact Git commit SHA and source file loaded.
- Command or workflow executed.
- Test model / Assembly and relevant setup (avoid confidential model data).
- Expected result and actual user-reported output.
- Evidence level and PASS/FAIL/BLOCKED status.
- Known exclusions and what the test did not cover.
- Next test, if any.

Do not write "feature complete" when only one path or one material has been tested.

## 4. Change-control rules

- Inspect the current `main` source and related docs before editing.
- Work directly on `main` for this repository; use isolated, reviewable commits.
- Make one logical change at a time. Do not combine unrelated fixes.
- Preserve known-good versions and explicitly designated byte-for-byte baselines.
- Do not overwrite user data, CAD properties, configuration, or databases unless the requested scope explicitly authorizes it.
- For destructive data operations, validate first, create a recoverable backup, perform the operation, reload/read back, and verify the result.
- Never use force-push or rewrite history as routine cleanup.
- Keep executable Lisp and diagnostics under `src/`; keep written acceptance plans under `tests/`.
- Record source commit SHA in the relevant handover/test record.

## 5. Technical compatibility rules

- The target CAD platform for this repository is **PTC Creo Elements/Direct Modeling 18.1**, not Creo Parametric.
- Treat later-release PTC documentation as a research reference, not proof of 18.1 support.
- Record exact API names, argument signatures, return behavior, object types, and target-version evidence.
- Do not assume generic Common Lisp functions/macros or undocumented PTC symbols are available in the embedded Lisp environment.
- Keep units explicit at every boundary. Do not conflate CAD density codes, physical material density, and geometry Volume.
- Do not infer material or process from a label when the project requires an exact numeric mapping.

## 6. H871 Part Mass Calculator invariants

These are accepted design constraints, not optional implementation details:

- Calculate automatic CAD mass only for an exact valid Density Instance + Density Base mapping.
- Count Part occurrences, including hidden occurrences; do not deduplicate repeated instances and do not filter by viewport visibility.
- Standard components, imported STEP Parts, and unmapped Parts are not assigned inferred material. They are excluded from automatic CAD mass and may be entered in the manual `Other` section.
- CAD Density API normalization ×1000 applies only to Density codes. Geometry Volume is mm³.
- Physical material density is a separate database value in kg/m³. Never write physical density into CAD Density Instance/Base properties.
- Per-occurrence mass: `mass_kg = Volume_mm3 × density_kg_m3 / 1,000,000,000`.
- Assembly total = successfully calculated mapped CAD occurrence mass + valid manual Other row totals.
- Any excluded CAD occurrence keeps the overall result `INCOMPLETE`, even when the included mass subtotal is non-zero.
- Never turn missing, ambiguous, or unapproved physical density into a guessed numeric value.

## 7. Current Mass Calculator acceptance snapshot – 2026-12-05

| Stage / function | Current evidence | Status / boundary |
|---|---|---|
| Stage 02 Volume unit | 100 mm cube; API and built-in Volume both 1,000,000 | User-accepted mm³ |
| Stage 04 collection / classification | 530 objects; 365 Part occurrences; 22 mapped; 343 unmapped; 0 Volume failures | Runtime PASS for tested Assembly |
| Stage 05 Other DB | ADD, LIST, EDIT, DELETE and persistence after Lisp reload | Runtime PASS; CLEAR still pending |
| Stage 05 CLEAR | Backup-before-clear and reload/read-back verification added | Static check PASS; Modeling runtime pending |
| Stage 06 initial integration | Correct zero CAD mass while all 22 mapped occurrences lacked approved density | Runtime PASS for that earlier state |
| Stage 07 audit | Metadata VALID; 4 active approved densities; 5 pending; 0 inactive | User-confirmed runtime PASS |
| Stage 08 deployment | Approved A6061 2700, SUS201 7930, SUS304 7930, SS400 7850 kg/m³; backup created | User-confirmed runtime PASS |
| Stage 06 non-zero mass | 22 mapped occurrences = 98.637295661 kg; Other = 1 kg; total = 99.637295661 kg; 343 unmapped; 0 missing density; 0 Volume failures | Runtime PASS for tested Assembly; overall INCOMPLETE is correct |
| Stage 06 report audit | All 22 mapped rows SS400 at 7850 kg/m³; every row independently recalculated; `basse` example checked | Report inspection and independent numerical verification PASS |

The current manual Other DB includes `kep-dien`, quantity 2, unit mass 0.5 kg, subtotal 1.0 kg. Protect this row during the pending CLEAR test; verify the automatic backup before any restoration.

The approved density values are project nominal references, not material-certificate measurements. POM, Bakelit, MC, MIKA, and PU remain pending because grade/product-form identity is not resolved. Do not assign candidate values until the material is identified and approved.

**Current next action:** test Stage 05 CLEAR in Modeling 18.1 with the backup verified and a restoration plan for `kep-dien`; then continue broader acceptance (other approved metals, additional Assemblies, and edge cases). Do not call the entire calculator fully accepted yet.

## 8. Chat-to-repository reconciliation

When a conversation produces a durable result:

1. Identify whether it is a user requirement, user observation, tested result, proposal, or assistant inference.
2. Compare it with the current source and existing records.
3. Resolve contradictions using the newest direct user test and current source commit, without erasing historical failures.
4. Update the relevant focused document (README, decision log, API register, known issue, lesson, or test record).
5. Update the AI handover so the next session starts from the current state.
6. Include exact file paths, commands, expected output, and commit SHA where applicable.

Historical notes should be marked superseded when newer evidence changes the current state. Do not leave contradictory "next step" instructions in the active handover.

## 9. Separate project boundaries

The Creo upgrade-tool repository and the Engineering Knowledge Hub website are separate projects with separate source trees, deployment paths, databases, and acceptance criteria. Do not mix their credentials, Supabase data, schemas, deployments, or issue trackers.

For the Engineering Knowledge Hub, preserve the user's constraints: incremental changes; inspect actual code; protect existing website/database data and RLS; do not alter schema or deploy or incur external costs without explicit approval. Store secrets server-side only. Distinguish frontend/source checks from live Supabase, authentication, Edge Function, Gemini, and deployment tests.

## 10. Documentation quality checklist

Before closing a task, verify:

- [ ] Current source path and branch are exact.
- [ ] Requirement and non-goals are explicit.
- [ ] Units, mappings, data ownership, and failure behavior are explicit.
- [ ] Runtime evidence is distinguished from static checks and proposals.
- [ ] Known-good versions and user data are protected.
- [ ] Known issues and regression tests are updated.
- [ ] Old contradictory handover instructions are marked historical or superseded.
- [ ] The next action is one concrete, testable step.


## 7.1 Current PMC V1.2 shared-database evidence update – 2026-12-16

This dated update supersedes only the relevant V1.2 runtime-pending statements in older acceptance snapshots.

- Selected source: `src/part-mass-calculator/release/H871_PART_MASS_CALCULATOR_V1_2_CENTRAL_DATABASE_SELF_INITIALIZING.lsp`; source blob SHA `154a1871d7488c17bdf45f192e54ef04cecad437`.
- User-confirmed in Creo Elements/Direct Modeling 18.1: Mass Calculator table updates according to the shared Central Database CSV. Evidence E5 for table synchronization in the tested installation.
- Also user-confirmed: missing optional Other DB auto-initialization; Results Browser refresh; Other ADD/LIST; manual Other item inclusion in refreshed Results Browser totals; Stage 06 inclusion of Other mass.
- Data ownership: shared Engine/CSV owns Process, Material, generated active combinations and approved physical-density metadata. PMC Other/manual mass remains separate.
- This does not establish every CSV edit, invalid/missing CSV failure path, all approved material calculations, or all Assembly edge cases. Keep the overall PMC product acceptance open until these tests are completed or explicitly scoped out.
- Next: controlled valid catalog-change test on a disposable CSV copy, Engine CHECK/RELOAD, PMC table refresh and duplicate/stale-entry check.
