# Bản đồ module / thư mục (18.1 `sd_customize`)

Cột "Liên quan tool" gợi ý hướng phát triển. Chi tiết từng file: `FILE_INVENTORY.csv`. Tra lệnh: `COMMAND_CATALOG.csv`.

## 1. Lõi Modeling (thư mục gốc)
| File | Chức năng |
|---|---|
| `sd_avail_cmds.cmd` (287 KB, ~961 lệnh) | Kho lệnh chính: application `All` (Filing, Edit, View 82 lệnh, Select, Window, Settings, Miscellaneous 44 — gồm các lệnh chuyển application) và `SolidDesigner` (48 group: Measure 104, ModelManager 62, Create 2D 51, Modify 3D 43, Part and Assy 38, Modify 2D 38, Filing 34, Workplane 32, Construction 29, Settings 28, Select 26, Surfacing 26, Process Info 25, 3D Curve 25, Show 23, Machine 21...) |
| `sd_menubar.mub` | Menu bar Modeling (revision 18.0) |
| `sd_t11_standard.tlb … sd_t18_edrawings.tlb`, `sd_l11/l12/l13_*.tlb`, `sd_x_*.tlb` | Toolbar: `t*`=toolbar chuẩn (Standard, Utility, View, Measure, Show, eDrawings), `l*`=toolbar dock bên trái (`:docking :left`; Misc, 2D geometry, Adviser), `x_*`=menu Main Tasks (`sd_x_maintask.tlb` 12 KB: Workplane, Part, …) |
| `sd_vp_rmb.pum`, `sd_vp_srmb.pum`, `sd_command_specific.pum` | Chuột phải trong viewport / Shift+chuột phải / theo lệnh đang chạy |
| `sd_presel_{part,assembly,face,edge,edge_2d,wp,docuplane,3d_anno,custom_feature}.pum` | Menu chuột phải **theo loại đối tượng đang preselect** |
| `sd_cmt_contents.lsp` | Command Mini Toolbar sau khi chọn (kịch bản `:faces :edge :wp …`) |
| `sd_shortcuts.acc`, `all_shortcuts.acc` | Phím tắt + viết tắt lệnh (`F4` = "3D Hidden On/Off"…) |
| `all_mouse_defs.lsp` | Hàm gán nút/tổ hợp chuột (package `mei`; **tên hàm không được đổi**, một số tổ hợp bị hệ thống chiếm) |
| `sd_browser_views.lsp`, `sd_browser_search_and_filter.lsp` | Structure Browser: view, cột, filter, search có sẵn. Cột mặc định cho "parcel-gbrowser": `:instance-name :contents-name :shared :clip-flag :modified :modifiable :path-name`; filter/search nhận `:criteria` với `:operation :EQUALS/:GREATER-THAN…`, `:match :all/:any`. **Liên quan Part Filter.** |
| `all_modules.dat` | Module licensed/tùy chọn: `("TÊN" :label :act-fun :deact-fun :init :early/:late/:none :special)`; trang `(:page "Modules")`, nhóm "Included" |
| `all_load_save_file_types.dat` | Thứ tự kiểu file (`:drawing :package :soliddesigner :session :frame :sketch …`) |
| `sd_lights.lsp` | Mô hình 4 đèn thay 8 đèn |
| `palettes/standard.pal`, `VpBackgrounds/*.bmp` | Bảng màu chuẩn, 9 nền viewport |
| `tips.txt` | 107 dòng tip khởi động |

## 2. Annotation = bản vẽ 2D (`ANNOTATION/`, 436 KB)
| File | Chức năng |
|---|---|
| `am_avail_cmds.cmd` (115 KB, 364 lệnh) | Kho lệnh: Drawing 19, **View 2D 39**, Dimension 23, Geometry 40, Viewport 49, ModelManager 29, Filing 18, C-Geometry 18, Text 16, Database 14, Bom 12, Sketch 10, Symbol 8, Hatch 5, Picture 6, OLE 5, Plot 2... |
| `am_customize` (445 dòng) | **Trung tâm cấu hình bản vẽ**: đơn vị mm/deg; đăng ký khung (`docu-register-frame`, ví dụ comment); kích thước khung chuẩn A–E/A0–A4 (`docu-register-migr-frame-standard-sizes`); **text reference** (`docu-register-tr-group/-type`: `SHEET_NO`, `SHEET_SCALE`, `SHEETS`, `DRAWING_NO` lấy giá trị từ hàm Lisp); sự kiện `*DOCU-CHANGE-SHEET-DATA-EVENT*`; owner chung; font khi export; **view profile** theo số part (Single Part 1; Small 2–99; Medium 100–500; Large ≥501; + PhotoRealistic, ShadedOnly, ShadedGeometry, NC); **view exception profile** (Section, Detail, Broken, Isometric Small, Isometric Large ≥10 part) |
| `am_wm_customize`, `am_mm_customize` | Liên kết WorkManager/Model Manager: đăng ký frame, nạp macro BOM `wmam_bom.m` bằng `oli:sd-execute-annotator-command` |
| `am_plot_customize` | Plotter (nay chỉnh qua Settings browser) |
| `am_menubar.mub`, `am_t1*.tlb`, `am_x_*.tlb`, `am_l1*.tlb`, `am_vp_*.pum`, `am_presel_*.pum` (cutaway/detail border, dimension, geometry, hatch, ole, picture, refline, secline, sketch, symbol, text, view), `am_aux_vp_rmb.pum`, `am_command_specific.pum`, `am_cmt_contents.lsp`, `am_shortcuts.acc`, `am_lights.lsp` | Giao diện Annotation (tương tự lõi Modeling) |
| `dmbom{c,f,h}_{custom,din,iso}[_sql].mi` (18) | **Mẫu bảng BOM** (c=component row, f=flag/position, h=head row; DIN/ISO/custom; `_sql` = dùng DB). Nội dung là danh sách cột `TC41:1…` |
| `comm_patch.m/.mac` | Macro ME10 vá giao tiếp WorkManager↔SD 8.0 (hai file giống hệt) |
**Liên quan tool:** bản vẽ tự động, khung/title block, BOM, đánh số bản vẽ (`docs/../src/auto-drawing`).

