# H871 Quick Command V0.3 – Test and Integration Plan

**Target:** PTC Creo Elements/Direct Modeling 18.1  
**Candidate:** H871_QUICK_COMMAND_CORE_V03.lsp  
**Public command:** H871_QUICK_COMMAND_V03  
**Status:** Modeling 18.1 runtime checks user-confirmed (E5): safe result dispatch twice, case-insensitive lowercase search, unknown-query Not Found behavior, no-selection guard and close/reopen stability. Explicit Cancel, model non-interference and registry-integrity checks remain open.  
**Baseline:** V0.2 remains unchanged and user-confirmed for its tested query-routing matrix.

## 1. Research findings

### 1.1 Modeling 18.1 Command Finder behavior

The supplied screenshot matches the File Tab's Search for Command feature. Current PTC UI documentation confirms the basic behavior: enter a command name, select a result, and the command starts. A secondary Quick Reference Guide describes wildcard matching against the full command name, while another section in the same guide describes searching command descriptions too. These sources are inconsistent, and the exact behavior must be checked in the user's Modeling 18.1 installation.

V0.3 currently uses case-insensitive substring matching against command names and H871 aliases only. This is a provisional search rule, not a claim of exact parity. After the user compares name-only and description-only queries in the native PTC search box, we can align the matching policy.

### 1.2 PTC command invocation boundary

PTC Integration Kit documentation for later releases describes Action Routines as native Modeling system commands and User Defined Commands as Dialog Generator commands. It documents sd-call-cmds for calling Action Routines from within a User Action, with restrictions: the macro must be used in a User Action and called Action Routines cannot become interactive through that nested call.

Therefore V0.3 must not use sd-call-cmds as a generic standalone launcher for interactive native commands. Native PTC catalog entries remain catalog-only until the exact 18.1 invocation mechanism is independently verified.

### 1.3 Dynamic result selection

Later PTC Dialog Generator manuals document:
- :after-input to react after a dialog variable receives input.
- :range to define selectable values.
- sd-set-range to replace a range dynamically from within the lexical scope of a dialog attachment.

The V0.3 UI uses this pattern to update a selectable command range after the query is entered. User testing has now confirmed the dynamic selectable-result path, lowercase search, unknown-query handling and dispatch in Modeling 18.1. This is runtime evidence for the tested interaction paths, not blanket verification of every Dialog Generator API option or edge case.

## 2. V0.3 implementation scope

Implemented in the candidate source:
- Independent V0.3 registry; no mutation of V0.2 registry.
- Case-insensitive substring search of command names.
- H871 alias matching.
- Dynamic range items with command name, category and description labels.
- Selectable result value is the canonical command name.
- H871 Lisp-function dispatch only for entries marked :ready.
- Separate catalog-only registration path for PTC-native Action Routines / UDCs.
- Catalog-only entries are blocked from execution.
- Safe self-test that does not modify model geometry or selection.

Not yet implemented:
- Complete PTC native command catalog.
- PTC-native Action Routine or UDC dispatch.
- Automatic catalog extraction from the internal PTC Command Finder.
- Quick Access Toolbar integration.
- Keyboard shortcut registration.
- Live search on every keystroke (current candidate refreshes after the dialog input is committed).
- Production H871 catalog registration.

## 3. Modeling 18.1 test procedure

Perform in a test session. Keep V0.2 source and current production tools unchanged.

1. Drag-and-drop LOAD H871_QUICK_COMMAND_CORE_V03.lsp.
2. Confirm the load completes without an error.
3. Enter H871_QUICK_COMMAND_V03 in the User Input Line.
4. Confirm the V0.3 dialog opens.
5. Enter SELFTEST in Search command and commit the input.
6. Confirm Matching commands updates and contains H871-QC-V03-SELFTEST.
7. Select the result and confirm.
8. Expected message:
   H871 Quick Command V0.3 self-test PASS: selected H871 Lisp action dispatched.
9. Repeat with lowercase selftest to verify case-insensitive search.
10. Enter an unknown query and verify the range shows no matching commands; confirm must not dispatch an action.
11. Reopen, cancel and reopen again. Confirm no crash and no model selection/geometry changes.

