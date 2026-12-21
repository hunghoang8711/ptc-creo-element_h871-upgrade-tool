

## LL-026 – Distinguish mapped CAD occurrences from successfully calculated mass occurrences (2026-12-05)

**Observed in Stage 06 runtime test:** The completion message showed `CAD mapped mass: 0.000000 kg (0 occurrences)` alongside `Density missing: 22` and `Unmapped: 343`.

**Interpretation:** The “0 occurrences” count is the number of CAD Part occurrences with a successfully calculated mass, not the number of Parts whose Density pair matched the Process–Material mapping. The 22 exact-mapped occurrences were found, but all lacked approved physical density values, so none could contribute to the CAD mass subtotal.

**Validation:** Other subtotal 1.000000 kg plus CAD subtotal 0.000000 kg produced Assembly total 1.000000 kg. The command retained INCOMPLETE because 22 mapped occurrences lacked density and 343 occurrences were unmapped. This confirms Other/manual rows do not resolve CAD exclusions.

**Prevention / UI clarity:** In future UI revisions, label this count explicitly as “CAD occurrences with calculated mass” or show both “mapped occurrences” and “calculated occurrences” to avoid ambiguity. Do not describe the zero count as “no mapped Parts.”


## LL-027 – Keep researched material density separate from approved project density (2026-12-05)

**Context:** Stage 07 research found nominal density values for the nine labels, but several labels cover multiple grades or product forms. Examples include POM-C vs POM-H, paper/cotton phenolic laminates, bonded mica sheet vs mineral mica, and cast PU vs TPU.

**Rule:** A published candidate value is not automatically the user's actual stock material density. Keep the live DB at NIL / UNAPPROVED until the grade/product form is confirmed and the user approves the selected value. Record source and reference/approval note with every numeric density.

**Implementation:** Stage 07 audit is read-only and checks exact catalog membership, duplicate/missing records, names, active flag, positive numeric density, source status and reference note. It does not populate values or alter CAD properties.

**Prevention:** Do not silently choose a midpoint or generic value for an ambiguous material label. For mass calculations, an explicit unresolved material is safer than a plausible but incorrect density.


## LL-028 – Guard physical-density DB deployment with backup and conflict checks (2026-12-05)

**Context:** Stage 07 confirmed the local density DB was structurally valid and all nine densities were NIL/UNAPPROVED. The user then instructed deployment of four common metal nominal values.

**Rule:** Do not edit a local user DB remotely or overwrite an existing numeric approval. Deliver a Modeling-side command that validates exact code/name/active state, accepts only NIL/UNAPPROVED or the exact same already-approved value, creates a timestamped backup before writing, and preserves all non-target material records.

**Implementation:** Stage 08 updates only A6061=2700, SUS201=7930, SUS304=7930 and SS400=7850 kg/m^3 with :source "REFERENCE" and source notes. POM, Bakelit, MC, MIKA and PU remain NIL. No CAD Density Instance/Base property is modified.

**Acceptance:** Static syntax scan passed. Runtime is not accepted until the user runs Stage 08 in Creo Elements/Direct Modeling 18.1 and confirms Stage 07 reports 4 active approved numeric densities and 5 pending NIL records.
 

## LL-029 – Do not rely on multiple-value return behavior for Stage 08 validation (2026-12-05)

**Observed:** Stage 08 in Modeling 18.1 repeatedly stopped with a generic validation message and no displayed error details, despite the earlier DOLIST scope correction.

**Hardening:** Replace the validator's multiple-value return and caller's `multiple-value-bind` with one property-list result. Persist a diagnostic text report containing each target's name, current density, source, reference-present flag, active flag, and validation errors whenever validation fails.

**Safety:** Validation must finish before backup/write begins. A failed validation must not modify the database. Static syntax scan is not runtime acceptance; user confirmation in Modeling is still required.

## LL-030 – Keep the Central Database CSV physically clean (2026-12-16)

