# Connecting this workspace to GitHub

## Current repository

- Local path: `C:\Users\taswe\Documents\GitHub\fortnite-ac-reversal`
- Remote: `https://github.com/RobbieAU111/fortnite-ac-reversal.git`
- Branch: `main`

The repo is initialized; the first commit/push is what remains.

## Verify state

```bash
cd /c/Users/taswe/Documents/GitHub/fortnite-ac-reversal
git status
git remote -v
```

## Push authorization

The agent can commit and push when one of these is available:

- Git Credential Manager with a stored GitHub login
- `GH_TOKEN` set to a fine-grained PAT with **Contents: Read and write** and **Metadata: Read** on `RobbieAU111/fortnite-ac-reversal`
- An SSH key with write access and remote switched to `git@github.com:RobbieAU111/fortnite-ac-reversal.git`

Do not paste tokens into chat and do not commit them.

## First commit/push

```bash
cd /c/Users/taswe/Documents/GitHub/fortnite-ac-reversal
git add .
git commit -m "Import Fortnite EAC-EOS research corpus and architecture notes"
git push -u origin main
```

If pushing with a token from the shell only:

```bash
git push "https://<user>:${GH_TOKEN}@github.com/RobbieAU111/fortnite-ac-reversal.git" main
```

Prefer a credential helper or environment-based auth over putting a token in the command line.
