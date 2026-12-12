# Tao file day_len_github.R tu cac file cua du an.
# Chay trong thu muc goc cua du an:  Rscript tools/build_push_script.R
# Ket qua: day_len_github.R (nhung toan bo file duoi dang gzip + hex, chi gom ky tu ASCII).

files <- c("index.html", "README.md", "CLAUDE.md", ".nojekyll", ".gitignore",
           "build_tkb.R", "template.html",
           "tools/day_len_github_template.R", "tools/build_push_script.R")
# Khong dua file Excel len GitHub (sheet DS GIANG VIEN co email, so dien thoai).
enc <- function(f) {
  n <- file.info(f)$size
  if (n == 0) return('""')
  h <- paste(as.character(memCompress(readBin(f, "raw", n), "gzip")), collapse = "")
  parts <- substring(h, seq(1, nchar(h), 2000), pmin(seq(2000, nchar(h) + 1999, 2000), nchar(h)))
  paste0("c(\n", paste0('  "', parts, '"', collapse = ",\n"), "\n)")
}
body <- paste0("FILES <- list(\n",
               paste0('"', files, '" = ', vapply(files, enc, ""), collapse = ",\n"),
               "\n)")
tpl <- readLines("tools/day_len_github_template.R", encoding = "UTF-8")
i <- which(tpl == "FILES <- list() # @@FILES@@")
stopifnot(length(i) == 1)
out <- c(tpl[seq_len(i - 1)], body, tpl[(i + 1):length(tpl)])
writeLines(out, "day_len_github.R", useBytes = TRUE)
message("Da tao day_len_github.R (", round(file.info("day_len_github.R")$size / 1024), " KB)")
