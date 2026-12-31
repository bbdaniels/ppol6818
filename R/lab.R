# A week's lab answers: record them from run.R and check the public ones.
#
# Each lab ships week-NN/notes.md, and a lab with answers also ships
# week-NN/answers-spec.csv (columns id, description, kind, target,
# tolerance). run.R ends with
#   ppol6818::lab_answers(2, unins_ky_2013 = ky13, did_coef = coef(m)[["treat"]], ...)
# which writes week-NN/answers.csv and prints one line per answer: PASS or
# CHECK for a public answer (its target is in the starter), "recorded" for a
# private one (the course checks it), MISSING for an id not given. A lab
# without answers ends with ppol6818::lab_answers(7), which writes nothing.
# Either way it then checks that notes.md has the student's own text under
# every heading, and that every exhibit week-NN/exhibits.csv names (columns
# file, description: the lab's table and figure) has been written.

lab_week_dir <- function(week, dir = NULL) {
  wk <- sprintf("week-%02d", as.integer(week))
  cands <- c(dir, file.path(getwd(), wk), file.path(codespace_repo()$dir, wk))
  for (d in cands) if (!is.null(d) && any(file.exists(file.path(d, c("answers-spec.csv", "notes.md"))))) return(normalizePath(d))
  stop("Cannot find ", wk, "/notes.md. Run run.R from your lab repository, where the R console starts.", call. = FALSE)
}

#' Record a lab's answers in week-NN/answers.csv and check the public ones.
#'
#' @param week The lab's week number.
#' @param ... One named value per answer id in week-NN/answers-spec.csv;
#'   none for a lab without answers.
#' @param dir The week's folder, if not week-NN in the working directory.
#' @return The answers, invisibly, as a data frame.
#' @export
lab_answers <- function(week, ..., dir = NULL) {
  d <- lab_week_dir(week, dir)
  given <- list(...)
  spec_file <- file.path(d, "answers-spec.csv")
  if (!file.exists(spec_file)) {
    if (length(given)) stop("Week ", week, " has no answers to record: run ppol6818::lab_answers(", week, ") with nothing else.", call. = FALSE)
    spec <- data.frame(id = character(), description = character(), kind = character(), target = numeric(), tolerance = numeric())
  } else spec <- utils::read.csv(spec_file, stringsAsFactors = FALSE)
  bad <- setdiff(names(given), spec$id)
  if (length(bad) || (length(given) && any(!nzchar(names(given) %||% "")))) {
    stop("Not an answer for week ", week, ": ", paste(bad, collapse = ", "),
         ". The answers are: ", paste(spec$id, collapse = ", "), call. = FALSE)
  }
  value <- vapply(spec$id, function(id) {
    v <- given[[id]]
    if (is.null(v) || length(v) == 0 || (length(v) == 1 && is.na(v))) return(NA_real_)
    if (length(v) != 1 || !is.numeric(v)) stop(id, " must be one number, not ", class(v)[1], " of length ", length(v), call. = FALSE)
    as.numeric(v)
  }, 0)
  out <- data.frame(id = spec$id, value = unname(value), stringsAsFactors = FALSE)
  if (nrow(spec)) {
    utils::write.csv(out, file.path(d, "answers.csv"), row.names = FALSE)
    cat(sprintf("\nWeek %d lab answers, written to %s\n", as.integer(week), file.path(basename(d), "answers.csv")))
  } else cat(sprintf("\nWeek %d lab: notes and exhibits\n", as.integer(week)))
  status <- character(nrow(spec))
  for (i in seq_len(nrow(spec))) {
    v <- value[i]
    if (is.na(v)) {
      status[i] <- "MISSING"; detail <- spec$description[i]
    } else if (spec$kind[i] == "public") {
      gap <- v - spec$target[i]
      status[i] <- if (abs(gap) <= spec$tolerance[i]) "PASS" else "CHECK"
      # A count (tolerance 0) prints as a whole number, never as 1e+05, and a
      # value that is not whole prints in full, so 25207.4 does not look like
      # 25207; a rate keeps decimals.
      count <- spec$tolerance[i] == 0
      f <- function(x, sign = "") if (!count) sprintf(paste0("%", sign, ".1f"), x)
        else if (x == round(x)) sprintf(paste0("%", sign, ".0f"), x)
        else trimws(formatC(x, format = "fg", digits = 10, flag = sign))
      v_fmt <- if (count) f(v) else sprintf("%.2f", v)
      gap_fmt <- if (count) f(gap, "+") else sprintf("%+.2f", gap)
      detail <- if (status[i] == "PASS") sprintf("%s (target %s, within %s)", v_fmt, f(spec$target[i]), f(spec$tolerance[i]))
                else sprintf("%s is %s from the target %s (margin %s)", v_fmt, gap_fmt, f(spec$target[i]), f(spec$tolerance[i]))
    } else {
      status[i] <- "recorded"; detail <- sprintf("%.3f", v)
    }
    cat(sprintf("  %-18s %-8s  %s\n", spec$id[i], status[i], detail))
  }
  notes <- lab_notes(d)
  for (h in names(notes)) cat(sprintf("  %-18s %-8s  %s\n", "notes.md", if (notes[[h]]) "written" else "MISSING", h))
  ex <- lab_exhibits(d)
  for (f in names(ex)) cat(sprintf("  %-18s %-8s  %s\n", f, if (ex[[f]]) "written" else "MISSING", attr(ex, "description")[[f]]))

  n_miss <- sum(status == "MISSING") + sum(!as.logical(unlist(notes))) + sum(!as.logical(unlist(ex)))
  msg <- if (n_miss == 0 && !any(status == "CHECK")) "Every answer is recorded, every note written and every exhibit saved. Check on GitHub that the last save holds"
         else if (n_miss == 0) "Everything is recorded. A CHECK line is worth a second look with your agent. Then check on GitHub that the last save holds"
         else "Not complete yet: fill in every MISSING line, run run.R again, then check on GitHub that the last save holds"
  cat(sprintf("\n%s week-%02d.\n", msg, as.integer(week)))
  invisible(out)
}

