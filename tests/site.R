# Tests the steps build_site() takes before Quarto renders: reading the
# pages from _quarto.yml, finding the exhibits a page shows, stopping on a
# missing one, and pulling a partner's work without losing local work;
# also how the lab check prints its answers.
# Needs git; not Quarto. Run with Rscript tests/site.R once the package is
# installed. The full build (the PDFs and their pages) is tested against the
# pair template, not here.
stopifnot(requireNamespace("ppol6818", quietly = TRUE))
ns <- asNamespace("ppol6818")
stops_with <- function(expr, pattern) {
  msg <- tryCatch({ expr; "" }, error = conditionMessage)
  if (!grepl(pattern, msg, fixed = TRUE)) stop("Expected a stop with \"", pattern, "\", got: ", msg)
  invisible(msg)
}
git <- function(dir, ...) {
  r <- ns$git_run(dir, c(...))
  if (r$status != 0) stop("git ", paste(c(...), collapse = " "), " failed: ", r$out)
  invisible(r$out)
}
Sys.setenv(GIT_AUTHOR_NAME = "Test", GIT_AUTHOR_EMAIL = "test@example.com",
           GIT_COMMITTER_NAME = "Test", GIT_COMMITTER_EMAIL = "test@example.com")
tmp <- tempfile("site-test-"); dir.create(tmp)
owd <- setwd(tmp)

# A pair repository in miniature, in the weekly layout: slides/ and papers/
# one folder down, showing exhibits through ../exhibits/.
dir.create("slides"); dir.create("papers"); dir.create("R"); dir.create("exhibits")
writeLines(c("project:", "  type: website", "  render:", "    - index.qmd", "    - slides/*.qmd", "    - papers/*.qmd",
             "", "format: html"), "_quarto.yml")
writeLines(c("# Plan", "<!-- ![](exhibits/commented.png) -->", "![A figure](exhibits/week02.png)",
             "[a link](https://example.com/x.png) ![remote](https://example.com/y.png)"), "index.qmd")
writeLines(c("## Table slide", "::: {layout=\"[50,50]\"}", "- A point.", "", "{{< include ../exhibits/week-04-table1.md >}}", ":::"),
           "slides/week-04.qmd")
writeLines(c("---", "title: x", "---", "![Caption with a [link](https://example.com).](../exhibits/week-05-trends.png){#fig-a}",
             "::: {#tbl-a}", "{{< include ../exhibits/week-04-table1.md >}}", "", "Caption.", ":::",
             "![](../exhibits/sample.png)",
             "```", "![](../exhibits/in-code.png)", "```", "<!--", "{{< include ../exhibits/in-comment.md >}}", "-->"), "papers/midterm.qmd")
writeLines("# Week 4", "R/week-04.R")
writeLines("x", "exhibits/week02.png")

inputs <- ns$project_inputs()
cat("pages:", inputs, "\n")
stopifnot(identical(sort(inputs), c("index.qmd", "papers/midterm.qmd", "slides/week-04.qmd")))
stopifnot(identical(ns$exhibit_refs("index.qmd"), "exhibits/week02.png"))
stopifnot(identical(ns$exhibit_refs("slides/week-04.qmd"), "exhibits/week-04-table1.md"))
stopifnot(identical(ns$exhibit_refs("papers/midterm.qmd"),
                    c("exhibits/week-05-trends.png", "exhibits/sample.png", "exhibits/week-04-table1.md")))
msg <- stops_with(ns$check_exhibits(inputs), "exhibits/week-04-table1.md, in slides/week-04.qmd: made by R/week-04.R")
cat(msg, "\n")
# No R/week-05.R yet, and no week in the name: run.R makes them.
stops_with(ns$check_exhibits(inputs), "exhibits/week-05-trends.png, in papers/midterm.qmd: made by run.R")
stops_with(ns$check_exhibits(inputs), "exhibits/sample.png, in papers/midterm.qmd: made by run.R")
for (f in c("week-05-trends.png", "sample.png")) writeLines("x", file.path("exhibits", f))
writeLines("| a |\n|---|\n| 1 |", "exhibits/week-04-table1.md")
stopifnot(isTRUE(ns$check_exhibits(inputs)))

