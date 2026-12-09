# The student's conversations with the agents, kept in their lab repository
# and in their pair's repository.
#
# The teaching team reads each student's conversations with Claude Code and
# Codex (Ben, 2026-12-02), from the student's lab repository, so that every
# commit carries them and the deadline tag captures them with no extra step.
# Pair work is captured the same way (Ben, 2026-12-09): the same hook, in the
# pair's repository. A pre-commit hook in each course repository, written by
# install_chat_hooks() at each codespace start and after the pair's
# repository is cloned, runs capture_chats(), which turns each agent session
# into one Markdown file in chats/ and stages that folder. It works the same for a
# commit from VS Code's Source Control and one an agent makes, since both run
# git commit, and it never stops a commit.
#
# Kept: the student's messages, the agent's messages, and each tool call's
# name and arguments (the command it ran, the file it edited), long arguments
# trimmed to a few lines. Dropped: every tool output (what a command printed,
# what a file read returned), because output can hold rows of IPUMS
# microdata, which never go into git; also images, thinking, and the system
# and context text the agents add. Anything that looks like a secret is then
# shown as [redacted].
#
# The sessions are read where the agents write them, all the codespace's
# sessions whatever folder they started in (the agents start in /workspaces):
# ~/.claude/projects/<folder>/<id>.jsonl (Claude Code) and
# ~/.codex/sessions/YYYY/MM/DD/rollout-*.jsonl (Codex); both homes live in
# /workspaces/.ppol6818, linked from ~ by the image's ppol6818-create. A
# session is converted again only when its file changed since the last run
# (size and time, kept in .git/ppol6818-chats.tsv), and a chats/ file is
# rewritten only when its text changes, so a rerun makes no diff.
#
# In a pair's repository (project-*) two things differ. Each partner's
# conversations go in a folder of their own, chats/<GitHub username>/, so the
# two partners' commits never touch the same file (a session's id already
# makes its file name unique). And only a session that names the pair's
# repository (a file the agent opened or edited there, a command run there)
# is copied, so a student's own lab conversations never reach the partner.

chats_folder <- "chats"
chat_hook_mark <- "ppol6818 chat capture"

#' Copy the agent conversations into a course repository's chats folder.
#'
#' Run by the pre-commit hook of the lab repository and of the pair's
#' repository in a course codespace. Each Claude Code or Codex session becomes
#' one Markdown file, chats/<date>-<agent>-<id>.md, holding the messages and
#' the commands the agent ran, never what a command printed or a file read
#' returned. In a pair's repository (project-*) the files go in
#' chats/<user>/, and only the sessions that name the repository are copied.
#' @param repo The lab repository or the pair's repository.
#' @param stage Also stage the chats folder for the commit.
#' @param home The home folder that holds the agents' own folders.
#' @param user The student's GitHub username, which names their folder in a
#'   pair's repository.
#' @export
capture_chats <- function(repo = ".", stage = FALSE, home = home_dir(), user = Sys.getenv("GITHUB_USER")) {
  repo <- normalizePath(repo, mustWork = TRUE)
  pair <- startsWith(basename(repo), "project-")
  user <- gsub("[^A-Za-z0-9-]", "", user)
  state <- file.path(repo, ".git", "ppol6818-chats.tsv")
  old <- if (file.exists(state)) utils::read.delim(state, colClasses = "character", quote = "")
         else data.frame(source = character(), stamp = character(), file = character())
  src <- chat_sources(home)
  info <- file.info(src$path)
  stamp <- sprintf("%.0f %.6f", info$size, as.numeric(info$mtime))
  outdir <- file.path(repo, chats_folder)
  if (pair && nzchar(user)) outdir <- file.path(outdir, user)
  keep <- list()
  failed <- character()
  for (i in seq_len(nrow(src))) {
    j <- match(src$path[i], old$source)
    if (!is.na(j) && identical(old$stamp[j], stamp[i]) &&
        (!nzchar(old$file[j]) || file.exists(file.path(outdir, old$file[j])))) {
      keep[[length(keep) + 1]] <- old[j, ]
      next
    }
    conv <- tryCatch(chat_markdown(src$path[i], src$agent[i]), error = function(e) e)
    if (inherits(conv, "error")) {
      failed <- c(failed, basename(src$path[i]))
      next
    }
    if (pair && !is.null(conv) && !any(grepl(basename(repo), conv$text, fixed = TRUE))) conv <- NULL
    file <- ""
    if (!is.null(conv)) {
      file <- conv$file
      dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
      f <- file.path(outdir, file)
      if (!file.exists(f) || !identical(readLines(f, warn = FALSE, encoding = "UTF-8"), conv$text))
        writeLines(enc2utf8(conv$text), f, useBytes = TRUE)
    }
    keep[[length(keep) + 1]] <- data.frame(source = src$path[i], stamp = stamp[i], file = file)
  }
  new <- do.call(rbind, c(list(old[0, ]), keep))
  utils::write.table(new, state, sep = "\t", quote = FALSE, row.names = FALSE)
  if (stage && dir.exists(file.path(repo, chats_folder))) {
    r <- system2("git", c("-C", shQuote(repo), "add", "--", chats_folder), stdout = TRUE, stderr = TRUE)
    if (!is.null(attr(r, "status"))) stop("git add chats failed: ", paste(r, collapse = " "))
  }
  if (length(failed)) stop("could not read ", length(failed), " conversation file(s): ", paste(failed, collapse = ", "))
  invisible(new$file[nzchar(new$file)])
}

