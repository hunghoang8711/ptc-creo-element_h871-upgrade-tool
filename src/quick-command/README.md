# H871 Quick Command

**Target:** Creo Elements/Direct Modeling 18.1  
**Current source:** Core V0.2; source created, static verification and Modeling 18.1 runtime tests pending.  
**Baseline:** Core V0.1 is preserved unchanged.

## Product direction

Build a native-first command launcher. Prefer PTC Available Commands / User Defined Commands for launcher registration, PTC keyboard accelerators for shortcut delivery, and PTC Dialog Generator for the UI, subject to direct Modeling 18.1 verification. H871 Lisp owns registry, search, validation and controlled dispatch.

Target interaction: invoke launcher, enter a command or alias, view exact/prefix suggestions, explicitly select a result, execute, and close without changing model selection or geometry.

## Sources

- `H871_QUICK_COMMAND_CORE_V01.lsp` – preserved initial baseline.
- `H871_QUICK_COMMAND_CORE_V02.lsp` – corrected registry and restricted Lisp-function dispatch.
- `ARCHITECTURE_AND_VERIFICATION_PLAN.md` – current architecture, API probes and acceptance plan.

## V0.2 corrections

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
2. Load V0.2 in Modeling 18.1.
3. Test self-test by exact name and alias.
4. Test prefix search and empty-query listing.
5. Test duplicate name/alias rejection and registry preservation after rejection.
6. Test same-name replacement and invalid action rejection.
7. Verify PTC UDC registration and dispatch independently.
8. Check Ctrl + Space ownership and conflict status.
9. Verify Dialog Generator input, live change callback, result list, focus, Enter and Esc.
10. Test while another Modeling command is active.
11. Integrate real H871 commands only after the above pass.

## Planned phases

1. Core V0.2.
2. PTC API probes for Available Commands, keyboard accelerator and Dialog Generator.
3. Native launcher UI, initially fixed-position.
4. Shortcut integration.
5. H871 command catalog integration.
6. Regression and release.

Keep the command engine separate from UI and PTC customization. Record exact Modeling version, source SHA, test command, observed output and remaining scope. Use disposable models for potentially state-changing tests.
