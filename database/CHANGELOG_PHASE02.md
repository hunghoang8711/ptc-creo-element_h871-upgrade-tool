# H871 Central Database – Phase 02 Changelog

## 2026-12-15 – Database schema 1.1 / Engine draft

- Confirmed rule: every active Process is dynamically combined with every active Material.
- Removed stored MAPPING rows from `H871_CENTRAL_DATABASE.csv`.
- CSV now contains 4 PROCESS records and 9 MATERIAL records (13 data rows).
- Bumped database version to 1.1.0 and schema version to 1.1.
- Added standalone draft `src/central-database/H871_CENTRAL_DATABASE_ENGINE_PHASE02_DRAFT.lsp`.
- Draft includes a single-line CSV parser with quoted comma and escaped-quote support, schema/data validation, generated combinations, approved-density lookup, validation report, and transactional cache reload.
- Default runtime CSV path is the user's Home directory. No network dependency is introduced.
- No Part Filter or PMC release Lisp source was modified.
- Not yet runtime-validated in Creo Elements/Direct Modeling 18.1; do not deploy the draft into production tools.
