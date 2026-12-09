# Working with GitHub in VS Code

Your labs and your pair's project live in GitHub repositories: folders of files whose history GitHub keeps. You work on it in your codespace, save your steps as commits, and push them to GitHub, where the teaching team and your partner see them. This page covers everything you do with GitHub this term. You need the setup guide finished first.

## Your repositories

- **Every week:** `lab-<your GitHub username>`, yours alone, for your labs. Each week's lab is a folder in it, `week-01`, `week-02`, and so on; the course adds the week's starter files before class.
- **From week 2:** `project-pairNN` (for example `project-pair04`), shared with your partner, for your pair's project: your code, your slides, and your two papers.

Both are private. Only you and the teaching team can see your lab repository; only you, your partner and the teaching team can see your pair's repository. The PDFs of your pair's slides and papers that the course hands in (below) are seen only within the course.

Both open in your one codespace, side by side in the file list on the left. A new repository arrives by itself: each time the R console starts (when you open the codespace), the course brings your repositories up to date and downloads any new one into the codespace. If one does not appear, click **Course setup** in the PPOL 6818 section.

## Every time you work

VS Code's **Source Control** view (the branch icon in the row of icons at the top of the left sidebar, or Ctrl+Shift+G) lists each repository with its own changes, so check the repository's name before you commit.

1. **Pull first.** In Source Control, click the **...** beside the repository's name and choose **Pull**. It brings in whatever your partner pushed since you last worked.
2. **Work.** Write, run, and check code with the agent; write your own text.
3. **Commit each step that works.** In Source Control, under the repository's name, click **+** beside each file you changed to stage it, type a short message that says what changed ("Add the 2014 to 2019 ACS extract") in the box above, and click **Commit**.
4. **Push.** Click **Sync Changes**. It pulls your partner's new commits and pushes yours. Your commits are now on GitHub.

A commit stays in your codespace until you push it. Nothing counts as submitted until it is pushed.

Each time you commit, the course also saves your conversations with Claude Code or Codex into the commit, in the repository's `chats` folder: all of them in your lab repository, and in your pair's repository those that are about your pair's work, in `chats/<your GitHub username>`, a folder of your own that your partner can read. You do nothing for this, and you never edit those files.

You can also ask the agent to do steps 3 and 4 ("commit the week 2 files and push"). Check Source Control afterwards: the repository should show no changes and no commits waiting to sync.

## Working with your partner

You share one repository. Pull before you start, and push when you stop. Small, frequent commits make it rare that you both change the same lines.

### Typing together live

You and your partner type together live in every file you write by hand in your pair's repository (the slide files, the papers, the scripts and notes): what one of you types appears in the other's open copy of the file as you type, the way it does in a shared online document. Files in the `exhibits`, `docs` and `data` folders are not shared, and nothing in your lab repository is ever shared.

1. **Both open your codespaces.** Each of you opens your own codespace, on your own laptop.
2. **Both open the same file.** In the file list on the left, open your pair's repository (`project-pairNN`) and click the same file, for example `slides/week-04.qmd`.
3. **Check the status bar.** The status bar is the thin strip along the bottom of the VS Code window. For the open file it says **Shared live with** and your partner's name. Type a word: it appears in your partner's copy within a second or two.
4. **If it says something else:**
   - **Shared live, partner not connected:** your partner does not have this file open yet. Ask them to open it.
   - **Shared file offline:** the connection dropped. Your edits are kept. Click the words in the status bar to reconnect.
   - **Not shared:** the file is not in your pair's repository, or it is a generated file. Check the repository name in the file list.
5. **Commit as usual.** You both see the same text, so only one of you needs to commit and push it; the other then pulls. Agree who commits before you stop.

If something the agent or a pull wrote collided with what your partner was typing, VS Code says so once and offers **Restore**, which puts back the text from before that change.

**If live sharing does not work,** for example because one of you has no laptop that day or the status bar keeps saying offline, work on one laptop: one of you types, and the other reads along and says what to write. Then switch. Both of you are still writing your pair's text.

