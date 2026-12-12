# Ghi chú phát triển: Web tra cứu lịch giảng HK262

File này là "bộ nhớ" của dự án. Khi muốn sửa hoặc thêm chức năng, đưa file này (hoặc link repo GitHub `tkb-hk262`) cho Claude để làm tiếp đúng chỗ.

## Dự án là gì

- Web cho giảng viên Khoa Quan hệ công chúng và Truyền thông (Văn Lang) tự tra thời khoá biểu HK262, tuần 19–39 (Thứ Hai 11/01/2027 – Chủ nhật 06/06/2027).
- Chia đợt: Đợt 1 tuần 19–27 (11/1–14/3), Đợt 2 tuần 28–33 (15/3–25/4), Đợt 3 tuần 34–39 (26/4–6/6).
- Nguồn: file Excel `TKB_BM_HK262.xlsx`, sheet `Sheet1` (tổng hợp 4 bộ môn), cột: Mã MH, Mã LHP, Tên HP, Số TC, Mã Lớp, Khóa, Tên Ngành, Thứ, Tiết Học, Phòng, Mã CBGD, Tên CBGD, SiSoTKB, Sức Chứa, Tuần học, Khoa/Bộ môn, Bộ môn điều chỉnh theo thực tế, Ghi chú cập nhật.

## Kiến trúc

- `build_tkb.R` (R, gói `readxl`, `jsonlite`): đọc Excel → chuẩn hoá → chèn JSON vào chỗ `/*__TKB_DATA__*/` của `template.html` → ghi `index.html`. Tự `setwd()` về thư mục chứa script; nếu thư mục chỉ có một file `.xlsx` thì dùng luôn, không thì hỏi `file.choose()`. Cuối script hỏi có đẩy lên GitHub không (chỉ khi thư mục đã là repo git).
- `template.html`: toàn bộ giao diện (HTML, CSS, JS thuần, font Be Vietnam Pro). Không dùng thư viện.
- `index.html`: sản phẩm dựng ra; là file duy nhất GitHub Pages phục vụ.
- Mã GV thiếu được bổ sung theo tên từ chính TKB rồi từ sheet `DS GIANG VIEN` (chỉ lấy mã + tên, **không** lấy email, số điện thoại).
- **Không bao giờ đưa file Excel lên GitHub** (`.gitignore` chặn `*.xlsx`).

## Dữ liệu trong trang (`const D`)

`{hk, w0, d0, dot:[{ten,tu,den}], nguon, capnhat, share_url, lop:[...], ng:[...], bm:[...], rows:[...]}`. Mỗi `row`: `mh, lhp, hp, tc, lop(idx), kh, ng(idx), d (2..8 = Thứ 2..CN), ts, te (tiết), p (phòng), gv (mã), gvn (tên), ss, sc, w:[tuần], bm(idx), dc (GDQP), cn (ghi chú cập nhật)`.

## Quy tắc hiển thị

- Ca: 1 = tiết 1–3, 2 = 4–6, 3 = 7–9, 4 = 10–12, 5 = 13–16. Ô trên lưới đặt theo tiết (16 phần bằng nhau), nên tiết 2–6 bắt đầu giữa Ca 1.
- Giờ tiết theo bảng "Giờ giảng" của Văn Lang (mảng `TIET` trong template).
- LHP có nhóm con 4 chữ số (vd `_0501`, `_0502`, `_0503`) học cùng giờ được gộp một ô "LHP 05 (3 nhóm)" và không tính là trùng lịch.
- Trùng lịch: cùng GV, cùng thứ, chồng tiết, có tuần chung, khác LHP gốc.
- Ngày cụ thể = `d0 + (tuần − 19) × 7 + (thứ − 2)`.
- File `.ics` ghi giờ UTC tính từ giờ Việt Nam (UTC+7), không phụ thuộc múi giờ máy người xem; nhắc trước 30 phút.

## Điều hướng (hash)

`#home` trang chủ (ô tìm, tiến độ học kỳ, danh bạ GV) · `#gv-<mã GV>` (GV không có mã: `#gv-<tên không dấu>`) · `#mh-<mã môn viết thường>` · `#p-<phòng, dấu chấm thành gạch>`. Trang chi tiết có "← Tất cả giảng viên", ô tra cứu nhanh và 4 tab: Lưới tuần, Lịch theo ngày, Danh sách, Lớp chưa phân công (chỉ với GV). `localStorage`: `tkb-last` (lần xem cuối), `tkb-view` (tab).

## Thiết kế

Giống web nctt-web: đỏ `#d13b23`, xanh nhạt `--sky`, chữ gần đen, nút đen; tiêu đề Thứ màu vàng như mẫu TKB của bộ môn; có chế độ tối qua `light-dark()`. Đọc tốt ở 390px và desktop. Có `<meta name="robots" content="noindex">` để hạn chế Google lập chỉ mục.

## Kiểm tra trước khi phát hành

1. `Rscript build_tkb.R` không lỗi, số dòng khớp Excel.
2. Đối chiếu tổng tiết 1–2 GV với Excel (vd Dương Đặng Hà My: 675 tiết = 234 + 234 + 207).
3. Playwright ở 1280px và 390px, không có `pageerror`; thử Back của trình duyệt.

## Triển khai (GitHub Pages)

- Repo `tkb-hk262`, nhánh `main`, thư mục gốc. Link: `https://<tài-khoản>.github.io/tkb-hk262/`. Mã nguồn trên máy: `~/tkb-hk262` (tách riêng `~/nctt-web`).
- Lần đầu / khi Claude sửa giao diện: Claude chạy `Rscript tools/build_push_script.R` để tạo `day_len_github.R`; giảng viên Source file đó trong RStudio (dùng chung GitHub token `GITHUB_PAT` trong `~/.Renviron` với nctt-web).
- Khi chỉ đổi dữ liệu: chép Excel mới vào `~/tkb-hk262`, Source `build_tkb.R`, trả lời `y` để đẩy lên.
- Bản song song trên Claude: https://claude.ai/artifact/QfmcAPRKZzULrFnc354ey6 (biến `share_url` trong `build_tkb.R`).
