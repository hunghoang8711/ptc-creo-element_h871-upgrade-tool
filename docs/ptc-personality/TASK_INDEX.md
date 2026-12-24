# Chỉ mục theo tác vụ — "muốn làm tool X thì tra ở đâu"

Cách dùng: tìm dòng gần nhất với tác vụ → mở các file/CSV ghi ở cột "Tra ở đâu". `grep -i "từ khóa" COMMAND_CATALOG.csv` để tìm lệnh.
Mọi hàm/lệnh trong bảng là **E2 (thấy trong file)**; cần probe trước khi dùng. Cột "Dự án" trỏ tới tool liên quan trong repo.

## A. Bản vẽ 2D / Annotation
| Tác vụ | Tra ở đâu | Ghi chú | Dự án |
|---|---|---|---|
| Tạo bản vẽ mới, sheet, đổi số/tỉ lệ/khung | `COMMAND_CATALOG.csv` application=Annotation group=Drawing: `am_create_drawing`, `am_sheet_create`, `am_sheet_prop`, `am_drawing_rename :new_name`, `am_current_sheet` | New Drawing có tham số Front/Up Dir trong UI (tài liệu PTC 20.x) | `src/auto-drawing` |
| Tạo view (chuẩn, section, detail, flat, breakout) | group `View 2D`: `am_create_standard_views`, `am_create_section`, `am_create_detail`, `am_create_flat_view`, `am_create_breakout`, `am_view_scale`, `am_view_move`, `am_view_update`, `am_view_add_comp/rem_comp` | chưa biết tham số gọi từ Lisp | auto-drawing |
| Chọn profile view theo số part (Single Part, Small/Medium/Large Assy) | `ANNOTATION/am_customize` (`docu-register-view-profile`, `docu-register-view-exception-profile`) | profile "Single Part" áp dụng cho 1 part | auto-drawing |
| Khung bản vẽ, kích thước giấy chuẩn | `am_customize`: `docu-register-frame`, `docu-register-migr-frame-standard-sizes` (A–E, A0–A4); `UWGM/uwgm_customize_2d` (frame "WGM A4…A0") | frame là file `.mi` | auto-drawing |
| Tự điền trường trong khung (tên, vật liệu, khối lượng, số bản vẽ) | `am_customize`: `docu-register-tr-group/-type` + `docu-update-tr-group`; trường mẫu `SHEET_NO SHEET_SCALE SHEETS DRAWING_NO` | giá trị lấy từ hàm Lisp; chưa thử trường tự định nghĩa | auto-drawing (vật liệu từ database) |
| Tự đánh số bản vẽ khi đổi sheet | sự kiện `*DOCU-CHANGE-SHEET-DATA-EVENT*` + `sd-subscribe-event` trong `am_customize` | | auto-drawing |
| Kích thước 2D | group `Dimension` (23): `am_create_dim_single/chain/coord/radius/diamtr… :pick1`; `Dim Auto Place Settings` (Settings browser) | có cài đặt đặt kích thước tự động — nên thử thủ công trước | auto-drawing Phase 5 |
| BOM trên bản vẽ | group `Bom` (12) + `ANNOTATION/dmbom*.mi` + `am_wm_customize` (macro `wmam_bom.m`) | định dạng `.mi` xem `FILE_FORMATS.md` | |
| In / PDF / eDrawings | group `Plot`, `am_t18_edrawings.tlb`, `sd_t18_edrawings.tlb`; tip: in PDF theo kích thước từng sheet | | |
| Gửi lệnh ME10 vào Annotation | `oli:sd-execute-annotator-command :cmd "..."` (ví dụ `WINDOW ZOOM -2`) | | |
| Chuyển sang Annotation | `cancel_all (oli::sd-switch-application "Annotation")` (group All/Miscellaneous) | | |

## B. Chọn, lọc, duyệt model (Part Filter, Quick Command)
| Tác vụ | Tra ở đâu | Dự án |
|---|---|---|
| Filter/Search/Views của Structure Browser | `sd_browser_search_and_filter.lsp`, `sd_browser_views.lsp` (cột `:instance-name :modified :modifiable :path-name …`, `oli:sd-create-browser-filter`) | `src/part-filter` |
| Thêm cột UDA vào browser | `ModelManager/mm_customize` (ví dụ `sd-create-uda-string-column-definition`), `mm_browser_views.lsp` | |
| Chọn bằng hộp / lệnh Select | group `Select` (All 5, SolidDesigner 26): `Select By 3D Box`, `Select By 2D Box`, `Select By VP Box` | part-filter |
| Menu chuột phải theo đối tượng | `sd_presel_part.pum`, `sd_presel_assembly.pum`, `sd_vp_rmb.pum` | thêm lệnh của dự án vào popup |
| Mini toolbar sau chọn | `sd_cmt_contents.lsp` | |

