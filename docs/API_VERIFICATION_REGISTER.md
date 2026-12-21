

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


## V. Stage 05 CLEAR runtime acceptance and consolidated RC01 – 2026-12-11

### Stage 05 CLEAR positive test

User ran a fresh disposable-data test in Creo Elements/Direct Modeling 18.1:
- Added TEST-CLEAR, quantity 2, unit mass 1.5 kg, note "Stage05 CLEAR retest".
- LIST before CLEAR: 1 row, subtotal 3.0 kg.
- CLEAR succeeded.
- LIST after CLEAR: 0 rows, subtotal 0.0 kg.
- User confirmed the backup history file was created.

Evidence: **User-confirmed runtime PASS** for positive CLEAR and backup creation. The test data was disposable; it was not restored. Earlier Stage 05 ADD/LIST/EDIT/DELETE/persistence evidence remains separately accepted.

### Consolidated RC01 static integration

Created `src/part-mass-calculator/release/H871_PART_MASS_CALCULATOR_RC01.lsp`. It combines Stage 03/04/05/06/07/08 into one source file, exposes `H871_PART_MASS_CALCULATOR` as the main Assembly calculation dialog, and retains Other manager and density administration dialogs in the same file. Original stage files are unchanged.

Static scan: parentheses balanced (final depth 0; minimum depth 0), no unterminated string, 54 DEFUN definitions, no duplicate DEFUN names, 11 SD-DEFDIALOG definitions. Evidence: **static integration only**. No Modeling 18.1 load/runtime evidence exists yet for RC01.

Next: load RC01 alone in a clean Modeling 18.1 session, run the main command, verify the known Assembly result/report and invoke the included Other LIST and density audit commands. See `src/part-mass-calculator/release/RC01_TEST_PLAN.md`.


## W. RC01 runtime regression – main calculation, Other LIST and density audit (2026-12-11)

The user supplied the following results from the consolidated RC01 workflow in Creo Elements/Direct Modeling 18.1.

### Main Assembly calculation

```text
CAD mapped mass: 98.637296 kg (22 occurrences)
Other mass: 0.000000 kg (0 rows)
Assembly total: 98.637296 kg
Density missing: 0
Unmapped: 343
Volume failures: 0
Status: INCOMPLETE
```

Evidence: **User-confirmed runtime PASS** for the main calculation workflow. The CAD subtotal agrees with the independent 22-row recalculation of 98.637295661 kg recorded in Section U. Other = 0 matches the current empty Other DB after the disposable CLEAR test. The 343 unmapped occurrences correctly preserve INCOMPLETE status.

### Included Other LIST

```text
Other rows: 0
Subtotal: 0.000000 kg
```

Evidence: **User-confirmed runtime PASS** for reading the empty persistent Other DB through the consolidated workflow. The report was generated.

### Included Density Approval Audit

```text
Metadata: VALID
Active approved densities: 4
Pending: 5
Inactive: 0
```

Evidence: **User-confirmed runtime PASS** for the included read-only audit. The report was generated.

### Scope limitation

These checks verify three RC01 workflows only. They do not establish that every administrative dialog, every package transition, or every edge case has passed. Full product acceptance remains open pending the additional tests listed in src/part-mass-calculator/release/RC01_TEST_PLAN.md.


## X. H871 Quick Command – Core V0.2 and PTC-native integration plan (2026-12-19)

### Source and static status
- Preserved baseline: `src/quick-command/H871_QUICK_COMMAND_CORE_V01.lsp`.
- New candidate: `src/quick-command/H871_QUICK_COMMAND_CORE_V02.lsp`.
- Plan: `src/quick-command/ARCHITECTURE_AND_VERIFICATION_PLAN.md`.
- V0.2 corrects registry key collisions, duplicate/empty aliases, replacement validation, metadata, and exact-only execution. It dispatches only registered Lisp-function actions.
- Static parenthesis/string scan: balanced parentheses, no negative depth, no unterminated strings. This is static evidence only; Modeling 18.1 LOAD/runtime remains pending.

