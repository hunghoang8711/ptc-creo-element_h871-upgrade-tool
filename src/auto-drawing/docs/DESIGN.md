# Thiết kế H871 Auto Drawing

| Phase | Nội dung | Điều kiện qua phase |
|---|---|---|
| 0 | Probe: hàm/lệnh Annotation có tồn tại và gọi được từ Lisp không | Người dùng gửi lại report |
| 1 | Phân tích hình học chỉ-đọc: bounding box, đề xuất Front/Up, khổ giấy, tỉ lệ → CSV | CSV khớp đánh giá của người dùng trên ≥10 part |
| 2 | Tạo bản vẽ qua Annotation (New Drawing, Front Dir/Up Dir, Scale, standard views) | Bản vẽ đúng trên bản sao model |
| 3 | Title block (tên, vật liệu, khối lượng từ database), BOM, kích thước | Theo mẫu bản vẽ của người dùng |

## Quy tắc đề xuất ở Phase 1 (giả thuyết, cần hiệu chỉnh bằng mẫu thật)
1. Tính bounding box (L ≥ W ≥ H) theo hệ trục đặt model.
2. Front = hướng nhìn có diện tích hình chiếu lớn nhất, ưu tiên chiều dài nằm ngang.
3. Top/Left suy ra theo phương pháp chiếu (góc thứ nhất/ba) mà người dùng đang dùng — cần xác nhận.
4. Khổ giấy nhỏ nhất trong A4..A0 chứa 3 view + khoảng cách + lề; tỉ lệ chuẩn lớn nhất (1:1, 1:2, 1:5, 1:10, 2:1...) vừa khung.
5. Luôn cho người dùng đảo Front/đổi tỉ lệ trước khi tạo.

## Chưa xác minh (KI)
- API lấy bounding box / extents từ Lisp.
- Truyền Front Dir/Up Dir cho New Drawing qua Lisp.
- Gọi `am_*` / `sd-am-create-standard-view` từ Modeling.
