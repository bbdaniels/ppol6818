# Tests the copying of agent conversations into a lab repository and a pair's
# repository (R/chats.R):
# one Markdown file per session with the messages and the tool calls; no tool
# output, thinking, system text or image; secrets redacted; a rerun changes
# nothing; the pre-commit hook puts the chats in the commit, and a hook that
# fails lets the commit through. Needs git. Run with Rscript tests/chats.R
# once the package is installed.
stopifnot(requireNamespace("ppol6818", quietly = TRUE))
capture_chats <- ppol6818::capture_chats

root <- tempfile("chats-")
home <- file.path(root, "home")
repo <- file.path(root, "lab-test")
cl <- file.path(home, ".claude", "projects", "-workspaces")
cx <- file.path(home, ".codex", "sessions", "2026", "12", "02")
dir.create(cl, recursive = TRUE)
dir.create(cx, recursive = TRUE)
line <- function(x) as.character(jsonlite::toJSON(x, auto_unbox = TRUE, null = "null"))
put <- function(f, recs) writeLines(vapply(recs, line, ""), f)

claude_id <- "11111111-2222-3333-4444-555555555555"
claude_file <- file.path(cl, paste0(claude_id, ".jsonl"))
u <- function(id, ts, content, ...) list(type = "user", uuid = id, sessionId = claude_id, timestamp = ts,
                                        cwd = "/workspaces", version = "2.1.0", isSidechain = FALSE,
                                        message = list(role = "user", content = content), ...)
a <- function(id, ts, content) list(type = "assistant", uuid = id, sessionId = claude_id, timestamp = ts,
                                    cwd = "/workspaces", version = "2.1.0", isSidechain = FALSE,
                                    message = list(role = "assistant", content = content))
claude <- list(
  list(type = "queue-operation", timestamp = "2026-12-02T10:00:00.000Z"),
  u("u1", "2026-12-02T10:00:01.000Z", list(
    list(type = "text", text = "<ide_opened_file>The user opened the file /workspaces/lab-test/week-02/run.R in the IDE.</ide_opened_file>"),
    list(type = "text", text = "<ide_selection>SELECTION_SHOULD_NOT_APPEAR</ide_selection>"),
    list(type = "text", text = "Count the rows. My key is IPUMS_API_KEY=59cba10d8a5da536fc06b59d1a2b3c4d5e6f7a8b9c0d1e2f"),
    list(type = "image", source = list(type = "base64", data = "IMAGE_SHOULD_NOT_APPEAR")))),
  a("a1", "2026-12-02T10:00:02.000Z", list(list(type = "thinking", thinking = "THINKING_SHOULD_NOT_APPEAR"))),
  a("a2", "2026-12-02T10:00:03.000Z", list(list(type = "tool_use", id = "t1", name = "Bash",
    input = list(command = "head -3 data/ipums/extract.csv", description = "Show the first rows")))),
  u("u2", "2026-12-02T10:00:04.000Z", list(list(type = "tool_result", tool_use_id = "t1",
    content = "YEAR,SERIAL\n2023,OUTPUT_SHOULD_NOT_APPEAR")), toolUseResult = list(stdout = "OUTPUT_SHOULD_NOT_APPEAR")),
  a("a3", "2026-12-02T10:00:05.000Z", list(list(type = "tool_use", id = "t2", name = "Edit",
    input = list(file_path = "/workspaces/lab-test/week-02/run.R", old_string = "x <- 1",
                 new_string = paste0("line", 1:10, collapse = "\n"))))),
  a("a4", "2026-12-02T10:00:06.000Z", list(list(type = "text", text = "Done; the token ghp_abcdefghijklmnopqrstuvwxyz0123456789 is not shown."))),
  u("u3", "2026-12-02T10:00:07.000Z", "<system-reminder>SYSTEM_SHOULD_NOT_APPEAR</system-reminder>", isMeta = TRUE),
  u("u4", "2026-12-02T10:00:08.000Z", list(list(type = "text", text = "<command-name>/clear</command-name>\n<command-message>clear</command-message>\n<command-args></command-args>"))),
  a("a5", "2026-12-02T10:00:09.000Z", list(list(type = "text", text = "SUBAGENT_SHOULD_NOT_APPEAR"))))
claude[[length(claude)]]$isSidechain <- TRUE
put(claude_file, claude)

