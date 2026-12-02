# H871 Part Mass Calculator – Volume API Test

Target: **Creo Elements/Direct Modeling 18.1** (not Creo Parametric).

## Evidence status

GET_VOL_PROP is a **candidate**, not a verified 18.1 API. PTC's Integration Kit command reference documents the GET_VOL_PROP interrupt action and the MPPASA subaction for measuring Part/Assembly volume. PTC Community examples show the Lisp invocation wrapped in sd-call-cmds, with the explicit :part argument:

```lisp
(sd-call-cmds
  (get_vol_prop :for_part :part part-object :volume))
```

These references are later-release documentation/community examples, so the diagnostic must be run in the user's actual 18.1 installation before the API is approved.

## Files

- H871_PMC_VOLUME_API_TEST.lsp – minimal read-only diagnostic.

## Test procedure

1. Save a disposable copy of a simple model.
2. Create a solid cube Part with exact dimensions **100 × 100 × 100 mm** (if the model is using mm).
3. Make that Part current, then load the diagnostic LISP.
4. In the Modeling Lisp input/evaluation area, run:

```lisp
(h871-pmc-volume-test-current-part)
```

5. Record the complete output, including raw return value, return type and any error.
6. Measure the same Part using Modeling's built-in Part Volume measurement. Record the displayed value and unit.
7. Repeat with a second solid of a different known volume (for example a cylinder) to rule out a stale/cached result.
8. After standalone Part succeeds, test a Part inside an Assembly and compare the result for two separate instances of the same shared Part.

## Acceptance criteria

- No Lisp/API error in Modeling 18.1.
- The returned value is numeric and non-NIL.
- Repeated calls on different Parts return their own values (no stale first-Part value).
- The value agrees with built-in measurement after accounting for the confirmed unit.
- A Part instance inside an Assembly returns the expected geometry volume.
- Record the exact return type and unit in docs/API_VERIFICATION_REGISTER.md only after the user confirms the runtime result.

## Unit interpretation guide (not a substitute for measurement)

For the 100 mm cube, the geometric volume is 1,000,000 mm³ = 1,000 cm³ = 0.001 m³. The API's raw result must be compared against the built-in Modeling measurement; do not infer units from the magnitude alone.

## Important cautions

- Do not use the Density API's ×1000 normalization factor for Volume. The two properties are unrelated.
- Do not calculate mass until Volume units and Density units are both confirmed.
- Do not use the Assembly's total Volume as a substitute for summing Part instance volumes; that can conceal missing, duplicate or excluded instances.
- GET_VOL_PROP may have tolerance behavior. The first test uses the documented default/rough tolerance; tolerance selection can be investigated after basic 18.1 compatibility is established.
- Do not use HANDLER-CASE; it is known to be undefined in the user's Modeling 18.1 environment.
