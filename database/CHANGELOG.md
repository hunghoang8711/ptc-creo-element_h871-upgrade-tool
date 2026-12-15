# H871 Central Database – Changelog

## 1.0.0 – 2026-12-15

- Initial Phase 01 master-data baseline.
- Added 4 Process records: CNC, KH, CG, COVER.
- Added 9 Material records using existing codes.
- Carried forward 4 approved physical-density values from PMC V1.0: A6061, SUS201, SUS304, SS400.
- Kept POM, Bakelit, MC, MIKA and PU blank/PENDING.
- Added all 36 Process–Material combinations to preserve the current independent-code recognition behavior.
- Defined CSV schema and data-integrity rules.
- No existing Lisp release source was modified.


## Version 1.1.0 – 2026-12-15

- Removed persisted MAPPING rows.
- Process–Material combinations are generated dynamically from active PROCESS × active MATERIAL records.
- Confirmed behavior: adding one active Material automatically generates one new combination per active Process.
- Added Phase 02 standalone Database Engine draft and Creo 18.1 runtime test plan.
- Runtime acceptance is pending; no production Part Filter or PMC Lisp source was changed.
