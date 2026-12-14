# Lịch giảng HK262 – tra cứu thời khoá biểu giảng viên

Web để giảng viên tự tra lịch dạy HK262 (tuần 19–39, từ 11/01/2027): gõ tên hoặc mã GV, xem lưới Thứ × Ca, lọc theo đợt và tuần, xem lịch từng ngày, cảnh báo trùng lịch, tìm lớp chưa phân công và tải lịch về Google Calendar/Outlook.

Mục **Danh sách giảng viên HK262** (`#ds-gv`) liệt kê 14 môn của Bộ môn Sản xuất sản phẩm đa phương tiện: giảng viên trưởng nhóm, từng giảng viên giảng dạy, số lớp học phần, số tiết theo đợt; xem theo môn hoặc theo giảng viên và chép ra Excel.

**Link web:** `https://<tài-khoản>.github.io/tkb-hk262/` (xem mục *About* của repo).

## Các file

- `index.html`: toàn bộ web (một file).
- `build_tkb.R`: đọc file Excel TKB và dựng lại `index.html`.
- `template.html`: giao diện, R chèn dữ liệu vào đây.
- `CLAUDE.md`: ghi chú phát triển; đưa cho Claude khi muốn sửa.
- `tools/`: script R đóng gói và đẩy lên GitHub.

File Excel không được đưa lên repo.

## Cập nhật khi TKB thay đổi

1. Chép file Excel mới vào thư mục `~/tkb-hk262` trên máy: file TKB gốc (có sheet `Sheet1`) và nếu có, các file điều chỉnh GV (có cột `Mã LHP`, `GV cũ`, `GV mới`, vd `BM_SX-Đieu_chinh_13.12.xlsx`). Script tự nhận ra và áp điều chỉnh lên TKB gốc.
2. Mở `build_tkb.R` trong RStudio, bấm **Source**.
3. Khi được hỏi "Đẩy index.html mới lên GitHub luôn? (y/n)", gõ `y`. Web tự cập nhật sau 1–2 phút.

Khi Claude sửa giao diện, Claude gửi file `day_len_github.R` mới: mở trong RStudio và bấm **Source**.
