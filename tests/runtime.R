# The codespace running-time line: the words for a count of minutes, and the
# reading of how long the container has run.
w <- ppol6818:::runtime_words
stopifnot(identical(w(0), "less than a minute"), identical(w(1), "1 minute"), identical(w(59), "59 minutes"),
          identical(w(60), "1 hour"), identical(w(61), "1 hour 1 minute"), identical(w(140), "2 hours 20 minutes"))
stopifnot(identical(ppol6818:::runtime_minutes(4831), 80), is.na(ppol6818:::runtime_minutes(NA_real_)))
secs <- ppol6818:::container_seconds()
stopifnot(length(secs) == 1, is.na(secs) || secs >= 0)
out <- tryCatch(ppol6818:::runtime_line(80), message = function(m) conditionMessage(m))
stopifnot(grepl("on for 1 hour 20 minutes since it started", out, fixed = TRUE),
          grepl("https://github.com/settings/billing", out, fixed = TRUE))
stopifnot(is.null(ppol6818:::runtime_line(NA_real_)))
cat("runtime ok\n")