### PTC API evidence boundary
- Existing user-confirmed Customize / Commands and Ribbon workflow proves that a user-defined H871 command can be registered and launched in the tested Modeling 18.1 installation.
- It does not prove keyboard accelerator file syntax, Ctrl+Space availability, Dialog Generator live text callbacks, list navigation, pointer-positioned popup, or UDC interrupt/terminate semantics for Quick Command.
- Later-release PTC documentation is architecture guidance only until the exact mechanism is verified in Modeling 18.1.
- Do not install Windows hooks or modify factory customization files. Prefer PTC Available Commands, keyboard accelerator and Dialog Generator mechanisms after isolated verification.

### Next target-runtime tests
Load V0.2 in Modeling 18.1; test exact name, alias, prefix search, duplicate-key rejection, same-name replacement and invalid action rejection. Then probe UDC, accelerator and Dialog Generator separately. Do not register production H871 commands before Core acceptance.


## Y. H871 Quick Command – User Input Line invocation diagnosis (2026-12-21)

A direct source comparison was performed on the current `main` branch after the user reported that Quick Command V0.2 had been loaded by drag-and-drop but `H871-QC-LIST` / `H871-QC-RUN` were undefined in the Modeling User Input Line.

Findings:
- The user confirmed drag-and-drop loading is the established and working load method for their other H871 tools, and that V0.2 was loaded the same way.
- The accepted Part Filter ver-03 source defines a public command using `SD-DEFDIALOG 'h871_part_filter_ver_03`, which exposes the Modeling command `H871_PART_FILTER_VER_03`.
- Quick Command V0.2 contains `DEFUN` definitions and an internal registry, but no `SD-DEFDIALOG`, verified UDC registration, or other public Modeling command wrapper.
- Therefore V0.2 is only a Lisp engine source, not a complete User Input Line command package. Loading its functions does not register the function names as Modeling commands.
- Previous instructions asking the user to evaluate Lisp forms in User Input Line were incorrect and are withdrawn. The package-only hypothesis is unproven.

Evidence classification: **E1 source inspection / design diagnosis**. This does not establish runtime behavior of a corrected wrapper.

Corrective plan:
1. Preserve V0.1 and V0.2 unchanged.
2. Build a separate minimal public Modeling command wrapper based on the known Part Filter `SD-DEFDIALOG` pattern.
3. Make the wrapper call one harmless diagnostic action and display a visible message through a known-good Modeling UI API.
4. LOAD by the user's established drag-and-drop method and invoke the wrapper's registered command name.
5. Only after visible wrapper success, test Quick Command registry/search/dispatch through that wrapper.

No claim of Quick Command runtime PASS is made.


## Z. Quick Command V0.2 native Modeling wrapper – static verification (2026-12-21)

Updated source: `src/quick-command/H871_QUICK_COMMAND_CORE_V02.lsp`  
Commit: `d60ca6772dc95e8e05dbd1409a39f3bbfad36bc5`  
Blob SHA: `3071dc2b08a916d0a1d51f1da7edbe161fa6c65f`

Source changes:
- Added `SD-DEFDIALOG 'h871_quick_command`, public command `H871_QUICK_COMMAND`.
- Added string query field `QUERY`, `:start-variable`, and `:ok-action` with `SD-RETURN-FROM-OK-ACTION`.
- Added `h871-qc-submit` and `h871-qc-format-matches`.
- Exact name/alias invokes the registered action; prefix/empty queries display suggestions only.
- Changed user-facing list/no-match/dispatch errors to `SD-DISPLAY-MESSAGE` / `SD-DISPLAY-ERROR`.
- Self-test now displays a visible confirmation message.
- Added run-time check that the stored action symbol remains bound before `FUNCALL`.
- Preserved registry order among surviving entries when replacing a command of the same name.

Grounding in repository experience:
- `SD-DEFDIALOG`, string `:value-type`, `:start-variable`, `:ok-action`, `SD-RETURN-FROM-OK-ACTION`, `SD-DISPLAY-MESSAGE`, and `SD-DISPLAY-ERROR` appear in existing H871 Part Filter, Central Database, Mass Calculator or Export sources.
- This is source-pattern reuse, not proof that the combined new dialog works.

