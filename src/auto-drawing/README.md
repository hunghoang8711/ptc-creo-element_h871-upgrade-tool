# H871 Auto Drawing — 3D → 2D tự động (Creo Elements/Direct Modeling 18.1)

Trạng thái: **PHASE 0/1 — E2 (chưa chạy trong Modeling).** Chưa có tính năng nào được người dùng xác nhận.

## Cấu trúc
- `docs/DESIGN.md` — chu trình mục tiêu, độ khả thi, phase.
- `docs/NATIVE_COMMANDS.md`, `docs/RESEARCH.md` — lệnh gốc (tóm tắt), nghiên cứu phần mềm khác.
- `phase0-probe/H871_AUTO_DRAWING_PHASE0_PROBE.lsp` — probe v2 chỉ-đọc (dò hàm + `apropos` tìm API bounding box/view/drawing). **Chạy trước.**
- `phase1-engine/H871_AUTO_DRAWING_ENGINE_PHASE1.lsp` — logic thuần: khổ giấy, tỉ lệ chuẩn, vật liệu từ density, số bản vẽ.
- `tests/ref_engine.py` — bản Python đối chiếu logic chọn khổ/tỉ lệ (`python3 -I tests/ref_engine.py`, đã pass 5 ca tính tay).
- `reference/` — mẫu bản vẽ/ghi chú. **Không đưa file gốc PTC vào.**

## Quy tắc
E0–E6 như repo; thử trên bản sao model; không EVAL tùy ý; không HANDLER-CASE/SEL_ITEM-P.

## Tài liệu hệ thống PTC liên quan
Xem `docs/ptc-personality/TASK_INDEX.md` (mục A: Bản vẽ 2D / Annotation) và `docs/ptc-personality/CUSTOMIZATION_MECHANISMS.md`.