# A slide file or paper the build did not make a PDF of.
stops_with(ns$check_papers(inputs), "The build made no docs/slides/week-04.pdf. Keep the line `format: deck-typst` in slides/_metadata.yml")
dir.create("docs/slides", recursive = TRUE); writeLines("x", "docs/slides/week-04.pdf")
stops_with(ns$check_papers(inputs), "The build made no docs/papers/midterm.pdf. Keep the line `format: paper-typst` in the front matter of papers/midterm.qmd")
dir.create("docs/papers"); writeLines("x", "docs/papers/midterm.pdf")
stopifnot(isTRUE(ns$check_papers(inputs)))
unlink("docs", recursive = TRUE)

# Pulling: a bare repository stands in for GitHub; A is the student, B the partner.
git(".", "init", "-q", "-b", "main"); git(".", "add", "-A"); git(".", "commit", "-qm", "seed")
git(tmp, "clone", "-q", "--bare", tmp, file.path(tmp, "origin.git"))
git(tmp, "clone", "-q", file.path(tmp, "origin.git"), file.path(tmp, "A"))
git(tmp, "clone", "-q", file.path(tmp, "origin.git"), file.path(tmp, "B"))
A <- file.path(tmp, "A"); B <- file.path(tmp, "B")

# No upstream: the build goes on with the files as they are.
git(tmp, "init", "-q", file.path(tmp, "solo"))
stopifnot(isFALSE(ns$pull_partner(file.path(tmp, "solo"))))

# The partner's commit comes in; the student's uncommitted edit stays.
cat("Partner's line.\n", file = file.path(B, "index.qmd"), append = TRUE)
git(B, "commit", "-qam", "Partner"); git(B, "push", "-q")
cat("Student's note.\n", file = file.path(A, "R/week-04.R"), append = TRUE)
stopifnot(isTRUE(ns$pull_partner(A)))
stopifnot(any(grepl("Partner's line.", readLines(file.path(A, "index.qmd")))))
stopifnot(any(grepl("Student's note.", readLines(file.path(A, "R/week-04.R")))))
git(A, "checkout", "-q", "R/week-04.R")

# A local commit that clashes: the build stops and nothing changes.
writeLines("partner", file.path(B, "exhibits/week02.png")); git(B, "commit", "-qam", "B"); git(B, "push", "-q")
writeLines("student", file.path(A, "exhibits/week02.png")); git(A, "commit", "-qam", "A")
head <- git(A, "rev-parse", "HEAD")
stops_with(ns$pull_partner(A), "clashes with your changes, so the build stopped. Nothing was changed.")
stopifnot(identical(git(A, "rev-parse", "HEAD"), head), !nzchar(git(A, "status", "--porcelain")))
git(A, "reset", "-q", "--hard", "origin/main")
git(A, "pull", "-q", "--rebase")

# An uncommitted edit that clashes: the build stops; the edit is in git's stash.
writeLines("partner 2", file.path(B, "exhibits/week02.png")); git(B, "commit", "-qam", "B2"); git(B, "push", "-q")
writeLines("student 2", file.path(A, "exhibits/week02.png"))
stops_with(ns$pull_partner(A), "Git kept your changes safe in its stash")
stopifnot(grepl("student 2", git(A, "stash", "show", "-p")))

# The codespace sync reads the same outcome from pull_repo: a stashed edit is
# a problem to tell the student, not a clean pull.
git(A, "reset", "-q", "--hard"); git(A, "stash", "drop", "-q")
writeLines("partner 3", file.path(B, "exhibits/week02.png")); git(B, "commit", "-qam", "B3"); git(B, "push", "-q")
writeLines("student 3", file.path(A, "exhibits/week02.png"))
r <- ns$pull_repo(A)
stopifnot(!r$ok, r$stash, r$clash == "exhibits/week02.png")
stopifnot(grepl("Git kept your changes safe in its stash", ns$pull_problem(r, "A", A, "your partner's latest work"), fixed = TRUE))

