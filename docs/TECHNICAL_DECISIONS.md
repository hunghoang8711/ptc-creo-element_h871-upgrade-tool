# Technical Decisions

Active decisions that constrain implementation. Superseded experiments are recorded in `DEVELOPMENT_LOG.md` and `LESSONS_LEARNED.md`.

## TD-001 – Target platform
- **Date:** 2026-11-13
- **Decision:** Target PTC Creo Elements/Direct Modeling 18.1.
- **Rule:** Do not assume Creo Parametric APIs or later Elements/Direct APIs are compatible. Verify function existence, signatures, object types and UI behavior in 18.1.

## TD-002 – Density filter is an exact pair
- **Date:** 2026-11-13; clarified 2026-11-14
- **Decision:** Match Density Instance and Density Base exactly; both conditions must be true (AND).
- **Retrieval:** `sd-inq-part-density :instance` and `sd-inq-part-density :contents`.
- **Normalization:** Current source divides returned API values by 1000.
- **Evidence:** Tested UI 1/304 ↔ API 1000/304000; UI 2/400 ↔ API 2000/400000.
- **Rule:** Do not generalize this conversion to other properties.

## TD-003 – Preserve native Graphical Browser selection and Apply
- **Date:** 2026-11-14
- **Decision:** Preserve standalone Graphical Browser, native row selection, Select All and native Apply hand-off.
- **User-confirmed:** Rows display, individual rows can be selected, Select All works and Apply transfers selected Parts to Modeling selection.
- **Rule:** Do not replace native Apply with a custom callback that reopens the browser. Do not revive the failed host-shell/browser-reparenting architecture.

## TD-004 – Separate filter engine from presentation
- **Date:** 2026-11-13
- **Decision:** Keep property acquisition/predicate evaluation separate from result presentation so future UI work does not rewrite the verified filter logic.

## TD-005 – Explicit verification evidence
- **Date:** 2026-11-13
- **Decision:** Static review, API documentation review, loading, functional test and regression test are separate evidence levels.
- **Rule:** Later-release documentation is not proof of Modeling 18.1 compatibility.

## TD-006 – Documentation accompanies meaningful changes
- **Date:** 2026-11-13
- **Decision:** Update project context and relevant knowledge/decision/issue/lesson/log records when meaningful discoveries or implementation changes are made.

## TD-007 – ver-02 user convention mappings
- **Date:** 2026-11-14
- **Decision:** ver-02 maps fixed Machining Process and Material labels to the existing Density Instance/Base inputs; it does not retrieve actual Material metadata.
- **Machining Process → Density Instance:** CNC=1, KH=2, CG=3, COVER=4.
- **Material → Density Base:** A6061=6061, SUS201=201, SUS304=304, SS400=400, POM=10, Bakelit=20, MC=30, MIKA=40, PU=50.
- **UI:** Numeric `:range` values with human-readable `:label`; display-only code fields synchronized by `:after-input`.
- **Default:** CNC + SUS304 (1/304).
- **Rule:** Treat mappings as the user's convention, not actual Material-property retrieval.

## TD-008 – ver-03 is one Results window with internal tabs
- **Date:** 2026-11-14; corrected and confirmed 2026-11-15
- **Decision:** One separate Results Browser window contains multiple horizontal pages/tabs. Tabs are internal to that window, not separate Graphical Browsers and not Creo Browser Bar tabs.
- **Identity:** One unique Density Instance + Density Base pair maps to one tab; caption uses mapped Material-Process labels.
- **Refresh:** Repeating a pair refreshes its existing page; a different pair adds a page.
- **Isolation:** Each page retains its own results and selection state where feasible; Apply operates only on the active page.
- **No-match:** A no-match search does not silently erase existing valid tabs.
- **Rule:** Do not implement as multiple Graphical Browser instances. The prior multi-browser ver-03 experiment is superseded.