## 3. 3D Documentation (`3D_DOCUMENTATION/`, `DESIGNINFO/`)
`d3d_avail_cmds.cmd` (66 lệnh: Distance/Angle/Coord Dim `doc3d_create_*`…; lệnh 3D Note nằm ở nhóm `3D Documentation` của `sd_avail_cmds.cmd`), `d3d_customize` (đơn vị, kiểu ghi chú/dung sai), `d3d_cmt_contents.lsp`, `d3d_l11_main.tlb`; `DESIGNINFO/dif_customize` đăng ký category cho 3D text (`doc3d:register-doc3d-text-category`: Inspection, Mfg…). **Liên quan:** kích thước/ghi chú trực tiếp trên model 3D (PMI), thay thế một phần dimension 2D.

## 4. Model Manager / PDM / Windchill
| Thư mục | Chức năng |
|---|---|
| `ModelManager/` | `mm_customize` (nhãn trạng thái refresh, auto-refresh, ví dụ thêm cột UDA), `mm_customize_2d` (ví dụ pen size 0), `mm_browser_views.lsp`, `mm_browser_search_and_filter.lsp` |
| `PEWMSD/` | WorkManager Desktop: `wm_customize` (scan level, thumbnail), `wm_customize_2D`, profile giao diện `wm_{advanced,designer,expert,expert_classic}_profile`, `wm_browser_views.lsp` |
| `UWGM/` | Windchill: `uwgm_customize` (thuộc tính xuất ProductView), `uwgm_customize_2d` (frame "WGM A4…A0" = `FRAME A4.mi`…), `uwgm_browser_views.lsp` |
**Liên quan:** quản lý attribute/UDA, cột trong browser, tích hợp PDM (nếu công ty dùng).

## 5. Advisor / module chuyên dụng
| Thư mục | Chức năng | Ghi chú |
|---|---|---|
| `SheetAdvisor/` | Sheet metal: `sha_avail_cmds` 39 lệnh; `sha_customize`; `sha_costmodel.lsp` (hàm `sha-cost-model` gọi khi bấm Cost Estimation); `sha_demoshop*.lsp`, `sha_shopstable.lsp` (dữ liệu xưởng mẫu, 145 KB); `punch_fncs/`, `stamp_fncs/` (hàm tạo dụng cụ punch/stamp tham số, dùng nhiều `sd-vec-*`) | **Kho ví dụ code Lisp có thật** (tạo hình, vector) |
| `MoldDesignAdvisor/` | `md_*_fncs` (rib, gusset, screw/simple/solid boss), `md_customize`, 39 lệnh, 2 `.pkg` | Ví dụ hàm hình học tham số |
| `MoldBaseAdvisor/` | `mb_customize` (230 KB, ~755 `register-user-component`), `mb_catalog`, 47 lệnh, `estimate*.data`, 825 `.pkg` | Bỏ qua phần `.pkg` |
| `MachiningAdvisor/` | `ma_customize`, 28 lệnh | |
| `DesignAdvisor/` | FEA: `da_avail_cmds` 72 lệnh, `da_config`, `da_server_config` (solver từ xa) | |
| `DesignSimp/` | Simplification: 9 lệnh; `ds_customize` mặc định `simplify::sfy-set-default-parameter` (REMOVE-PARTS, BLEND…, đều đang comment) | Đơn giản hóa model |
| `INSPECTION/`, `Granite/`, `sdpcb/`, `SOLIDLIB/`, `AdvAssembly_Parametrics/` | Inspection 9 lệnh; Creo Simulate/Pro/TOOLMAKER 5; PCB 46; Solid Library (`sl_customize`, `sl_config.template` catalog root); Assembly+Parametrics 58 lệnh (`rel_*`) + Animation (`ani_customize`) | |

## 6. Giao tiếp file & khác
`STEP/*.scfg` (14 cấu hình STEP theo nguồn: alias, autocad, cadds5, catia_deb, catia_ibm, euclid, i_deas, i_ems, isodraw, pro_e, solidworks, syrko, unigraph + `startup`; sinh tự động), `hrdump/hrd_customize` (HR-Dump: thư mục tạm ≥200 MB, hậu xử lý).
