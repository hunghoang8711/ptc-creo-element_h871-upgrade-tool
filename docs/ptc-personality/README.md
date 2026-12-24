# PTC Creo Elements/Direct Modeling 18.1 — bản đồ thư mục `personality/sd_customize`

Mục đích: để người và AI agent **tra cứu nhanh** file hệ thống nào làm gì, khỏi phải gửi/đọc lại bộ cài.
Nguồn: kho lưu trữ `sd_customize.7z` do chủ dự án gửi (lấy từ
`C:\Program Files\PTC\Creo Elements\Direct Modeling 18.1\personality\sd_customize`), phân tích ngày 2026-12-24.

> **Mức bằng chứng: E2 (phân tích tĩnh).** Mọi nhận định lấy từ việc đọc nội dung file. Chưa có gì được chạy trong Modeling 18.1.
> Cách dùng một hàm/lệnh được nhắc tới ở đây vẫn phải qua Phase "probe" (xem `src/auto-drawing/phase0-probe`) trước khi tin.

## Bảo mật / bản quyền
File gốc của PTC **không** được lưu trong repo công khai. Ở đây chỉ có: bản đồ, mô tả, và **chỉ mục tên** (tên lệnh, tên hàm, đường dẫn, `:action` rút gọn ≤110 ký tự).
Cần đọc nội dung đầy đủ → yêu cầu chủ dự án gửi đúng file cần (đường dẫn có trong `FILE_INVENTORY.csv`).

## Các file trong thư mục này
| File | Dùng để |
|---|---|
| `README.md` | Trang này: tổng quan + quy tắc cho agent |
| `TASK_INDEX.md` | **Muốn làm tool X → đọc/tra file nào** (bắt đầu từ đây) |
| `MODULE_MAP.md` | Từng thư mục/module: file nào, làm gì, liên quan tool nào |
| `FILE_FORMATS.md` | Định dạng từng loại file (`.cmd .tlb .pum .mub .acc .mi .scfg .dat .pkg`...) và cách đọc |
| `CUSTOMIZATION_MECHANISMS.md` | Cơ chế mở rộng: thứ tự tìm file, hàm đăng ký, sự kiện, nơi đặt file tùy biến |
| `FILE_INVENTORY.csv` | 197 file không phải `.pkg`: loại, module, vai trò, kích thước, số lệnh |
| `COMMAND_CATALOG.csv` | 1759 lệnh: file nguồn, dòng, application, group, tên, title, action, enable |
| `API_SYMBOL_INDEX.csv` | 262 hàm/macro cấu hình hay gặp, số lần dùng thật / chỉ trong ví dụ comment, file chứa |
| `tools/` | Script Python (chỉ dùng thư viện chuẩn) để tạo lại 3 bảng trên và giải nén `.7z` khi không có 7-zip |

## Số liệu tổng quan
1024 file: 827 `.pkg` (gói model mold base, bỏ qua), 45 `.tlb`, 29 `.pum`, 19 `.lsp`, 18 `.mi`, 14 `.scfg`, 14 `.cmd`,
9 `.bmp`, 3 `.acc`, 2 `.mub`, 2 `.data`, 2 `.dat`, 1 `.txt`, 1 `.pal`, 1 `.template`, 1 `.m`, 1 `.mac`, và 35 file không đuôi (`*_customize`, `*_profile`, `*_config`, `mb_catalog`).

