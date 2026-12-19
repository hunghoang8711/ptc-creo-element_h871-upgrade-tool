# H871 Quick Command – Architecture and Verification Plan

**Target:** PTC Creo Elements/Direct Modeling 18.1  
**Status:** V0.2 source created; static parenthesis/string scan passed; target-runtime tests pending.

## 1. Architecture decision

Adopt a native-first architecture:

1. PTC Available Commands / User Defined Command owns launcher registration.
2. PTC keyboard accelerator owns shortcut delivery.
3. PTC Dialog Generator owns launcher UI, subject to Modeling 18.1 verification.
4. H871 Lisp Core owns registry, search, validation and controlled dispatch.
5. Existing H871 tools remain independent command targets. Quick Command must not duplicate their business logic.

Do not implement Windows hooks or a separate popup process.

## 2. V0.1 issues and V0.2 corrections

| V0.1 issue | V0.2 correction |
|---|---|
| Duplicate aliases and name/alias collisions could make exact lookup ambiguous | Enforce uniqueness across all names and aliases |
| Duplicate aliases within one entry were accepted | Reject duplicate aliases |
| Replacement behavior was insufficiently validated | Validate candidate before replacing; rejected registration leaves registry unchanged |
| No category/dependency/status metadata | Add metadata |
| All actions were implicitly treated as Lisp functions | Explicitly restrict V0.2 to Lisp-function dispatch |
| Error handling relied on unverified HANDLER-CASE | Do not use it; allow native host errors to propagate |
| Search and execution were not clearly separated | Prefix search suggests only; exact lookup is required to execute |

V0.2 does not resolve all runtime/API risks. Common Lisp primitives and the package context still require a Modeling 18.1 load test.

## 3. Registry contract

Each entry stores:
- NAME – unique normalized command name.
- ALIASES – globally unique aliases.
- DESCRIPTION – user-facing summary.
- ACTION – registered function symbol.
- ACTION-TYPE – currently only LISP-FUNCTION.
- CATEGORY – display/group metadata.
- DEPENDENCY – descriptive metadata only; no automatic loading.
- STATUS – readiness metadata.

Registration rejects empty names/aliases, self-alias, duplicate aliases, collisions with other entries, and non-symbol or undefined action functions. A same-name replacement is allowed only if its new keys do not collide with another entry. Validation occurs before registry mutation.

## 4. Search and dispatch

- Normalize strings to uppercase.
- Empty query returns all entries.
- Prefix search checks names and aliases.
- Exact lookup checks names and aliases.
- Search results never execute automatically.
- Run only an exact, ready entry with action type LISP-FUNCTION.
- Never EVAL user-entered strings.
- UDC and Modeling Action Routine dispatch remain unsupported until verified in Modeling 18.1.

## 5. PTC capability verification

### Available Commands / UDC
Verify exact 18.1 registration syntax and identity, how the UDC invokes the launcher Lisp function, interrupt/terminate behavior, and whether the existing H871-TOOL customization can be reused safely.

### Keyboard accelerator
Verify actual 18.1 configuration mechanism and syntax, whether Ctrl + Space is already assigned, shortcut scope/precedence, focus behavior, and safe rollback.

### Dialog Generator
Use a minimal isolated dialog to verify text input, change callback, per-keystroke versus committed updates, result list, row selection, Up/Down, Enter, Esc, focus ownership, dialog placement and safe reopen/cancel lifecycle.

Do not assume later-release documentation proves 18.1 compatibility. Record documentation release and target runtime evidence separately.

## 6. Execution model

The launcher should collect the query, show candidates, require explicit selection, finish/close through the verified dialog lifecycle, then dispatch through a verified PTC/Lisp route. Do not override native selection, Apply, Undo or geometry behavior. Test interrupt and terminate cases before choosing the UDC command class.

## 7. Phases and acceptance

| Phase | Deliverable | Acceptance |
|---|---|---|
| 01 | Core V0.2 | Static check and Modeling 18.1 load/self-test |
| 02 | PTC API probes | Exact mechanisms verified individually |
| 03 | Native dialog UI | Input, suggestions, selection, focus and cancel work |
| 04 | Shortcut integration | Ctrl + Space works without conflict |
| 05 | H871 catalog | Real H871 commands dispatch correctly |
| 06 | Regression/release | No interference with Modeling, Ribbon, selection or model state |

## 8. Evidence status

- V0.1: source inspected.
- V0.2: source created; independent static scan pending.
- Modeling 18.1 load/runtime: pending.
- UDC, accelerator and Dialog Generator UI: target-version verification pending.

## 9. Immediate test sequence

1. Static parenthesis/string scan of V0.2.
2. Load V0.2 in Modeling 18.1.
3. Run (h871-qc-list "H").
4. Run (h871-qc-run "HQC").
5. Run (h871-qc-run "H871-QC-SELFTEST").
6. Attempt duplicate alias registration and confirm rejection does not alter existing registry.
7. Test same-name replacement and invalid action rejection.
8. Record exact output/error before UI probes.

Do not register real production H871 commands until the core tests pass.
