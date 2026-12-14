# =====================================================================
#  build_tkb.R  —  Tạo web tra cứu Thời khoá biểu giảng viên HK262
#  Đọc file Excel TKB  ->  chuẩn hoá dữ liệu  ->  nhúng vào template.html
#  ->  xuất index.html (1 file duy nhất, mở bằng trình duyệt hoặc đưa lên
#  GitHub Pages / Google Sites / máy chủ khoa đều chạy được).
#
#  Cách dùng (mỗi lần Excel được cập nhật chỉ cần chạy lại):
#     Rscript build_tkb.R  TKB_BM_HK262.xlsx
#  hoặc trong RStudio: sửa biến excel_file bên dưới rồi bấm Source.
# =====================================================================

suppressPackageStartupMessages({
  library(readxl)    # install.packages(c("readxl", "jsonlite"))
  library(jsonlite)
})

# Đảm bảo R đọc đúng tiếng Việt (tên cột "Mã MH", "Thứ"...) trên mọi máy
if (!l10n_info()$`UTF-8`) invisible(suppressWarnings(
  for (loc in c("C.UTF-8", "en_US.UTF-8", "Vietnamese_Vietnam.utf8"))
    if (Sys.setlocale("LC_CTYPE", loc) != "") break))

# Luôn làm việc trong thư mục chứa chính file build_tkb.R
# (để không ghi đè index.html của dự án khác đang mở trong RStudio)
script_dir <- tryCatch(dirname(normalizePath(sys.frame(1)$ofile)), error = function(e) NULL)
if (is.null(script_dir)) {
  a <- grep("^--file=", commandArgs(FALSE), value = TRUE)
  if (length(a)) script_dir <- dirname(normalizePath(sub("^--file=", "", a[1])))
}
if (!is.null(script_dir)) setwd(script_dir)
cat("Thư mục làm việc:", getwd(), "\n")

args        <- commandArgs(trailingOnly = TRUE)
sheet_tkb   <- "Sheet1"          # sheet tổng hợp TKB của khoa
xl_all <- list.files(pattern = "\\.xlsx$")
xl_all <- xl_all[!startsWith(xl_all, "~$")]
co_sheet <- function(f, sh) tryCatch(sh %in% excel_sheets(f), error = function(e) FALSE)

# File TKB gốc: tham số thứ 1, hoặc TKB_BM_HK262.xlsx, hoặc file .xlsx có sheet "Sheet1"
excel_file <- if (length(args) >= 1) args[1] else "TKB_BM_HK262.xlsx"
if (!file.exists(excel_file)) {
  goc <- Filter(function(f) co_sheet(f, sheet_tkb), xl_all)
  if (length(goc) == 1) {
    excel_file <- goc
  } else if (interactive()) {
    cat("Hãy chọn file Excel TKB gốc (có sheet", sheet_tkb, ")...\n")
    excel_file <- file.choose()
  } else stop("Không tìm thấy file Excel TKB trong ", getwd())
}
cat("File TKB:", excel_file, "\n")

# File điều chỉnh GV: các file .xlsx khác trong thư mục có cột "Mã LHP" và "GV mới"
# (vd BM_SX-Đieu_chinh_13.12.xlsx). Áp theo thứ tự ngày sửa file, file sau ghi đè file trước.
la_dieu_chinh <- function(f) {
  for (sh in tryCatch(excel_sheets(f), error = function(e) character())) {
    h <- suppressMessages(read_excel(f, sheet = sh, col_names = FALSE, n_max = 12, col_types = "text"))
    if (any(apply(h, 1, function(r) all(c("Mã LHP", "GV mới") %in% trimws(r))))) return(TRUE)
  }
  FALSE
}
dc_files <- if (length(args) >= 2) args[-1] else
  Filter(la_dieu_chinh, setdiff(xl_all, basename(excel_file)))
dc_files <- dc_files[order(file.mtime(dc_files))]
if (length(dc_files)) cat("File điều chỉnh:", paste(dc_files, collapse = ", "), "\n")

sheet_gv    <- "DS GIANG VIEN"   # dùng để bổ sung Mã GV còn thiếu
# Mục "Danh sách giảng viên HK262": các môn của bộ môn dưới đây + GV trưởng nhóm
sheet_nhom  <- "GV Truong nhom HP"                          # cột: Mã MH | Tên học phần | TÊN GV TRƯỞNG NHÓM HP
bm_ds       <- "Bộ môn Sản xuất sản phẩm đa phương tiện"   # dùng khi không có sheet trên
template    <- "template.html"
output_html <- "index.html"
# Link chia sẻ chính thức (để nút "Sao chép link" tạo link riêng cho từng GV).
# Để trống "" nếu đưa lên nơi khác như GitHub Pages.
share_url   <- "https://claude.ai/artifact/QfmcAPRKZzULrFnc354ey6"

