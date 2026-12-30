# IPUMS USA from R: one function owns every extract a student or pair uses.
#
# The student (or the agent) writes the definition in run.R: the samples, the
# variables, and which people to keep, as IPUMS case selections, so IPUMS cuts
# the data before it is downloaded. ipums_get() then
#   1. reuses the saved copy when the definition has not changed;
#   2. otherwise downloads the course's own copy of the same extract, when
#      the course has prepared it (course_copy(); in a codespace,
#      ipums_preload() has usually fetched it already at start);
#   3. otherwise reuses an extract the course account already made from the
#      same definition (in a codespace every student shares the course's
#      IPUMS account, so the class's week 2 extract is made once), or submits
#      a new one and waits for it;
#   4. downloads it as compressed CSV, converts it once to Parquet with
#      DuckDB (streaming, so a large file never has to fit in memory), keeps
#      the codebook, and deletes the download;
#   5. replaces any older copy under the same name, and reports the size.
# ipums_read() then reads only the columns and rows asked for.
#
# The data stay in the project's data/ folder, which .gitignore keeps out of
# the repository and the slides and papers: microdata is never published.

ipums_dir <- function(dir) {
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  normalizePath(dir)
}

# A short fingerprint of what the definition asks IPUMS for: the collection,
# samples, variables with their case selections, and format, leaving out its
# description and submission state. It is taken from the definition's own
# fields, not from ipumsr's JSON writer, so the course's preparation run and
# every student's codespace find the same extract whatever ipumsr version each
# has (fields left empty are dropped, so an ipumsr that adds an empty field
# changes nothing). Names, and the values of a field, are sorted, so the order
# samples or variables are listed in does not matter either.
extract_hash <- function(def) {
  clean <- function(x) {
    if (is.list(x)) {
      x <- lapply(unclass(x), clean)
      x <- x[!vapply(x, function(v) is.null(v) || length(v) == 0, logical(1))]
      if (!is.null(names(x))) x <- x[order(names(x))]
      x
    } else if (is.character(x)) sort(unclass(x)) else unclass(x)
  }
  spec <- unclass(def)[setdiff(names(def), c("description", "submitted", "download_links", "number", "status"))]
  f <- tempfile(fileext = ".json")
  on.exit(unlink(f))
  # Written through a binary connection: in text mode Windows ends the line
  # with CR LF, so its fingerprint differed from the course image's and a
  # Windows computer would not have found the prepared extract.
  con <- file(f, "wb")
  writeLines(jsonlite::toJSON(clean(spec), auto_unbox = TRUE, digits = NA), con)
  close(con)
  substr(unname(tools::md5sum(f)), 1, 10)
}

ipums_key <- function() {
  if (!nzchar(Sys.getenv("IPUMS_API_KEY")))
    stop("No IPUMS key in this R session. ",
         if (in_codespace()) "The course key reaches every codespace; tell Sifat it is missing."
         else "Click Course setup in the PPOL 6818 section below the file list, or run ppol6818::setup().", call. = FALSE)
}

# A finished extract on the account made from the same definition whose
# files are still there, if any. IPUMS deletes microdata extract files 72
# hours after they are made (ipumsr's API article), so the course remakes
# each lab's extracts the day before the lab (course-admin prepare.R, run by the runner job ppol6818-extracts).
# An expired extract still reads "completed" but has no download links; it is
# skipped here without a warning.
find_extract <- function(hash, how_many = 200) {
  hist <- tryCatch(ipumsr::get_extract_history("usa", how_many = how_many), error = function(e) list())
  for (ext in hist) {
    if (grepl(paste0("[", hash, "]"), ext$description, fixed = TRUE) &&
        identical(ext$status, "completed") && length(ext$download_links))
      return(ext)
  }
  NULL
}

