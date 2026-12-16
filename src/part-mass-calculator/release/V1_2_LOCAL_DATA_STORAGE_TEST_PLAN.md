# H871 Part Mass Calculator V1.2 – Local Data Storage Test Plan

**Target:** Creo Elements/Direct Modeling 18.1  
**Release:** `H871_PART_MASS_CALCULATOR_V1_2_CENTRAL_DATABASE_LOCAL_DATA.lsp`  
**Base:** V1.1 Central Database integration  
**Status:** Static/source checks prepared; runtime acceptance pending.

## 1. Storage contract

Load V1.2 from its deployed location under H871-TOOL. The loaded LISP directory is the storage root.

- Calculator folder: Stage 04/06 reports, density audit/diagnostic reports and default CSV.
- `OTHER MASS DATA/`: Other database, Other report and pre-CLEAR backups.
- No default storage path may use `user-homedir-pathname`.
- The Other directory is created automatically.
- Custom CSV save paths remain available.
- If the loaded LISP directory cannot be determined, fail explicitly; do not fall back to Home.

## 2. Deployment safety

1. Keep V1.1 as rollback; do not load V1.1 and V1.2 in the same session.
2. Back up any existing Home-directory Other DB before migration.
3. V1.2 does not automatically move or delete legacy files.
4. Do not run setup over an existing target DB.

## 3. Runtime tests

1. LOAD V1.2 from the final installed Mass Calculator folder under H871-TOOL.
2. Run `H871_PART_MASS_CALCULATOR`; verify the Stage 06 report is beside the LISP.
3. Run `H871_PMC_OTHER_SETUP`; verify `OTHER MASS DATA` is created beside the LISP and the DB is inside it.
4. Run ADD, LIST, EDIT, DELETE and CLEAR using disposable test rows. Verify pre-CLEAR backup is created inside `OTHER MASS DATA`.
5. Reload V1.2 and LIST again; verify persistence.
6. Calculate the reference Assembly and confirm Other subtotal is read from the new subfolder DB.
7. Open Results Browser and export CSV using the default path; verify it is beside the LISP.
8. Export to a custom folder/name and verify overwrite confirmation.
9. Confirm no new default files appear in the Windows user Home directory.

## 4. Acceptance

V1.2 is accepted only after the directory layout, CRUD/persistence, backup, Stage 06 report and both CSV export paths pass in Modeling 18.1. Static checks alone are insufficient.
