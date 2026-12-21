# H871 Quick Command V0.3.1 – Registry Validation Test Plan

**Target:** PTC Creo Elements/Direct Modeling 18.1  
**Source:** `src/quick-command/H871_QUICK_COMMAND_CORE_V031.lsp`  
**Public command:** `H871_QUICK_COMMAND_V031`  
**Status:** E2 static check PASS. Modeling 18.1 LOAD/runtime testing is pending.  
**Baseline:** V0.3 remains unchanged and user-tested. V0.3.1 uses a separate registry namespace and public command.

## 1. Purpose

V0.3.1 is an isolated candidate addressing KI-021: the original V0.3 registration functions checked aliases against the existing registry but did not detect duplicate aliases within the same incoming alias list after case normalization.

V0.3.1 adds a local `seen-aliases` list to both:
- `h871-qc-v031-register`
- `h871-qc-v031-register-catalog-only`

A proposed alias is rejected if it is empty, equals the command key, duplicates an earlier alias in the same registration request, or collides with an existing registry key/alias.

## 2. Preservation and isolation

- Do not overwrite V0.3.
- V0.3.1 has a separate registry variable, function namespace, diagnostic name and public Modeling command.
- Safe diagnostic command: `H871-QC-V031-SELFTEST`; aliases `HQC31`, `QC-V031`.
- Do not load V0.3.1 into a production session until the user chooses a disposable/test session.
- No production H871 command catalog is registered.

## 3. Static verification

Completed:
- Parentheses balanced; minimum nesting depth 0.
- No unterminated strings.
- 10 DEFUNs; no duplicate DEFUN names.
- One SD-DEFDIALOG.
- Duplicate-alias guards are present in both registration functions.
- No stale V0.3 function namespace references remain in the V0.3.1 source.

Evidence: **E2 static check PASS only**. No Modeling 18.1 runtime claim is made.

## 4. Runtime test sequence

After source review and in a disposable Modeling 18.1 session:

1. Drag-and-drop LOAD `H871_QUICK_COMMAND_CORE_V031.lsp`.
2. Invoke `H871_QUICK_COMMAND_V031`; verify the V0.3.1 dialog opens.
3. Run the safe diagnostic and verify the V0.3.1 self-test PASS message.
4. Test duplicate aliases within one registration request, e.g. aliases `("DUP" "dup")`; registration must reject the request.
5. Verify the registry count and existing entry list are unchanged after rejection.
6. Repeat the duplicate-alias check through the catalog-only registration path.
7. Test collision against an already registered alias/name; rejection must leave the registry unchanged.
8. Test an undefined/unbound action symbol; registration must reject it and preserve the registry.
9. Confirm ordinary valid registration still succeeds exactly once.

Do not type Lisp forms directly into User Input Line unless a verified command wrapper is provided. Runtime registry tests may require a dedicated safe test wrapper rather than direct Lisp evaluation.

## 5. Acceptance boundary

V0.3.1 is not accepted until the user confirms the runtime tests in Modeling 18.1. Static checks do not establish embedded Lisp behavior. PTC-native Action Routine / UDC dispatch remains disabled. Production H871 catalog integration remains blocked until registry integrity and UI safety checks pass.
