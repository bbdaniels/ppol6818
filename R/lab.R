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
  msg <- if (n_miss == 0 && !any(status == "CHECK")) "Every answer is recorded, every note written and every exhibit saved. Commit and push"
         else if (n_miss == 0) "Everything is recorded. A CHECK line is worth a second look with your agent before you commit and push"
         else "Not complete yet: fill in every MISSING line, run run.R again, then commit and push"
  cat(sprintf("\n%s week-%02d.\n", msg, as.integer(week)))
  invisible(out)
}

# For each heading of notes.md, whether the student wrote text of their own
# under it (anything other than the template's placeholder lines).
lab_notes <- function(d) {
  f <- file.path(d, "notes.md")
  if (!file.exists(f)) return(list(`notes.md is missing` = FALSE))
  x <- readLines(f, warn = FALSE)
  h <- grep("^## ", x)
  if (!length(h)) return(list())
  ends <- c(h[-1] - 1, length(x))
  res <- lapply(seq_along(h), function(i) {
    body <- if (ends[i] > h[i]) x[(h[i] + 1):ends[i]] else character()
    body <- trimws(body[!grepl("^\\s*(<!--.*-->)?\\s*$", body)])
    body <- body[!grepl("^_Write here", body)]
    length(body) > 0
  })
  stats::setNames(res, sub("^## ", "", x[h]))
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