## TD-009 – Single shared main branch and version folders
- **Date:** 2026-11-15
- **Decision:** Use `main` as the shared development and knowledge branch. Do not create branches for each LISP version.
- **Versioning:** Keep ver-01, ver-02, ver-03 etc. in separate source folders. Preserve user-confirmed versions; create a new version for architectural changes.
- **Knowledge:** Consolidate requirements, technical findings, lessons, troubleshooting and reusable skills into shared docs on main so new chats/tools can bootstrap from one source.

## TD-010 – ver-03 UICT prototype and Apply boundary
- **Date:** 2026-11-16
- **Decision:** Prototype the internal-tab UI using one UICT Dialog Shell, one horizontal Tab Control and per-page List Controls; do not create one Graphical Browser per search or dock separate windows in Creo Browser Bar.
- **Implemented behavior:** One page per exact Density pair, same-pair refresh, new-pair page creation, page-local row selection, Select All/Clear Selection and no-match preservation.
- **Compatibility rule:** UICT references currently reviewed are PTC 20.7/20.8 documentation. Modeling 18.1 compatibility is unverified until the user loads and tests the source in 18.1.
- **Apply rule:** Do not wire Apply until a Modeling 18.1 method is demonstrated to transfer only the selected real Part objects from the active page into Modeling selection. Preserve ver-01/ver-02 native Apply as the production baseline.



## TD-011 – Keep multi-page results and native Apply in one Graphical Browser (diagnostic stage)

- Date: 2026-11-16
- Decision: Do not copy UICT Display Table selection into a hidden Graphical Browser. Keep the visible Results rows, selected BrowserNodes and native Apply button in one Graphical Browser instance, as proven in ver-02.
- Candidate: Represent each Density pair as a page root in one Browser Tree. Use the selected page root to populate the one Browser table. Save/restore selection paths per page when switching roots.
- Navigation prototype: Previous/Next toolbar buttons and a dynamic Results Pages popup submenu. This is not yet the required horizontal tab strip; it is intended to validate the single-Browser Apply architecture first.
- Apply: Keep :okButtonLabel "Apply" and do not override :okButtonAction; use the native Graphical Browser default.
- Scope: Diagnostic only. Do not change the ver-03 production source, collector, Density mappings, normalization, or ver-02 baseline until runtime tests prove the candidate.


## TD-012 – Persistent two-way navigation between UICT and native Results Browser (diagnostic stage)

- Date: 2026-11-16
- Decision: Keep one visible Results window at a time. Close Results returns to the existing ver-03 UICT shell; a persistent `Open Native Results` button in that shell reopens the native Browser using the latest UICT page state.
- Implementation: ver-04 installs the uniquely named button in the existing ver-03 grid and routes it to the diagnostic rebuild function. The Browser is rebuilt rather than merely shown, so searches made in UICT after returning are captured.
- Scope: diagnostic only; this does not yet implement horizontal tabs inside the native Browser. Verify UICT control placement, callback and repeat open/close in Modeling 18.1 before adopting this as final UI.

## TD-013 – One self-contained Results Browser owns pages and native Apply (2026-11-16)

**Decision:** The final Part Filter architecture must use exactly one standalone Results Graphical Browser for all Density-pair pages. Search results, active page, BrowserNode selection and native Apply must belong to that same Browser instance.

**Implementation candidate:** `src/part-filter/ver-05/H871_PART_FILTER_VER_05.lsp`.

**Preserved:** ver-02 recursive collector, numeric Density Instance/Base pair matching, /1000 normalization, user mappings, native default Apply (no :okButtonAction override); ver-03 page semantics (one page per pair, same-pair refresh, no-match preservation, page-local selection paths).

**Rejected as product direction:** UICT Results + hidden Browser bridge, two visible Results windows, Open Native Results launcher, Close-to-UICT return workflow, and custom Apply callback.

**Current navigation:** Previous/Next and a Results Pages popup in the one Browser. Horizontal tab-strip UI is not yet implemented because available Graphical Browser documentation does not establish a native horizontal internal-tab API. Do not confuse Browser Bar docking tabs with internal result pages.

**Validation:** ver-05 is static-checked only. No runtime success is claimed. User must test in Modeling 18.1 on a disposable model copy.

