# Stage 07 – Physical Density Reference Review

Date: 2026-12-05  
Status: Partial project approval – four common metals approved by user instruction on 2026-12-05; remaining five remain research candidates only

## Purpose and approval rule

The Mass Calculator needs physical density in kg/m³. These values are separate from the CAD Density Instance/Base mapping codes. This register gathers traceable candidate data for the nine material labels in the current database.

**Do not copy these candidates into the live database automatically.** The same short material label can cover multiple grades, fillers, reinforcement types, or product forms. The user must confirm the actual stock/material grade or approve a value before the corresponding record is set to a positive density with `:source "REFERENCE"` or `:source "USER"`. Until then keep `:density-kg-m3 nil` and `:source "UNAPPROVED"`.

Conversion: 1 g/cm³ = 1,000 kg/m³.

## Candidate reference matrix

| Database material | Candidate data found | Candidate kg/m³ | Applicability / caution | Source |
|---|---:|---:|---|---|
| A6061 | 2.70 g/cm³ nominal; another aerospace supplier table gives 2.71 g/cm³ | 2,700–2,710 | 6061 nominal value varies slightly by reference/rounding. Select one project convention or the material certificate. | Aluminum Association Teal Sheets lists 6061 at 2.70; Daedong lists A6061 at 2.70; thyssenkrupp lists 6061 at 2.71. |
| SUS201 | 7.93 g/cm³ group value | 7,930 | Yamco groups SUS201 and SUS304 in the austenitic 0.793 specific-gravity group. This is a grouped reference, not a SUS201-specific mill certificate. Confirm the exact JIS grade/product form. | Yamco specific-gravity table. |
| SUS304 | 7.93 g/cm³ | 7,930 | Directly stated for SUS304 by stainless material supplier and Nippon Steel's NAR-304 (SUS304) table. | Inoue Stainless; Nippon Steel. |
| SS400 | 7.85 g/cm³ | 7,850 | Common nominal steel density used for SS400. For high-accuracy work, use actual material/stock specification where available. | Japan Society of Mechanical Engineers paper gives SS400 mass density 7.85 × 10⁻⁹ t/mm³; other steel data references state 7.85 g/cm³. |
| POM | POM-C 1.41; POM-H 1.43 g/cm³ | 1,410–1,430 | Grade distinction matters. Mitsubishi Chemical lists both values for unfilled standard acetal shapes. Identify whether the shop material is POM-C or POM-H. | Mitsubishi Chemical Advanced Materials, POM properties (ISO 1183-1). |
| Bakelit | Cotton phenolic laminate F-2: specified 1.3–1.4, observed 1.37 g/cm³; other phenolic cotton sheet grades list 1.3–1.45 | 1,300–1,450 | Not a universal Bakelite value. Paper phenolic, cotton phenolic, fabric grade, and resin content affect density. The F-2 observed value is 1,370 kg/m³ for that specific product only. | Cammthane Bakelite F2 product information; Qingdao Xincere 3025 phenolic cotton laminate. |
| MC | MC Nylon datasheet: 1.15 g/cm³ | 1,150 | Reference is a specific MC Nylon product datasheet. Confirm the actual cast nylon grade, fillers, and supplier. A second technical reference gives 1.16 g/cm³. | Energetic Industry MC Nylon properties datasheet (ISO 1183); MAKERZ MC Nylon material database. |
| MIKA | Mica sheet with silicone binder: 2.2–2.3 g/cm³; other mica sheet products: 1.7–2.35; mineral muscovite: 2.6–3.2 | 1,700–3,200 depending on what “MIKA” means | **Do not choose one value yet.** Mica mineral, mica paper/laminate with binder, and rigid mica plate are different products. Identify the actual sheet/grade and supplier. | M&P Mica Sheets; TOPE Muscovite Mica Sheets; Labtech V-1 muscovite data. |
| PU | Specific cast PU systems found at 1.04–1.13 g/cm³; SKF ECOPUR LD TPU 95A lists 1.19 ± 0.01 g/cm³ | 1,040–1,200 for these examples | **Not a generic PU density.** Polyurethane ranges widely by chemistry, hardness, fillers, and whether it is cast resin or TPU. Use exact supplier/grade TDS. | WEICON Urethan 60; ISO-PUR K7065; SKF ECOPUR LD datasheet. |

## Source links

