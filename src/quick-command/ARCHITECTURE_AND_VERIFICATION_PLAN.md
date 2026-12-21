# H871 Quick Command – Architecture and Verification Plan

**Target:** PTC Creo Elements/Direct Modeling 18.1  
**Current candidate:** `src/quick-command/H871_QUICK_COMMAND_CORE_V02.lsp`  
**Public command:** `H871_QUICK_COMMAND`  
**Status:** Initial Modeling 18.1 runtime tests user-confirmed (E5): public wrapper, HQC self-test dispatch and prefix suggestion display pass. Empty/unknown queries and registry/UI robustness remain pending.

## 1. Cross-tool evidence reviewed

Before updating V0.2, the current GitHub `main` source and project handover were reviewed across:
- Part Filter ver-02/ver-03, Part Note and Filter All.
- Part Mass Calculator stages and consolidated release candidates.
- Central Database Engine and CSV validation.
- Volume CSV Export.
- Ribbon / Available Commands integration.
- Platform skill references, API register, lessons, technical decisions and known issues.

Reusable patterns applied:
1. Public Modeling commands are registered with `SD-DEFDIALOG`; `DEFUN` alone defines a Lisp function and does not establish a public User Input Line command.
2. Use `SD-DISPLAY-MESSAGE` / `SD-DISPLAY-ERROR` for visible feedback.
3. Use established `:variables`, `:value-type :string`, `:start-variable`, `:ok-action`, and `SD-RETURN-FROM-OK-ACTION` patterns from working H871 tools.
4. Keep engine functions separate from the public dialog wrapper and Customize/Ribbon registration.
5. Avoid unverified Common Lisp macros/APIs; `HANDLER-CASE` is not assumed available.
6. Use exact command names/aliases for execution; prefix results are suggestions only.
7. Preserve registry order and do not mutate registry state until candidate validation completes.
8. Preserve known-good sources and distinguish source/static evidence from Modeling 18.1 runtime evidence.

Detailed reusable findings remain in `docs/LESSONS_LEARNED.md`, `docs/API_VERIFICATION_REGISTER.md`, and `docs/TECHNICAL_DECISIONS.md`.

## 2. Architecture

1. PTC Modeling `SD-DEFDIALOG` provides the public launcher command.
2. Dialog Generator collects the command name or alias.
3. H871 Lisp Core owns registry, search, validation and controlled dispatch.
4. Registered H871 tools remain independent actions; Quick Command does not duplicate their business logic.
5. Future Available Commands / UDC and keyboard accelerators remain separate integration layers requiring direct 18.1 tests.

No Windows hooks, mouse interception, independent popup process, factory customization edits, or arbitrary `EVAL`.

## 3. V0.2 update

The V0.2 file now includes:
- Registry functions and validation.
- Global uniqueness for names and aliases.
- Empty/self/duplicate alias rejection.
- Validation before registry mutation.
- Same-name replacement while preserving surviving registry order.
- Metadata: description, action type, aliases, category, dependency and status.
- Prefix suggestions separated from exact execution.
- Runtime revalidation that a stored action symbol is still a defined function.
- A visible safe self-test action.
- A public `SD-DEFDIALOG` command named `h871_quick_command`, invoked as `H871_QUICK_COMMAND`.
- A string input field named `QUERY`.
- Exact name/alias runs; prefix and empty query display suggestions only.
- Visible feedback through Modeling message/error APIs.

Not implemented:
- Live per-keystroke autocomplete.
- Clickable result list, Up/Down navigation, or selection-driven execution.
- UDC / Modeling Action Routine dispatch.
- Automatic dependency loading.
- Shortcut registration or cursor-following popup positioning.
- Production H871 command catalog.

## 4. Invocation and expected behavior

1. Drag-and-drop LOAD the V0.2 LISP file into the Modeling 18.1 window, using the established user workflow.
2. Enter `H871_QUICK_COMMAND` in the Modeling User Input Line.
3. Enter `HQC` in the dialog and confirm. Expected visible self-test message:
   `H871 Quick Command V0.2 self-test PASS: native command wrapper reached the registered Lisp action.`
4. Enter `H`: display prefix suggestions; execute nothing.
5. Enter empty query: display all registered entries; execute nothing.
6. Enter an unknown string: display no-match feedback; execute nothing.

