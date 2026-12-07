# Working with GitHub in VS Code

Your labs and your pair's project live in GitHub repositories: folders of files whose history GitHub keeps. You work on it in your codespace, save your steps as commits, and push them to GitHub, where the teaching team and your partner see them. This page covers everything you do with GitHub this term. You need the setup guide finished first.

## Your repositories

- **Every week:** `lab-<your GitHub username>`, yours alone, for your labs. Each week's lab is a folder in it, `week-01`, `week-02`, and so on; the course adds the week's starter files before class.
- **From week 2:** `project-pairNN` (for example `project-pair04`), shared with your partner, for your pair's project: your code, your landing page, your slides, and your two papers.

Both are private. Only you and the teaching team can see your lab repository; only you, your partner and the teaching team can see your pair's repository. Your pair's minisite, built from the `docs` folder (below), is seen only within the course.

Both open in your one codespace, side by side in the file list on the left. A new repository arrives by itself: each time the R console starts (when you open the codespace), the course brings your repositories up to date and downloads any new one into the codespace. If one does not appear, click **Course setup** in the PPOL 6818 section.

## Every time you work

VS Code's **Source Control** view (the branch icon in the row of icons at the top of the left sidebar, or Ctrl+Shift+G) lists each repository with its own changes, so check the repository's name before you commit.

1. **Pull first.** In Source Control, click the **...** beside the repository's name and choose **Pull**. It brings in whatever your partner pushed since you last worked.
2. **Work.** Write, run, and check code with the agent; write your own text.
3. **Commit each step that works.** In Source Control, under the repository's name, click **+** beside each file you changed to stage it, type a short message that says what changed ("Add the 2014 to 2019 ACS extract") in the box above, and click **Commit**.
4. **Push.** Click **Sync Changes**. It pulls your partner's new commits and pushes yours. Your commits are now on GitHub.

A commit stays in your codespace until you push it. Nothing counts as submitted until it is pushed.

You can also ask the agent to do steps 3 and 4 ("commit the week 2 files and push"). Check Source Control afterwards: the repository should show no changes and no commits waiting to sync.

## Working with your partner

You share one repository. Pull before you start, and push when you stop. Small, frequent commits make it rare that you both change the same lines.

- **Push refused** ("Updates were rejected"): your partner pushed first. Click **Sync Changes** again, which pulls first.
- **Pull reports a conflict:** you both changed the same lines of one file. VS Code marks the file with a **!** in Source Control and shows both versions in it, with **Accept Current Change** and **Accept Incoming Change** above each. You and your partner decide which text stays, save, stage the file, commit, and push. Ask the agent to help if you are unsure.
- Agree who edits which file when you work at the same time, above all `index.qmd` and the week's slide file.

## What never goes into a repository

Data. Your IPUMS extract and anything downloaded or derived from it stay in the `data` folder, which Git ignores, so it never appears in Source Control. If a data file does appear there (a `.csv` you saved elsewhere, for example), do not stage it: ask the agent to move it into `data` or add it to `.gitignore`. Keys never go into a repository either; setup keeps them outside it.

## Your minisite

From week 2 your pair builds a minisite: a landing page (`index.qmd`), your slides (one file a week in `slides`, `slides/week-02.qmd` and on, each built as a PDF, with a table slide and a figure slide in most weeks), and a page for each of your two papers (in `papers`). The course adds each week's slide file and script to your repository as the week opens, and each paper in its week. Every sentence on them is your own, every note under a table or figure included; the agent writes the code that makes the figures and tables, in `run.R` and the scripts in `R`, which saves them into the `exhibits` folder. Only aggregate tables and figures go in `exhibits`, never rows of data, because the IPUMS terms do not allow sharing the data. To see a figure, click it in the file list.

To update it:

1. Click **Build minisite** in the PPOL 6818 section. It first pulls your partner's latest pushed work, then builds the site into the `docs` folder, and stops if a figure or table the pages show is missing. Click this week's PDF in `docs/slides` in the file list to check your slides.
2. Commit everything in `docs` (click **+** beside the `docs` folder to stage it all), and push.
3. A few minutes later the site is at `https://ppol-6818-2027.github.io/project-pairNN/`, with your pair's number. Open it and check that your changes are there; if not, wait a minute and reload. What it shows is what the teaching team sees.

## Finding your links

- **Repository:** `https://github.com/ppol-6818-2027/project-pairNN`, and your labs at `https://github.com/ppol-6818-2027/lab-<your GitHub username>`. Open it to check that your latest commit arrived: its message and time show at the top of the file list.
- **Minisite:** `https://ppol-6818-2027.github.io/project-pairNN/`.

## Submitting

You hand in your labs and your pair's weekly work and papers on GitHub, not on Canvas. Commit and push your work by the deadline: what is on GitHub at the deadline is your submission, and the course hands it in on Canvas for you. A commit that is not pushed is not on GitHub and is not seen, so after you push, open your repository on GitHub and check that your commit message shows at the top of the file list. Commits after the deadline count toward the next week.

- **Pair work:** after the deadline, a PDF made from what was on GitHub (in week 7, your form and codebook as you pushed them) appears on the week's Canvas assignment as each partner's submission, and the teaching team's comments appear on it.
- **Labs:** after the deadline, the course checks what you pushed (in week 7, the lab you and your partner did in your pair's repository), and what the check found appears that evening as a comment on the lab's Canvas assignment: whether `run.R` ran, which answers and notes to look at again, and what to do next. With the comment comes a feedback PDF on how you worked with your agent, written by an AI model from the conversations you committed for the lab, not by the teaching team.

## When something goes wrong

- **A repository is missing from the file list:** click **Course setup** in the PPOL 6818 section; it downloads new repositories.
- **Push asks for a password or is refused for permission:** click **Check** in the PPOL 6818 section; if the GitHub line fails, click **Course setup**.
- **The minisite shows an old version:** check that `docs` was committed and pushed, then wait a minute and reload.
- Anything else: ask the agent first, and bring it to office hours if that does not fix it.