# Every session file of both agents in this home folder.
chat_sources <- function(home = home_dir()) {
  cl <- list.dirs(file.path(home, ".claude", "projects"), recursive = FALSE)
  claude <- unlist(lapply(cl, list.files, pattern = "\\.jsonl$", full.names = TRUE))
  cx <- file.path(home, ".codex", c("sessions", "archived_sessions"))
  codex <- unlist(lapply(cx[dir.exists(cx)], list.files, pattern = "^rollout-.*\\.jsonl$",
                         recursive = TRUE, full.names = TRUE))
  data.frame(path = c(as.character(claude), as.character(codex)),
             agent = rep(c("claude", "codex"), c(length(claude), length(codex))))
}

# The records of a session file. Lines that hold only tool output or
# bookkeeping are dropped before parsing, which keeps a commit quick; the
# patterns cannot match inside a message's text, where JSON escapes quotes.
# A line the agent is still writing does not parse and waits for the next run.
chat_records <- function(path, agent) {
  x <- readLines(path, warn = FALSE, encoding = "UTF-8")
  x <- x[nzchar(x)]
  drop <- if (agent == "claude")
    c('"toolUseResult"', '"type":"tool_result"', '"type":"attachment"', '"type":"file-history-snapshot"')
  else c('"type":"event_msg"', '"type":"function_call_output"', '"type":"custom_tool_call_output"',
         '"type":"reasoning"', '"type":"token_usage_record"', '"type":"turn_context"',
         '"type":"world_state"', '"type":"compacted"')
  for (d in drop) x <- x[!grepl(d, x, fixed = TRUE)]
  all <- tryCatch(jsonlite::parse_json(paste0("[", paste(x, collapse = ","), "]")), error = function(e) NULL)
  if (!is.null(all)) return(all)
  recs <- lapply(x, function(l) tryCatch(jsonlite::parse_json(l), error = function(e) NULL))
  if (length(x) && all(vapply(recs, is.null, TRUE))) stop("no line of ", basename(path), " could be read")
  recs
}

# One session as Markdown: list(file, text), or NULL when it holds no
# message (a panel opened and closed, for example).
chat_markdown <- function(path, agent) {
  recs <- chat_records(path, agent)
  conv <- if (agent == "claude") claude_entries(recs) else codex_entries(recs)
  if (!any(vapply(conv$entries, function(e) e$who != "note", TRUE))) return(NULL)
  m <- conv$meta
  name <- if (agent == "claude") "Claude Code" else "Codex"
  head <- c(paste("# Conversation with", name), "",
            paste("- Session:", m$id),
            paste("- Started:", chat_time(m$ts)),
            if (length(m$cwd) && nzchar(m$cwd)) paste("- Folder:", m$cwd),
            if (length(m$version) && nzchar(m$version)) paste(paste0("- ", name, " version:"), m$version),
            "",
            "Copied from the agent's own record of the session at each commit. What commands printed and what files held is left out, and anything that looks like a secret shows as [redacted].")
  body <- unlist(lapply(conv$entries, function(e) {
    title <- switch(e$who, student = "Student", agent = name, note = "Student", tool = paste("Tool call:", e$tool))
    c("", paste0("### ", title, ", ", chat_time(e$ts)), "", e$text)
  }))
  text <- redact_secrets(c(head, body))
  text <- unlist(strsplit(paste(text, collapse = "\n"), "\n", fixed = TRUE))
  list(file = sprintf("%s-%s-%s.md", substr(m$ts, 1, 10), agent, gsub("[^A-Za-z0-9-]", "", m$id)),
       text = text)
}