Static scan:
- 220 lines; 14 DEFUNs; one SD-DEFDIALOG.
- Parentheses balanced; minimum depth zero.
- No unterminated strings.
- No duplicate DEFUN names.

Evidence: **E2 static check PASS only**. Modeling 18.1 load, public command invocation, dialog input, exact alias dispatch, prefix suggestions, empty query and unknown query remain pending. No Quick Command runtime PASS is claimed.

Correct test:
1. Drag-and-drop LOAD the exact V0.2 source into Modeling 18.1.
2. Enter `H871_QUICK_COMMAND` in the User Input Line.
3. Enter `HQC` and confirm.
4. Expected visible message: `H871 Quick Command V0.2 self-test PASS: native command wrapper reached the registered Lisp action.`
5. Test `H`, empty query and unknown query; none may execute an action.


### Section Y superseded by Section Z

The separate-wrapper proposal in Section Y has now been implemented inside the existing V0.2 source rather than as a separate file. Section Z is the current source and test record. The E1 diagnosis remains valid; the corrected combined source is E2 static-checked only.


## AA. H871 Quick Command V0.3 – Command Finder candidate (2026-12-21)

### PTC UI / search research
- The user's screenshot corresponds to the File Tab's Search for Command field, distinct from Settings and Recent Files.
- PTC's current Modeling UI help describes the workflow: type a command name, select a matching result, and the command starts. Source: https://support.ptc.com/help/creo/ced_modeling/r20.8.0.0/en/ced_modeling/OSDM_Main/UI_Overview.html
- Secondary Quick Reference Guide material describes wildcard matching against full command names, but other text in that guide is inconsistent about whether descriptions are also searched. Exact search behavior remains to be confirmed in the user's Modeling 18.1 installation.
- Do not infer that the complete internal command catalog is exposed through a public 18.1 Lisp API. No such API has been verified.

### PTC Integration Kit boundaries
- Later PTC Integration Kit documentation states that sd-call-cmds is for calling Action Routines from within a User Action; nested calls cannot become interactive. This is architecture guidance only until 18.1 compatibility is confirmed.
- Later Dialog Generator documentation describes :after-input, :range, and sd-set-range for dynamic selectable values. V0.3 uses this pattern provisionally; runtime support in Modeling 18.1 is unverified.
- Sources: https://support.ptc.com/help/creo_elements_direct/r20.8.0.0/advanced_documentation/integration_kit/reference/dg_manual.html and https://support.ptc.com/help/creo_elements_direct/r20.4.0.0/advanced_documentation/integration_kit/reference/sd-call-cmds.html

### V0.3 candidate source
- Added src/quick-command/H871_QUICK_COMMAND_CORE_V03.lsp.
- Public command: H871_QUICK_COMMAND_V03.
- Independent V0.3 registry; V0.2 source remains unchanged.
- Provisional case-insensitive substring search over command names and H871 aliases.
- Dynamic selectable result range with canonical command name as the selected value.
- H871 Lisp functions may dispatch only when status is :ready.
- PTC Action Routine / UDC catalog entries can be indexed as :catalog-only; execution is blocked.
- Only the harmless H871-QC-V03-SELFTEST is currently registered. No production commands or complete PTC catalog have been imported.

Static scan of local candidate:
- 214 lines; 10 DEFUNs; one SD-DEFDIALOG.
- Parentheses balanced; minimum depth 0.
- No unterminated strings; no duplicate DEFUN names.
- Evidence: E2 static check only. Modeling 18.1 LOAD, dynamic range, selection and dispatch remain pending.

### GitHub commits
- V0.3 source initial: 112b9fa71d99a68151b39eec19f5df3345e84013
- V0.3 test plan: 160ead95aa0d68c5344441cd1b187e6e2a153fd9
- Test-plan search-evidence clarification: 8102ae2c375120558eff72451fba342e159ff2bd
- README initial V0.3 update: ab70e2c4ab71326570c925245fb83c793562dbbb
- README search-evidence clarification: 9a27c95101e3ba99a8d913310218e8fd87d867db
- V0.3 source evidence-comment clarification: 68752124b266b2555a0937160cccd783d864227e

