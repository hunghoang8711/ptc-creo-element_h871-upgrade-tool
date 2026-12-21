# H871 Quick Command

**Target:** PTC Creo Elements/Direct Modeling 18.1 (not Creo Parametric)

## Versions

| Version | Source | Purpose | Evidence |
|---|---|---|---|
| V0.2 | `H871_QUICK_COMMAND_CORE_V02.lsp` | Stable query/registry baseline | E5 user-confirmed: load, public command, exact alias, prefix, empty and unknown query |
| V0.3 | `H871_QUICK_COMMAND_CORE_V03.lsp` | Command Finder-style substring search and selectable result candidate | E5: safe dispatch, lowercase search, Not Found, no-selection guard and reopen confirmed |

**Do not overwrite V0.2.** V0.3 is an additive candidate with a separate public command.

## V0.2 – stable baseline

1. Drag-and-drop LOAD `H871_QUICK_COMMAND_CORE_V02.lsp`.
2. Enter `H871_QUICK_COMMAND` in the Modeling User Input Line.
3. Exact command/alias executes; prefix, empty and unknown queries only show suggestions/feedback.
4. User-confirmed safe alias: `HQC`.

V0.2 does not provide selectable result rows or PTC-native Action Routine dispatch.

## V0.3 – Command Finder candidate

Source: `H871_QUICK_COMMAND_CORE_V03.lsp`  
Public Modeling command: `H871_QUICK_COMMAND_V03`

1. Drag-and-drop LOAD the V0.3 file into Modeling 18.1.
2. Enter `H871_QUICK_COMMAND_V03` in the User Input Line.
3. Type part of a command name in Search command.
4. After entering the query, inspect the Matching commands range and select a result.
5. Select `H871-QC-V03-SELFTEST` (or alias `HQC3`) and confirm.
6. Expected safe test message:
   `H871 Quick Command V0.3 self-test PASS: selected H871 Lisp action dispatched.`

V0.3 runtime checks are user-confirmed in Modeling 18.1 (E5): the safe self-test message appeared twice; lowercase `selftest` found the matching command; an unknown query produced the reported Not Found/no-match result; the no-selection guard appeared as expected; and closing/reopening did not produce an error. Remaining checks are explicit Cancel, model selection/geometry non-interference and registry integrity. The dynamic range mechanism is confirmed only for the tested interaction paths, not every edge case.

## Search behavior

PTC UI documentation confirms that Search for Command accepts a command name and lets the user select a result to start it. Secondary reference material is inconsistent about whether matching includes command descriptions. V0.3 currently uses case-insensitive substring matching on command names and H871 aliases only; confirm the exact 18.1 behavior in the installed application before claiming exact parity.

## Catalog and dispatch safety

V0.3 stores source, category, action type and status metadata.

- H871 Lisp functions can be registered as `:h871-lisp-function` and dispatched only when their status is `:ready`.
- PTC-native Action Routines and UDCs may be added as catalog-only entries using `h871-qc-v03-register-catalog-only`.
- Catalog-only entries are searchable but cannot execute.
- Do not enable PTC-native dispatch until the exact command invocation has been verified in Modeling 18.1.
- Do not guess PTC command names from UI labels or screenshot text.
- The complete PTC command catalog is not yet imported. The 18.1 source list must be obtained and validated before claiming complete PTC coverage.

## Safety and compatibility

- V0.2 remains unchanged as the accepted baseline.
- No arbitrary `EVAL`, Windows keyboard hooks, mouse interception or factory customization edits.
- Do not assume later PTC releases prove Modeling 18.1 compatibility.
- `sd-call-cmds` is intended for Action Routine calls inside a User Action; PTC documentation warns it is not a general way to launch an interactive command from arbitrary Lisp code.
- Record evidence E0–E6. Static source checks are not runtime acceptance.

See `V03_TEST_PLAN.md` for the staged acceptance plan.


## V0.3 runtime status – 2026-12-21