chat_time <- function(ts) {
  if (!length(ts) || !nzchar(ts)) return("time unknown")
  paste(sub("T", " ", substr(ts, 1, 19)), "UTC")
}

chat_entry <- function(who, ts, text, tool = NULL) list(who = who, ts = if (is.null(ts)) "" else ts, text = text, tool = tool)

# Claude Code: user and assistant records of the main conversation; a
# subagent's own work is left out (the call that started it is kept).
claude_entries <- function(recs) {
  out <- list()
  meta <- NULL
  seen <- character()
  for (r in recs) {
    if (is.null(r) || !(identical(r$type, "user") || identical(r$type, "assistant"))) next
    if (isTRUE(r$isSidechain) || isTRUE(r$isMeta) || isTRUE(r$isCompactSummary)) next
    if (!is.null(r$uuid)) {
      if (r$uuid %in% seen) next
      seen <- c(seen, r$uuid)
    }
    if (is.null(meta)) meta <- list(id = r$sessionId, ts = r$timestamp, cwd = r$cwd, version = r$version)
    content <- r$message$content
    if (is.character(content)) content <- list(list(type = "text", text = content))
    for (b in content) {
      if (identical(b$type, "text")) {
        if (identical(r$type, "user")) {
          u <- student_text(b$text)
          if (!is.null(u)) out[[length(out) + 1]] <- chat_entry(u$who, r$timestamp, u$text)
        } else if (nzchar(trimws(b$text))) {
          out[[length(out) + 1]] <- chat_entry("agent", r$timestamp, b$text)
        }
      } else if (identical(b$type, "tool_use") && identical(r$type, "assistant")) {
        out[[length(out) + 1]] <- chat_entry("tool", r$timestamp, tool_args(b$name, b$input), b$name)
      }
    }
  }
  if (is.null(meta)) meta <- list(id = "", ts = "")
  list(meta = meta, entries = out)
}

# Codex: the session_meta record and the response items; tool outputs and
# reasoning were dropped when reading, developer messages are left out here.
codex_entries <- function(recs) {
  out <- list()
  meta <- list(id = "", ts = "")
  for (r in recs) {
    if (is.null(r)) next
    p <- r$payload
    if (identical(r$type, "session_meta")) {
      meta <- list(id = p$id, ts = if (!is.null(p$timestamp)) p$timestamp else r$timestamp,
                   cwd = p$cwd, version = p$cli_version)
      next
    }
    if (!identical(r$type, "response_item") || is.null(p$type)) next
    if (identical(p$type, "message")) {
      for (b in p$content) {
        if (is.null(b$text)) next
        if (identical(p$role, "user")) {
          u <- student_text(b$text)
          if (!is.null(u)) out[[length(out) + 1]] <- chat_entry(u$who, r$timestamp, u$text)
        } else if (identical(p$role, "assistant") && nzchar(trimws(b$text))) {
          out[[length(out) + 1]] <- chat_entry("agent", r$timestamp, b$text)
        }
      }
    } else if (grepl("_call$", p$type)) {
      name <- if (!is.null(p$name)) p$name else sub("_call$", "", p$type)
      args <- if (!is.null(p$arguments)) p$arguments else if (!is.null(p$input)) p$input else p$action
      if (is.character(args) && length(args) == 1 && grepl("^\\s*\\{", args))
        args <- tryCatch(jsonlite::parse_json(args), error = function(e) args)
      out[[length(out) + 1]] <- chat_entry("tool", r$timestamp, tool_args(name, args), name)
    }
  }
  list(meta = meta, entries = out)
}

# A student's text, or what to show for it: the context the agents add
# (tags such as <environment_context> or <system-reminder>, the AGENTS.md
# text Codex sends) is left out; the file open in the editor is noted by its
# name only, since a selection or file text could hold data; a slash command
# shows as typed.
student_text <- function(s) {
  if (!length(s) || !nzchar(trimws(s))) return(NULL)
  if (grepl("^\\s*<ide_opened_file>", s)) {
    f <- regmatches(s, regexec("opened the file (.*?) in the IDE", s))[[1]]
    return(if (length(f) == 2) list(who = "note", text = paste0("(Open in the editor: ", f[2], ")")))
  }
  if (grepl("^\\s*<command-name>", s)) {
    cmd <- regmatches(s, regexec("<command-name>(.*?)</command-name>", s))[[1]]
    args <- regmatches(s, regexec("<command-args>(.*?)</command-args>", s))[[1]]
    if (length(cmd) == 2)
      return(list(who = "student", text = trimws(paste(cmd[2], if (length(args) == 2) args[2] else ""))))
    return(NULL)
  }
  if (grepl("^\\s*<[A-Za-z_-]+( [^>]*)?>", s) || grepl("^\\s*# AGENTS\\.md instructions", s)) return(NULL)
  list(who = "student", text = s)
}