#' Get an IPUMS USA extract as a Parquet file in the project's data folder.
#'
#' @param name A short name for the extract, such as "acs_border". Rerunning
#'   with a changed definition replaces the copy saved under this name.
#' @param samples IPUMS USA sample ids, such as c("us2012a", "us2013a").
#' @param variables Variable names, or `ipumsr::var_spec()` calls for case
#'   selections, such as `ipumsr::var_spec("STATEFIP", case_selections = c("21", "47"))`.
#' @param ... Passed to `ipumsr::define_extract_micro()` (for example
#'   `data_quality_flags = TRUE`).
#' @param dir Where the data go, relative to the project.
#' @return The Parquet file's path, invisibly.
#' @export
ipums_get <- function(name, samples, variables, ..., dir = "data/ipums") {
  stopifnot(grepl("^[A-Za-z0-9_]+$", name))
  ipums_key()
  dir <- ipums_dir(dir)
  pq <- file.path(dir, paste0(name, ".parquet"))
  def <- ipumsr::define_extract_micro("usa", description = "ppol6818", samples = samples,
                                      variables = variables, data_format = "csv", ...)
  hash <- extract_hash(def)
  if (isTRUE(getOption("ppol6818.ipums_prepare"))) {
    # The course's preparation run (course-admin prepare.R): make
    # sure a downloadable extract exists on the course account, and stop.
    def$description <- sprintf("ppol6818 %s [%s]", name, hash)
    ext <- find_extract(hash)
    if (is.null(ext)) ext <- ipumsr::wait_for_extract(ipumsr::submit_extract(def), verbose = FALSE)
    message(sprintf("IPUMS extract '%s' ready on the course account: number %s", name, ext$number))
    # With a folder, the run also saves the course's copy there, as
    # <name>-<fingerprint>, for prepare.R to upload to course-data.
    # Not again when course-data already has it.
    out <- getOption("ppol6818.ipums_course_copy")
    if (!is.null(out) && !hash %in% course_assets()$hash)
      ipums_save(ext, def, paste0(name, "-", hash), hash, samples, ipums_dir(out))
    return(invisible(ext))
  }
  if (saved_copy(dir, name, hash)) return(invisible(pq))
  # The course's own copy of the same extract, when it has one: a download
  # from GitHub, much faster than going to IPUMS.
  got <- tryCatch(course_copy(name, hash, dir), error = function(e) NULL)
  if (!is.null(got)) return(invisible(pq))
  def$description <- sprintf("ppol6818 %s [%s]", name, hash)

  ext <- find_extract(hash)
  if (is.null(ext)) {
    message("Submitting IPUMS extract '", name, "'. IPUMS usually takes a few minutes.")
    ext <- ipumsr::wait_for_extract(ipumsr::submit_extract(def), verbose = FALSE)
  } else {
    message("Reusing IPUMS extract ", ext$number, ", made earlier from the same definition.")
  }
  ipums_save(ext, def, name, hash, samples, dir)
}

# Downloads a finished extract and saves it in `dir` as <name>.parquet, with
# its codebook <name>.xml and <name>.json (its fingerprint, number, samples,
# variables and rows). Both a student's ipums_get() and the course's
# preparation run, which saves the course's copy, come through here.
ipums_save <- function(ext, def, name, hash, samples, dir) {
  pq <- file.path(dir, paste0(name, ".parquet"))
  tmp <- tempfile("ipums")
  dir.create(tmp)
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
  ddi <- tryCatch(ipumsr::download_extract(ext, download_dir = tmp, progress = FALSE),
                  error = function(e) NULL)
  if (is.null(ddi)) {
    # Its files had expired: make it again.
    ext <- ipumsr::wait_for_extract(ipumsr::submit_extract(def), verbose = FALSE)
    ddi <- ipumsr::download_extract(ext, download_dir = tmp, progress = FALSE)
  }
  csv <- list.files(tmp, pattern = "\\.csv(\\.gz)?$", full.names = TRUE)
  if (length(csv) != 1) stop("The IPUMS download has no single CSV file: ", paste(list.files(tmp), collapse = ", "))

  con <- duckdb_con()
  on.exit(DBI::dbDisconnect(con, shutdown = TRUE), add = TRUE)
  part <- paste0(pq, ".part")
  DBI::dbExecute(con, sprintf("COPY (SELECT * FROM read_csv(%s)) TO %s (FORMAT parquet, COMPRESSION zstd)",
                              sql_str(csv), sql_str(part)))
  file.rename(part, pq)
  file.copy(ddi, file.path(dir, paste0(name, ".xml")), overwrite = TRUE)
  rows <- DBI::dbGetQuery(con, sprintf("SELECT count(*) AS n FROM read_parquet(%s)", sql_str(pq)))$n
  jsonlite::write_json(list(hash = hash, extract = ext$number, samples = samples,
                            variables = names(def$variables), rows = rows,
                            made = format(Sys.time(), "%Y-%m-%d %H:%M")),
                       file.path(dir, paste0(name, ".json")), auto_unbox = TRUE, pretty = TRUE)
  message(sprintf("IPUMS extract '%s': %s rows, %s on disk in %s",
                  name, format(rows, big.mark = ","), human_size(file.size(pq)), pq))
  invisible(pq)
}

