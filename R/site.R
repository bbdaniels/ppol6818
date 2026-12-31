# The pair's slides and papers: a Quarto project at the repository root (the
# template's _quarto.yml) that renders them as PDFs into docs/. The project
# lists what it renders: every slide file in slides/ (one a week,
# slides/week-NN.qmd, and the two talks) renders to a PDF through the
# deck-typst format in _extensions/deck/ (set for the folder in
# slides/_metadata.yml), and each paper (papers/midterm.qmd,
# papers/final.qmd) through paper-typst in _extensions/paper/. Each PDF is
# docs/<its path>.pdf. The course adds the slide files and papers week by
# week, so a build renders what the repository has so far. At each deadline
# the course renders the same files from the pair's pushed commit, hands the
# PDFs in on Canvas and lists them on the Canvas page "Pair work"; a file
# that does not render then is handed in as the last PDF of it the pair
# built and pushed in docs/. One quarto render builds it all. The course
# image and RStudio both include Quarto.

quarto_path <- function() {
  hit <- find_tool("quarto")
  if (nzchar(hit)) return(hit)
  env <- Sys.getenv(c("QUARTO_PATH", "RSTUDIO_QUARTO"))
  env <- env[nzchar(env) & file.exists(env)]
  if (length(env)) return(unname(env[1]))
  bundled <- c("/Applications/RStudio.app/Contents/Resources/app/quarto/bin/quarto",
               file.path(Sys.getenv(c("ProgramFiles", "LOCALAPPDATA")), "RStudio", "resources", "app", "bin", "quarto", "bin", "quarto.exe"),
               "C:/Program Files/RStudio/resources/app/bin/quarto/bin/quarto.exe")
  bundled <- bundled[file.exists(bundled)]
  if (length(bundled)) normalizePath(bundled[1]) else ""
}

# Bring in the partner's pushed work before building, with the pull the
# codespace sync uses (pull_repo in course.R): local commits are replayed on
# top and uncommitted edits kept. A repository with no GitHub copy to pull
# from is built as it is.
pull_partner <- function(dir = ".") {
  if (git_run(dir, c("rev-parse", "--abbrev-ref", "--symbolic-full-name", "@{u}"))$status != 0) {
    message("No GitHub copy to pull from: building the files as they are here.")
    return(invisible(FALSE))
  }
  r <- pull_repo(dir)
  if (r$stash)
    stop("Your partner's latest work is in, but it clashes with changes of yours that were not on GitHub yet",
         if (nzchar(r$clash)) paste0(", in ", r$clash), ". ",
         "Git kept your changes safe in its stash. Ask the agent to resolve the clash with you, then build again.", call. = FALSE)
  if (!r$ok)
    stop(switch(pull_cause(r$detail),
      clash = paste("Your partner's latest work clashes with your changes, so the build stopped. Nothing was changed.",
                    "Ask the agent to run `git pull --rebase` and resolve it with you, then build again."),
      access = paste("GitHub refused the sign-in, so your partner's latest work could not come in and the build stopped.",
                     "Nothing was changed.", access_advice()),
      network = paste("Could not reach GitHub to bring in your partner's latest work, so the build stopped.",
                      "Nothing was changed. Check your connection and build again."),
      paste0("Could not bring in your partner's latest work, so the build stopped. Nothing was changed. Git said:\n", r$detail,
             "\nAsk the agent to explain the error to you.")), call. = FALSE)
  invisible(TRUE)
}

# The local files a slide file or paper shows: images, ![caption](path), and
# included files, {{< include path >}}, outside HTML comments and code
# blocks; as paths from the repository root (../exhibits/x.png in
# slides/week-02.qmd is exhibits/x.png).
exhibit_refs <- function(doc) {
  txt <- paste(readLines(doc, warn = FALSE), collapse = "\n")
  txt <- gsub("(?s)<!--.*?-->", "", txt, perl = TRUE)
  txt <- gsub("(?ms)^\\s*(```|~~~).*?^\\s*\\1", "", txt, perl = TRUE)
  grab <- function(pattern) {
    m <- regmatches(txt, gregexpr(pattern, txt, perl = TRUE))[[1]]
    sub(pattern, "\\1", m, perl = TRUE)
  }
  refs <- c(grab("!\\[(?:[^][]|\\[[^][]*\\])*\\]\\(\\s*<?([^)\\s>]+)"),
            grab("\\{\\{<\\s*include\\s+[\"']?([^\\s\"'>]+)"))
  refs <- refs[!grepl("^([A-Za-z][A-Za-z0-9+.-]*:|#|/)", refs)]
  d <- dirname(doc)
  if (d != ".") refs <- gsub("(^|/)[^/.][^/]*/\\.\\./", "\\1", file.path(d, refs))
  unique(refs)
}

