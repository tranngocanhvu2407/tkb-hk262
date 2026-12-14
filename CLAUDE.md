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
- **File điều chỉnh GV** (vd `BM_SX-Đieu_chinh_13.12.xlsx`): mọi file `.xlsx` khác trong thư mục có một dòng tiêu đề chứa `Mã LHP` và `GV mới` (trong 12 dòng đầu) đều được coi là file điều chỉnh, áp lên TKB gốc theo thứ tự ngày sửa file. Cột dùng: Mã LHP, GV cũ, Mã GV mới, GV mới. Mã LHP `_05` áp cho cả `_0501…_0503`. Nếu TKB đang ghi GV khác "GV cũ", script in cảnh báo nhưng vẫn đổi. File TKB gốc là file có sheet `Sheet1` (ưu tiên tên `TKB_BM_HK262.xlsx`). Chạy tay: `Rscript build_tkb.R <TKB gốc>.xlsx <điều chỉnh 1>.xlsx …`.
- **Không hiển thị lịch sử thay đổi** (yêu cầu 14/12/2026): web sửa thẳng GV, không có bảng điều chỉnh, không có nhãn "Có cập nhật", không đưa cột "Ghi chú cập nhật" của Excel lên trang, dòng nguồn chỉ ghi tên file TKB gốc. Chỉ giữ ghi chú lịch học thật ở cột "Bộ môn điều chỉnh theo thực tế" (vd "Học GDQP tuần 28,29"), hiện ở thẻ "Ghi chú lớp học", nhãn trên ô lịch và hộp chi tiết.
- Mục "Danh sách giảng viên HK262": danh sách môn và GV trưởng nhóm đọc từ sheet `GV Truong nhom HP` (cột Mã MH, Tên học phần, TÊN GV TRƯỞNG NHÓM HP; biến `sheet_nhom`). Nếu không có sheet này thì lấy mọi môn của bộ môn `bm_ds` (mặc định Bộ môn Sản xuất sản phẩm đa phương tiện) và để trống trưởng nhóm.
- Mã GV thiếu được bổ sung theo tên từ chính TKB rồi từ sheet `DS GIANG VIEN` (chỉ lấy mã + tên, **không** lấy email, số điện thoại).
- **Không bao giờ đưa file Excel lên GitHub** (`.gitignore` chặn `*.xlsx`).

## Dữ liệu trong trang (`const D`)

`{hk, w0, d0, dot:[{ten,tu,den}], nguon, capnhat, share_url, lop:[...], ng:[...], bm:[...], nhom:[{mh,hp,tn,bm}], rows:[...]}`. Mỗi `row`: `mh, lhp, hp, tc, lop(idx), kh, ng(idx), d (2..8 = Thứ 2..CN), ts, te (tiết), p (phòng), gv (mã), gvn (tên), ss, sc, w:[tuần], bm(idx), dc (ghi chú lịch học, vd GDQP)`.

## Quy tắc hiển thị

- Ca: 1 = tiết 1–3, 2 = 4–6, 3 = 7–9, 4 = 10–12, 5 = 13–16. Ô trên lưới đặt theo tiết (16 phần bằng nhau), nên tiết 2–6 bắt đầu giữa Ca 1.
- Giờ tiết theo bảng "Giờ giảng" của Văn Lang (mảng `TIET` trong template).
- LHP có nhóm con 4 chữ số (vd `_0501`, `_0502`, `_0503`) học cùng giờ được gộp một ô "LHP 05 (3 nhóm)" và không tính là trùng lịch.
- Trùng lịch: cùng GV, cùng thứ, chồng tiết, có tuần chung, khác LHP gốc.
- Ngày cụ thể = `d0 + (tuần − 19) × 7 + (thứ − 2)`.
- File `.ics` ghi giờ UTC tính từ giờ Việt Nam (UTC+7), không phụ thuộc múi giờ máy người xem; nhắc trước 30 phút.

## Điều hướng (hash)