saved_copy <- function(dir, name, hash) {
  meta <- file.path(dir, paste0(name, ".json"))
  file.exists(file.path(dir, paste0(name, ".parquet"))) && file.exists(meta) &&
    identical(tryCatch(jsonlite::read_json(meta)$hash, error = function(e) NULL), hash)
}

# The course's copies of its prepared extracts: assets of the release "data"
# in the private repository ppol-6818-2027/course-data, which every member of
# the course organization can read. The preparation run (course-admin
# prepare.R) uploads each as <name>-<fingerprint>.parquet, .xml and .json.
# Microdata never goes into git: the repository holds only a README.
course_data_repo <- "ppol-6818-2027/course-data"

# A codespace has GITHUB_TOKEN, which can read the course organization's
# repositories; elsewhere gh's sign-in, if any.
github_token <- function() {
  for (v in c("GITHUB_TOKEN", "GH_TOKEN")) if (nzchar(Sys.getenv(v))) return(Sys.getenv(v))
  if (!nzchar(Sys.which("gh"))) return("")
  tok <- suppressWarnings(tryCatch(system2("gh", c("auth", "token"), stdout = TRUE, stderr = FALSE),
                                   error = function(e) character()))
  if (length(tok) && is.null(attr(tok, "status"))) tok[1] else ""
}

github_handle <- function(token, accept = "application/vnd.github+json") {
  h <- curl::new_handle(failonerror = TRUE, connecttimeout = 10)
  curl::handle_setheaders(h, Authorization = paste("Bearer", token), Accept = accept,
                          `User-Agent` = "ppol6818")
  h
}

# The course's copies, one row per extract: its name, fingerprint, and the
# API address of each of its three files. NULL when GitHub cannot be reached
# or does not answer with the release (an error page, for instance).
course_assets <- function(token = github_token()) {
  if (!nzchar(token)) return(NULL)
  r <- tryCatch(curl::curl_fetch_memory(sprintf("https://api.github.com/repos/%s/releases/tags/data", course_data_repo),
                                        handle = github_handle(token)),
                error = function(e) NULL)
  if (is.null(r) || r$status_code != 200) return(NULL)
  assets <- tryCatch(jsonlite::fromJSON(rawToChar(r$content), simplifyVector = FALSE)$assets,
                     error = function(e) NULL)
  if (!is.list(assets) || !length(assets)) return(NULL)
  files <- vapply(assets, `[[`, "", "name")
  urls <- stats::setNames(vapply(assets, `[[`, "", "url"), files)
  sizes <- stats::setNames(vapply(assets, function(a) as.numeric(a$size), 0), files)
  stems <- sub("\\.parquet$", "", grep("-[0-9a-f]{10}\\.parquet$", files, value = TRUE))
  stems <- stems[paste0(stems, ".xml") %in% files & paste0(stems, ".json") %in% files]
  if (!length(stems)) return(NULL)
  data.frame(stem = stems, name = sub("-[0-9a-f]{10}$", "", stems), hash = sub("^.*-", "", stems),
             parquet = urls[paste0(stems, ".parquet")], xml = urls[paste0(stems, ".xml")],
             json = urls[paste0(stems, ".json")], size = sizes[paste0(stems, ".parquet")],
             row.names = NULL, stringsAsFactors = FALSE)
}

