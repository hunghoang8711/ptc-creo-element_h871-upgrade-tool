# H871 Quick Command

**Target:** PTC Creo Elements/Direct Modeling 18.1 (not Creo Parametric)  
**Source:** `H871_QUICK_COMMAND_CORE_V02.lsp`  
**Public Modeling command:** `H871_QUICK_COMMAND`  
**Evidence:** E2 static check passed; Modeling 18.1 runtime test is pending.  
**Baseline:** Core V0.1 remains preserved unchanged.

## Purpose

Provide one native Modeling command entry point for searching and dispatching registered H871 Lisp functions. The command engine does not duplicate the business logic of Part Filter, Mass Calculator, Export, or Central Database tools.

## Load and invoke

1. Load `H871_QUICK_COMMAND_CORE_V02.lsp` using the user's established drag-and-drop method.
2. In the Modeling User Input Line, enter the public command name:

```text
H871_QUICK_COMMAND
```

3. In the Dialog Generator field, enter a command name or alias and confirm:
   - Exact name/alias: dispatches the registered action.
   - Prefix only: displays suggestions and does not execute.
   - Empty query: displays all registered commands.
   - Unknown query: displays no-match feedback.

Do not enter Lisp forms such as `(h871-qc-list "H")` into the User Input Line. It is the Modeling command input surface, not an assumed interactive Lisp REPL.

## Built-in safe test

Enter `HQC` in the Quick Command dialog. Expected visible message:

`H871 Quick Command V0.2 self-test PASS: native command wrapper reached the registered Lisp action.`

This is an expected result, not yet a user-confirmed runtime result. The test does not modify model geometry or selection.

## V0.2 engine behavior

- Reject empty command names and aliases.
- Reject aliases that equal their own command name.
- Reject duplicate aliases within one entry.
- Enforce global uniqueness across command names and aliases.
- Validate the candidate before changing the registry.
- Permit same-name replacement only when new keys do not collide with other entries.
- Preserve surviving registry order when replacing an entry.
- Store description, action type, aliases, category, dependency and status.
- Prefix search provides suggestions only; exact lookup is required to execute.
- Dispatch only registered, currently defined Lisp-function actions.
- Do not evaluate user-entered text.
- Do not use `HANDLER-CASE` until its availability is verified in Modeling 18.1; native host errors propagate.

Dependency remains metadata only. No automatic LOAD or dependency resolution is implemented. PTC User Defined Command / Modeling Action Routine dispatch is not implemented.

## Cross-tool engineering rules applied

- Use the known H871 `SD-DEFDIALOG` public-command pattern rather than assuming a `DEFUN` automatically creates a Modeling command.
- Use `SD-DISPLAY-MESSAGE` / `SD-DISPLAY-ERROR` for visible feedback; `FORMAT T` is not treated as a reliable user-facing UI.
- Keep engine, UI and PTC customization separate.
- Preserve known-good sources and test one isolated change at a time.
- Do not infer 18.1 compatibility from later PTC releases.
- Record E0–E6 evidence; source presence and static checks are not runtime acceptance.

## PTC-native roadmap

1. Verify the combined V0.2 source loads and the public command opens.
2. Verify exact alias dispatch, prefix suggestions, empty query and unknown query.
3. Verify collision rejection, registry preservation, replacement and invalid action handling.
4. Only then build the richer result-selection UI.
5. Verify Available Commands / UDC and keyboard accelerator mechanisms independently.
6. Check Ctrl + Space ownership before proposing it as a shortcut.
7. Add real H871 command catalog entries only after their dispatch paths are verified.

No Windows global keyboard hooks, mouse interception, arbitrary EVAL, or factory customization edits are part of this design.