### TD-013 implementation refinement – Graphical Browser modeMenu

ver-05 now constructs one dynamic `:modeMenu` entry per stored Density-pair page. The mode menu is intended to appear as a horizontal page-button strip within the one Results Browser, with the current page set via `:modeMenuInitialButton`. This is not Browser Bar docking. Detailed PTC documentation for these parameters is later-release evidence only; Modeling 18.1 compatibility is pending runtime testing. The same Browser Tree/table and native Apply architecture remain unchanged.



## TD-014 – Enforce one active table root per ver-05 page (2026-11-16)

Decision: At all times, the single Results Browser must have exactly one active table root: the currently selected Density-pair page.

Reason: Graphical Browser table roots are additive unless cleared. A page switch that merely calls :change-table-root can leave prior roots active, mixing result rows and breaking active-page-only selection/Apply.

Implementation: ver-05 page activation now buffers display, clears selected objects and all table roots, sets the new page root, resumes display, and logs :number-of-table-roots. This preserves the same visible Browser as the native selection/Apply context.

Evidence boundary: PTC 20.6 documentation supports the command sequence; Modeling 18.1 runtime confirmation is pending. This correction does not establish that the horizontal :modeMenu renders or that native Apply works in the new multi-page tree.


### TD-013 clarification – page caption order

All Part Filter multi-page captions use PROCESS-MATERIAL order, e.g. CNC-SUS304 and CG-SS400. This is presentation only; search continues to use numeric Density Instance + Density Base. ver-05 has been corrected to match ver-03.



## TD – Main branch and experimental source retention policy (2026-11-17)

- `main` is the only canonical working branch for current source and engineering knowledge.
- Preserve ver-02 and ver-03 source references unchanged; keep the native Browser ver-03 rebuild in a clearly separate folder from the UICT ver-03 reference.
- Executable LISP tests and diagnostics belong under `src/`; written test procedures belong under `tests/`.
- Rejected ver-04/ver-05/ver-06/ver-07 code is not retained as current source. Preserve the lessons in `docs/PART_FILTER_EXPERIMENT_HISTORY.md`; Git history remains available.


## TD-011 – H871 native Ribbon integration, phased

- **Date:** 2026-11-18
- **Decision:** Expose existing H871 Lisp tools through native Creo Elements/Direct Modeling user-defined Available Commands and Ribbon customization. Do not rewrite the Part Filter core or create an external executable for the first phase.
- **First command:** Application `SolidDesigner`, Group `H871`, Command `H871 Part Filter - All Pages`, action string `H871_PART_FILTER_VER_03`.
- **Icon:** Custom 32×32 BMP named `H871/part_filter`, installed under the user's Modeling customization directory at `bitmaps/bmp/commands/H871/part_filter.bmp`.
- **Rollout:** First prove manual core LOAD + command dispatch + custom icon + user-defined Ribbon placement in Modeling 18.1. Only after confirmation should automatic startup loading and multi-workstation installation be added.
- **Safety:** Never overwrite factory customization files or an existing `user_avail_cmds.cmd`; use Modeling's Customize UI or back up and merge any existing user command file.
- **Evidence boundary:** PTC documentation confirms the general mechanism in later releases and Fluent UI was introduced in 18.0. Exact 18.1 command registration/icon behavior remains pending user runtime test.


### TD-011 runtime verification update – 2026-11-18

**User-confirmed on the target Modeling 18.1 installation:**
- The H871 command was saved through Customize / Commands.
- It appears in the custom command group `H871-TOOL`.
- A custom Ribbon group/tool was created and the H871 button was placed on it.
- Clicking the Ribbon button successfully opens the existing Part Filter dialog.

**Updated evidence boundary:** Available Command registration, custom command grouping, Ribbon placement and command dispatch are no longer pending; they are user-confirmed runtime behavior in Modeling 18.1.

**Still outside this phase:** The core Lisp source must be loaded in the current session before the button is clicked. Automatic startup loading, portable multi-workstation deployment and regression of every Part Filter cross-page action are separate tasks.