codex_id <- "01a2f000-0000-7000-8000-00000000c0de"
codex_file <- file.path(cx, paste0("rollout-2026-12-02T11-00-00-", codex_id, ".jsonl"))
r <- function(ts, type, payload) list(timestamp = ts, type = type, payload = payload)
msg <- function(role, kind, text) list(type = "message", role = role, content = list(list(type = kind, text = text)))
codex <- list(
  r("2026-12-02T11:00:00.000Z", "session_meta", list(id = codex_id, timestamp = "2026-12-02T11:00:00.000Z",
    cwd = "/workspaces", cli_version = "0.173.0", base_instructions = list(text = "SYSTEM_SHOULD_NOT_APPEAR"))),
  r("2026-12-02T11:00:00.100Z", "response_item", msg("developer", "input_text", "DEVELOPER_SHOULD_NOT_APPEAR")),
  r("2026-12-02T11:00:00.200Z", "response_item", msg("user", "input_text", "# AGENTS.md instructions for /workspaces\n\n<INSTRUCTIONS>AGENTS_SHOULD_NOT_APPEAR</INSTRUCTIONS>")),
  r("2026-12-02T11:00:00.300Z", "response_item", msg("user", "input_text", "<environment_context>ENV_SHOULD_NOT_APPEAR</environment_context>")),
  r("2026-12-02T11:00:01.000Z", "response_item", msg("user", "input_text", "What does week 2 ask?")),
  r("2026-12-02T11:00:01.500Z", "event_msg", list(type = "user_message", message = "EVENT_SHOULD_NOT_APPEAR")),
  r("2026-12-02T11:00:02.000Z", "response_item", list(type = "reasoning", summary = list(list(type = "summary_text", text = "THINKING_SHOULD_NOT_APPEAR")))),
  r("2026-12-02T11:00:03.000Z", "response_item", list(type = "function_call", name = "exec_command", call_id = "c1",
    arguments = line(list(cmd = "cat week-02/lab.md", workdir = "/workspaces/lab-test")))),
  r("2026-12-02T11:00:04.000Z", "response_item", list(type = "function_call_output", call_id = "c1", output = "OUTPUT_SHOULD_NOT_APPEAR")),
  r("2026-12-02T11:00:05.000Z", "response_item", list(type = "custom_tool_call", name = "apply_patch", call_id = "c2",
    input = "*** Begin Patch\n*** Update File: week-02/run.R\n@@\n-a\n+b\n+c\n+d\n+e\n+f\n*** End Patch")),
  r("2026-12-02T11:00:05.500Z", "response_item", list(type = "custom_tool_call_output", call_id = "c2", output = "OUTPUT_SHOULD_NOT_APPEAR")),
  r("2026-12-02T11:00:06.000Z", "response_item", msg("assistant", "output_text", "It asks for a weighted count.")))
put(codex_file, codex)

# An empty session (a panel opened and closed) gives no file.
put(file.path(cl, "99999999-2222-3333-4444-555555555555.jsonl"), list(list(type = "queue-operation")))

git <- function(...) {
  out <- system2("git", c("-C", shQuote(repo), ...), stdout = TRUE, stderr = TRUE)
  if (!is.null(attr(out, "status"))) stop("git ", paste(c(...), collapse = " "), ": ", paste(out, collapse = "\n"))
  invisible(out)
}
dir.create(repo)
git("init", "-q", "-b", "main")
git("config", "user.email", "test@example.org")
git("config", "user.name", "Test")
writeLines("start", file.path(repo, "README.md"))
git("add", "README.md")
git("commit", "-q", "-m", "start")

files <- capture_chats(repo, home = home)
want <- c(paste0("2026-12-02-claude-", claude_id, ".md"), paste0("2026-12-02-codex-", codex_id, ".md"))
cat("files:", files, sep = "\n  ")
stopifnot(setequal(files, want), setequal(list.files(file.path(repo, "chats")), want))
txt <- unlist(lapply(file.path(repo, "chats", want), readLines))
stopifnot(!any(grepl("SHOULD_NOT_APPEAR", txt)), !any(grepl("ghp_|59cba10d", txt)))
for (s in c("Count the rows. My key is IPUMS_API_KEY=[redacted]", "(Open in the editor: /workspaces/lab-test/week-02/run.R)",
            "command: head -3 data/ipums/extract.csv", "  [6 more lines]", "/clear", "What does week 2 ask?",
            "cmd: cat week-02/lab.md", "*** Update File: week-02/run.R", "[3 more lines]", "It asks for a weighted count.",
            "### Student, 2026-12-02 10:00:01 UTC", "### Tool call: Edit, 2026-12-02 10:00:05 UTC", "### Codex, 2026-12-02 11:00:06 UTC"))
  if (!any(txt == s)) stop("missing line: ", s)