# A tool call's arguments as a code block: each argument on its own line,
# file text (an edit, a file written, a patch) cut to four lines and anything
# else to twenty, each line to 200 characters.
tool_args <- function(name, args) {
  short <- c("content", "contents", "old_string", "new_string", "new_source", "file_text",
             "old_str", "new_str", "text", "patch")
  if (is.null(args) || length(args) == 0) return(character())
  if (is.character(args) && length(args) == 1) {
    s <- if (grepl("patch", name)) trim_patch(args) else trim_lines(args, 20)
    return(code_block(s))
  }
  lines <- unlist(lapply(names(args), function(k) {
    v <- args[[k]]
    if (!(is.character(v) && length(v) == 1))
      v <- as.character(jsonlite::toJSON(v, auto_unbox = TRUE))
    v <- if (k == "patch" || (k == "input" && grepl("patch", name))) trim_patch(v)
         else trim_lines(v, if (k %in% short) 4 else 20)
    if (grepl("\n", v, fixed = TRUE)) c(paste0(k, ":"), paste0("  ", strsplit(v, "\n", fixed = TRUE)[[1]]))
    else paste0(k, ": ", v)
  }))
  code_block(paste(lines, collapse = "\n"))
}

trim_lines <- function(s, n) {
  l <- strsplit(s, "\n", fixed = TRUE)[[1]]
  long <- nchar(l) > 200
  l[long] <- paste0(substr(l[long], 1, 200), " [...]")
  if (length(l) > n) l <- c(l[seq_len(n)], sprintf("[%d more lines]", length(l) - n))
  paste(l, collapse = "\n")
}

# A patch keeps its file lines (*** Update File: ...) and four lines of each file's change.
trim_patch <- function(s) {
  l <- strsplit(s, "\n", fixed = TRUE)[[1]]
  out <- character()
  k <- 0
  cut <- 0
  for (x in l) {
    if (startsWith(x, "*** ")) {
      if (cut > 0) out <- c(out, sprintf("[%d more lines]", cut))
      out <- c(out, x)
      k <- 0
      cut <- 0
    } else if (k < 4) {
      out <- c(out, if (nchar(x) > 200) paste0(substr(x, 1, 200), " [...]") else x)
      k <- k + 1
    } else cut <- cut + 1
  }
  if (cut > 0) out <- c(out, sprintf("[%d more lines]", cut))
  paste(out, collapse = "\n")
}

# A fenced block whose fence is longer than any run of backticks inside it.
code_block <- function(s) {
  runs <- nchar(regmatches(s, gregexpr("`+", s))[[1]])
  f <- strrep("`", max(3, runs + 1))
  c(f, s, f)
}

# Anything that looks like a secret becomes [redacted]: the values of this
# session's own keys (KoboToolbox, IPUMS, GitHub), in whatever form they
# appear; known key and token forms, including an "Authorization: Token"
# header; a value given to a name that says key, token, secret or password;
# and a long unbroken hex or base64 string (a 40-character git commit name,
# a session id and a file path stay).
redact_secrets <- function(x) {
  r <- "[redacted]"
  # Only a value of 16 characters or more: a short one (a placeholder such as
  # "test") would eat ordinary words.
  for (v in Sys.getenv(c("KOBO_API_TOKEN", "IPUMS_API_KEY", "GITHUB_TOKEN", "GH_TOKEN")))
    if (nchar(v) >= 16) x <- gsub(v, r, x, fixed = TRUE)
  known <- c("sk-(?:ant-|proj-)?[A-Za-z0-9_-]{16,}", "\\bgh[pousr]_[A-Za-z0-9]{20,}",
             "\\bgithub_pat_[A-Za-z0-9_]{20,}", "\\bxox[abprs]-[A-Za-z0-9-]{10,}",
             "\\bAKIA[0-9A-Z]{16}\\b", "\\bAIza[0-9A-Za-z_-]{30,}",
             "\\beyJ[A-Za-z0-9_-]{8,}\\.[A-Za-z0-9_-]{8,}\\.[A-Za-z0-9_-]{8,}",
             "(?i)(?<=bearer )[A-Za-z0-9._~+/=-]{12,}", "(?i)(?<=\\btoken )[A-Za-z0-9]{20,}")
  for (p in known) x <- gsub(p, r, x, perl = TRUE)
  x <- gsub(paste0("(?i)(\\b[A-Za-z0-9_]*(?:key|token|secret|passw(?:or)?d|pwd|credential)[A-Za-z0-9_]*",
                   "[\"']?\\s*(?:=|:|<-)\\s*[\"']?)(?!\\[redacted\\])[A-Za-z0-9+/_.~=-]{12,}"),
            paste0("\\1", r), x, perl = TRUE)
  m <- gregexpr("[A-Za-z0-9+/_=-]{32,}", x, perl = TRUE)
  regmatches(x, m) <- lapply(regmatches(x, m), function(toks) vapply(toks, function(tok) {
    # A path or a hyphenated name is cut at / and -, so only a long unbroken
    # run counts.
    p <- strsplit(tok, "[/-]")[[1]]
    p <- p[nchar(p) >= 32]
    hex <- grepl("^[0-9a-fA-F]+$", p) & nchar(p) != 40
    b64 <- grepl("[A-Z]", p) & grepl("[a-z]", p) & grepl("[0-9]", p)
    if (any(hex | b64)) r else tok
  }, "", USE.NAMES = FALSE))
  x
}

