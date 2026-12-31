# The Kobo forms of a shared account: names carry their maker, the lists
# put the caller's own first, and changing another's form stops. Run with
# Rscript tests/kobo.R from the package folder; no KoboToolbox calls are made.
library(ppol6818)
ns <- asNamespace("ppol6818")
Sys.setenv(GITHUB_USER = "ana", GITHUB_REPOSITORY = "ppol-6818-2027/project-ana-ben")
me <- ns$kobo_maker()
stopifnot(identical(me$tag, "(ana, project-ana-ben)"))
stopifnot(is.null(ns$form_maker("form")))
stopifnot(identical(ns$form_maker("form (ben, project-ana-ben)"), list(user = "ben", repo = "project-ana-ben")))
names <- c("form (ana, lab-ana)", "form (ben, project-ana-ben)", "form (cy, project-cy-di)", "Old form", NA)
stopifnot(identical(ns$is_mine(names, me), c(TRUE, TRUE, FALSE, FALSE, FALSE)))

# In a student's codespace, opened on the lab repository: a form deployed
# from the pair's folder is tagged with the pair repository, a form from the
# lab folder with the lab repository, and the partner's pair forms are theirs.
ws <- file.path(tempfile("ws"))
for (r in c("lab-ana", "project-ana-ben")) dir.create(file.path(ws, r, ".git"), recursive = TRUE)
dir.create(file.path(ws, "lab-ana", "course")); writeLines("project-ana-ben", file.path(ws, "lab-ana", "course", "project"))
dir.create(file.path(ws, "project-ana-ben", "survey")); invisible(file.create(file.path(ws, "project-ana-ben", "survey", "form.xlsx")))
old <- Sys.getenv(c("GITHUB_REPOSITORY", "PPOL6818_DIR"))
Sys.setenv(GITHUB_REPOSITORY = "ppol-6818-2027/lab-ana", PPOL6818_DIR = ws)
stopifnot(identical(ns$kobo_maker(file.path(ws, "project-ana-ben", "survey", "form.xlsx"))$tag, "(ana, project-ana-ben)"))
stopifnot(identical(ns$kobo_maker(file.path(ws, "lab-ana", "week-07", "form.xlsx"))$tag, "(ana, lab-ana)"))
stopifnot(identical(ns$kobo_maker(file.path(tempdir(), "nowhere", "form.xlsx"))$tag, "(ana, lab-ana)"))
stopifnot(identical(ns$is_mine(c("f (ben, project-ana-ben)", "f (ben, lab-ben)", "f (cy, project-cy-di)")), c(TRUE, FALSE, FALSE)))
do.call(Sys.setenv, as.list(old))
unlink(ws, recursive = TRUE)

# kobo_forms with a stubbed API: own forms first, mine = TRUE filters.
assets <- lapply(c("form (cy, project-cy-di)", "form (ana, lab-ana)", "Old form", "form (ben, project-ana-ben)"),
                 function(n) list(uid = paste0("u", nchar(n)), name = n, deployment_status = "deployed"))
unlockBinding("kobo_all", ns); assign("kobo_all", function(...) assets, ns)
f <- kobo_forms()
stopifnot(identical(f$name[1:2], c("form (ana, lab-ana)", "form (ben, project-ana-ben)")), identical(f$mine, c(TRUE, TRUE, FALSE, FALSE)))
stopifnot(nrow(kobo_forms(mine = TRUE)) == 2)

# Changing another's form stops before any change; others = TRUE goes on.
calls <- character()
unlockBinding("kobo_request", ns)
assign("kobo_request", function(path, method = "GET", ...) {
  calls <<- c(calls, paste(method, path))
  if (method == "GET") list(name = "form (cy, project-cy-di)") else NULL
}, ns)
e <- tryCatch(kobo_delete("x1"), error = conditionMessage)
stopifnot(grepl("others = TRUE", e), !any(grepl("^DELETE", calls)))
suppressMessages(kobo_delete("x1", others = TRUE))
stopifnot(any(calls == "DELETE /api/v2/assets/x1/"))

# A second deploy from the same repository stops before any change, naming
# the deployed form and its link and pointing to kobo_replace(); a form from
# another repository, or one not deployed, does not count, and force = TRUE
# (the teaching team) goes on.
ws <- tempfile("ws"); dir.create(file.path(ws, "project-ana-ben", ".git"), recursive = TRUE)
dir.create(file.path(ws, "project-ana-ben", "week-07"))
xlsx <- file.path(ws, "project-ana-ben", "week-07", "form.xlsx"); invisible(file.create(xlsx))
listed <- list(list(uid = "a1", name = "Pair survey (ben, project-ana-ben)", deployment_status = "deployed"),
               list(uid = "a2", name = "Pair survey (cy, project-cy-di)", deployment_status = "deployed"))
assign("kobo_all", function(...) listed, ns)
calls <- character()
assign("kobo_request", function(path, method = "GET", ...) {
  calls <<- c(calls, paste(method, path))
  if (method == "GET") list(uid = "a1", name = "Pair survey (ben, project-ana-ben)",
                            deployment__links = list(url = "https://ee.kobotoolbox.org/x/abcd"))
  else if (method == "POST" && path == "/api/v2/assets/") list(uid = "new1") else list()
}, ns)
unlockBinding("kobo_import", ns); assign("kobo_import", function(uid, path, name) list(), ns)
e <- tryCatch(kobo_deploy(xlsx, "Pair survey"), error = conditionMessage)
stopifnot(grepl("Pair survey \\(ben, project-ana-ben\\)", e), grepl("https://ee.kobotoolbox.org/x/abcd", e),
          grepl("kobo_replace(\"a1\"", e, fixed = TRUE), !any(grepl("^POST", calls)))
calls <- character()
f <- kobo_deploy(xlsx, "Pair survey", force = TRUE)
stopifnot(identical(f$uid, "new1"), any(calls == "POST /api/v2/assets/"))
listed[[1]]$deployment_status <- "archived"
calls <- character()
stopifnot(identical(kobo_deploy(xlsx, "Pair survey")$uid, "new1"))

# After the week 7 deadline and its ten minutes, changing a pair's form stops
# before any change; after_freeze = TRUE (the teaching team asked) goes on. A
# form from a lab repository, one with no maker and a first deployment do not
# freeze.
unlockBinding("kobo_now", ns)
at <- function(time) assign("kobo_now", function() as.POSIXct(time, tz = "America/New_York"), ns)
uploads <- character()
assign("kobo_import", function(uid, path, name) { uploads <<- c(uploads, uid); list(version_id = "v2") }, ns)
at("2027-03-15 00:08:59")
stopifnot(identical(kobo_replace("a1", xlsx)$uid, "a1"), identical(uploads, "a1"))
at("2027-03-15 00:09:00")
uploads <- calls <- character()
e <- tryCatch(kobo_replace("a1", xlsx), error = conditionMessage)
stopifnot(grepl("Pair survey (ben, project-ana-ben)", e, fixed = TRUE), grepl("frozen since the deadline", e),
          grepl("after_freeze = TRUE", e, fixed = TRUE), !length(uploads), !any(grepl("^(POST|PATCH|DELETE)", calls)))
stopifnot(identical(kobo_replace("a1", xlsx, after_freeze = TRUE)$uid, "a1"), identical(uploads, "a1"))
stopifnot(is.null(ns$check_frozen("form (ana, lab-ana)", FALSE)), is.null(ns$check_frozen("Old form", FALSE)))
stopifnot(identical(kobo_deploy(xlsx, "Pair survey")$uid, "new1"))
unlink(ws, recursive = TRUE)
cat("kobo tests passed\n")