# Saves the course's copy of the extract with this fingerprint in `dir` under
# `name`; NULL when the course has none. The .json comes last, so an
# unfinished download never passes for a saved copy. While it runs,
# <name>.fetching holds its process id and that process's start time: if a
# fetch already running (ipums_preload() at codespace start) is saving it,
# this waits for that one instead of downloading it twice. A mark left by a
# download that was killed (a codespace stopped mid-download) is stale: after
# a restart its process id may belong to another process, but the start time
# no longer matches, so the mark is deleted and the download goes ahead.
course_copy <- function(name, hash, dir, assets = course_assets(), quiet = FALSE) {
  mark <- file.path(dir, paste0(name, ".fetching"))
  fetching <- function() {
    if (!file.exists(mark)) return(FALSE)
    m <- suppressWarnings(tryCatch(readLines(mark, n = 2, warn = FALSE), error = function(e) character()))
    pid <- suppressWarnings(as.integer(m[1]))
    start <- if (!is.na(pid)) proc_start(pid) else NA_character_
    live <- length(m) == 2 && !is.na(pid) && pid != Sys.getpid() && !is.na(start) && identical(start, m[2])
    if (!live) unlink(mark)
    live
  }
  if (fetching()) {
    if (!quiet) message("The course's copy of '", name, "' is already downloading; waiting for it.")
    while (fetching()) Sys.sleep(2)
    if (saved_copy(dir, name, hash)) return(report_copy(dir, name, quiet))
  }
  if (is.null(assets)) return(NULL)
  a <- assets[assets$hash == hash, , drop = FALSE]
  if (!nrow(a)) return(NULL)
  a <- a[1, ]
  token <- github_token()
  get <- function(url, dest) curl::curl_download(url, dest, quiet = TRUE,
                                                 handle = github_handle(token, "application/octet-stream"))
  if (!quiet) message("Downloading the course's copy of IPUMS extract '", name, "' (", human_size(a$size), ").")
  pq <- file.path(dir, paste0(name, ".parquet"))
  part <- paste0(pq, ".part")
  meta <- file.path(dir, paste0(name, ".json"))
  writeLines(c(as.character(Sys.getpid()), proc_start("self")), mark)
  on.exit(unlink(c(mark, part, paste0(meta, ".part"))), add = TRUE)
  unlink(meta)
  get(a$parquet, part)
  get(a$xml, file.path(dir, paste0(name, ".xml")))
  get(a$json, paste0(meta, ".part"))
  file.rename(part, pq)
  file.rename(paste0(meta, ".part"), meta)
  if (!saved_copy(dir, name, hash)) return(NULL)
  report_copy(dir, name, quiet)
}

# The start time of a process (field 22 of /proc/<pid>/stat, counted after
# the last ")" so that a process name with spaces does not shift the
# fields); NA where there is no /proc, as on a Mac or Windows computer, and
# for a process that has ended but not been collected (state Z, field 3),
# which will never finish its download.
proc_start <- function(pid) {
  s <- tryCatch(readLines(sprintf("/proc/%s/stat", pid), n = 1, warn = FALSE),
                warning = function(w) character(), error = function(e) character())
  if (!length(s)) return(NA_character_)
  f <- strsplit(trimws(sub("^.*\\)", "", s)), " +")[[1]]
  if (length(f) >= 20 && f[1] != "Z") f[20] else NA_character_
}

report_copy <- function(dir, name, quiet) {
  pq <- file.path(dir, paste0(name, ".parquet"))
  rows <- jsonlite::read_json(file.path(dir, paste0(name, ".json")))$rows
  if (!quiet) message(sprintf("IPUMS extract '%s': %s rows, %s on disk in %s",
                              name, format(rows, big.mark = ","), human_size(file.size(pq)), pq))
  invisible(pq)
}

#' Fetch the course's prepared IPUMS extracts into a project's data folder.
#'
#' Every extract the course has prepared is downloaded into `dir`, so a lab's
#' `ipums_get()` finds it already there. An extract already saved under its
#' name is left as it is. A codespace runs this in the background each time
#' it starts.
#' @param dir The folder; by default, in a codespace, data/ipums in the
#'   codespace's own repository.
#' @return The names fetched, invisibly.
#' @export
ipums_preload <- function(dir = NULL) {
  if (is.null(dir)) {
    if (!in_codespace()) stop("Give the folder, for example ipums_preload(\"data/ipums\").", call. = FALSE)
    dir <- file.path("/workspaces", Sys.getenv("RepositoryName"), "data", "ipums")
  }
  assets <- course_assets()
  if (is.null(assets)) return(invisible(character()))
  dir <- ipums_dir(dir)
  got <- character()
  for (i in seq_len(nrow(assets))) {
    name <- assets$name[i]
    if (file.exists(file.path(dir, paste0(name, ".parquet")))) next
    r <- tryCatch(course_copy(name, assets$hash[i], dir, assets), error = function(e) {
      message(name, ": ", conditionMessage(e))
      NULL
    })
    if (!is.null(r)) got <- c(got, name)
  }
  invisible(got)
}

