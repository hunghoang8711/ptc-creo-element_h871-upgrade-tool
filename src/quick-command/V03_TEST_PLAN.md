# H871 Quick Command V0.3 – Test and Integration Plan

**Target:** PTC Creo Elements/Direct Modeling 18.1  
**Candidate:** H871_QUICK_COMMAND_CORE_V03.lsp  
**Public command:** H871_QUICK_COMMAND_V03  
**Status:** E2 static check PASS. Modeling 18.1 runtime PENDING.  
**Baseline:** V0.2 remains unchanged and user-confirmed for its tested query-routing matrix.

## 1. Research findings

### 1.1 Modeling 18.1 Command Finder behavior

The Creo Elements/Direct Modeling 18.1 Quick Reference Card states that Command Finder:
- Assumes a wildcard at both ends of the entered text.
- Searches the full command name, whether or not that name is displayed.
- Does not search command descriptions.
- Allows a command to be added to the Quick Access Toolbar from search results.

V0.3 adopts case-insensitive substring matching against command names. H871 aliases are also searchable. Description matching is intentionally excluded from the parity search.

### 1.2 PTC command invocation boundary

PTC Integration Kit documentation for later releases describes Action Routines as native Modeling system commands and User Defined Commands as Dialog Generator commands. It documents sd-call-cmds for calling Action Routines from within a User Action, with restrictions: the macro must be used in a User Action and called Action Routines cannot become interactive through that nested call.

Therefore V0.3 must not use sd-call-cmds as a generic standalone launcher for interactive native commands. Native PTC catalog entries remain catalog-only until the exact 18.1 invocation mechanism is independently verified.

### 1.3 Dynamic result selection

Later PTC Dialog Generator manuals document:
- :after-input to react after a dialog variable receives input.
- :range to define selectable values.
- sd-set-range to replace a range dynamically from within the lexical scope of a dialog attachment.

The V0.3 UI uses this pattern to update a selectable command range after the query is entered. The API pattern is not yet proven on Modeling 18.1 and must be tested before acceptance.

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
| Case-insensitive search | selftest finds same result | Pending |
| Result range update | Result choice updates after input | Pending |
| Result selection | Selected canonical command is retained | Pending |
| Safe dispatch | Exact self-test message | Pending |
| Unknown query | No match; no action | Pending |
| Cancel/reopen | Stable; no model change | Pending |

## 5. Catalog acquisition and PTC integration

The screenshot of the File Tab shows Recent Files and left-side categories; it does not expose the complete command catalog. Do not treat labels such as Shell, Part or Faces as confirmed command names.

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
