# Cơ chế mở rộng của Creo Elements/Direct Modeling 18.1 (rút từ `sd_customize`)

Mức bằng chứng E2 (đọc file). Những mục ghi "chưa xác minh" cần probe trong Modeling.

## 1. Nơi đặt file tùy biến (không sửa file gốc)
- Các file `*_customize` ghi rõ: *"copy to a corp, site or personal user customization directory to make any adaptations"* (nhiều file). Machining/Design Advisor dùng tên `*_corp_customize` / `da_customize` để không bị cập nhật ghi đè.
- Thứ tự tìm **ảnh nút lệnh** (ghi trong `sd_avail_cmds.cmd`): (1) thư mục profile cá nhân `…/Application Data/PTC/Creo Elements Direct Modeling <ver>/<ver>/bitmaps/bmp/commands/`, (2) `$SDSITECUSTOMIZEDIR`, (3) `$SDCORPCUSTOMIZEDIR`, (4) `$SDINSTALLDIR/personality/`.
  Thứ tự này suy ra cho ảnh; **chưa xác minh** nó áp dụng giống hệt cho file `.cmd/.tlb/.lsp` — xem cách repo đã dùng `user_avail_cmds.cmd` (đã chạy thật) ở `src/h871-ribbon`.
- Biến môi trường nhắc tới: `SDSITECUSTOMIZEDIR`, `SDCORPCUSTOMIZEDIR`, `SDINSTALLDIR`.

## 2. Thứ tự khởi động liên quan
`all_modules.dat`: module có `:init :early` được khởi tạo **trước** `personality/pesd_startup`; `:late` **sau** `pesd_startup` và sau `sd_customize` của Designer; `:none` không tự kích hoạt. Muốn dùng chức năng module trong `sd_customize` → đặt `:early`.

## 3. Thêm lệnh vào giao diện (3 bước)
1. Khai báo lệnh trong một `*_avail_cmds.cmd` (hoặc file `user_*` riêng): `("Tên" :title :action :description :image :ui-behavior :enable)` dưới đúng `(:Application …)`/`(:Group …)`.
2. Tham chiếu lệnh trong `.tlb` (toolbar), `.mub` (menu), `.pum` (popup), `.acc` (phím tắt) bằng bộ ba Application–Group–Name.
3. Khai báo `:action`: chuỗi (đi qua `sd-put-buffer`) hoặc form Lisp.
Lệnh `sd-defdialog` của dự án được gọi bằng cách `:action "ten_lenh"`.

## 4. Chuyển giữa các application (quan trọng cho tool bản vẽ)
Trong `sd_avail_cmds.cmd` nhóm `All/Miscellaneous`: `cancel_all (oli::sd-switch-application "Annotation")`; tương tự `"SolidDesigner"`, `"3D Documentation"`, `"SheetAdvisor"`, `"Mold Base Advisor"`, `"Mold Design Advisor"`, `"DesignAdvisor"`, `"SolidLibrary"`, `"PCB I/F"`… và `(oli::sd-switch-to-previous-application)`.
Gửi lệnh ME10 vào Annotation: `(oli:sd-execute-annotator-command :cmd "WINDOW ZOOM -2")` (ví dụ trong `am_avail_cmds.cmd`, `am_wm_customize`).

## 5. Hàm đăng ký nổi bật (xem `API_SYMBOL_INDEX.csv` để biết file chứa và đã dùng thật hay chỉ ví dụ)
| Mục đích | Hàm |
|---|---|
| Khung bản vẽ | `docu-register-frame :ui-name :wm-name :file :default`, `docu-unregister-frame(-all)`, `docu-register-migr-frame-standard-sizes`, `docu-register-migr-frame-size "Q44" 400 400`, `oli:sd-uwgm-register-frame` |
| Trường tự điền trong khung | `docu-register-tr-group`, `docu-register-tr-type group "TÊN" "mặc định" 'ham-lisp`, `docu-update-tr-group`; hàm có sẵn: `docu::docu-get-current-sheet-name`, `docu::docu_inq_curr_sheet_scale_text`, `docu::docu-inq-highest-sheet-name`, `docu::docu_inq_drawing_number_text` |
| Sự kiện | `oli::sd-subscribe-event "*DOCU-CHANGE-SHEET-DATA-EVENT*" 'ham`, `oli::sd-unsubscribe-event` |
| View | `docu-clear-view-profiles`, `docu-register-view-profile` (`:minimum/maximum-number-of-parts :update-mode :shaded-mode :associativity-2d :update-view-immediately …`), `docu-register-view-exception-profile` |
| Đơn vị / owner / font | `(units 1 :mm)`, `remember-user-units`, `docu-set-common-owner`, `docu-define-export-fonts` |
| Browser | `oli:sd-create-browser-view/-configuration/-filter/-search`, `oli:sd-create-column-definition`, `oli::sd-create-uda-string-column-definition` |
| Settings | `oli::sd-show-setting "Annotation/View"`, `sd-get-setting-value` |
| Module | `oli::sd-module-active-p`, `oli:sd-license-free-module-active-p`, `startup::*...-enabled*` làm `:enable` |
| Menu/toolbar | `start-submenu`, `end-submenu`, `separator`, `win-user-toolbar`, `cascading-popup`, `start-keyboard-accelerators` |
| 3D doc | `doc3d:register-doc3d-text-category` |
| Hình học/vector (ví dụ code thật trong SheetAdvisor) | `sd-vec-add/-subtract/-scale/-normalize/-length/-null-p`, `sd-deg-to-rad`, `sd-num-equal-p`, `sd-call-cmds` |

## 6. Điều chưa có trong bộ file này
Không có định nghĩa hàm `oli:sd-inq-*` (hàm truy vấn model): chúng nằm trong lõi thực thi. Danh sách hàm truy vấn đã dùng của dự án: `docs/API_VERIFICATION_REGISTER.md`. Không có API lấy bounding box được xác nhận (KI-008): gần nhất là lệnh ModelManager `"MM Add Bounding Box"` (`ndm_add_bounding`) và `Select By 3D Box`.