User-confirmed in Modeling 18.1:
- Safe selected-result dispatch: exact PASS message reported twice.
- Lowercase query `selftest` returns the matching command.
- Unknown query produces the reported Not Found / no-match result.
- No-selection guard: "H871 QC V0.3: no command selected."
- Close/reopen: no error reported.

Still pending:
- Explicit Cancel path.
- Explicit model selection / geometry non-interference confirmation.
- Registry integrity edge cases (duplicate name/alias, invalid action and same-name replacement ordering).

Do not enable PTC-native dispatch or add production tool commands until the remaining acceptance tests pass.


## V0.3.1 – isolated registry-validation candidate

Source: `H871_QUICK_COMMAND_CORE_V031.lsp`  
Public Modeling command: `H871_QUICK_COMMAND_V031`  
Test plan: `V031_TEST_PLAN.md`

V0.3.1 is a separate candidate created to address KI-021. Both registration functions now reject duplicate aliases within the same incoming alias list after case normalization. It has a separate registry/function namespace; V0.3 remains unchanged.

Static verification: E2 PASS (balanced parentheses/strings, 10 DEFUNs, one SD-DEFDIALOG, no duplicate DEFUN names, both duplicate-alias guards present). Modeling 18.1 LOAD and safe registry self-test are now user-confirmed E5 PASS (2026-12-21); the exact expected PASS message was reported. Explicit Cancel is now E5 PASS: user confirmed the dialog closes normally with no additional message or error. V0.3.2 close/reopen stability is now E5 PASS: user confirmed the dialog reopened successfully after closing. Unknown-query/no-match behavior is now E5 PASS: the UI showed `No match` and the message `H871 QC V0.3.2: no command selected.` Explicit model selection/geometry non-interference remains pending. Do not promote V0.3.1 until its test plan passes.


## V0.3.2 – isolated registry-validation candidate

Source: `H871_QUICK_COMMAND_CORE_V032.lsp`  
Public Modeling command: `H871_QUICK_COMMAND_V032`  
Safe test result: `H871-QC-V032-SELFTEST` (aliases `HQC32`, `QC-V032`)  
Test plan: `V032_TEST_PLAN.md`

V0.3.2 is a clean, separately namespaced candidate. It uses one non-mutating alias validator from both normal H871 registration and catalog-only registration. The validator rejects empty aliases, command-name duplicates, case-normalized duplicates within one request, and collisions against the existing registry. Its visible self-test also checks an undefined action symbol and confirms the registry snapshot remains unchanged.

Static verification: E2 PASS (253 lines, 13 DEFUNs, one SD-DEFDIALOG; balanced parentheses, no unterminated strings, no duplicate DEFUN names; both registration paths use the shared validator; no EVAL or HANDLER-CASE). Modeling 18.1 LOAD and safe registry self-test are now user-confirmed E5 PASS (2026-12-21); the exact expected PASS message was reported. Explicit Cancel, V0.3.2 reopen, unknown-query and model non-interference checks remain pending.

V0.3 remains the user-tested search/selection baseline. V0.2 and V0.3 sources are unchanged. Do not promote V0.3.2 or add production command entries until its safe self-test and UI checks pass in Modeling 18.1.


V0.3.2 Cancel acceptance (2026-12-21): user-confirmed E5 PASS. Pressing Cancel closes the dialog normally; no additional message or error appears. Next check: close/reopen stability. Model selection/geometry non-interference remains a separate pending test.


V0.3.2 close/reopen acceptance (2026-12-21): user-confirmed E5 PASS. After closing the dialog, invoking `H871_QUICK_COMMAND_V032` again reopened it successfully. Unknown-query/no-match and explicit model selection/geometry non-interference remain separate pending checks.


V0.3.2 unknown-query acceptance (2026-12-21): user supplied a screenshot showing the unknown query in Search command, `Matching commands: No match`, and the message `H871 QC V0.3.2: no command selected.` Recorded as E5 PASS for the tested no-match/no-selection path. Model selection/geometry non-interference remains a separate pending check.
