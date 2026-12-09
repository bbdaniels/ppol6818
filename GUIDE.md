# PPOL 6818 setup guide

You will do all of your coding for this course in VS Code, with an AI coding agent beside you. VS Code runs on your own computer, but your files, R, and the agent run in a GitHub codespace: a computer GitHub runs for you, with R, the agent, and the course tools already installed, and the course puts the keys for its IPUMS and KoboToolbox accounts in it for you. The only things you install are VS Code and one extension for it.

Setup has five steps and takes about half an hour, spread over a few days because of the invitation in step 3. Submit your GitHub username by Sunday, January 10, 2027, and your setup check by Sunday, January 17.

## 1. Create two accounts

Use your personal email address for each one, so that you keep the accounts after you leave Georgetown.

- **GitHub** (https://github.com/signup). Then add your Georgetown email to your GitHub account as a second address (https://github.com/settings/emails) and apply for GitHub Education (https://github.com/settings/education/benefits) with it; approval can take a few days, and nothing waits for it. Your codespace runs on GitHub's free monthly allowance, which is more than the course needs, and GitHub Education raises it. Do not add a payment method to your GitHub account: without one, GitHub stops a codespace at the free allowance and never charges you. If your account already has one, set a $0 budget for Codespaces at https://github.com/settings/billing/budgets.
- **An AI agent subscription**, required from the first class: either Claude Pro ($20 a month, https://claude.com/pricing), which runs Claude Code, or ChatGPT Plus ($20 a month, https://chatgpt.com/pricing), which runs Codex. Either one is the course's AI coding agent; you need only one. If you choose ChatGPT, also claim Codex for Students (https://chatgpt.com/codex/students) on the same account with your Georgetown email: it adds extra Codex usage for when you reach Plus's limits.

You do not need an IPUMS or KoboToolbox account: the course has one of each, and the course puts their keys in your codespace for you.

## 2. Submit your GitHub username

Submit your GitHub username in the **GitHub username** assignment on Canvas: just the username, such as `jsmith`, not the address of your profile. We use it to invite you to the course organization on GitHub. Once you join, the course makes your lab repository, `lab-<your username>`, the repository that holds all your labs this term.

## 3. Install VS Code and accept the invitation

While you wait for the invitation:

1. Install VS Code from https://code.visualstudio.com (free, Mac or Windows) and open it once.
2. In VS Code, click **Extensions** in the left sidebar (four squares), search for **GitHub Codespaces**, and click **Install** on the one published by GitHub.
3. On GitHub, open https://github.com/settings/codespaces, set **Editor preference** to **Visual Studio Code**, and save. Choose **Visual Studio Code** itself, not **Visual Studio Code for the Web**, which is listed just below it and opens in the browser. From now on every codespace opens in VS Code on your computer instead of in the browser. On the same page, set **Default idle timeout** to 15 minutes (GitHub's default is 30) and save, so that a codespace you leave alone stops sooner and saves your monthly allowance.

Within a few days GitHub emails you an invitation to the course organization, `ppol-6818-2027`. Accept it, or accept it at https://github.com/orgs/ppol-6818-2027/invitation while signed in to GitHub. This is the only invitation you need: the course makes your lab repository as soon as you join, and you are on it with nothing more to accept.

## 4. Create your codespace

Once you have accepted the invitation, click **Launch codespace** on the Canvas home page. The first time, GitHub asks you to authorize **PPOL 6818 codespace link**, which only reads your username: click **Authorize**. A page then shows two buttons: click **Create my codespace**. (If your lab repository is still being made, the page says so and moves on by itself when it is ready, within a minute or two. If you have not accepted the invitation, the page says what to do first.) Every time after this one, click **Open my codespace** on that page, then **Resume this codespace** on GitHub: **Create my codespace** would make a second codespace.

GitHub then asks to give this codespace access to the other repositories in `ppol-6818-2027`. Click **Authorize and continue**: that is how your pair's project repository opens beside your lab repository later in the term. If you skipped it, delete the codespace at https://github.com/codespaces and click **Launch codespace** again.

Your browser then asks to open VS Code: allow it. If VS Code then asks to install the **GitHub Codespaces** extension, or to let it open the link, click **Install** or **Open**. The first time, VS Code asks you to sign in to GitHub; click **Allow**, sign in in the browser, and come back. VS Code connects to the codespace. The first time takes about five minutes, while GitHub sets up the course software; after that it opens in seconds. The first time, the R console runs a check by itself, and the lines for the AI agent sign-in and Agent connected to R say FAIL because you have not signed in yet. That is expected: go on to step 5. When it asks "Do you trust the authors of the files in this folder?", click **Trust Folder & Continue**: the files are the course's and yours, and VS Code asks only once. It opens in three columns: your files on the left, the editor above the R console in the middle (empty until a week's `run.R` opens there), and the agent on the right.

## 5. Sign in to your agent and finish setup

1. **Sign in to your agent** in the panel on the right. Claude Code is the first tab and Codex the second; use the one your subscription runs. Click its sign-in button, sign in in the browser with the account that holds your subscription, and come back to VS Code.
2. **Run course setup.** In the file list on the left, open the **PPOL 6818** section and click **Course setup**. It runs in the R console, finishes the steps the agent needs, and prints a check like this one:

```
PPOL 6818 setup check, 2027-01-12 14:03
  Programs installed                 PASS  git, gh, codex, claude
  Course folder                      PASS  codespace your-codespace-name
  GitHub sign-in                     PASS  your-username
  AI agent sign-in                   PASS  Claude Code signed in
  KoboToolbox key                    PASS  ppol6818
  IPUMS key                          PASS  key works
  Agent connected to R               PASS  R console connector set up in Claude Code
  Course organization                PASS  lab-your-username (no pair repository yet)
  Course data                        PASS  0.0 B of data

Everything passes. For the Setup check on Canvas, copy every line from "PPOL 6818 setup check" to this one.
```

Each line says PASS or FAIL. When every line says PASS, select every line from "PPOL 6818 setup check" to the line that starts "Everything passes", press Cmd+C (Ctrl+C on Windows), and paste it into the **Setup check** assignment on Canvas. If any line says FAIL, click **Course setup** again. If it fails again, message Sifat Hasan, the teaching assistant, through the Canvas Inbox with the check's output pasted in, post it in the **Setup help** discussion on Canvas (linked from the **Setup check** assignment), or come to Sifat's in-person setup session (time and place to be announced on Canvas). To print the check again at any time, click **Check** in the PPOL 6818 section (below the file list), or run `ppol6818::check()` in the R console.

If the browser shows "localhost refused to connect" when you sign in to the agent, you are in VS Code in the browser rather than on your computer: go back to step 3, set the editor preference to **Visual Studio Code** (not **Visual Studio Code for the Web**), and click **Launch codespace** on Canvas again.

## Coming back

Click **Launch codespace** on the Canvas home page, then **Open my codespace**, then **Resume this codespace** on GitHub: VS Code opens your codespace where you left it. Do not click **Create my codespace**, which would make a second codespace. (In VS Code itself, the **Remote Explorer** in the left sidebar lists it too.) Keep this one codespace all term: when pairs are formed, your pair's project repository appears beside your lab repository in it, in the same file list.

**Stop your codespace when you finish.** A codespace uses your monthly allowance for every hour it runs, whether or not you are working in it, and quitting VS Code does not stop it. To stop it, press Cmd+Shift+P (Ctrl+Shift+P on Windows), type **Stop Current Codespace**, and press Enter; or click the **...** beside it at https://github.com/codespaces and choose **Stop codespace**. Stopping keeps every file, and **Open my codespace** (through **Launch codespace**) starts it again in about a minute.

If you forget, the codespace stops by itself after the idle timeout you set in step 3 (15 minutes without typing), but those minutes still count.

Each time the R console opens, it says how long the codespace has been on since it started. To see how much of your month's allowance you have used, open https://github.com/settings/billing while signed in to GitHub and look at the Codespaces figures.

GitHub deletes a codespace after 30 days unused, so push your work to GitHub before you leave it. GitHub's free allowance covers about 60 hours a month in the course codespace, and about 90 with GitHub Education, and its storage allowance (15 GB a month, or 20 with GitHub Education) holds one course codespace: do not create a second one, and delete any old one at https://github.com/codespaces.

## The window

- **Left: your files.** Both course repositories, your lab repository and later your pair's, are in one list. Click a file to open it: R scripts and Markdown open as text, figures (`.png`) as pictures and PDFs (your slides and papers) in a viewer. An open figure or PDF redraws by itself when your code saves it again. Below the files, the **PPOL 6818** section holds the course buttons: **Course setup**, **Build minisite**, and **Check**.
- **Middle: the editor and the R console.** The R console is a terminal running R, in your lab repository. Select lines in a script and press Cmd+Enter (Ctrl+Enter on Windows) to run them there, or type in it directly.
- **Right: the agent.** Claude Code, with Codex as its second tab.

## Working with the agent

Click in the message box at the bottom of the agent panel, type your request, and press Enter. When the agent asks to change a file or run code, read what it will do, then allow it. Ask the agent in plain English to write, run, and check code. It runs its code in your R console, as if you had run it yourself: you see the code and what it prints in the console, and the objects it makes stay in your R session, where you can use them. Figures are saved to files, which you open by clicking them in the file list. The agent reads its instructions from the file `AGENTS.md` in each repository (Claude Code reaches it through `CLAUDE.md`): it writes code and shows you evidence that it worked, and it does not write the prose you submit. That includes your lab notes: you write every note yourself, in labs as in pair work.

**The teaching team reads your AI chat transcripts and logs and reviews all activity in your codespace.** Your conversations with Claude Code or Codex are saved to your lab repository each time you commit, in its `chats` folder. The conversations about your pair's work are also saved to your pair's repository each time either of you commits there, in `chats/<your GitHub username>`, a folder of your own, where your partner can read them; your other conversations are not copied there. We read them to see how you used the course materials and the agent, and to understand how students work with these tools. Separately, at 9pm on the day each lab is due, an AI model reads the lab's check and the conversations you committed for that lab and writes a feedback sheet, a PDF on how you worked with your agent and on your lab, with pages that show the moments it names in your conversations. It is posted on the lab's Canvas assignment. That feedback is written by AI, not by the teaching team. Your conversations are not graded for content.

## Data

Your course repositories are private, and the PDFs of your pair's slides and papers that the course hands in are seen only within the course. IPUMS data never goes into a repository, because the IPUMS terms do not allow sharing it: each lab's code downloads the extract through the course's IPUMS account into a `data` folder that Git ignores. Your pair's KoboToolbox forms live in the course's KoboToolbox account, and the agent can create, deploy, and read them for you.