# Every exhibit a rendered slide file or paper shows must exist before the
# build (Quarto would leave a broken image in the PDF and stop on a missing
# include). Stops and names each missing file and the script that makes it:
# exhibits/week-04-table1.md comes from R/week-04.R when there is one, and
# otherwise from run.R.
check_exhibits <- function(docs) {
  missing <- character()
  for (doc in docs) {
    refs <- exhibit_refs(doc)
    gone <- refs[!file.exists(refs)]
    if (!length(gone)) next
    run <- rep("run.R", length(gone))
    has <- grepl("^week-[0-9]+", basename(gone))
    run[has] <- file.path("R", paste0(sub("^(week-[0-9]+).*$", "\\1", basename(gone[has])), ".R"))
    run[!file.exists(run)] <- "run.R"
    missing <- c(missing, paste0("  ", gone, ", in ", doc, ": made by ", run))
  }
  if (length(missing))
    stop("The build stopped: these exhibits are missing.\n", paste(missing, collapse = "\n"),
         "\nRun run.R, which runs every script. If your partner made the file, ",
         "ask them to check that it is on GitHub (the course saves their work there every five minutes while their codespace is on), ",
         "then build again: the build brings in their work first.", call. = FALSE)
  invisible(TRUE)
}

# Every slide file and paper the project rendered must have made its PDF,
# docs/<its path>.pdf, which is what the pair checks and what the deadline
# hand-in falls back on. A source that lost its format (deck-typst for every
# file in slides/, from slides/_metadata.yml; paper-typst in each paper's
# front matter) renders to some other format instead, and makes no PDF.
check_papers <- function(inputs) {
  for (src in inputs[grepl("^(slides|papers)/[^/]+\\.qmd$", inputs)]) {
    pdf <- sub("\\.qmd$", ".pdf", src)
    if (file.exists(file.path("docs", pdf))) next
    keep <- if (startsWith(src, "slides/"))
      paste0("Keep the line `format: deck-typst` in slides/_metadata.yml, and no other format: line in ", src)
    else paste0("Keep the line `format: paper-typst` in the front matter of ", src)
    stop("The build made no docs/", pdf, ". ", keep, ", then build again.", call. = FALSE)
  }
  invisible(TRUE)
}

# The slide files and papers the Quarto project renders: the list under project:
# render: in _quarto.yml, or, without one, every .qmd file whose name does
# not start with an underscore (Quarto's own rule). quarto inspect would say
# the same, but it fails outright on a missing include, before the check
# below can name the file.
project_inputs <- function() {
  y <- readLines("_quarto.yml", warn = FALSE)
  start <- grep("^\\s+render:\\s*$", y)
  files <- character()
  if (length(start)) {
    for (l in y[-seq_len(start[1])]) {
      if (grepl("^\\s*(#.*)?$", l)) next
      if (!grepl("^\\s+-\\s", l)) break
      files <- c(files, Sys.glob(gsub("^\\s+-\\s+[\"']?|[\"']?\\s*$", "", l)))
    }
  } else {
    files <- list.files(".", "\\.qmd$", recursive = TRUE)
    files <- files[!grepl("(^|/)[_.]", files) & !startsWith(files, "docs/")]
  }
  unique(files)
}

#' Build the slides and papers as PDFs into docs/.
#'
#' Click Build minisite in the PPOL 6818 section, or run
#' `ppol6818::build_site()` in the R console: in a codespace it builds your
#' pair's repository wherever the console is. It first pulls your
#' partner's pushed work (your own commits and uncommitted changes are
#' kept), then checks that every exhibit the slides and papers show is in
#' place, then renders each slide file and paper to docs/<its path>.pdf
#' (slides/week-02.qmd is docs/slides/week-02.pdf). Nothing runs during the
#' build: run.R makes the exhibits. Open the PDFs in docs/ to check what
#' will be handed in; docs/ goes to GitHub with the rest of your work.
#' @param path The repository's folder.
#' @param pull Bring in your partner's pushed work first.
#' @return The paths of the PDFs built, invisibly.
#' @export
build_site <- function(path = ".", pull = TRUE) {
  if (!file.exists(file.path(path, "_quarto.yml")) && in_codespace() && nzchar(pair_repo()))
    path <- file.path(course_dir(), pair_repo())
  if (!file.exists(file.path(path, "_quarto.yml")))
    stop("No _quarto.yml here: open your pair's project repository first.", call. = FALSE)
  q <- quarto_path()
  if (!nzchar(q)) stop("Quarto was not found. The course codespace includes it; on your own computer, install it from https://quarto.org.", call. = FALSE)
  owd <- setwd(path); on.exit(setwd(owd))
  if (pull) pull_partner(".")
  inputs <- project_inputs()
  check_exhibits(inputs)
  message("Building your slides and papers into docs/ ...")
  out <- suppressWarnings(system2(q, "render", stdout = TRUE, stderr = TRUE))
  if (!is.null(attr(out, "status")) && attr(out, "status") != 0) {
    out <- gsub("\033\\[[0-9;]*m", "", out)
    first <- grep("^(ERROR|error)", out)
    said <- if (length(first)) out[first[1]:length(out)] else utils::tail(out, 20)
    stop("The slides and papers did not build. Quarto said:\n", paste(utils::head(said, 40), collapse = "\n"), call. = FALSE)
  }
  check_papers(inputs)
  pdfs <- file.path("docs", sub("\\.qmd$", ".pdf", inputs[grepl("^(slides|papers)/[^/]+\\.qmd$", inputs)]))
  message("Built ", paste(pdfs, collapse = ", "), ". Click each in the file list to check it. ",
          "The docs folder goes to GitHub with the rest of your work.")
  invisible(pdfs)
}