Do not proceed to production catalog integration if the dynamic range does not update or the result selection is unstable.

## 4. Acceptance matrix

| Test | Expected | Evidence |
|---|---|---|
| Static parentheses/string scan | Balanced; no unterminated string | E2 PASS |
| V0.3 source LOAD | No error | Pending |
| Public command opens | Dialog visible | Pending |
| Query substring | SELFTEST finds self-test | Pending |
| Case-insensitive search | lowercase `selftest` finds the matching command | E5 user-confirmed PASS |
| Result range update | Result choice updates after input | Pending |
| Result selection | Selected canonical command is retained | Pending |
| Safe dispatch | Exact self-test message | Pending |
| Unknown query | Not Found / no matching command; no action | E5 user-confirmed PASS |
| Cancel/reopen | Stable; no model change | Pending |

## 5. Catalog acquisition and PTC integration

The screenshot of the File Tab shows the Search for Command field, Recent Files and left-side categories; it does not expose the complete command catalog. Do not treat labels such as Shell, Part or Faces as confirmed command names.

The internal PTC Command Finder catalog is not known to be exposed through a verified Modeling 18.1 Lisp API. To build a reliable PTC index:
1. Obtain the exact Modeling 18.1 Commands Reference / command list available in the installed version.
2. Import command identifiers and official descriptions without guessing names.
3. Keep source/version provenance for every imported entry.
4. Separate native Action Routines from UDCs and Lisp functions.
5. Verify each dispatch type in Modeling 18.1 before enabling execution.

No claim of complete PTC command coverage is permitted until the imported catalog has been compared against the version-specific source.

## 6. Safety constraints

- Preserve V0.2 unchanged.
- Do not use arbitrary EVAL.
- Do not use HANDLER-CASE unless its availability is independently verified in Modeling 18.1.
- Do not use sd-call-cmds outside a verified User Action context.
- Do not execute catalog-only PTC entries.
- Do not modify factory customization files or install Windows hooks.
- Record all runtime evidence from the user's actual Modeling 18.1 test.


## 7. Runtime evidence update – user report (2026-12-21)

The user tested V0.3 in Creo Elements/Direct Modeling 18.1 and reported:
- Lowercase query `selftest` returned the matching command (case-insensitive search): E5 PASS.
- An unknown query produced the reported Not Found / no-match result: E5 PASS. This records the user's reported behavior without assuming an exact UI string not reproduced in this log.
- The exact safe self-test message was displayed twice:
  H871 Quick Command V0.3 self-test PASS: selected H871 Lisp action dispatched.
- A no-selection case displayed:
  H871 QC V0.3: no command selected.
- Closing and reopening the dialog/application path did not produce an error ("Tắt đi mở lại không lỗi").

Evidence classification: **E5 user-confirmed runtime** for the two successful safe dispatches, no-selection guard feedback and reopen stability.

Interpretation and limits:
- The V0.3 public command, result selection and H871 Lisp dispatch path are working in the tested 18.1 session.
- The no-selection guard prevents accidental dispatch when no command is selected.
- The report confirms lowercase search and unknown-query Not Found behavior. Explicit Cancel behavior and absence of model selection/geometry changes remain unconfirmed.
- The user did not report any model change; record non-interference as not explicitly tested rather than assuming it.
- Do not yet enable PTC-native Action Routine / UDC dispatch or mark the whole Quick Command product complete.

Next focused tests:
1. Exercise the explicit Cancel path, then reopen the dialog.
2. Confirm the model selection and geometry remain unchanged before/after self-test and Cancel.
3. Registry review found a source-level gap: duplicate aliases within the same new registration list are not rejected by the current validation loop. This needs an isolated source correction and static recheck before runtime registry testing. Same-name replacement is not implemented in V0.3 and is not an acceptance test.

Lowercase search and unknown-query Not Found are already user-confirmed; do not ask the user to repeat them. Registry integrity is not yet accepted; see KI-021.