## C. Đo lường, khối lượng, thuộc tính
| Tác vụ | Tra ở đâu |
|---|---|
| Volume / Mass | group `Measure` (104 lệnh): `Part Volume` (`uic_measure_part_volume`), `Part Mass Properties` / `Assembly Mass Properties` (`get_vol_prop :for_part`), `Face Mass Properties`, `Part Volume (Calc)` |
| Khoảng cách, chu vi, độ dài cạnh | group `Measure` (Dist, Edge Length, Perimeter of Face…) |
| Bounding box | **Không có lệnh đo trực tiếp**; gần nhất `MM Add Bounding Box` (`ndm_add_bounding`, group ModelManager), `Select By 3D Box` — cần probe hàm Lisp (xem `src/auto-drawing/phase0-probe`) |
| Custom feature / Process Info | group `Process Info` (25): `Create Custom Feature`, `Generate Custom Feature Report`, `Highlight Custom Features` |
| Cấu hình (Configuration), Drawlist, Clash | groups `Configuration`(15), `Drawlist`(7), `Clash Analysis`(8): lệnh `cfn_*`, `clash_analysis_*` |
| Element/Feature name | groups `Element Names`(5), `Features`(5) |

## D. Giao diện: lệnh, Ribbon, toolbar, phím tắt
| Tác vụ | Tra ở đâu | Dự án |
|---|---|---|
| Thêm lệnh mới vào danh sách | format `*_avail_cmds.cmd` (`FILE_FORMATS.md`) | `src/quick-command`, `src/h871-ribbon` |
| Toolbar / menu / popup / phím tắt | `.tlb`, `.mub`, `.pum`, `.acc` | h871-ribbon |
| Danh mục lệnh gốc để nạp vào Quick Command | `COMMAND_CATALOG.csv` (1759 lệnh) | Quick Command (nhập catalog) |
| Module nào được kích hoạt khi nào | `all_modules.dat` | bootstrap/autoload |
| Gán chuột | `all_mouse_defs.lsp` | |

## E. Nhập/xuất dữ liệu
| Tác vụ | Tra ở đâu |
|---|---|
| Load/Save các kiểu file | group `Filing` (SolidDesigner 34): `load_sd`, `save_sd`, `load_package`, `load_session`, `step_import`, `native_cad_in :cad_system :igesdek`…; `all_load_save_file_types.dat` |
| STEP: AP203/AP214, màu, assembly | `STEP/*.scfg` (file sinh tự động; cấu hình chuẩn `startup.scfg`) |
| Xuất dữ liệu hiển thị (HR-Dump) | `hrdump/hrd_customize` |
| PDM / Windchill | `PEWMSD/*`, `UWGM/*`, `ModelManager/*` |

## F. Ví dụ code hình học Lisp thật (hữu ích để học cách gọi API tạo hình)
`SheetAdvisor/punch_fncs/sha_punch_functions.lsp` (2666 dòng, 26 defun), `SheetAdvisor/stamp_fncs/sha_stamp_functions.lsp`, `SheetAdvisor/sha_demoshop_func.lsp`, `MoldDesignAdvisor/md_*_fncs` (rib, gusset, boss). Dùng nhiều `sd-vec-*`, `sd-call-cmds`, `sd-deg-to-rad`. Chỉ đọc để học; không chép nguyên văn vào repo công khai.

## G. Khác
| Tác vụ | Tra ở đâu |
|---|---|
| Đơn giản hóa model | `DesignSimp/*` (`simplify::sfy-set-default-parameter` — comment sẵn) |
| Chi phí sheet metal | `SheetAdvisor/sha_costmodel.lsp` (`sha-cost-model`) |
| Đèn/nền/màu viewport | `sd_lights.lsp`, `am_lights.lsp`, `palettes/standard.pal`, `VpBackgrounds` |
| Tip khởi động | `tips.txt` |
