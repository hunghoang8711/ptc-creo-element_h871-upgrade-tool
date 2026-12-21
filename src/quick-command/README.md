# H871 Quick Command

**Target:** Creo Elements/Direct Modeling 18.1  
**Current source:** Core V0.2 is a Lisp engine only; it is not yet exposed as a Modeling command.  
**Runtime status:** Modeling 18.1 load and invocation are not accepted.  
**Baseline:** Core V0.1 is preserved unchanged.

## Product direction

Build a native-first command launcher. Prefer PTC Available Commands / User Defined Commands for launcher registration, PTC keyboard accelerators for shortcut delivery, and PTC Dialog Generator for the UI, subject to direct Modeling 18.1 verification. H871 Lisp owns registry, search, validation and controlled dispatch.

Target interaction: invoke launcher, enter a command or alias, view exact/prefix suggestions, explicitly select a result, execute, and close without changing model selection or geometry.

## Sources

- `H871_QUICK_COMMAND_CORE_V01.lsp` – preserved initial baseline.
- `H871_QUICK_COMMAND_CORE_V02.lsp` – registry engine and restricted Lisp-function dispatch; no public Modeling command wrapper yet.
- `ARCHITECTURE_AND_VERIFICATION_PLAN.md` – current architecture, diagnosis and acceptance plan.

## Important invocation boundary

V0.2 defines Lisp functions with `DEFUN` and changes to package `OLI`. It does **not** define an `SD-DEFDIALOG`, User Defined Command, or other verified Modeling command entry point.

Therefore, dragging the file into Modeling can load the source without making `H871-QC-LIST` or `H871-QC-RUN` callable as User Input Line commands. A bare command name is not equivalent to evaluating a Lisp form. Do not ask users to test Lisp expressions in User Input Line as if it were a Lisp REPL.

The next implementation must add a minimal native Modeling command wrapper, following the verified pattern in the accepted Part Filter source (which defines its public command using `SD-DEFDIALOG`), or another exact 18.1-verified registration mechanism. The wrapper must display a visible confirmation through a known Modeling UI API. Keep the engine separate and preserve V0.1/V0.2 source baselines.

## V0.2 engine corrections

- Reject empty command names and aliases.
- Reject duplicate aliases within one registration.
- Enforce global uniqueness across command names and aliases.
- Permit replacement of the same command name when the new keys do not collide.
- Validate the candidate registration before changing the registry.
- Add category, dependency, status and action-type metadata.
- Use prefix search for suggestions only; exact lookup is required to execute.
- Dispatch only registered Lisp functions in V0.2.
- Do not evaluate user-entered text.
- Do not use `HANDLER-CASE`; its availability in Modeling 18.1 is unverified. Native Lisp errors are allowed to propagate.

Dependency is metadata only. V0.2 does not automatically LOAD files or establish dependency readiness. UDC and Modeling Action Routine dispatch are not implemented until their exact Modeling 18.1 call paths are verified.

## PTC integration strategy

- Available Commands / User Defined Commands: launcher registration.
- Keyboard accelerator: proposed Ctrl + Space, only after checking existing shortcut ownership.
- Dialog Generator: compact input and result UI, only after verifying controls and callbacks in Modeling 18.1.

Later-release PTC documentation is not proof of 18.1 compatibility. Verify exact command-file syntax, accelerator syntax, dialog controls, callbacks, focus, Enter/Esc behavior and dispatch.

Do not install Windows global keyboard hooks, intercept mouse events, patch factory customization files, or introduce an independent Windows popup in the initial implementation.

## Acceptance gates

1. Static syntax and registry logic checks.
2. Add a minimal native Modeling command wrapper for the core; do not use User Input Line Lisp expressions as a REPL.
3. LOAD the combined candidate by the user's established drag-and-drop method.
4. Invoke the public Modeling command by its registered command name and confirm a visible diagnostic response.
5. Verify the wrapper can call the internal OLI-package engine functions.
6. Test self-test by exact name and alias through the wrapper.
7. Test prefix search, empty-query listing, duplicate-key rejection, registry preservation, same-name replacement and invalid action rejection.
8. Verify PTC UDC registration and dispatch independently if selected.
9. Check Ctrl + Space ownership and conflict status.
10. Verify Dialog Generator input, live change callback, result list, focus, Enter and Esc.
11. Integrate real H871 commands only after the above pass.

## Planned phases

1. Core V0.2 engine (static only until wrapper exists).
2. Minimal Modeling command wrapper and visible diagnostic.
3. PTC API probes for Available Commands, keyboard accelerator and Dialog Generator.
4. Native launcher UI, initially fixed-position.
5. Shortcut integration.
6. H871 command catalog integration.
7. Regression and release.

Keep the command engine separate from UI and PTC customization. Record exact Modeling version, source SHA, test command, observed output and remaining scope. Use disposable models for potentially state-changing tests.