### Metals
- Aluminum Association, *International Alloy Designations / Teal Sheets*, nominal density table: https://www.aluminum.org/sites/default/files/2026-01/Teal%20Sheets%20December%202025.pdf
- Daedong Metal, A6061 physical properties: https://www.ddmt.co.kr/alspec?lang=en
- thyssenkrupp Aerospace, common aluminum alloy densities: https://www.thyssenkrupp-aerospace.com/en/materials/warehousing/aluminium
- Yamco, specific gravity of stainless steels (SUS201 and SUS304 grouped): https://steel.yamco.co.jp/en/guide/specific_gravity/
- Inoue, stainless material table (SUS304 7.93): https://www.kk-inoue.co.jp/en/material_stainless-en/
- Nippon Steel, stainless shape physical properties (NAR-304 / SUS304): https://www.nipponsteel.com/en/product/stainless/steel_shape/
- Japan Society of Mechanical Engineers, 2025 paper with SS400 mass density: https://www.jstage.jst.go.jp/article/mej/12/4/12_24-00450/_pdf/-char/en

### Engineering plastics and laminates
- Mitsubishi Chemical Advanced Materials, POM density by grade: https://www.mcam.com/en/products/pom
- Cammthane, Bakelite F2 cotton phenolic laminate product information: https://www.cammthane.com.au/assets/Cammthane/Brochures/Phenolics/b73daeb0f9/Bakelite-F2-Product-Information-Rev1-12-7-19.pdf
- Qingdao Xincere, phenolic cotton laminated sheet 3025: https://www.xincere.com/bakelite/7775.html
- Energetic Industry, MC Nylon properties datasheet: https://www.energetic-industry.com/?a=down&m=common&name=5d26d4e59c8d1.pdf
- MAKERZ, MC Nylon material database: https://www.makerz.co.jp/material_database/materials/mc.html
- M&P Sheets, muscovite/phlogopite mica sheets: https://monoco.com/wp-content/uploads/2018/04/Mica_Sheets.pdf
- TOPE, Muscovite mica sheet datasheet: https://www.topeintl.com/en/standard/Muscovite-mica-02270101-en.pdf
- Labtech, V-1 muscovite mica properties: https://www.labtech.co.uk/em/mica-sheets

### Polyurethane
- WEICON Urethan 60 casting resin: https://www.ehorst.de/en/2-Komponenten-Polyurethan-Giessharz-0-5-kg-Dose-Haerter-Harz-Weicon-Urethan-60-1278151.html
- ISO-PUR K7065 casting resin: https://iso-elektra.de/produkt/en/iso-pur-k7065/
- SKF ECOPUR LD TPU 95A material datasheet: https://www.skf.com/binaries/pub12/Images/0901d19680373fbf-ECOPUR-LD---material-data-sheet---15216_1-EN_tcm_12-169572.pdf

## User approval required before database edit

The following four cases need exact material identification before a safe nominal value can be selected:
1. SUS201: confirm that the parts are standard SUS201 stock and that the grouped 7,930 kg/m³ reference is acceptable.
2. Bakelit: identify paper phenolic vs cotton/fabric phenolic and, if possible, the grade.
3. MIKA: identify mica mineral vs bonded mica sheet/plate and its grade.
4. PU: identify cast polyurethane vs TPU and the actual hardness/grade or supplier.

POM also needs POM-C vs POM-H confirmation if the distinction is known. For A6061, SUS304, and SS400, the listed nominal values are relatively well-supported but still require project approval.

## Next runtime step

1. Run `H871_PMC_DENSITY_APPROVAL_AUDIT` after loading Stage 04 and Stage 07.
2. Confirm the current database is structurally valid and all nine materials are pending.
3. Approve a subset only after material identification.
4. Edit the database manually, preserving exact code/name and source/reference fields.
5. Run the Stage 07 audit again.
6. Run Stage 06 on the known Assembly and compare the calculated mass against an independent known Part calculation.


## Project approval record – common metals (2026-12-05)

Following the user's instruction to proceed, the first four nominal values are approved as the project's initial physical-density convention and are deployed through Stage 08:
- A6061: **2700 kg/m^3** – Aluminum Association nominal 2.70 g/cm^3. The alternative 2.71 g/cm^3 supplier figure is not selected for this project convention.
- SUS201: **7930 kg/m^3** – JIS G 4310 grouped reference for SUS201/SUS202; this is a nominal group value, not a mill-certificate measurement.
- SUS304: **7930 kg/m^3** – direct supplier reference.
- SS400: **7850 kg/m^3** – JIS G3101 stock catalog reference.

The other five remain unapproved and NIL: POM (C/H grade unknown), Bakelit (paper/cotton/fabric form unknown), MC (exact grade/supplier not confirmed), MIKA (mineral vs bonded sheet unknown), and PU (cast vs TPU/hardness unknown).

Deployment source: `H871_PART_MASS_CALCULATOR_STAGE_08_APPROVE_COMMON_METAL_DENSITIES.lsp`. Static syntax check PASS; Modeling 18.1 runtime pending.