# Định dạng các loại file trong `sd_customize`

Tất cả là văn bản (đa số UTF-8 có BOM) dạng Lisp-like, trừ `.pkg`, `.bmp`. Chú thích bằng `;`; khối `#| ... |#` cũng là chú thích.

| Đuôi | Số file | Nội dung | Cú pháp chính | Ví dụ |
|---|---|---|---|---|
| `*_avail_cmds.cmd` | 14 | **Kho lệnh** | `(:Application "X")`, `(:Group "G" :title "…")`, rồi `("Tên" :title :action :description :image :ui-behavior :enable :context-* :accelerator …)` | `sd_avail_cmds.cmd`, `ANNOTATION/am_avail_cmds.cmd` |
| `.tlb` | 45 | **Toolbar** | `(toolbar-filing-revision "..")`, `(win-user-toolbar :name :application :title :docking)`, nút `("Tên lệnh" :group "G" :application "A")`, `(start-submenu …)`, `(separator)` | `sd_t11_standard.tlb`, `sd_x_maintask.tlb` |
| `.mub` | 2 | **Menu bar** | `(menubar-attributes …)`, `(start-submenu "&File")`, lệnh như toolbar | `sd_menubar.mub`, `am_menubar.mub` |
| `.pum` | 29 | **Popup / chuột phải** | `(popup-menu-filing-revision)`, `(popup-menu-attributes :title)`, `(cascading-popup :type …)`, lệnh như toolbar | `sd_vp_rmb.pum`; `sd_presel_*.pum` hiện khi preselect part/face/edge/wp/assembly/3D anno |
| `.acc` | 3 | **Phím tắt + viết tắt lệnh** | `(start-keyboard-accelerators)`, `("F4" :command "3D Hidden On/Off" :group "Show" :application "SolidDesigner")` | `sd_shortcuts.acc`, `all_shortcuts.acc`, `am_shortcuts.acc` |
| `*cmt_contents.lsp` | 4 | **Command Mini Toolbar** (hiện sau khi chọn) | `sd-define-application-cmt-contents` theo kịch bản `:faces :edge :wp …` | `sd_cmt_contents.lsp` |
| `*_customize`, `*_config`, `*_profile` (không đuôi) | 30 | **Hook cấu hình module**, chạy lúc khởi động module | Lisp thường (`in-package`, `setq`, hàm đăng ký) | `ANNOTATION/am_customize` |
| `*_browser_views.lsp`, `*_browser_search_and_filter.lsp` | 4 | View, cột, filter, search của Structure Browser | `oli:sd-create-browser-view/-configuration/-filter/-search`, `oli:sd-create-column-definition` | `sd_browser_views.lsp` |
| `.mi` | 18 | **Mẫu bảng BOM** của Annotation (macro/ME10 dạng text) | Header `#~1 LANG ENCODING`, `#~2` danh sách cột `TC41:1`… | `dmbomh_din.mi` (h=head, c=component, f=flag; `_sql`=bản dùng DB) |
| `.m`, `.mac` | 2 | Macro ME10 (`DEFINE … END`) | Ngôn ngữ macro 2D cũ | `ANNOTATION/comm_patch.m` (vá lỗi WorkManager↔SD 8.0; hai file giống hệt) |
| `.scfg` | 14 | Cấu hình STEP (sinh tự động, "Do NOT edit") | property list `:GEOMETRY :PROTOCOL :ASSEM_STRUCT :ENCODING :AP203COLORS` | `STEP/startup.scfg` (AP214, Unicode, SAVE-LOG step_save_log.html) |
| `.dat` | 2 | Thứ tự file type Load/Save; danh sách module | `(:drawing)`, `("MODULE" :label :act-fun :deact-fun :init)` | `all_load_save_file_types.dat`, `all_modules.dat` |
| `.pal` | 1 | Bảng màu chuẩn | `:Palette-Name`, danh sách RGB | `palettes/standard.pal` |
| `.bmp` | 9 | Nền viewport (tên chứa mã màu) | bitmap | `VpBackgrounds/*.bmp` |
| `.data`, `.template`, `tips.txt` | 4 | Dữ liệu nhỏ / mẫu / tip khởi động | — | `SOLIDLIB/sl_config.template` (đường dẫn catalog) |
| `.pkg` | 827 | Gói model nén (linh kiện mold base: LockingBlocks 365, BallCages 298, EyeScrews 60, SideLocks 50, HotRunners 21, InclinedPinRetainers 15, DeflectionElements 12, MySlides 4; MoldDesignAdvisor `ugeo_solid_boss*.pkg` 2) | nhị phân | **Bỏ qua** khi phát triển tool |

## Khóa nhận diện lệnh
Mỗi lệnh duy nhất theo bộ ba **Application – Group – Command name** (tên **không** dịch, khác với `:title` có dịch).
Toolbar/menu/popup/shortcut chỉ *tham chiếu* lệnh bằng bộ ba này (`:application` và `:group` có thể bỏ nếu lặp từ dòng trước).

## `:action`
- STRING → chạy bằng `sd-put-buffer` (như gõ vào User Input Line). Ví dụ `"am_create_drawing"`.
- LISP form → chạy trực tiếp. Ví dụ `(oli::sd-switch-to-previous-application)`.
- `:enable` là biến toàn cục hoặc biểu thức một form; false → nút bị mờ (ví dụ `*docu-drawing-is-loaded*`).

## Ghi chú cho tool của dự án
Lệnh do `sd-defdialog` tạo (Part Filter, Mass Calculator…) **không** có trong các file này; muốn lên toolbar/Ribbon phải khai báo thêm vào file `user_*` / Ribbon riêng (đã làm trong `src/h871-ribbon`), không sửa file gốc.