## TD-015 – Mass Calculator separates CAD mapping from physical mass data (2026-12-03)

- Target is Creo Elements/Direct Modeling 18.1.
- Automatic calculation is permitted only for an exact valid Density Instance + Density Base Process–Material pair.
- The CAD Density ×1000 normalization is limited to Density codes; Volume remains mm³ and must not receive that multiplier.
- Physical density is an independent editable database in kg/m³. NIL / UNAPPROVED values are not valid calculation inputs.
- Standard components, imported STEP Parts and unmapped Parts are entered manually in Other; no material inference is allowed.
- Final total may include both mapped CAD mass and Other row totals, but any excluded CAD occurrence keeps overall status INCOMPLETE.
- Preserve occurrence counting, hidden-Part inclusion, no deduplication and no viewport drawlist filter.
- Stage 04 is user-confirmed runtime PASS for traversal/reporting on the tested Assembly. Non-zero mass calculation awaits approved physical density data.


## TD-016 – Configurable workstation scale for CAD Density API values (2026-12-19)

- **Decision:** Every H871 tool that reads CAD Density Instance and/or Density Base from Creo Elements/Direct must expose an easy-to-edit positive numeric API multiplier near the top of the relevant source/configuration section.
- **Values:** Use `1000.0` when the API returns values 1000× the Part Properties display values; use `1.0` when API values directly match the display values.
- **Application:** Apply consistently to both Density Instance and Density Base before matching the Process–Material classification pair.
- **Scope:** This is API acquisition/normalization only. Never apply it to Geometry Volume, physical material density in kg/m³, calculated mass, or the mass formula.
- **References:** Part Filter variable `*h871-pf-v03-density-api-multiplier*`; Mass Calculator V1.3 variable `*h871-pmc-s04-density-api-multiplier*`.
- **Deployment:** Keep each tool independently configurable. When changing workstation or unit/API behavior, edit the single multiplier line, reload the LISP and verify against a known Part Properties pair in Modeling 18.1.
- **Rationale:** Prevent machine-specific API scaling from being hardcoded invisibly or mistaken for physical-unit conversion.



## TD-017 – H871 Quick Command native-first architecture and guarded Core V0.2 (2026-12-19)

- Preserve Core V0.1 unchanged as the initial baseline.
- Core V0.2 enforces globally unique command names and aliases, rejects empty/duplicate aliases, validates a replacement before registry mutation, and requires exact lookup before execution.
- V0.2 supports only registered Lisp-function actions. PTC UDC and Modeling Action Routine dispatch must not be guessed or routed through arbitrary EVAL.
- Category, dependency and status are metadata; dependency auto-loading is not implemented.
- Prefer PTC Available Commands / UDC, keyboard accelerators and Dialog Generator for launcher integration, but verify exact APIs and behavior in Modeling 18.1 before use.
- Do not implement Windows global hooks, mouse interception or a separate popup process in the initial product.
- Ctrl + Space remains a proposed shortcut, not a confirmed free accelerator.
- Fixed-position compact dialog is the first UI target; cursor-following positioning is deferred until a supported 18.1 API is proven.
- Runtime acceptance is pending. Static checks and later-release documentation do not establish Modeling 18.1 compatibility.


## TD-018 – Quick Command public Modeling command wrapper (2026-12-21)

- A Lisp `DEFUN` does not by itself register a public command in the Modeling User Input Line.
- Use a narrow `SD-DEFDIALOG` wrapper around the internal engine, following the source patterns already present in accepted H871 tools.
- Keep the command engine, public dialog wrapper, and Customize/Ribbon registration as separate layers.
- Use `SD-DISPLAY-MESSAGE` / `SD-DISPLAY-ERROR` for visible feedback.
- Do not treat the User Input Line as a Lisp REPL; invoke the public command name.
- Quick Command V0.2 now exposes `H871_QUICK_COMMAND`; this is source-level implementation only until Modeling 18.1 runtime testing passes.