The Modeling 18.1 reader validates every physical row. A trailing blank or comma-only row can produce blank RECORD_ID, invalid ACTIVE and unsupported RECORD_TYPE errors. Remove blank physical lines; verify the header and every record contain exactly 16 columns; run CHECK before RELOAD.

## LL-031 – Preserve the last valid Central Database cache transactionally (2026-12-16)

Parse and validate the complete candidate CSV before replacing the live in-memory catalog. On any error, retain the previous valid cache and report `INVALID - CACHE NOT REPLACED`. Reload is silent by default to avoid startup popups; use the explicit message argument for diagnostics.

## LL-032 – Separate classification availability from physical-density approval (2026-12-16)

Active Process × active Material combinations drive Part Filter classification. A PENDING material remains filterable by CAD Density codes; it is not eligible for automatic mass calculation until it has a positive approved physical density. Never infer a density to make a mapping available.

## LL-033 – Load the shared Engine before dependent tools (2026-12-16)

The user's Modeling 18.1 setup uses one H871-TOOL root path in `sd_customize`. Load the Engine first, configure its CSV path from that root, then load the consumer. Consumer preconditions must validate/reload and fail closed; do not fall back to hardcoded catalogs. Retain the current Engine filename until the local LOAD path is updated and tested.


## LL-034 – Refresh consumer tables from the shared Central Database (2026-12-16)

**Observed / confirmed:** The user tested PMC V1.2 in Creo Elements/Direct Modeling 18.1 and confirmed that the Mass Calculator table updates according to the shared Central Database CSV.

**Reusable rule:** A consumer tool must obtain its Process/Material catalog and generated active Process–Material combinations from the shared Central Database Engine, not maintain a second hardcoded master list. Before a user-facing calculation or table refresh, validate/reload the configured CSV through the shared Engine and stop safely if the shared database is invalid. The table shown by the consumer must reflect the currently accepted shared database state, not stale copied catalog data.

**Data ownership boundary:** Shared classification and approved physical-density metadata belong to the Central Database. PMC Other/manual mass remains a separate user data store and is combined with CAD-calculated mass only at the Assembly-total layer.

**Evidence boundary:** PMC V1.2 table synchronization is user-confirmed for the tested installation. Do not infer that every CSV edit, invalid-file recovery path, or all material/Assembly cases have been exercised. Test controlled changes on a disposable CSV copy; never alter the production master merely to test refresh behavior.


## LL-035 – Make CAD Density API scaling configurable in every consumer (2026-12-19)

**Context:** Part Filter and Mass Calculator both read Density Instance and Density Base through the Creo Elements/Direct API. The numeric values returned by the API can differ from the values displayed in Part Properties depending on the workstation's unit/API behavior.

**Reusable rule:** Every H871 tool that reads CAD Density Instance/Base must expose one clearly named, easy-to-edit positive numeric multiplier near the top of its source/configuration section. Use `1000.0` when the API returns values scaled by 1000 relative to Part Properties; use `1.0` when the API returns the displayed values directly. Apply the same factor consistently to both Density Instance and Density Base.

**Strict scope boundary:** This multiplier is only for acquiring/normalizing CAD Density classification codes. It must not be applied to Geometry Volume, physical material density (kg/m³), mass values, or the mass calculation formula. Do not confuse CAD Density codes with physical density.

**Implementation reference:** Part Filter uses `*h871-pf-v03-density-api-multiplier*`; Mass Calculator V1.3 uses `*h871-pmc-s04-density-api-multiplier*`. Keep each tool's variable local and explicit; do not introduce hidden coupling between tools. Default to the verified workstation value and document how to switch it.

**Validation:** After changing the factor, reload the LISP and test a known Part whose Part Properties Density Instance/Base values are known. Confirm both values normalize to the expected exact Process–Material pair. Static inspection alone does not prove workstation API scaling.



## LL-036 – Enforce unique Quick Command keys and separate suggestions from execution (2026-12-19)