# ---- Cấu hình học kỳ -------------------------------------------------
hoc_ky      <- "HK262"
tuan_dau    <- 19
ngay_tuan19 <- as.Date("2027-01-11")   # Thứ Hai của tuần 19
dot <- data.frame(
  ten  = c("Đợt 1", "Đợt 2", "Đợt 3"),
  tu   = c(19, 28, 34),
  den  = c(27, 33, 39)
)

# ---- Đọc dữ liệu -----------------------------------------------------
raw <- read_excel(excel_file, sheet = sheet_tkb, col_types = "text")
names(raw) <- trimws(names(raw))
cat("Đọc", nrow(raw), "dòng từ sheet", sheet_tkb, "\n")

s <- function(x) { x <- trimws(as.character(x)); x[is.na(x) | x %in% c("", "NA")] <- ""; x }
ma_gv <- function(x) sub("\\.0+$", "", s(x))          # 2001203334.0 -> 2001203334

df <- data.frame(
  mh    = s(raw[["Mã MH"]]),
  lhp   = s(raw[["Mã LHP"]]),
  hp    = s(raw[["Tên HP"]]),
  tc    = s(raw[["Số TC"]]),
  lop   = s(raw[["Mã Lớp"]]),
  khoa  = s(raw[["Khóa"]]),
  nganh = s(raw[["Tên Ngành"]]),
  thu   = s(raw[["Thứ"]]),
  tiet  = s(raw[["Tiết Học"]]),
  phong = s(raw[["Phòng"]]),
  gv    = ma_gv(raw[["Mã CBGD"]]),
  gvn   = s(raw[["Tên CBGD"]]),
  siso  = s(raw[["SiSoTKB"]]),
  suc   = s(raw[["Sức Chứa"]]),
  tuan  = s(raw[["Tuần học"]]),
  bm    = s(raw[["Khoa/Bộ môn"]]),
  dc    = s(raw[["Bộ môn điều chỉnh theo thực tế"]]),
  cn    = s(raw[["Ghi chú cập nhật"]]),
  stringsAsFactors = FALSE
)
df <- df[df$lhp != "" & df$thu != "" & df$tiet != "", ]

# ---- Áp dụng file điều chỉnh giảng viên ------------------------------
#  Mỗi dòng: Mã LHP | GV cũ | Mã GV mới | GV mới. Mã LHP "_05" áp cho cả các nhóm
#  con "_0501", "_0502"... Web chỉ hiện GV mới, không ghi lại lịch sử thay đổi.
#  (Cột "Ghi chú cập nhật" của TKB gốc cũng không đưa lên web.)
adj <- list()
for (f in dc_files) for (sh in excel_sheets(f)) {
  h  <- suppressMessages(read_excel(f, sheet = sh, col_names = FALSE, n_max = 12, col_types = "text"))
  hr <- which(apply(h, 1, function(r) all(c("Mã LHP", "GV mới") %in% trimws(r))))[1]
  if (is.na(hr)) next
  a <- read_excel(f, sheet = sh, skip = hr - 1, col_types = "text")
  names(a) <- trimws(names(a))
  col <- function(n) if (n %in% names(a)) s(a[[n]]) else rep("", nrow(a))
  a <- data.frame(mon = col("Môn"), lhp = col("Mã LHP"), thu = col("Thứ"), tiet = col("Tiết"),
                  tuan = col("Tuần học"), cu = col("GV cũ"), moi = col("GV mới"),
                  ma_moi = ma_gv(col("Mã GV mới")), gc = col("Ghi chú"))
  a <- a[a$lhp != "" & a$moi != "", ]
  nhan <- if (grepl("[0-9]", sh)) sh else sub("\\.xlsx$", "", basename(f))   # vd "Điều chỉnh GV 13.12"
  doi <- 0; san <- 0
  for (i in seq_len(nrow(a))) {
    idx <- grepl(paste0("^", gsub("([.])", "\\\\\\1", a$lhp[i]), "([0-9]{2})?$"), df$lhp)
    if (!any(idx)) { cat("  ! Không thấy LHP", a$lhp[i], "trong TKB\n"); next }
    if (all(df$gvn[idx] == a$moi[i])) { san <- san + 1; a$tt[i] <- "da_dung"; next }
    lech <- setdiff(unique(df$gvn[idx]), a$cu[i])
    if (a$cu[i] != "" && length(lech)) cat("  ! ", a$lhp[i], ": TKB đang ghi", paste(lech, collapse = ", "),
                                            "khác GV cũ", a$cu[i], "- vẫn đổi sang", a$moi[i], "\n")
    df$gv[idx]  <- a$ma_moi[i]
    df$gvn[idx] <- a$moi[i]
    a$tt[i] <- "doi"; doi <- doi + 1
  }
  if (is.null(a$tt)) a$tt <- character(nrow(a))
  a$tt[is.na(a$tt)] <- ""
  a$nhan <- nhan
  adj[[length(adj) + 1]] <- a
  cat("Điều chỉnh", shQuote(nhan), ":", doi, "lớp đổi GV,", san, "lớp TKB đã đúng sẵn\n")
}
adj <- if (length(adj)) do.call(rbind, adj) else NULL

