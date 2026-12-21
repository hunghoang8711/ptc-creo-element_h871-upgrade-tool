# H871 Quick Command – Architecture and Verification Plan

**Target:** PTC Creo Elements/Direct Modeling 18.1  
**Status:** Core V0.2 static source exists, but is not yet exposed as a callable Modeling command. Runtime acceptance has not been achieved.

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

## 3. Confirmed source-level diagnosis – 2026-12-21

The user confirmed that all their H871 LISP tools are loaded by dragging the .lsp file into the Modeling window, and Quick Command V0.2 was loaded the same way. The user's command entry surface is the Modeling User Input Line.

A direct comparison of the repository sources identifies the immediate design gap:

- The accepted Part Filter ver-03 source ends with an `SD-DEFDIALOG` definition named `h871_part_filter_ver_03`. This registers a public Modeling command, invoked as `H871_PART_FILTER_VER_03`.
- Quick Command V0.2 defines internal functions such as `h871-qc-list` and `h871-qc-run`, and registers a test entry in its own Lisp registry.
- Quick Command V0.2 contains no `SD-DEFDIALOG`, no verified User Defined Command registration, and no other public Modeling command wrapper.

Therefore, the V0.2 file may load its function definitions but does not register `H871-QC-LIST` or `H871-QC-RUN` as Modeling User Input Line commands. The previous instructions to enter Lisp forms such as `(h871-qc-list "H")` in the User Input Line incorrectly treated that line as an interactive Lisp REPL. Those instructions are withdrawn.

This is a source-level design diagnosis, not a runtime proof of the exact User Input Line parser behavior. The package hypothesis alone is not established as the root cause. Do not ask the user to repeat FBOUNDP, FORMAT, arithmetic or package-qualified Lisp-form tests in User Input Line.

## 4. Registry contract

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

## 5. Search and dispatch

- Normalize strings to uppercase.
- Empty query returns all entries.
- Prefix search checks names and aliases.
- Exact lookup checks names and aliases.
- Search results never execute automatically.
- Run only an exact, ready entry with action type LISP-FUNCTION.
- Never EVAL user-entered strings.
- UDC and Modeling Action Routine dispatch remain unsupported until verified in Modeling 18.1.

## 6. PTC capability verification

### Public Modeling command wrapper

Create a minimal native command wrapper for diagnostics first. The accepted Part Filter source is the current repository reference for a public command defined with `SD-DEFDIALOG`. Inspect the exact wrapper pattern and use only APIs already evidenced in the target 18.1 installation. Do not assume a dialog definition alone proves the engine function can be dispatched across package boundaries.

The wrapper must:
- Have one clear public command name for User Input Line / Customize registration.
- Call an internal diagnostic action without modifying model geometry or selection.
- Display a visible result using a known-good Modeling message/dialog API, not only `FORMAT T`.
- Prove that the wrapper reaches the internal engine and that the registry has one self-test entry.
- Fail visibly if initialization or dispatch fails.

### Available Commands / UDC

Verify exact 18.1 registration syntax and identity, how the UDC invokes the launcher Lisp function, interrupt/terminate behavior, and whether the existing H871-TOOL customization can be reused safely.

### Keyboard accelerator

Verify actual 18.1 configuration mechanism and syntax, whether Ctrl + Space is already assigned, shortcut scope/precedence, focus behavior, and safe rollback.

### Dialog Generator

Use a minimal isolated dialog to verify text input, change callback, per-keystroke versus committed updates, result list, row selection, Up/Down, Enter, Esc, focus ownership, dialog placement and safe reopen/cancel lifecycle.

Do not assume later-release PTC documentation proves 18.1 compatibility. Record documentation release and target runtime evidence separately.

## 7. Execution model

The launcher should collect the query, show candidates, require explicit selection, finish/close through the verified dialog lifecycle, then dispatch through a verified PTC/Lisp route. Do not override native selection, Apply, Undo or geometry behavior. Test interrupt and terminate cases before choosing the UDC command class.

## 8. Phases and acceptance

| Phase | Deliverable | Acceptance |
|---|---|---|
| 01 | Core V0.2 engine | Static checks only; not user-invokable yet |
| 02 | Minimal Modeling command wrapper | Public command invokes diagnostic and visibly reports success/failure |
| 03 | Core runtime tests | Exact name, alias, prefix search, collision rejection and replacement pass |
| 04 | PTC API probes | Exact mechanisms verified individually |
| 05 | Native dialog UI | Input, suggestions, selection, focus and cancel work |
| 06 | Shortcut integration | Ctrl + Space works without conflict |
| 07 | H871 catalog | Real H871 commands dispatch correctly |
| 08 | Regression/release | No interference with Modeling, Ribbon, selection or model state |

## 9. Evidence status

- V0.1: source inspected; preserved baseline.
- V0.2: static parenthesis/string scan passed; no public Modeling command wrapper exists.
- Part Filter ver-03: repository source contains the SD-DEFDIALOG public-command pattern; user has previously confirmed the Part Filter workflow works in Modeling 18.1.
- Quick Command public invocation: not implemented and not runtime-tested.
- UDC, accelerator and Dialog Generator UI: target-version verification pending.

## 10. Corrected immediate next steps

1. Do not ask the user to enter Lisp expressions into User Input Line.
2. Create a separate minimal wrapper candidate using the verified Part Filter public-command pattern.
3. Keep Core V0.2 unchanged as the engine baseline.
4. LOAD the wrapper candidate by the user's known-good drag-and-drop method.
5. Invoke only the wrapper's registered public command name from User Input Line.
6. Confirm a visible diagnostic message and record exact output.
7. Only after wrapper PASS, test the internal registry and dispatch through the wrapper.
8. Do not register real production H871 commands until the core tests pass.

Record exact Modeling version, source SHA, test command, observed output and remaining scope. Use disposable models for potentially state-changing tests.