Next verification: load V0.3 in Modeling 18.1 and test dynamic range update, selection, safe self-test dispatch, lowercase substring search, unknown query, and cancel/reopen stability. Do not enable PTC-native dispatch or claim full command coverage yet.


## AB. H871 Quick Command V0.3 – first Modeling 18.1 runtime confirmation (2026-12-21)

User report from the target application:
- Exact message "H871 Quick Command V0.3 self-test PASS: selected H871 Lisp action dispatched." appeared twice.
- No-selection case displayed "H871 QC V0.3: no command selected."
- Closing and reopening did not produce an error.

Evidence: **E5 user-confirmed runtime PASS** for safe selected-result dispatch (two runs), no-selection guard and reopen stability. This establishes that the V0.3 public command, selectable result path and H871 Lisp action dispatch work in the tested Modeling 18.1 installation.

At the time Section AB was written, lowercase and unknown-query tests had not yet been recorded. Those two tests are subsequently confirmed in Section AC below. Still not explicitly verified: explicit Cancel path and model selection / geometry non-interference.

Do not enable PTC-native Action Routine / UDC dispatch or declare full product acceptance. Continue with explicit Cancel, model non-interference and registry-integrity checks.


## AC. H871 Quick Command V0.3 – lowercase and unknown-query runtime checks (2026-12-21)

The user additionally reported the following V0.3 tests in Creo Elements/Direct Modeling 18.1:
- Lowercase query `selftest` returned the matching command, confirming case-insensitive search.
- An unknown query produced the reported Not Found / no-match result.

Evidence: **E5 user-confirmed runtime PASS** for lowercase substring search and unknown-query no-match behavior. This entry records the behavior as reported; it does not invent or normalize an exact UI message.

Combined with Section AB, the currently confirmed V0.3 runtime behaviors are: selectable safe-result dispatch (two runs), lowercase search, unknown-query Not Found, no-selection guard, and close/reopen stability.

Still open: explicit Cancel behavior, explicit model selection/geometry non-interference, and registry integrity edge cases. PTC-native Action Routine / UDC dispatch remains disabled, and production H871 catalog integration must wait until the remaining acceptance checks pass.


## AD. H871 Quick Command V0.3 – registry validation source review (2026-12-21)

Inspection of `h871-qc-v03-register` and `h871-qc-v03-register-catalog-only` found that each proposed alias is checked against the existing registry, but the candidate alias list is not checked for duplicates within itself after case normalization. This is an **E1 source-inspection finding**, not a runtime test. V0.3 does not implement same-name replacement; duplicate keys are rejected.

Follow-up required: add intra-list alias uniqueness validation to both registration functions in a separate candidate, static-check the source, then test duplicate alias rejection and registry preservation in Modeling 18.1. Keep the current user-tested V0.3 source unchanged until the follow-up candidate is verified.


## AE. H871 Quick Command V0.3.1 – intra-request duplicate-alias validation

Source: `src/quick-command/H871_QUICK_COMMAND_CORE_V031.lsp`  
Test plan: `src/quick-command/V031_TEST_PLAN.md`  
Source commit: `c354afb98aa30a11bf4e15868fc01814ea6a8e2f`

V0.3.1 is an isolated candidate. It retains a separate registry/function namespace and public command so the user-tested V0.3 source is not overwritten. Both registration paths now track normalized aliases proposed in the current request and reject duplicates within that list.

Static verification (E2): 222 lines; 10 DEFUNs; one SD-DEFDIALOG; balanced parentheses; no unterminated strings; no duplicate DEFUN names; duplicate-alias guards present in both registration paths; no stale V0.3 function namespace references.

Modeling 18.1 LOAD/runtime status: **PENDING**. This is not runtime acceptance. Follow `src/quick-command/V031_TEST_PLAN.md` in a disposable session.


## AF. H871 Quick Command V0.3.2 – isolated registry validation candidate (2026-12-21)