# A KoboToolbox key in an "Authorization: Token" header is redacted, and so is
# the session's own key wherever it appears; a 40-character commit name stays.
kobo_key <- "0123456789abcdef0123456789abcdef01234567"
stopifnot(ppol6818:::redact_secrets(paste("curl -H 'Authorization: Token", kobo_key, "'")) ==
            "curl -H 'Authorization: Token [redacted] '")
old <- Sys.getenv("KOBO_API_TOKEN", unset = NA)
Sys.setenv(KOBO_API_TOKEN = kobo_key)
stopifnot(ppol6818:::redact_secrets(paste0("key(", kobo_key, ")")) == "key([redacted])")
# A short value, such as a placeholder, is not replaced: it would eat ordinary words.
Sys.setenv(KOBO_API_TOKEN = "test")
stopifnot(ppol6818:::redact_secrets("The test passed.") == "The test passed.")
if (is.na(old)) Sys.unsetenv("KOBO_API_TOKEN") else Sys.setenv(KOBO_API_TOKEN = old)
commit_name <- "9dd571c0a1b2c3d4e5f60718293a4b5c6d7e8f90"
stopifnot(ppol6818:::redact_secrets(paste("Fixed in commit", commit_name)) == paste("Fixed in commit", commit_name))

# A rerun, and a rerun after the session file is touched, change nothing.
before <- tools::md5sum(file.path(repo, "chats", want))
capture_chats(repo, home = home)
Sys.setFileTime(claude_file, Sys.time() + 5)
capture_chats(repo, home = home)
stopifnot(identical(before, tools::md5sum(file.path(repo, "chats", want))))
unlink(file.path(repo, "chats"), recursive = TRUE)

# The hook: a commit carries the chats, and a later message reaches the next commit.
ppol6818:::install_chat_hook(repo)
hook <- file.path(repo, ".git", "hooks", "pre-commit")
stopifnot(file.exists(hook), file.exists(file.path(repo, ".git", "hooks", "post-commit")))
env <- c(paste0("HOME=", home), paste0("R_LIBS=", paste(.libPaths(), collapse = ":")))
commit <- function(msg, ...) {
  out <- system2("env", c(env, "git", "-C", shQuote(repo), "commit", "-q", "-m", shQuote(msg), ...), stdout = TRUE, stderr = TRUE)
  if (!is.null(attr(out, "status"))) stop("commit failed: ", paste(out, collapse = "\n"))
  invisible(out)
}
writeLines("one", file.path(repo, "a.txt"))
git("add", "a.txt")
commit("one")
stopifnot(setequal(sub("^chats/", "", grep("^chats/", git("show", "--name-only", "--format=", "HEAD"), value = TRUE)), want))
stopifnot(length(git("status", "--porcelain")) == 0)
put(claude_file, c(claude, list(u("u9", "2026-12-02T12:00:00.000Z", "A later question"))))
writeLines("two", file.path(repo, "a.txt"))
commit("two", "-a")
stopifnot(any(git("show", "HEAD:chats/2026-12-02-claude-11111111-2222-3333-4444-555555555555.md") == "A later question"))
stopifnot(length(git("status", "--porcelain")) == 0)

# A commit naming its files (git commit <path>) also carries the chats and leaves the index clean.
put(claude_file, c(claude, list(u("u9", "2026-12-02T12:00:00.000Z", "A later question"),
                                u("u10", "2026-12-02T12:01:00.000Z", "One more"))))
writeLines("three", file.path(repo, "a.txt"))
commit("three", "a.txt")
stopifnot(any(git("show", "HEAD:chats/2026-12-02-claude-11111111-2222-3333-4444-555555555555.md") == "One more"))
stopifnot(length(git("status", "--porcelain")) == 0)

# A hook that cannot run R lets the commit through with a one-line note.
writeLines(sub("ppol6818::capture_chats", "ppol6818::no_such_function", readLines(hook), fixed = TRUE), hook)
writeLines("four", file.path(repo, "a.txt"))
out <- commit("four", "-a")
stopifnot(identical(git("log", "-1", "--format=%s"), "four"), any(grepl("^PPOL 6818: your agent conversations are not in this commit", out)))
cat("note:", out, "\n")

