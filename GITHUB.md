# Working with GitHub in VS Code

Your labs and your pair's project live in GitHub repositories: folders of files whose history GitHub keeps. You work on them in your codespace, and while it is on the course saves your work to GitHub every five minutes. You do not have to do anything to hand your work in except check once that it arrived. This page covers everything you do with GitHub this term. You need the setup guide finished first.

## Your repositories

- **Every week:** `lab-<your GitHub username>`, yours alone, for your labs. Each week's lab is a folder in it, `week-01`, `week-02`, and so on; the course adds the week's starter files before class.
- **From week 2:** `project-pairNN` (for example `project-pair04`), shared with your partner, for your pair's project: your code, your slides, and your two papers.

Both are private. Only you and the teaching team can see your lab repository; only you, your partner and the teaching team can see your pair's repository. The PDFs of your pair's slides and papers that the course hands in (below) are seen only within the course.

Both open in your one codespace, side by side in the file list on the left. A new repository arrives by itself: each time the R console starts (when you open the codespace), the course brings your repositories up to date and downloads any new one into the codespace. If one does not appear, click **Course setup** in the PPOL 6818 section.

## Every time you work

1. **Open your codespace.** It brings in whatever reached GitHub since you last worked, your partner's work included.
2. **Work.** Write, run, and check code with the agent; write your own text.
3. **Check once that your work arrived.** When you finish, open the repository on GitHub in your browser (the addresses are under Finding your links, below). The latest commit shows at the top of the file list, with its name and its time. Its name should start with **Automatic save**, and its time should be after your last change. If it is older, keep the codespace open five minutes and look again. In your pair's repository your partner's saves show there too, so also click the file you changed last and check that your change is in it.

A **commit** is a snapshot of your files that the repository's history keeps, with a short message that says what it is. To **push** is to send your commits to GitHub. Every five minutes the course does both for you: it commits everything that changed in your lab repository and in your pair's repository, with the message "Automatic save", and pushes it.

The course saves only while your codespace is on. If you stop the codespace right after a change, the change stays in the codespace and goes to GitHub the next time you open it, so check before you stop it, above all on the day something is due.

With each save, the course also saves your conversations with Claude Code or Codex, in the repository's `chats` folder: all of them in your lab repository, and in your pair's repository those that are about your pair's work, in `chats/<your GitHub username>`, a folder of your own that your partner can read. You do nothing for this, and you never edit those files.

## A commit by hand

You never need to commit by hand to hand in your work. A commit you make yourself marks a step with a message of your own, which makes that step easy to find in the history later. Week 6 teaches it.

VS Code's **Source Control** view (the branch icon in the row of icons at the top of the left sidebar, or Ctrl+Shift+G) lists each repository with its own changes, so check the repository's name before you commit. If it lists no changes, the course has already saved them.

1. **Commit a step that works.** In Source Control, under the repository's name, click **+** beside each file you changed to stage it (staging picks the files that go into the commit), type a short message that says what changed ("Add the 2014 to 2019 ACS extract") in the box above, and click **Commit**.
2. **Push it, or leave it.** Your commit goes to GitHub at the next save. To send it at once, click **Sync Changes**, which pulls your partner's new commits (brings them into your codespace) and pushes yours.

You can also ask the agent to do this ("commit the week 2 files and push"). Conversations with the agent go in with a commit made by hand too.

## Working with your partner

You share one repository. The course brings in your partner's work when you open your codespace, and again at every save while it is on.

If you both change the same lines of a file that you are not typing in together live, the text of whichever save comes later stays in the file. The other version stays in the repository's history, and the agent can find it for you. For a spreadsheet, such as your survey form, the whole file from the later save stays, so only one of you should change a spreadsheet at a time.

### Typing together live

You and your partner type together live in every file you write by hand in your pair's repository (the slide files, the papers, the scripts and notes): what one of you types appears in the other's open copy of the file as you type, the way it does in a shared online document. Files in the `exhibits`, `docs` and `data` folders are not shared, and nothing in your lab repository is ever shared.

1. **Both open your codespaces.** Each of you opens your own codespace, on your own laptop.
2. **Both open the same file.** In the file list on the left, open your pair's repository (`project-pairNN`) and click the same file, for example `slides/week-04.qmd`.
3. **Check the status bar.** The status bar is the thin strip along the bottom of the VS Code window. For the open file it says **Shared live with** and your partner's name. Type a word: it appears in your partner's copy within a second or two.
4. **If it says something else:**
   - **Shared live, partner not connected:** your partner does not have this file open yet. Ask them to open it.
   - **Shared file offline:** the connection dropped. Your edits are kept. Click the words in the status bar to reconnect.
   - **Not shared:** the file is not in your pair's repository, or it is a generated file. Check the repository name in the file list.
5. **Leave the saving to the course.** You both see the same text, and the course saves it to GitHub from both your codespaces.

If something the agent or a pull wrote collided with what your partner was typing, VS Code says so once and offers **Restore**, which puts back the text from before that change.

