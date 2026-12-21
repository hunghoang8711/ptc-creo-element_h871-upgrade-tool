# H871 Quick Command V0.3.2 – Registry Validation Test Plan

**Target:** PTC Creo Elements/Direct Modeling 18.1  
**Source:** `src/quick-command/H871_QUICK_COMMAND_CORE_V032.lsp`  
**Public command:** `H871_QUICK_COMMAND_V032`  
**Safe test result:** `H871-QC-V032-SELFTEST` (aliases `HQC32`, `QC-V032`)  
**Status:** E2 static check PASS; registry diagnostic and Cancel behavior are E5 user-confirmed PASS. Reopen stability, unknown-query behavior and explicit model non-interference remain pending.  
**Baseline:** Preserve user-tested V0.3 and V0.2 unchanged.

## 1. Why V0.3.2 exists

V0.3.1 was intended to fix KI-021 but source review found its command identifiers had an inconsistent suffix (`V0311`) compared with the documented public command. V0.3.2 is a clean, separately namespaced candidate. Do not overwrite V0.3 or V0.3.1.

V0.3.2 extracts alias checks into one non-mutating helper, `h871-qc-v032-validate-aliases`, used by both:
- `h871-qc-v032-register`
- `h871-qc-v032-register-catalog-only`

The helper rejects empty aliases, aliases equal to the command key, duplicates inside one incoming alias list after uppercase normalization, and collisions with any existing registered name or alias.

## 2. Runtime test – one safe public command

Use a disposable Modeling 18.1 session.

1. Drag-and-drop LOAD `H871_QUICK_COMMAND_CORE_V032.lsp`.
2. Invoke `H871_QUICK_COMMAND_V032` in the Modeling User Input Line.
3. In Search command, enter `selftest`.
4. Select `H871-QC-V032-SELFTEST` from Matching commands and confirm.
5. Expected message:

   `H871 Quick Command V0.3.2 self-test PASS: duplicate-alias, catalog-only, collision, invalid-action and registry-preservation checks passed.`

The diagnostic checks both normal and catalog-only alias validation with a duplicate list (`"DUP"`, `"dup"`), collision with the already registered alias `HQC32`, rejection of an undefined action symbol, and preservation of the registry snapshot. It does not add/remove registry entries and does not modify model geometry.

Do not type Lisp forms directly into User Input Line. The visible self-test is the supported test entry point.

## 3. Additional UI checks

- Reopen `H871_QUICK_COMMAND_V032` after closing it.
- Search lowercase `selftest`; verify the result appears.
- Search a clearly unknown token; verify no-match feedback and no dispatch.
- Confirm Cancel closes without running the selected action.
- Confirm current model selection and geometry are unchanged.

## 4. Evidence boundary

- Source review and static scan: **E2 PASS**.
- Modeling 18.1 LOAD and registry self-test: **E5 user-confirmed PASS** (2026-12-21). The user reported the exact expected PASS message.
- The registry self-test validates the non-mutating guard helper and action predicate; it is not a substitute for every possible error-path test of the embedded Lisp runtime.
- PTC-native Action Routine / UDC dispatch remains blocked.
- No production H871 command catalog is registered.

Do not promote V0.3.2 or integrate production commands until the user confirms runtime results. V0.3 remains the current user-tested search/selection baseline; V0.2 remains unchanged.


## 5. Runtime result – 2026-12-21

User confirmed in Creo Elements/Direct Modeling 18.1 that the safe V0.3.2 diagnostic displayed exactly:

`H871 Quick Command V0.3.2 self-test PASS: duplicate-alias, catalog-only, collision, invalid-action and registry-preservation checks passed.`

Evidence: **E5 user-confirmed runtime PASS** for the diagnostic's duplicate-alias validation (normal and catalog-only paths), existing-alias collision, undefined-action predicate and registry snapshot preservation checks.

Still pending: explicit model selection/geometry non-interference confirmation. Do not treat these untested UI checks as passed.


## 6. Runtime result – Cancel – 2026-12-21

User confirmed that pressing Cancel closes the V0.3.2 dialog normally and no additional message or error appears. This matches the expected no-dispatch behavior for Cancel.

Evidence: **E5 user-confirmed PASS** for dialog cancellation/closure without visible action output or Lisp/Creo error. This does not independently prove model selection/geometry non-interference. Next: close and reopen `H871_QUICK_COMMAND_V032` and verify the dialog opens normally.


## 7. Runtime result – close/reopen stability – 2026-12-21

User confirmed that after closing the V0.3.2 dialog, invoking `H871_QUICK_COMMAND_V032` again reopened the dialog successfully. No further error was reported.

Evidence: **E5 user-confirmed PASS** for the tested close/reopen path. This confirms repeat dialog invocation in the tested session only; it does not establish unknown-query behavior or model selection/geometry non-interference. Next: search a clearly unknown token and confirm no-match feedback without action dispatch.


## 8. Runtime result – unknown query / no-match – 2026-12-21

User entered an unknown query (`NOT_EXIST_987`; the screenshot shows the query field and Matching commands = `No match`). Modeling displayed the message exactly as reported: `H871 QC V0.3.2: no command selected.`

Assessment: **E5 user-confirmed PASS** for the tested unknown-query/no-selection path. The UI explicitly reports `No match`, then the existing no-selection guard displays its expected message. No command result was selected or dispatched in this test. Explicit model selection/geometry non-interference remains pending.
