# Tests the loose reading of a lab's notes.md (lab_notes(), notes_key(),
# lab_notes_written()): close variants of a heading match the starter's,
# an answer typed on the _Write here line counts, the untouched placeholder
# does not, and a student's own subheadings keep their text in the section.
# Run with Rscript tests/notes.R once the package is installed.
stopifnot(requireNamespace("ppol6818", quietly = TRUE))
ns <- asNamespace("ppol6818")
tmp <- tempfile(); starter <- file.path(tmp, "starter"); student <- file.path(tmp, "student")
dir.create(starter, recursive = TRUE); dir.create(student)
writeLines(c("# Week 9 lab notes", "", "Your own words.", "",
             "## The error in find-the-error.R", "", "_Write here: what the error is (`es_3`)._", "",
             "## Don't know, refused, other and attention", "", "_Write here: which codes._", "",
             "## Is the design worth running?", "", "_Write here: yes or no._", "",
             "## The minimum detectable effect", "", "_Write here: the effect._", "",
             "## The roster merge", "", "_Write here: the merge._", "",
             "## The simulation", "", "_Write here: the simulation._"),
           file.path(starter, "notes.md"))
check <- function(lines, expect) {
  writeLines(lines, file.path(student, "notes.md"))
  got <- ns$lab_notes_written(student, starter)
  if (!identical(unname(got), expect)) {
    print(got); stop("expected ", paste(expect, collapse = " "), call. = FALSE)
  }
}
# The starter itself: nothing written.
check(readLines(file.path(starter, "notes.md")), rep(FALSE, 6))
check(c("# Week 9 lab notes",
        "### the error in find-the-error.r:", "_Write here: what the error is (`es_3`)._ It drops the weights.",
        "##Don’t Know, Refused, Other and Attention ##", "Write here: they are coded 97 to 99.",
        "##   Is the design worth running", "_Write here: yes or no.", "",
        "## **The minimum detectable effect.**", "", "### My working", "It is 0.04.",
        "## The roster merge", "_Write here: the merge._",
        "## The simulation", "```", "## Not a heading, inside a code block", "```"),
      c(TRUE, TRUE, TRUE, TRUE, FALSE, TRUE))
stopifnot(!any(grepl("Not a heading", names(ns$lab_notes(student)))))
# Text inside an italic placeholder the student kept whole is still read as
# the placeholder: the check cannot tell it from the template's.
check(c("## The simulation", "_Write here: 500 draws._"), rep(FALSE, 6))
stopifnot(identical(ns$notes_key(c("  ## x", "The Error!! ", "Don’t")), c("## x", "the error", "don't")))
# The student's own check names the student's headings.
stopifnot(identical(names(ns$lab_notes(student)), "The simulation"))
unlink(tmp, recursive = TRUE)
cat("Notes tests passed\n")