# Starts ipums_preload() in its own process, so the console never waits on it.
ipums_preload_start <- function() {
  if (!in_codespace() || !nzchar(Sys.which("setsid"))) return(invisible())
  system2("setsid", c("-f", rscript_path(), "-e", shQuote("ppol6818::ipums_preload()")),
          stdout = "/tmp/ppol6818-preload.log", stderr = "/tmp/ppol6818-preload.log", wait = FALSE)
  invisible()
}

#' Read an IPUMS extract saved by ipums_get(), only the columns and rows you need.
#'
#' @param name The extract's name.
#' @param columns Column names to keep (all when NULL).
#' @param where A SQL condition on the rows, such as "AGE BETWEEN 19 AND 64 AND STATEFIP IN (21, 47)".
#' @param dir Where ipums_get() saved it.
#' @return A data frame.
#' @export
ipums_read <- function(name, columns = NULL, where = NULL, dir = "data/ipums") {
  pq <- file.path(dir, paste0(name, ".parquet"))
  if (!file.exists(pq)) stop("No extract named '", name, "' in ", dir, ". Run its ipums_get() first.", call. = FALSE)
  con <- duckdb_con()
  on.exit(DBI::dbDisconnect(con, shutdown = TRUE))
  cols <- if (length(columns)) paste(sprintf('"%s"', columns), collapse = ", ") else "*"
  sql <- sprintf("SELECT %s FROM read_parquet(%s)%s", cols, sql_str(pq),
                 if (length(where) && nzchar(where)) paste(" WHERE", where) else "")
  DBI::dbGetQuery(con, sql)
}

#' The value labels of one variable in a saved IPUMS extract, from its codebook.
#' @param name The extract's name.
#' @param var The variable, such as "HCOVANY".
#' @param dir Where ipums_get() saved it.
#' @export
ipums_labels <- function(name, var, dir = "data/ipums") {
  ddi <- ipumsr::read_ipums_ddi(file.path(dir, paste0(name, ".xml")))
  ipumsr::ipums_val_labels(ddi, var)
}

duckdb_con <- function() {
  con <- DBI::dbConnect(duckdb::duckdb(shared_home = FALSE))
  # Keep well inside a codespace's memory; DuckDB spills to disk beyond it.
  DBI::dbExecute(con, "SET memory_limit = '2GB'")
  DBI::dbExecute(con, sprintf("SET temp_directory = %s", sql_str(tempdir())))
  con
}

sql_str <- function(x) paste0("'", gsub("'", "''", x), "'")

human_size <- function(bytes) {
  u <- c("B", "KB", "MB", "GB")
  i <- max(1, min(4, floor(log(max(bytes, 1), 1024)) + 1))
  sprintf("%.1f %s", bytes / 1024^(i - 1), u[i])
}

# The setup check's line: how much course data sits in this codespace or
# course folder. Codespace storage counts every file, and each student's
# allowance is about 15 GB, of which the course image uses about 8.
check_data <- function() {
  roots <- if (in_codespace()) list.dirs("/workspaces", recursive = FALSE) else course_dir()
  roots <- roots[!grepl("/\\.", roots)]
  data <- unlist(lapply(roots, function(r) list.files(file.path(r, "data"), recursive = TRUE, full.names = TRUE)))
  total <- sum(file.size(data), na.rm = TRUE)
  if (total > 3 * 1024^3)
    return(list(ok = FALSE, detail = paste(human_size(total), "of data: delete extracts you no longer use, or narrow them with case selections")))
  list(ok = TRUE, detail = paste(human_size(total), "of data"))
}