**Observed in Quick Command Core V0.1:** registration replaced entries by command name only. It did not reject alias-to-alias, alias-to-name, or duplicate aliases. Exact lookup returned the first match, making dispatch dependent on registry order.

**Rule:** Every command name and alias must be globally unique. Validate the complete candidate entry before changing the registry. Prefix search is for suggestions only; execution requires an exact registered name or alias and explicit user selection.

**Action boundary:** Keep action types explicit. Do not assume a Lisp function symbol, PTC Modeling Action Routine and PTC User Defined Command share one dispatch mechanism. V0.2 supports only registered Lisp-function actions. Add other action types only after their exact Modeling 18.1 dispatch path is verified.

**Compatibility rule:** Do not rely on generic Common Lisp error handlers or undocumented UI/keyboard APIs without target-runtime proof. In particular, do not add HANDLER-CASE as an error wrapper unless verified in the embedded Modeling 18.1 Lisp. Preserve native host error propagation rather than hiding errors.

**Evidence boundary:** V0.2 source and plan are committed; Modeling 18.1 load and functional acceptance remain pending.


## LL-037 – A DEFUN is not a public Modeling command (2026-12-21)

**Observed during Quick Command V0.2 review:** The core defined `DEFUN` functions but had no `SD-DEFDIALOG`, verified User Defined Command registration, or other public Modeling command wrapper. Loading the file could define functions without creating a command that the user can invoke by its name in the Modeling User Input Line.

**Reusable rule:** Separate three layers:
1. Lisp function definition (`DEFUN`).
2. Public Modeling command registration (for example, a target-version-tested `SD-DEFDIALOG`).
3. Customize / Ribbon command registration and placement.

Do not assume one layer automatically creates the next. The accepted Part Filter, Central Database and Export sources provide working command/dialog patterns. The user's Ribbon workflow also confirms that Customize command registration is a separate step and does not automatically LOAD the Lisp source.

**Invocation rule:** The user's established User Input Line workflow invokes public Modeling command names. Do not instruct the user to enter arbitrary Lisp forms there unless a Lisp REPL is explicitly established in that environment.

**Implementation:** Quick Command V0.2 now includes `SD-DEFDIALOG 'h871_quick_command`, invoked as `H871_QUICK_COMMAND`, with a string query field and OK action. Its own Modeling 18.1 runtime test is still pending.

## LL-038 – Use native Modeling UI feedback for user-facing results (2026-12-21)

**Observed across H871 tools:** Part Filter, Central Database, Mass Calculator and Export use `SD-DISPLAY-MESSAGE` / `SD-DISPLAY-ERROR` to present results and failures. `FORMAT T` is used in some source diagnostics, but it is not a dependable replacement for a visible Modeling message/dialog.

**Rule:** User-facing command feedback must use a verified Modeling UI API. Keep console/trace output for diagnostics, not as the only indication that a command ran. Do not treat a non-NIL return, trace line, or load banner as proof that the user-facing workflow succeeded.

**Evidence boundary:** These UI APIs are present in multiple H871 sources and have been used in user-confirmed Modeling 18.1 workflows. A newly added dialog still needs its own runtime test.

## LL-039 – Keep public command, dialog, engine and Ribbon registration separate (2026-12-21)

**Cross-tool evidence:** H871 tools define public commands with `SD-DEFDIALOG`; the Ribbon package then registers the command name through Modeling Customize / Commands and separately places it on the Ribbon. The source LOAD step is still required in the current confirmed deployment workflow.

**Rule:** Keep business logic in callable Lisp functions, expose a narrow public Modeling command/dialog wrapper, then register that command in Customize / Ribbon if required. Do not duplicate tool logic inside Ribbon definitions and do not assume Ribbon registration loads the source automatically.

**Evidence boundary:** The Part Filter Ribbon workflow is user-confirmed in Modeling 18.1. Quick Command's new wrapper remains pending its own runtime test.