`#home` trang chủ (ô tìm, tiến độ học kỳ, danh bạ GV) · `#ds-gv` Danh sách giảng viên HK262 (tab Theo môn: 14 thẻ môn, trưởng nhóm, bảng GV với Mã GV, số LHP, số tiết, tiết từng đợt, cơ sở; tab Theo giảng viên: mỗi GV một dòng với các môn dạy; ô lọc; Sao chép bảng ra Excel) · `#gv-<mã GV>` (GV không có mã: `#gv-<tên không dấu>`) · `#mh-<mã môn viết thường>` · `#p-<phòng, dấu chấm thành gạch>`. Trang chi tiết có "← Tất cả giảng viên", ô tra cứu nhanh và 4 tab: Lưới tuần, Lịch theo ngày, Danh sách, Lớp chưa phân công (chỉ với GV). `localStorage`: `tkb-last` (lần xem cuối), `tkb-view` (tab).

## Thiết kế

Giống web nctt-web: đỏ `#d13b23`, xanh nhạt `--sky`, chữ gần đen, nút đen; tiêu đề Thứ màu vàng như mẫu TKB của bộ môn; có chế độ tối qua `light-dark()`. Đọc tốt ở 390px và desktop. Có `<meta name="robots" content="noindex">` để hạn chế Google lập chỉ mục.

## Lịch sử dữ liệu

- 12/12/2026: TKB gốc `TKB_BM_HK262.xlsx` (1181 dòng, 801 LHP).
- 14/12/2026: áp `BM_SX-Đieu_chinh_13.12.xlsx`: 6 lớp đổi GV (HU 18, 22, 23; VHH 14, 36, 39), 6 lớp Nhiếp ảnh số đã đúng từ 12.12. Sau điều chỉnh: toàn TKB 0 trùng lịch; không còn chuyển cơ sở cùng buổi; Nguyễn Thị Hà Quyên còn 5 trường hợp sáng CS3 (đến 12g00) → chiều CS1 (13g00). Trần Vũ Duy, Lê Văn Thịnh chưa có mã GV.

## Số liệu mục Danh sách giảng viên

- Số LHP đếm theo mã LHP riêng (nhóm con 0501, 0502 tính riêng), khớp cột "Tổng số LHP" của sheet `Thống kê BM Sản xuất` (14 môn, 494 LHP, 97 GV, 24.825 tiết với file ngày 12/12/2026).
- Số tiết = (tiết cuối − tiết đầu + 1) × số tuần học; tiết theo đợt tính theo các tuần rơi vào từng đợt.
- Trưởng nhóm khớp theo tên (bỏ dấu) với Tên CBGD; trang GV hiển thị thêm "Trưởng nhóm HP: …".

## Kiểm tra trước khi phát hành

1. `Rscript build_tkb.R` không lỗi, số dòng khớp Excel.
2. Đối chiếu tổng tiết 1–2 GV với Excel (vd Dương Đặng Hà My: 675 tiết = 234 + 234 + 207).
3. Playwright ở 1280px và 390px, không có `pageerror`, không cuộn ngang; thử Back của trình duyệt, trang `#ds-gv` (lọc, hai tab, bấm tên GV rồi Back).
4. Đối chiếu số LHP từng môn của `#ds-gv` với sheet `Thống kê BM Sản xuất`.

## Triển khai (GitHub Pages)

- Repo `tkb-hk262`, nhánh `main`, thư mục gốc. Link: `https://<tài-khoản>.github.io/tkb-hk262/`. Mã nguồn trên máy: `~/tkb-hk262` (tách riêng `~/nctt-web`).
- Lần đầu / khi Claude sửa giao diện: Claude chạy `Rscript tools/build_push_script.R` để tạo `day_len_github.R`; giảng viên Source file đó trong RStudio (dùng chung GitHub token `GITHUB_PAT` trong `~/.Renviron` với nctt-web).
- Khi chỉ đổi dữ liệu: chép Excel mới vào `~/tkb-hk262`, Source `build_tkb.R`, trả lời `y` để đẩy lên.
- Bản song song trên Claude: https://claude.ai/artifact/QfmcAPRKZzULrFnc354ey6 (biến `share_url` trong `build_tkb.R`).