Runtime evidence update (2026-12-21, user-confirmed E5):
- Drag-and-drop source LOAD, `H871_QUICK_COMMAND` invocation, dialog query and OK action reached the registered Lisp action.
- `HQC` displayed the exact expected self-test PASS message.
- `H` displayed the expected `H871-QC-SELFTEST` suggestion with category and description.
- Empty query displayed the registered command list (`H871-QC-SELFTEST`).
- Unknown query `ZZZ_NOT_A_COMMAND` displayed the expected no-match feedback.
- Therefore the basic query-routing matrix (exact alias, prefix, empty, unknown) is E5 user-confirmed.

## 5. Registry contract

Each entry stores:
- NAME – unique normalized command name.
- ALIASES – globally unique aliases.
- DESCRIPTION – user-facing summary.
- ACTION – registered function symbol.
- ACTION-TYPE – currently only LISP-FUNCTION.
- CATEGORY – display/group metadata.
- DEPENDENCY – descriptive metadata only; no automatic loading.
- STATUS – readiness metadata.

Reject empty names/aliases, self-alias, duplicate aliases, collisions with other entries, and non-symbol or undefined action functions. Same-name replacement is permitted only if its new keys do not collide with another entry. Candidate validation must finish before registry mutation.

## 6. PTC capability verification boundaries

### Confirmed reference patterns
- Part Filter and Central Database sources use `SD-DEFDIALOG` for public Modeling commands.
- H871 Ribbon command registration and Ribbon launch were user-confirmed in Modeling 18.1.
- H871 dialogs use `SD-DISPLAY-MESSAGE`, `SD-DISPLAY-ERROR` and `SD-RETURN-FROM-OK-ACTION`.

These references support the implementation pattern, but do not prove this new Quick Command dialog runs.

### Still requiring target-version tests
- Quick Command V0.2 load and public command invocation.
- Dialog field input, OK, cancel, focus and repeated invocation.
- Cross-package / OLI function resolution if the wrapper is later separated into multiple files.
- UDC exact syntax and invocation.
- Accelerator syntax, ownership, scope and rollback.
- Live input callbacks and result list navigation.

Do not infer Modeling 18.1 compatibility from later PTC documentation.

## 7. Acceptance plan

| Phase | Test | Acceptance evidence |
|---|---|---|
| 01 | Static syntax scan | Balanced parentheses, no unterminated strings, no duplicate DEFUNs |
| 02 | Load combined source | **E5 PASS** – user loaded V0.2 in Modeling 18.1 |
| 03 | Public command | **E5 PASS** – `H871_QUICK_COMMAND` opens the query dialog |
| 04 | Safe dispatch | **E5 PASS** – `HQC` displays exact self-test confirmation |
| 05a | Prefix behavior | **E5 PASS** – `H` displays the registered diagnostic suggestion |
| 05b | Empty query | **E5 PASS** – registered command list displayed |
| 05c | Unknown query | **E5 PASS** – no-match feedback displayed |
| 06 | Registry integrity | Duplicate keys rejected; failed registration leaves registry unchanged |
| 07 | Replacement/action | Same-name replacement preserves other entries; invalid/unbound action rejected |
| 08 | Native UI robustness | Reopen, cancel, focus, repeat invocation; no model selection/geometry changes |
| 09 | PTC integrations | UDC and accelerator separately verified |
| 10 | Catalog integration | Real H871 actions only after all required dispatch tests pass |

## 8. Static verification of updated source

- Parentheses: final depth 0; minimum depth 0.
- Strings: no unterminated string.
- DEFUN count: 14.
- Duplicate DEFUN names: 0.
- Public SD-DEFDIALOG definitions: 1.
- Source lines: 220.

Evidence: E2 static check only. The new dialog and UI feedback APIs are grounded in existing H871 source patterns, but the combined Quick Command source has not yet been loaded or exercised by the user in Modeling 18.1.

## 9. Immediate next step

In the already loaded V0.2 session:
The basic query-routing matrix is now user-confirmed. Proceed to registry integrity:
1. Attempt to register an alias that already belongs to `H871-QC-SELFTEST`; expect rejection and no registry mutation.
2. Attempt a duplicate command name; expect rejection and no registry mutation.
3. Test same-name replacement and verify the other entries retain their order.
4. Attempt an invalid/unbound action; expect rejection and no registry mutation.

Then test UI robustness (cancel/reopen/repeat, focus and no model selection/geometry changes). Use only a dedicated test entry/action; do not modify the working self-test registration or add production H871 commands until these tests pass. Do not add production H871 commands until these acceptance tests are complete.
