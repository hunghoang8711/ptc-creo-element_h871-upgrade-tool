# Lệnh gốc liên quan bản vẽ (tóm tắt, từ `personality` 18.1)
Nguồn: `ANNOTATION/am_avail_cmds.cmd`, `ANNOTATION/am_customize`. Chỉ ghi tên lệnh; không sao chép file gốc.

- Drawing: `am_create_drawing`, `am_sheet_create`, `am_sheet_prop`, `am_current_sheet`, `am_drawing_rename/reset/delete`.
- View 2D: `am_create_standard_views`, `am_create_section`, `am_create_detail`, `am_view_scale`, `am_view_update`, `am_view_move`, `am_view_add_comp`/`am_view_rem_comp` (kiểm `fboundp`).
- Hàm Lisp: `docu-register-frame`, `docu-register-migr-frame-standard-sizes`, `docu-register-view-exception-profile`.
- Gửi lệnh vào Annotation: `oli:sd-execute-annotator-command :cmd "..."`.
- Integration Kit (tài liệu 20.x, chưa có bản 18.1): `sd-am-create-standard-view`, `sd-am-create-section-view`.