**If live sharing does not work,** for example because one of you has no laptop that day or the status bar keeps saying offline, work on one laptop: one of you types, and the other reads along and says what to write. Then switch. Both of you are still writing your pair's text.

**When your changes clash.** Typing together live in the same file does not cause a clash. A clash comes when one of you edits a file offline, or works in it without the other having it open, and you both change the same lines. Most of the time the save settles it, as described above. Two cases need you:

- **A message says your changes clash when your codespace opens or you build your slides:** both versions are kept. Ask the agent to resolve it with you before you go on working: the course cannot save that repository until you do.
- **VS Code reports a conflict after you click Sync Changes:** VS Code marks the file with a **!** in Source Control and shows both versions in it, with **Accept Current Change** and **Accept Incoming Change** above each. You and your partner decide which text stays, save, stage the file, and commit. Do this at once: the course cannot save that repository until you do. Ask the agent to help if you are unsure.

If **Sync Changes** is refused ("Updates were rejected"), your partner's work reached GitHub first. Click it again, or leave it: the next save brings in your partner's work and pushes yours.

## What never goes into a repository

Data. Your IPUMS extract and anything downloaded or derived from it stay in the `data` folder, which Git ignores, so the course never saves it to GitHub. The course does save files in the other folders, so keep every data file in `data` from the start. If you find one elsewhere (a `.csv`, for example), ask the agent to move it into `data` at once, and tell the teaching team, because a copy may already be on GitHub. Keys never go into a repository either; setup keeps them outside it.

## Your slides and papers

From week 2 your pair builds its slides (one file a week in `slides`, `slides/week-02.qmd` and on, with two or three slides of tables and figures in most weeks) and your two papers (in `papers`), each as a PDF in the `docs` folder. The course adds each week's slide file and script to your repository as the week opens, and each paper in its week. Every sentence on them is your own, every note under a table or figure included; the agent writes the code that makes the figures and tables, in `run.R` and the scripts in `R`, which saves them into the `exhibits` folder. Only aggregate tables and figures go in `exhibits`, never rows of data, because the IPUMS terms do not allow sharing the data. To see a figure, click it in the file list.

To build and check them:

1. Click **Build minisite** in the PPOL 6818 section. It first brings in your partner's latest work from GitHub, then builds each slide file and paper into a PDF in the `docs` folder (`slides/week-02.qmd` becomes `docs/slides/week-02.pdf`, `papers/midterm.qmd` becomes `docs/papers/midterm.pdf`), and stops if a figure or table they show is missing.
2. Click this week's PDFs in `docs/slides` and `docs/papers` in the file list and read them through. They show what will be handed in.
3. Check on GitHub that the last save holds your new PDFs in `docs`. If a file fails to build at the deadline, the course hands in the last PDF of it that you built and that reached GitHub.

## Finding your links

- **Repository:** `https://github.com/ppol-6818-2027/project-pairNN`, and your labs at `https://github.com/ppol-6818-2027/lab-<your GitHub username>`. Open it to check that your work arrived: the name and time of the latest commit show at the top of the file list.
- **Your pair's handed-in work, and every other pair's:** the Canvas page Pair work, linked from the course home page.

## Submitting

You hand in your labs and your pair's weekly work and papers on GitHub, not on Canvas. There is nothing to submit on Canvas. At the deadline the course reads your repositories on GitHub: what is on GitHub at the deadline is your submission. The course saves your work there while your codespace is on, so finish a little early, keep the codespace open, and check once that your work arrived: the latest commit at the top of the file list has a name that starts with **Automatic save** and a time after your last change. If it is older, keep the codespace open five minutes and look again. Work that reaches GitHub after the deadline counts toward the next week.

- **Pair work:** after the deadline, a PDF made from what was on GitHub (in week 7, your form and codebook as they were on GitHub) appears on the week's Canvas assignment as each partner's submission, and on the Canvas page Pair work, where everyone in the course can read it. Each pair assignment is marked 0 or 1 for completion, and Sifat's comments on your slides appear on it the Monday after.
- **Labs:** after the deadline, the course checks what was on GitHub, and by the end of the week the lab is due its mark, 0 or 1 for completion, appears on the lab's Canvas assignment with a comment on what the check found: whether `run.R` ran, which answers and notes to look at again, and what to do next. The week 7 lab, which you and your partner do in your pair's repository, is marked 0 or 1 with no written feedback.

## When something goes wrong

- **A repository is missing from the file list:** click **Course setup** in the PPOL 6818 section; it downloads new repositories.
- **No new save shows on GitHub after ten minutes, or Sync Changes asks for a password or is refused for permission:** click **Check** in the PPOL 6818 section; if the GitHub line fails, click **Course setup**.
- **A PDF in `docs` shows an old version:** click **Build minisite** again, then click the PDF in the file list.
- Anything else: ask the agent first, and bring it to office hours if that does not fix it.