# A failed pull is told by its cause in git's output: a clash, GitHub
# refusing the sign-in, GitHub out of reach, or anything else.
failed <- function(detail) list(ok = FALSE, stash = FALSE, detail = detail, clash = "")
says <- function(detail, pattern) stopifnot(grepl(pattern, ns$pull_problem(failed(detail), "A", A, "your partner's latest work"), fixed = TRUE))
says("error: could not apply 1a2b3c4... B2\nCONFLICT (content): Merge conflict in exhibits/week02.png", "because it clashes with your changes")
says("fatal: unable to access 'https://github.com/x/y.git/': Could not resolve host: github.com", "could not reach GitHub")
says("fatal: unable to access 'https://github.com/x/y.git/': Could not resolve host: github.com",
     "click Course setup in the PPOL 6818 section below the file list, or run ppol6818::setup()")
denied <- c("fatal: unable to access 'https://github.com/x/y.git/': The requested URL returned error: 403",
            "remote: Invalid username or token.\nfatal: Authentication failed for 'https://github.com/x/y.git/'",
            "fatal: could not read Username for 'https://github.com': terminal prompts disabled",
            "remote: Repository not found.\nfatal: repository 'https://github.com/x/y.git/' not found")
for (d in denied) stopifnot(ns$pull_cause(d) == "access")
says(denied[1], "GitHub refused the sign-in")
says(denied[1], "or run ppol6818::setup(), to sign in to GitHub again")
Sys.setenv(CODESPACES = "true")
says(denied[3], "click Authorize and continue")
Sys.unsetenv("CODESPACES")
says("fatal: refusing to merge unrelated histories", "explain the error to you")
stopifnot(!grepl("clashes", ns$pull_problem(failed("fatal: refusing to merge unrelated histories"), "A", A, "x"), fixed = TRUE))

# The build's pull reads the cause the same way: GitHub out of reach (here a
# port nothing listens on), or anything else (here no repository at all).
git(A, "reset", "-q", "--hard", "origin/main"); git(A, "stash", "clear")
url <- git(A, "remote", "get-url", "origin")
git(A, "remote", "set-url", "origin", "http://127.0.0.1:9/x.git")
stops_with(ns$pull_partner(A), "Could not reach GitHub to bring in your partner's latest work")
git(A, "remote", "set-url", "origin", file.path(tmp, "no-such-repository"))
stops_with(ns$pull_partner(A), "Ask the agent to explain the error to you.")
git(A, "remote", "set-url", "origin", trimws(url))

# The lab check prints a count as a whole number, never as 1e+05, a count
# that is not whole in full, and a count's gap as a signed whole number.
lab <- file.path(tmp, "lab", "week-02"); dir.create(lab, recursive = TRUE)
writeLines("## What I found\n\nMine.", file.path(lab, "notes.md"))
utils::write.csv(data.frame(id = c("people", "insured", "rate"), description = c("People", "Insured", "Rate"),
                            kind = "public", target = c(1e5, 25207, 0.5), tolerance = c(0, 0, 0.1)),
                 file.path(lab, "answers-spec.csv"), row.names = FALSE)
out <- capture.output(ppol6818::lab_answers(2, people = 1e5, insured = 25207.4, rate = 0.52, dir = lab))
cat(out, sep = "\n")
line <- function(id) out[grepl(paste0("^  ", id, " "), out)]
stopifnot(grepl("PASS +100000 \\(target 100000, within 0\\)", line("people")),
          grepl("25207.4 is +0.4 from the target 25207 (margin 0)", line("insured"), fixed = TRUE),
          !any(grepl("e\\+0", out)))
out <- capture.output(ppol6818::lab_answers(2, people = 100003, insured = 25207, rate = 0.52, dir = lab))
stopifnot(grepl("100003 is +3 from the target 100000 (margin 0)", line("people"), fixed = TRUE))

setwd(owd)
unlink(tmp, recursive = TRUE)
cat("Site tests passed\n")
