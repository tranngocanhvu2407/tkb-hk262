# =====================================================================
#  Day web "Lich giang HK262" (tra cuu TKB giang vien) len GitHub Pages
#
#  CACH DUNG: mo file nay trong RStudio roi bam nut "Source"
#             (hoac go trong R:  source(file.choose())  roi chon file nay)
#
#  - Lan dau: script mo trinh duyet de ban tao GitHub token (chi lam 1 lan).
#  - Cac lan sau: chi can Source file moi, web se tu cap nhat.
#  - Khong can cai Git; script tu cai 2 goi R: gert va gh.
# =====================================================================

REPO   <- "tkb-hk262"                               # ten repo, cung la duong dan cua web
FOLDER <- file.path(path.expand("~"), "tkb-hk262")  # noi luu ma nguon tren may ban (tach rieng voi nctt-web)
MSG    <- "Cap nhat lich giang HK262"               # ghi chu cho lan cap nhat nay

FILES <- list() # @@FILES@@

local({
  say <- function(...) message("[TKB] ", ...)
  for (p in c("gert", "gh")) if (!requireNamespace(p, quietly = TRUE)) install.packages(p)

  # ---- 1. GitHub token --------------------------------------------------
  ok_token <- function(t) isTRUE(nzchar(t)) && !inherits(try(gh::gh("/user", .token = t), silent = TRUE), "try-error")
  tok <- Sys.getenv("GITHUB_PAT")
  if (!ok_token(tok)) tok <- tryCatch(gh::gh_token(), error = function(e) "")
  if (!ok_token(tok)) {
    say("Can mot GitHub token (chi lam 1 lan).")
    say("Trinh duyet se mo trang tao token. Dang nhap GitHub, giu nguyen o 'repo' da duoc tick,")
    say("chon thoi han o muc Expiration, bam 'Generate token' roi copy chuoi bat dau bang ghp_")
    utils::browseURL("https://github.com/settings/tokens/new?scopes=repo&description=TKB%20web")
    tok <- trimws(readline("Dan token vao day roi nhan Enter: "))
    if (!ok_token(tok)) stop("Token khong hop le hoac thieu quyen 'repo'. Hay tao lai token roi Source lai file nay.")
    if (tolower(trimws(readline("Luu token tren may nay de lan sau khong phai nhap lai? (y/n): "))) == "y") {
      env <- file.path(path.expand("~"), ".Renviron")
      cat("\nGITHUB_PAT=", tok, "\n", file = env, append = TRUE, sep = "")
      say("Da luu token vao ", env)
    }
  }
  Sys.setenv(GITHUB_PAT = tok)
  me    <- gh::gh("/user", .token = tok)
  login <- me$login
  site  <- paste0("https://", tolower(login), ".github.io/", REPO, "/")
  base  <- getOption("tkb.git_base", NULL)   # chi dung khi kiem thu
  clean_url <- if (is.null(base)) paste0("https://github.com/", login, "/", REPO, ".git") else file.path(base, paste0(REPO, ".git"))
  auth_url  <- if (is.null(base)) paste0("https://", login, ":", tok, "@github.com/", login, "/", REPO, ".git") else clean_url
  sig <- gert::git_signature(login, paste0(me$id, "+", login, "@users.noreply.github.com"))

  # ---- 2. Repo tren GitHub ----------------------------------------------
  remote <- tryCatch(gh::gh("/repos/{owner}/{repo}", owner = login, repo = REPO, .token = tok), error = function(e) NULL)
  if (is.null(remote)) {
    say("Tao repo moi: ", login, "/", REPO)
    gh::gh("POST /user/repos", name = REPO, private = FALSE, homepage = site,
           description = "Tra cuu lich giang giang vien HK262", .token = tok)
  }

  # ---- 3. Thu muc ma nguon tren may -------------------------------------
  dir.create(FOLDER, showWarnings = FALSE, recursive = TRUE)
  if (!dir.exists(file.path(FOLDER, ".git"))) {
    has_commits <- !is.null(remote) && length(tryCatch(
      gh::gh("/repos/{owner}/{repo}/commits", owner = login, repo = REPO, per_page = 1, .token = tok),
      error = function(e) list())) > 0
    if (has_commits) {
      say("Tai lich su repo ve may...")
      tmp <- file.path(tempdir(), paste0("tkb-", format(Sys.time(), "%H%M%S")))
      gert::git_clone(auth_url, tmp, password = tok, verbose = FALSE)
      file.copy(file.path(tmp, ".git"), FOLDER, recursive = TRUE)
    } else {
      gert::git_init(FOLDER)
    }
  }

  # ---- 4. Ghi cac file cua web ------------------------------------------
  for (nm in names(FILES)) {
    h <- paste(FILES[[nm]], collapse = "")
    b <- if (nchar(h)) as.raw(strtoi(substring(h, seq(1, nchar(h), 2), seq(2, nchar(h), 2)), 16L)) else raw(0)
    f <- file.path(FOLDER, nm)
    dir.create(dirname(f), showWarnings = FALSE, recursive = TRUE)
    writeBin(if (length(b)) memDecompress(b, "gzip") else raw(0), f)
  }

  # ---- 5. Commit va day len ---------------------------------------------
  gert::git_add(names(FILES), repo = FOLDER)
  if (nrow(gert::git_status(repo = FOLDER)) > 0) {
    gert::git_commit(MSG, author = sig, committer = sig, repo = FOLDER)
  } else say("Khong co thay doi moi so voi lan truoc.")
  cur <- gert::git_branch(repo = FOLDER)
  if (!identical(cur, "main")) gert::git_branch_move(cur, "main", repo = FOLDER)
  if ("origin" %in% gert::git_remote_list(repo = FOLDER)$name) {
    gert::git_remote_set_url(auth_url, "origin", repo = FOLDER)
  } else gert::git_remote_add(auth_url, "origin", repo = FOLDER)
  on.exit(try(gert::git_remote_set_url(clean_url, "origin", repo = FOLDER), silent = TRUE), add = TRUE)
  say("Dang day len GitHub...")
  gert::git_push("origin", "refs/heads/main:refs/heads/main", set_upstream = TRUE,
                 password = tok, verbose = FALSE, repo = FOLDER)

  # ---- 6. Bat GitHub Pages ----------------------------------------------
  pages <- tryCatch(gh::gh("/repos/{owner}/{repo}/pages", owner = login, repo = REPO, .token = tok), error = function(e) NULL)
  if (is.null(pages)) {
    say("Bat GitHub Pages...")
    r <- try(gh::gh("POST /repos/{owner}/{repo}/pages", owner = login, repo = REPO,
                    source = list(branch = "main", path = "/"), .token = tok), silent = TRUE)
    if (inherits(r, "try-error")) say("Chua bat duoc Pages tu dong. Vao Settings > Pages cua repo, chon Branch: main, thu muc / (root), bam Save.")
  }

  say("XONG! Link web de gui cho giang vien (lan dau doi 1-2 phut de GitHub dung trang):")
  say("   ", site)
  say("Ma nguon: https://github.com/", login, "/", REPO, "   |   Thu muc tren may: ", normalizePath(FOLDER))
  utils::browseURL(site)
})