# The hooks of a course repository. pre-commit runs capture_chats() and, on any
# error or after a minute, lets the commit go ahead without the chats and
# says so in one line. post-commit matters only for a commit that names its
# files (git commit <file>): git builds that commit from a separate index, so
# the chats it carries are staged there and not in the repository's own
# index, which would then show them as changed; staging them again there
# makes the index match the commit.
chat_hooks <- function() {
  rscript <- file.path(R.home("bin"), "Rscript")
  head <- c("#!/bin/sh",
            paste0("# ", chat_hook_mark, ": copies your conversations with Claude Code and Codex"),
            "# into chats/ so that they go in with this commit. Written by the ppol6818",
            "# package at each codespace start. It never stops a commit.")
  list(
    "pre-commit" = c(head,
      paste0("out=$(timeout 60 ", shQuote(rscript), " --no-init-file -e 'ppol6818::capture_chats(stage = TRUE)' 2>&1) ||"),
      "  echo \"PPOL 6818: your agent conversations are not in this commit; they go in with your next one. ($(printf '%s' \"$out\" | grep -m 1 .))\" >&2",
      "exit 0"),
    "post-commit" = c(head,
      paste0("[ -d ", chats_folder, " ] && env -u GIT_INDEX_FILE git add -- ", chats_folder, " >/dev/null 2>&1"),
      "exit 0"))
}

# Write the hooks into a course repository: a student's lab repository
# (lab-*) or a pair's repository (project-*), never a template. A hook the
# course did not write is left alone, and then neither is written.
install_chat_hook <- function(repo = codespace_repo()$dir) {
  repo <- normalizePath(repo, mustWork = FALSE)
  name <- basename(repo)
  if (!(startsWith(name, "lab-") || startsWith(name, "project-")) || name == "lab-template") return(invisible(FALSE))
  hooks <- file.path(repo, ".git", "hooks")
  if (!dir.exists(hooks)) return(invisible(FALSE))
  want <- chat_hooks()
  f <- file.path(hooks, names(want))
  theirs <- file.exists(f) & !vapply(f, function(x) file.exists(x) &&
    any(grepl(chat_hook_mark, readLines(x, warn = FALSE), fixed = TRUE)), TRUE)
  if (any(theirs)) {
    message("A ", paste(names(want)[theirs], collapse = " and "), " hook the course did not write is in ",
            name, "; agent conversations are not copied.")
    return(invisible(FALSE))
  }
  for (i in seq_along(want)) {
    if (!file.exists(f[i]) || !identical(readLines(f[i], warn = FALSE), want[[i]])) writeLines(want[[i]], f[i])
    Sys.chmod(f[i], "755")
  }
  invisible(TRUE)
}

# The hooks in every course repository of the codespace: the lab repository
# and, once pairs are formed, the pair's repository beside it. Run at each
# codespace start (connect_agents()) and after each sync (sync_codespace()),
# which is when the pair's repository first arrives.
install_chat_hooks <- function() {
  lab <- codespace_repo()$dir
  proj <- pair_repo(lab)
  invisible(c(lab = install_chat_hook(lab),
              pair = if (nzchar(proj)) install_chat_hook(file.path(course_dir(), proj)) else FALSE))
}