Source: `src/quick-command/H871_QUICK_COMMAND_CORE_V032.lsp`  
Test plan: `src/quick-command/V032_TEST_PLAN.md`  
Public command: `H871_QUICK_COMMAND_V032`  
Safe test result: `H871-QC-V032-SELFTEST`

V0.3.2 is a separately namespaced candidate. A shared non-mutating alias validator is called by both normal H871 registration and catalog-only registration. It rejects empty aliases, alias/name equality, intra-request duplicates after normalization, and collisions with existing registered names/aliases. The visible diagnostic checks duplicate alias validation through both categories, collision with an existing alias, undefined action rejection, and registry snapshot preservation.

Static verification: **E2 PASS** – 253 lines, 13 DEFUNs, one SD-DEFDIALOG; balanced parentheses, no unterminated strings, no duplicate DEFUN names, correct V0.3.2 public/test identifiers, both registration paths use the shared validator, and no EVAL or HANDLER-CASE.

Modeling 18.1 LOAD/runtime: **PENDING**. This section records source/static evidence only. Preserve V0.2 and user-tested V0.3 unchanged; do not enable PTC-native dispatch or production catalog integration until user runtime confirmation.


## AG. H871 Quick Command V0.3.2 – registry self-test runtime confirmation (2026-12-21)

The user ran the V0.3.2 safe diagnostic in Creo Elements/Direct Modeling 18.1 and reported the exact expected message:

`H871 Quick Command V0.3.2 self-test PASS: duplicate-alias, catalog-only, collision, invalid-action and registry-preservation checks passed.`

Evidence: **E5 user-confirmed runtime PASS** for the diagnostic checks: case-normalized duplicate aliases through both normal and catalog-only validation paths, collision with an existing registered alias, rejection of an undefined action symbol by the action predicate, and registry snapshot preservation.

This confirms the V0.3.2 diagnostic path ran successfully in the user's Modeling 18.1 session. It does not establish that every possible registration error path was exercised end-to-end, nor does it close the remaining UI acceptance checks.

Still pending: explicit Cancel, V0.3.2 close/reopen stability, unknown-query/no-match behavior, and explicit model selection/geometry non-interference. PTC-native Action Routine / UDC dispatch remains blocked; production H871 command catalog integration remains deferred.


## AH. Quick Command V0.3.2 – Cancel dialog behavior (2026-12-21)

**Target:** PTC Creo Elements/Direct Modeling 18.1  
**Command:** `H871_QUICK_COMMAND_V032`  
**Evidence:** E5 user-confirmed runtime result.

The user pressed Cancel in the V0.3.2 query dialog and confirmed that the dialog closed normally with no additional message or error. This is a PASS for the tested Cancel closure/no-visible-action-output path. It does not independently establish model selection/geometry non-interference or all possible callback/error paths.

**Next verification:** close and reopen the public command; verify normal dialog creation without a Lisp/Creo error.


## AI. Quick Command V0.3.2 – close/reopen stability (2026-12-21)

**Target:** PTC Creo Elements/Direct Modeling 18.1  
**Command:** `H871_QUICK_COMMAND_V032`  
**Evidence:** E5 user-confirmed runtime result.

The user confirmed that closing the V0.3.2 dialog and invoking the public command again reopened the dialog successfully. This is a PASS for the tested repeat dialog invocation path. It does not establish unknown-query behavior or model selection/geometry non-interference.

**Next verification:** enter a clearly unknown search token and confirm no-match feedback without action dispatch.


## AJ. Quick Command V0.3.2 – unknown query / no-match behavior (2026-12-21)

**Target:** PTC Creo Elements/Direct Modeling 18.1  
**Command:** `H871_QUICK_COMMAND_V032`  
**Evidence:** E5 user-confirmed runtime result with screenshot.

The user entered an unknown query (`NOT_EXIST_987`). The Matching commands field displayed `No match`, and Modeling displayed the exact message `H871 QC V0.3.2: no command selected.` This is a PASS for the tested no-match/no-selection guard path. No result was selected in this test. This does not independently verify model selection/geometry non-interference.
