# H871 Auto Drawing — 3D → 2D tự động (Creo Elements/Direct Modeling 18.1)

Trạng thái: **PHASE 0 – khảo sát (chưa có tool chạy được)**. Chưa có tính năng nào được xác nhận trong Modeling 18.1.

## Mục tiêu
Quét chọn part/assembly → tự đề xuất hướng Front/Top/Left, khổ giấy, tỉ lệ chuẩn → tạo bản vẽ bằng lệnh Annotation có sẵn → người dùng duyệt.

## Cấu trúc
- `docs/DESIGN.md` — thiết kế theo phase và tiêu chí kiểm chứng.
- `docs/NATIVE_COMMANDS.md` — tóm tắt lệnh gốc liên quan bản vẽ (chỉ tên lệnh và mô tả ngắn).
- `docs/RESEARCH.md` — so sánh SolidWorks / Inventor / CATIA / PTC.
- `phase0-probe/H871_AUTO_DRAWING_PHASE0_PROBE.lsp` — file chẩn đoán chỉ-đọc, chạy trong Modeling 18.1.
- `reference/` — để các ghi chú/mẫu bản vẽ. **Không đưa file gốc của PTC vào đây.**

## Quy tắc
- Mức bằng chứng E0–E6 như các tool khác trong repo; chỉ coi là chạy được khi người dùng xác nhận trong Modeling 18.1.
- Thử trên bản sao model, không dùng model gốc/khách hàng.
- Không dùng EVAL tùy ý, không HANDLER-CASE/SEL_ITEM-P.
- Không commit file `personality` gốc của PTC (tài liệu của hãng, repo công khai).
