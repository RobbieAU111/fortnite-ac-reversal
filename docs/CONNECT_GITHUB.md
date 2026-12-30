# Connecting this workspace to GitHub

## 1. Install Git for Windows (needed for the terminal tool)

The current environment cannot run terminal commands because Git Bash was not found.

Install Git for Windows, then point the agent to its `bash.exe`:

```powershell
winget install --id Git.Git --exact --source winget
setx CODEBUFF_GIT_BASH_PATH "C:\Program Files\Git\bin\bash.exe"
```

Restart the terminal/session after setting the variable.

## 2. Create an empty GitHub repository

On GitHub: **New repository** → name it e.g. `fortnite-eac-reverse` → leave it empty (no README, no .gitignore).

Or with GitHub CLI after installing `gh`:

```bash
gh auth login
gh repo create fortnite-eac-reverse --private
```

## 3. Connect the local folder to the remote

If this folder is not yet a git repo:

```bash
cd fortnite-eac-reverse
git init
git branch -M main
git add .
git commit -m "Initial EAC reverse engineering repo scaffold"
git remote add origin https://github.com/<your-user>/fortnite-eac-reverse.git
git push -u origin main
```

If the repo already exists locally, only add the remote:

```bash
git remote add origin https://github.com/<your-user>/fortnite-eac-reverse.git
git push -u origin main
```

## 4. Authorize the agent to push

Pick one:

### Option A — Fine-grained personal access token (recommended)

1. GitHub → Settings → Developer settings → Personal access tokens → Fine-grained tokens
2. Repository access: only `fortnite-eac-reverse`
3. Permissions: **Contents: Read and write**, **Metadata: Read**
4. Set it as an environment variable instead of pasting it into chat:

```powershell
setx GH_TOKEN "github_pat_..."
```

Then use the token in the remote URL or let a credential helper supply it. Never commit the token.

### Option B — SSH deploy key

```bash
git remote set-url origin git@github.com:<your-user>/fortnite-eac-reverse.git
```

Add a deploy key with write access to the repository and load the matching key in your SSH agent.

## 5. Give the agent the repo details

Tell the agent:

- Repository URL
- Default branch (`main`)
- Whether push access is authorized
- Where the existing `vxwork/` artifacts should live in the repo

Once Git Bash is available and the repo is connected, commits and pushes can be handled directly from the workspace.