# A pair's repository: the same hook, each partner's conversations in a folder
# of their own, and only the sessions that name the pair's repository. Two
# partners, each in their own clone and home, commit and push; neither push
# collides with the other's.
origin <- file.path(root, "origin.git")
system2("git", c("init", "-q", "--bare", "-b", "main", shQuote(origin)))
seed <- file.path(root, "seed")
system2("git", c("clone", "-q", shQuote(origin), shQuote(seed)), stderr = TRUE)
writeLines("pair", file.path(seed, "index.qmd"))
for (a in list(c("add", "index.qmd"), c("-c", "user.email=t@example.org", "-c", "user.name=T", "commit", "-q", "-m", "start"),
               c("push", "-q", "origin", "main")))
  system2("git", c("-C", shQuote(seed), a), stdout = TRUE, stderr = TRUE)
partner <- function(user, sid) {
  h <- file.path(root, paste0("home-", user))
  d <- file.path(h, ".claude", "projects", "-workspaces")
  dir.create(d, recursive = TRUE)
  file.copy(claude_file, d)  # a lab session, which names only lab-test
  pr <- function(id, ts, text) list(type = "user", uuid = id, sessionId = sid, timestamp = ts, cwd = "/workspaces",
                                    version = "2.1.0", isSidechain = FALSE, message = list(role = "user", content = text))
  put(file.path(d, paste0(sid, ".jsonl")), list(
    pr("p1", "2026-12-08T10:00:00.000Z", paste0("Open /workspaces/project-pair99/R/week-04.R and make Table 1, ", user, "."))))
  clone <- file.path(root, user, "project-pair99")
  dir.create(dirname(clone))
  system2("git", c("clone", "-q", shQuote(origin), shQuote(clone)), stderr = TRUE)
  system2("git", c("-C", shQuote(clone), "config", "user.email", paste0(user, "@example.org")))
  system2("git", c("-C", shQuote(clone), "config", "user.name", user))
  stopifnot(isTRUE(ppol6818:::install_chat_hook(clone)))
  list(user = user, home = h, dir = clone, sid = sid)
}
pgit <- function(p, ...) {
  out <- system2("env", c(paste0("HOME=", p$home), paste0("GITHUB_USER=", p$user),
                          paste0("R_LIBS=", paste(.libPaths(), collapse = ":")),
                          "git", "-C", shQuote(p$dir), ...), stdout = TRUE, stderr = TRUE)
  if (!is.null(attr(out, "status"))) stop("git ", paste(c(...), collapse = " "), ": ", paste(out, collapse = "\n"))
  invisible(out)
}
alice <- partner("alice", "aaaaaaaa-2222-3333-4444-555555555555")
bob <- partner("bob", "bbbbbbbb-2222-3333-4444-555555555555")
for (p in list(alice, bob)) {
  writeLines(p$user, file.path(p$dir, paste0(p$user, ".R")))
  pgit(p, "add", paste0(p$user, ".R"))
  pgit(p, "commit", "-q", "-m", shQuote(paste("work by", p$user)))
  got <- grep("^chats/", pgit(p, "show", "--name-only", "--format=", "HEAD"), value = TRUE)
  cat(p$user, "committed:", got, "\n")
  stopifnot(identical(got, paste0("chats/", p$user, "/2026-12-08-claude-", p$sid, ".md")))
  stopifnot(length(pgit(p, "status", "--porcelain")) == 0)
}
pgit(alice, "push", "-q", "origin", "main")
pgit(bob, "pull", "-q", "--rebase", "origin", "main")
pgit(bob, "push", "-q", "origin", "main")
pgit(alice, "pull", "-q", "--rebase", "origin", "main")
both <- sort(list.files(file.path(alice$dir, "chats"), recursive = TRUE))
cat("pair chats after both pushed:", both, sep = "\n  ")
stopifnot(identical(both, sort(c(paste0("alice/2026-12-08-claude-", alice$sid, ".md"),
                                 paste0("bob/2026-12-08-claude-", bob$sid, ".md")))))
# A template is never given the hook.
tmpl <- file.path(root, "lab-template")
dir.create(file.path(tmpl, ".git", "hooks"), recursive = TRUE)
stopifnot(isFALSE(ppol6818:::install_chat_hook(tmpl)))
unlink(root, recursive = TRUE)
cat("chats tests passed\n")