- **Push refused** ("Updates were rejected"): your partner pushed first. Click **Sync Changes** again, which pulls first.
- **Pull reports a conflict:** you both changed the same lines of one file. VS Code marks the file with a **!** in Source Control and shows both versions in it, with **Accept Current Change** and **Accept Incoming Change** above each. You and your partner decide which text stays, save, stage the file, commit, and push. Ask the agent to help if you are unsure.
- Typing together live in the same file (above) does not cause conflicts. A conflict comes when one of you edits a file offline, or works in it without the other having it open, and you both change the same lines; pull before you start to avoid it.

## What never goes into a repository

Data. Your IPUMS extract and anything downloaded or derived from it stay in the `data` folder, which Git ignores, so it never appears in Source Control. If a data file does appear there (a `.csv` you saved elsewhere, for example), do not stage it: ask the agent to move it into `data` or add it to `.gitignore`. Keys never go into a repository either; setup keeps them outside it.

## Your slides and papers

From week 2 your pair builds its slides (one file a week in `slides`, `slides/week-02.qmd` and on, with two or three slides of tables and figures in most weeks) and your two papers (in `papers`), each as a PDF in the `docs` folder. The course adds each week's slide file and script to your repository as the week opens, and each paper in its week. Every sentence on them is your own, every note under a table or figure included; the agent writes the code that makes the figures and tables, in `run.R` and the scripts in `R`, which saves them into the `exhibits` folder. Only aggregate tables and figures go in `exhibits`, never rows of data, because the IPUMS terms do not allow sharing the data. To see a figure, click it in the file list.

To build and check them:

1. Click **Build minisite** in the PPOL 6818 section. It first pulls your partner's latest pushed work, then builds each slide file and paper into a PDF in the `docs` folder (`slides/week-02.qmd` becomes `docs/slides/week-02.pdf`, `papers/midterm.qmd` becomes `docs/papers/midterm.pdf`), and stops if a figure or table they show is missing.
2. Click this week's PDFs in `docs/slides` and `docs/papers` in the file list and read them through. They show what will be handed in.
3. Commit everything in `docs` (click **+** beside the `docs` folder to stage it all), and push. If a file fails to build at the deadline, the course hands in the last PDF of it that you built and pushed.

## Finding your links

- **Repository:** `https://github.com/ppol-6818-2027/project-pairNN`, and your labs at `https://github.com/ppol-6818-2027/lab-<your GitHub username>`. Open it to check that your latest commit arrived: its message and time show at the top of the file list.
- **Your pair's handed-in work, and every other pair's:** the Canvas page Pair work, linked from the course home page.

## Submitting

You hand in your labs and your pair's weekly work and papers on GitHub, not on Canvas. Commit and push your work by the deadline: at the deadline the course reads your repositories on GitHub, and what is there is your submission. There is nothing to submit on Canvas. A commit that is not pushed is not on GitHub and is not seen, so after you push, open your repository on GitHub and check that your commit message shows at the top of the file list. Commits after the deadline count toward the next week.

- **Pair work:** after the deadline, a PDF made from what was on GitHub (in week 7, your form and codebook as you pushed them) appears on the week's Canvas assignment as each partner's submission, and on the Canvas page Pair work, where everyone in the course can read it. Each pair assignment is marked 0 or 1 for completion, and Sifat's comments on your slides appear on it the Monday after.
- **Labs:** after the deadline, the course checks what you pushed, and at 9pm on the day the lab is due its mark, 0 or 1 for completion, appears on the lab's Canvas assignment with a feedback sheet: a PDF on how you worked with your agent and on your lab (whether `run.R` ran, which answers and notes to look at again, and what to do next), with pages that show the moments it names in your conversations. An AI model writes it from the lab's check and the conversations you committed for the lab, not the teaching team. The week 7 lab, which you and your partner do in your pair's repository, is marked 0 or 1 with no written feedback.

## When something goes wrong

- **A repository is missing from the file list:** click **Course setup** in the PPOL 6818 section; it downloads new repositories.
- **Push asks for a password or is refused for permission:** click **Check** in the PPOL 6818 section; if the GitHub line fails, click **Course setup**.
- **A PDF in `docs` shows an old version:** click **Build minisite** again, then click the PDF in the file list.
- Anything else: ask the agent first, and bring it to office hours if that does not fix it.