# For each heading of notes.md, whether the student wrote text of their own
# under it (anything other than the template's placeholder lines). Matching
# is loose, so a small slip is not read as a missing note (Ben, 2026-12-03,
# panel 6.3), and it lives here alone: the student's check (lab_answers())
# and the teaching team's (admin.R, through lab_notes_written()) use it, so
# they agree.
#   - A heading is any line of two or more #, with or without a space after
#     them and with any # after the text: "### The error" and "##The error ##"
#     are both the heading "The error". The title (one #) is not.
#   - Under a heading is everything down to the next heading of its level or
#     a higher one, so a student's own ### subheadings inside a section keep
#     their text in it. A heading line itself is not text.
#   - A placeholder is a line that is still the whole italic _Write here..._
#     line. Text typed after it on the same line, or a line where the
#     underscores were removed, is the student's own.
lab_notes <- function(d) {
  f <- file.path(d, "notes.md")
  if (!file.exists(f)) return(list(`notes.md is missing` = FALSE))
  x <- readLines(f, warn = FALSE)
  # Lines inside a code fence are never headings.
  fence <- cumsum(grepl("^\\s*(```|~~~)", x)) %% 2 == 1 | grepl("^\\s*(```|~~~)", x)
  m <- regmatches(x, regexec("^\\s{0,3}(#{2,})\\s*(.*?)\\s*#*\\s*$", x, perl = TRUE))
  is_h <- lengths(m) == 3 & !fence
  is_h[is_h] <- nzchar(vapply(m[is_h], `[`, "", 3))
  h <- which(is_h)
  if (!length(h)) return(list())
  level <- nchar(vapply(m[h], `[`, "", 2))
  own <- !is_h & !grepl("^\\s*(<!--.*-->)?\\s*$", x) & !notes_placeholder(x)
  res <- lapply(seq_along(h), function(i) {
    later <- which(seq_along(h) > i & level <= level[i])
    end <- if (length(later)) h[later[1]] - 1 else length(x)
    end > h[i] && any(own[(h[i] + 1):end])
  })
  stats::setNames(res, vapply(m[h], `[`, "", 3))
}

# A line that is still the template's placeholder: the whole line in
# italics, starting "_Write here".
notes_placeholder <- function(x) grepl("^\\s*_Write here.*_\\s*$", x)

# A heading as it is matched: case, spacing, emphasis marks, curly quotes
# and trailing punctuation do not count.
notes_key <- function(h) {
  h <- gsub("[\u2018\u2019]", "'", tolower(h))
  h <- gsub("[\u201c\u201d]", "\"", h)
  h <- gsub("[*_`]", "", h)
  h <- gsub("\\s+", " ", trimws(h))
  sub("[[:space:][:punct:]]+$", "", h)
}

# For each heading of the starter's notes.md (starter_dir), whether the
# student's notes.md (student_dir) has text of their own under a heading
# that matches it (notes_key()). A heading the student removed counts as not
# written. Used by the teaching team's check (admin.R).
lab_notes_written <- function(student_dir, starter_dir) {
  want <- names(lab_notes(starter_dir))
  have <- if (file.exists(file.path(student_dir, "notes.md"))) lab_notes(student_dir) else list()
  keys <- notes_key(names(have))
  stats::setNames(vapply(want, function(w) any(unlist(have[keys == notes_key(w)])), TRUE), want)
}

# For each exhibit week-NN/exhibits.csv names (the lab's table and figure),
# whether the file exists. Names are relative to the week's folder; the
# descriptions ride along as an attribute for printing.
lab_exhibits <- function(d) {
  f <- file.path(d, "exhibits.csv")
  if (!file.exists(f)) return(list())
  ex <- utils::read.csv(f, stringsAsFactors = FALSE)
  res <- stats::setNames(lapply(ex$file, function(x) file.exists(file.path(d, x))), ex$file)
  attr(res, "description") <- stats::setNames(as.list(ex$description), ex$file)
  res
}