## Nhóm chức năng (cột `category_id` trong `FILE_INVENTORY.csv`)
| Mã | Nhóm | Số file | Ví dụ |
|---|---|---|---|
| C01 | Command registry (kho lệnh) | 14 | `sd_avail_cmds.cmd`, `ANNOTATION/am_avail_cmds.cmd` |
| C02 | Menu bar / toolbar | 47 | `sd_menubar.mub`, `sd_t11_standard.tlb` |
| C03 | Context menu (chuột phải) | 29 | `sd_vp_rmb.pum`, `sd_presel_part.pum` |
| C04 | Phím tắt, chuột | 4 | `sd_shortcuts.acc`, `all_mouse_defs.lsp` |
| C05 | Command Mini Toolbar | 4 | `sd_cmt_contents.lsp` |
| C06 | Hook cấu hình module | 31 | `ANNOTATION/am_customize`, `PEWMSD/wm_customize` |
| C07 | Browser view / filter | 6 | `sd_browser_views.lsp` |
| C08 | Macro vá | 2 | `ANNOTATION/comm_patch.m` |
| C09 | Mẫu BOM (.mi) | 18 | `ANNOTATION/dmbomh_din.mi` |
| C10 | File types / STEP | 15 | `STEP/startup.scfg` |
| C11 | Kích hoạt module | 1 | `all_modules.dat` |
| C12 | Giao diện (đèn/màu/nền) | 12 | `sd_lights.lsp`, `VpBackgrounds/*.bmp` |
| C13 | Thư viện hàm/dữ liệu advisor | 11 | `SheetAdvisor/punch_fncs/…`, `MoldDesignAdvisor/md_*_fncs` |
| C15 | Khác | 3 | `tips.txt`, `MoldBaseAdvisor/estimate*.data` |
| (pkg) | Gói model mold base | 827 | không liệt kê trong CSV |

## Quy tắc cho agent (nhiều agent cùng làm việc)
1. Tra `TASK_INDEX.md` → grep `COMMAND_CATALOG.csv` / `API_SYMBOL_INDEX.csv` trước; đừng yêu cầu gửi lại cả bộ cài.
2. Khi tìm ra điều mới (hàm hoạt động, cách gọi lệnh), ghi vào `docs/API_VERIFICATION_REGISTER.md` kèm mức bằng chứng E0–E6; **không sửa** các bảng sinh tự động bằng tay — chạy lại `tools/`.
3. Mỗi agent sửa **một** file tài liệu thuộc phạm vi mình; thêm phát hiện bằng mục mới cuối file, ghi ngày và nguồn.
4. Không coi tên lệnh/hàm trong chỉ mục là "đã chạy được". Không dùng hàm chỉ xuất hiện trong ví dụ comment (cột `commented_example_uses`) mà chưa probe.
5. Không ghi đè file gốc của PTC trong thư mục cài đặt; tùy biến đặt ở thư mục personal/site/corp (xem `CUSTOMIZATION_MECHANISMS.md`).

## Tạo lại bảng chỉ mục (phiên bản mới của phần mềm)
```
python3 -I tools/un7z.py sd_customize.7z OUT_DIR           # nếu không có 7-zip
python3 -I tools/inv.py OUT_DIR/sd_customize inv.csv
python3 -I tools/classify.py inv.csv FILE_INVENTORY.csv
python3 -I tools/cmdcat.py OUT_DIR/sd_customize COMMAND_CATALOG.csv
python3 -I tools/apiidx.py OUT_DIR/sd_customize API_SYMBOL_INDEX.csv
```
Script dùng quy ước đường dẫn hiện tại; kiểm tra lại các regex nếu PTC đổi định dạng.

## Giới hạn đã biết
- Bộ lệnh `*_avail_cmds.cmd` được phân tích bằng regex theo dòng; ~41 lệnh có `action` rỗng (lệnh `:sysCmdId`/range hoặc action nhiều dòng) — xem file gốc.
- `API_SYMBOL_INDEX.csv` chỉ gom các tiền tố package quen thuộc (`oli`, `docu`, `doc3d`, `uwgm`, `simplify`, `anim`, `moldbase-ui`, `sheet-advisor`, `modelmanager`...) và các từ khóa cấu hình.
- Không có tài liệu Integration Kit 18.1 (KI-009); chữ ký hàm lấy từ ví dụ trong file hoặc từ tài liệu PTC bản 20.x (ghi rõ khi dùng).
