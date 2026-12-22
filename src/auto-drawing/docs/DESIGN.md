# Thiết kế H871 Auto Drawing (v2 — theo chu trình người dùng)

## Chu trình mục tiêu
1. Chọn part (một hoặc nhiều).
2. Hướng Front: **tự đề xuất** hoặc **chọn tay** (người dùng luôn xem/đảo được trước khi tạo).
3. Tạo hình chiếu trong Annotation (Front + Top + Left; góc chiếu theo cấu hình).
4. Khung: tự điền tên part, **vật liệu** (từ Density Instance/Base, cùng bảng với Part Filter/Mass Calculator), khối lượng, số bản vẽ.
5. Kích thước cơ bản (dài/rộng/dày) — **cuối cùng, tùy chọn**.
6. Số bản vẽ tự tăng sau mỗi bản tạo thành công.

## Phân loại độ khả thi
| Hạng mục | Khả thi | Ghi chú |
|---|---|---|
| Tên vật liệu từ density | Cao | Tái dùng bảng đã chạy được (Base→tên). Density pending/không khớp → "UNMAPPED", không đoán |
| Chọn khổ giấy + tỉ lệ chuẩn | Cao | Logic thuần, kiểm tra offline (có Python đối chiếu) |
| Số bản vẽ tự tăng | Cao | File đếm; chỉ tăng sau khi tạo thành công |
| Điền title block | Trung bình | Qua text reference (`docu-register-tr-type`) hoặc `am_drawing_rename`; chưa thử |
| Tạo view qua Lisp | Chưa biết | Phase 0 quyết định |
| Bounding box / hướng part | Chưa biết | Không có API được xác minh trong repo (KI-008); probe v2 dò bằng `apropos` |
| Tự đặt kích thước | Thấp | Làm cuối, có thể bán tự động |

## Phase
| Phase | Nội dung | Qua phase khi |
|---|---|---|
| 0 | Probe v2: hàm tồn tại, dò API bounding box/view/drawing | Người dùng gửi report |
| 1 | Engine tính toán + CSV kế hoạch (chưa tạo bản vẽ). Nhập kích thước bao tay/CSV nếu chưa có API | CSV khớp đánh giá trên ≥10 part |
| 2 | Tạo 1 bản vẽ cho 1 part trên bản sao model | Người dùng xác nhận bản vẽ đúng |
| 3 | Title block + số bản vẽ tự tăng | Đúng theo khung mẫu |
| 4 | Hàng loạt, xử lý lỗi từng part | Ổn định |
| 5 | Kích thước cơ bản | Tùy chọn |

## Quy tắc đề xuất hướng Front (giả thuyết, cần hiệu chỉnh bằng mẫu thật)
Cho kích thước bao a ≥ b ≥ c: Front hiển thị mặt a×b hoặc a×c theo cấu hình
(`:largest-face` mặc định: a×b — tấm nằm ngang; `:longest-horizontal` cho trục: a ngang, b dọc).
Top/Left suy ra theo góc chiếu (mặc định chưa xác nhận: góc thứ ba, Top phía trên Front, Left bên trái).

## Chọn khổ giấy và tỉ lệ
Khổ thử từ A4 đến A0; lề + dải title block cấu hình được; khoảng cách giữa các view cấu hình được.
Mỗi khổ chọn tỉ lệ chuẩn lớn nhất vừa; nhận khổ đầu tiên có tỉ lệ ≥ tỉ lệ tối thiểu mong muốn (mặc định 1:2).
Tỉ lệ chuẩn: 50:1 20:1 10:1 5:1 2:1 1:1 1:2 1:5 1:10 1:20 1:50 1:100.

## An toàn
Chỉ đọc ở Phase 0–1. Từ Phase 2 làm trên bản sao model, có xác nhận, có log. Không EVAL tùy ý.