# ---- Bổ sung Mã GV còn trống (có tên nhưng thiếu mã) ------------------
#  ưu tiên mã đã xuất hiện trong chính TKB, sau đó tới sheet DS GIANG VIEN
map_tkb <- unique(df[df$gv != "" & df$gvn != "", c("gvn", "gv")])
map_tkb <- map_tkb[!duplicated(map_tkb$gvn), ]
map_ds  <- tryCatch({
  d <- read_excel(excel_file, sheet = sheet_gv, col_types = "text")
  d <- data.frame(gvn = s(d[["Ten gv"]]), gv = ma_gv(d[["Ma gv"]]))
  d <- d[d$gv != "" & d$gvn != "" & grepl("^[0-9]+$", d$gv), ]
  d[!duplicated(d$gvn), ]
}, error = function(e) data.frame(gvn = character(), gv = character()))
ma_map <- rbind(map_tkb, map_ds[!map_ds$gvn %in% map_tkb$gvn, ])

thieu <- df$gv == "" & df$gvn != ""
df$gv[thieu] <- ma_map$gv[match(df$gvn[thieu], ma_map$gvn)]
df$gv[is.na(df$gv)] <- ""
cat("Bổ sung mã GV cho", sum(thieu & df$gv != ""), "dòng;",
    "còn", sum(df$gv == "" & df$gvn != ""), "dòng có tên nhưng chưa có mã\n")

# ---- Chuẩn hoá Thứ, Tiết, Tuần ---------------------------------------
thu_map <- c("Thứ Hai" = 2, "Thứ Ba" = 3, "Thứ Tư" = 4, "Thứ Năm" = 5,
             "Thứ Sáu" = 6, "Thứ Bảy" = 7, "Chủ Nhật" = 8, "Chủ nhật" = 8)
df$d  <- unname(thu_map[df$thu])
tt    <- regmatches(df$tiet, gregexpr("[0-9]+", df$tiet))
df$ts <- as.integer(sapply(tt, `[`, 1))
df$te <- as.integer(sapply(tt, function(v) if (length(v) > 1) v[2] else v[1]))
df$w  <- lapply(strsplit(df$tuan, "[,; ]+"), function(v) sort(unique(as.integer(v[v != ""]))))

loi <- is.na(df$d) | is.na(df$ts)
if (any(loi)) { cat("Bỏ qua", sum(loi), "dòng không đọc được Thứ/Tiết\n"); df <- df[!loi, ] }

# ---- Nén các chuỗi lặp lại (danh sách lớp, ngành, bộ môn) ------------
dict <- function(x) { u <- unique(x); list(u = u, i = match(x, u) - 1L) }
d_lop <- dict(df$lop); d_ng <- dict(df$nganh); d_bm <- dict(df$bm)

rows <- lapply(seq_len(nrow(df)), function(i) list(
  mh = df$mh[i], lhp = df$lhp[i], hp = df$hp[i], tc = df$tc[i],
  lop = d_lop$i[i], kh = df$khoa[i], ng = d_ng$i[i],
  d = df$d[i], ts = df$ts[i], te = df$te[i], p = df$phong[i],
  gv = df$gv[i], gvn = df$gvn[i], ss = df$siso[i], sc = df$suc[i],
  w = I(df$w[[i]]), bm = d_bm$i[i], dc = df$dc[i]
))

