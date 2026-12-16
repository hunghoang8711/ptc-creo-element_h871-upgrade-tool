# H871 Part Mass Calculator V1.2 – Self-initializing Other Database Test Plan

**Source:** `release/H871_PART_MASS_CALCULATOR_V1_2_CENTRAL_DATABASE_SELF_INITIALIZING.lsp`  
**Base:** V1.1 Central Database integration  
**Target:** PTC Creo Elements/Direct Modeling 18.1  
**Status:** Static source verification complete; runtime acceptance pending.

## Purpose

A missing optional Other / Manual Mass database must not block Assembly calculation or Results Browser refresh. The database is created as an empty valid file in the existing Windows user Home directory. This release does not change the established storage location.

## Expected behavior

- If `H871_PMC_OTHER_MASS_DB.lsp` does not exist, the first read creates it with an empty row list, reloads and validates it, then continues.
- The first automatic initialization displays a message explaining that the database was missing and has been initialized empty. Existing manual rows cannot be recovered from a deleted file.
- Stage 06 continues with Other subtotal = 0.0 kg and row count = 0.
- `H871_PMC_ASSEMBLY_RESULTS_REFRESH` continues to build/open the Results Browser with Other subtotal = 0.0 kg.
- Existing valid Other data remains unchanged and is read normally.
- An existing file whose loaded row structure fails validation is not overwritten; an error is returned.
- Central Database Engine/CSV validation remains mandatory and fail-closed. This change applies only to optional Other data.
- `H871_PMC_OTHER_SETUP` remains available for manual setup, but is no longer a prerequisite for calculation or refresh.

## Test procedure

1. Keep V1.1 as rollback. Close/restart Modeling or otherwise ensure only one PMC release is loaded.
2. Back up the current `H871_PMC_OTHER_MASS_DB.lsp` if it exists.
3. For the missing-file test, rename the DB to a temporary backup name (do not permanently delete it).
4. LOAD V1.2 from the release source copied to the normal installed PMC location.
5. Confirm Central Database Engine and CSV are valid.
6. Run `H871_PMC_ASSEMBLY_RESULTS_REFRESH`, select a test Assembly:
   - no Stage 6/Other DB missing error;
   - a one-time message says the Other DB was auto-initialized EMPTY;
   - Results Browser opens;
   - Other subtotal = 0.000000 kg and rows = 0.
7. Confirm the newly created `H871_PMC_OTHER_MASS_DB.lsp` exists in the user's Home directory and contains an empty row list.
8. Run `H871_PART_MASS_CALCULATOR` on the same test Assembly:
   - Stage 06 completes;
   - Other subtotal = 0.000000 kg;
   - CAD results and INCOMPLETE/COMPLETE rules remain unchanged.
9. Run `H871_PMC_OTHER_ADD`, then `H871_PMC_OTHER_LIST`; verify the row and subtotal.
10. Run Results Refresh again; verify the manual mass is included.
11. Restore the backed-up DB only if it is the intended production data. Never overwrite a newer database without comparing/backup.
12. Optional safety test: use a disposable copy of the DB with an invalid row structure. Confirm the tool reports invalid data and does not replace the file.

## Regression checks

- Other ADD / LIST / EDIT / DELETE / CLEAR and persistence after reload.
- Results Browser, Part Note, CSV export and custom CSV destination.
- Existing valid Other DB contents remain unchanged.
- Central Database missing/invalid still blocks calculation; no fallback catalog is introduced.

## Acceptance record

Record Modeling 18.1 version/build, test Assembly, report paths, Other DB path, observed CAD/Other/total values, and screenshots or logs. Source/static checks are not runtime acceptance. Do not mark V1.2 accepted until the user confirms the tests.