# ---- Danh sách môn cho mục "Danh sách giảng viên HK262" ------------
nhom <- tryCatch({
  d <- read_excel(excel_file, sheet = sheet_nhom, skip = 1, col_types = "text")
  names(d) <- trimws(names(d))
  cmh <- grep("^Mã MH$", names(d), value = TRUE)[1]
  chp <- grep("^Tên học phần$|^Tên HP$", names(d), value = TRUE)[1]
  ctn <- grep("TRƯỞNG NHÓM", toupper(names(d)), value = TRUE)[1]
  ctn <- names(d)[toupper(names(d)) == ctn][1]
  x <- data.frame(mh = s(d[[cmh]]), hp = s(d[[chp]]), tn = s(d[[ctn]]))
  x[grepl("^[0-9]{2}[A-Z]", x$mh), ]
}, error = function(e) NULL)
if (is.null(nhom) || nrow(nhom) == 0) {
  x <- unique(df[df$bm == bm_ds, c("mh", "hp")])
  nhom <- data.frame(mh = x$mh, hp = x$hp, tn = "")
  cat("Không đọc được sheet", sheet_nhom, "- lấy", nrow(nhom), "môn của", bm_ds, "\n")
} else cat("Danh sách giảng viên:", nrow(nhom), "môn (sheet", sheet_nhom, ")\n")
khong_co <- setdiff(nhom$mh, df$mh)
if (length(khong_co)) cat("Lưu ý: môn không có trong TKB:", paste(khong_co, collapse = ", "), "\n")
nhom$bm <- df$bm[match(nhom$mh, df$mh)]; nhom$bm[is.na(nhom$bm)] <- ""

data <- list(
  hk = hoc_ky, w0 = tuan_dau, d0 = format(ngay_tuan19),
  dot = dot, nguon = basename(excel_file),
  capnhat = format(Sys.time(), "%d/%m/%Y %H:%M"), share_url = share_url,
  lop = d_lop$u, ng = d_ng$u, bm = d_bm$u, nhom = nhom, rows = rows
)
js <- toJSON(data, auto_unbox = TRUE, dataframe = "rows")
js <- gsub("<", "\\\\u003c", js)                       # an toàn khi nhúng vào <script>

# ---- Ghép vào template -----------------------------------------------
html <- paste(readLines(template, encoding = "UTF-8", warn = FALSE), collapse = "\n")
html <- sub("/*__TKB_DATA__*/", js, html, fixed = TRUE)
writeLines(enc2utf8(html), output_html, useBytes = TRUE)

cat("Đã tạo", output_html, "—", nrow(df), "buổi học,",
    length(unique(df$lhp)), "LHP,", length(unique(df$gv[df$gv != ""])), "giảng viên\n")

# ---- (Tuỳ chọn) Đẩy bản mới lên GitHub Pages ---------------------------
#  Chỉ hỏi khi thư mục này đã được nối với GitHub (đã Source day_len_github.R
#  một lần). File Excel không bao giờ được đẩy lên (.gitignore chặn *.xlsx).
if (interactive() && dir.exists(".git") &&
    requireNamespace("gert", quietly = TRUE) && requireNamespace("gh", quietly = TRUE)) {
  ans <- readline("Đẩy index.html mới lên GitHub luôn? (y/n): ")
  if (tolower(trimws(ans)) == "y") {
    tok <- Sys.getenv("GITHUB_PAT")
    if (!nzchar(tok)) tok <- tryCatch(gh::gh_token(), error = function(e) "")
    if (!nzchar(tok)) {
      message("Chưa có GitHub token. Hãy Source file day_len_github.R một lần rồi chạy lại.")
    } else {
      me    <- gh::gh("/user", .token = tok)
      sig   <- gert::git_signature(me$login, paste0(me$id, "+", me$login, "@users.noreply.github.com"))
      gert::git_add(c("index.html", "build_tkb.R", "template.html"))
      if (nrow(gert::git_status(staged = TRUE)) > 0) {
        gert::git_commit(paste("Cap nhat TKB", format(Sys.time(), "%d/%m/%Y %H:%M")),
                         author = sig, committer = sig)
      }
      clean <- gert::git_remote_info("origin")$url
      authu <- sub("^https://", paste0("https://", me$login, ":", tok, "@"), clean)
      gert::git_remote_set_url(authu, "origin")
      res <- try(gert::git_push("origin", "refs/heads/main:refs/heads/main",
                                password = tok, verbose = FALSE), silent = TRUE)
      gert::git_remote_set_url(clean, "origin")
      if (inherits(res, "try-error")) message("Chưa đẩy được: ", conditionMessage(attr(res, "condition")))
      else message("Đã đẩy lên GitHub. Trang web tự cập nhật sau 1–2 phút: https://",
                   tolower(me$login), ".github.io/", basename(sub("\\.git$", "", clean)), "/")
    }
  }
}
