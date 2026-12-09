# Wording: make-verify

Design: [make-verify.md](make-verify.md). Standing rules applied: UK spelling; plain wording, no themed or whimsical words.

All rows are tool and PR text for one reader, Yousuf. No product brief exists, so option C is another common term. No named product has a standard for these messages, so option A is the design's own wording, and every row is chosen by tier rules ("decide and flag"). Overrule any row by number.

| # | Where | Job of the text | A: As in the design | B: Plainer | C: Other common term | Who uses A | Recommended | Chosen | Status |
|---|---|---|---|---|---|---|---|---|---|
| 1 | make-verify, step 1, GitHub host unreachable | Stop and say why | The repo can't be reached through GitHub. Stopping. | I can't reach this repo on GitHub, so I've stopped. | GitHub request failed for this repo. Stopped. | no clear standard | A | A | chosen |
| 2 | make-verify, step 1, origin disagrees with profile | Say which host won | Profile says `<code.git>`, `origin` says `<host>`. Using `origin`. | The profile and `origin` name different hosts. I used `origin`. | Host mismatch: using `origin`. | no clear standard | A | A | chosen |
| 3 | make-verify, step 1, squash merging off | Stop and say why | Evidence PRs need squash merging. Turn it on for this repo, then run make-verify again. | This repo doesn't allow squash merging, which evidence PRs need. | Squash merge is disabled. Enable it and rerun. | no clear standard | A | A | chosen |
| 4 | make-verify, step 1, offer squash-only | Ask before a settings change | Make this repo squash-only? This changes the repo's settings. | Allow only squash merges in this repo? | Switch the repo to squash-only merging? | no clear standard | A | A | chosen |
| 5 | make-verify, step 3, skill exists | Stop and point to refresh | A verify skill exists. Run `make-verify refresh` to rebuild it. | | | no clear standard | A | A | chosen |
| 6 | make-verify, step 4, surface out of scope | Stop and say what was found | This app is out of scope for v1: make-verify handles `<supported surfaces>` apps only. Found: `<list>`. | I only handle `<supported surfaces>` apps. I found: `<list>`. | Unsupported surface. Found: `<list>`. | no clear standard | A | A | chosen |
| 7 | make-verify, step 5, environment not set up | Stop and show the checklist | Environment not set up. Add the items below, then run make-verify again. Nothing was generated. | | | no clear standard | A | A | chosen |
| 8 | make-verify, step 5, broken base | Stop and show the failure | The app fails to start without any change from me. Command: `<command>`. Error: `<error>`. Nothing was generated. | | | no clear standard | A | A | chosen |
| 9 | make-verify, step 9, ask before pushing | Ask before the push | Push `chore/verify-<app>` and open the pull request? | Ready to push `chore/verify-<app>`. Go ahead? | | no clear standard | A | A | chosen |
| 10 | make-verify, step 9, GitLab or dry run | Say the PR was not opened | Pushed. I did not open a merge request. Its title and body are in `.git/make-verify-pr.md`. | | | no clear standard | A | A | chosen |
| 11 | build-from-spec, no verify skill in the repo | Noticed line | No verify skill: run make-verify | | | no clear standard | A | A | chosen |
| 12 | build-from-spec, skills exist, none match | Noticed line | No verify skill covers these files: run make-verify to add one, or make-verify refresh to update one | | | no clear standard | A | A | chosen |
| 13 | build-from-spec, unexplained drift | Noticed line | Verify skill out of date: run make-verify refresh | | | no clear standard | A | A | chosen |
| 14 | build-from-spec, regression feature fails on main | Noticed line | Fails on main: `<feature>` | | | no clear standard | A | A | chosen |
| 15 | build-from-spec, lock timeout | Blocked report | BLOCKED: another build held the verify lock. Holder: `<branch>` since `<time>`. | | | no clear standard | A | A | chosen |
| 16 | build-from-spec, Evidence section, a run was skipped | Say why | Verify not run: `<reason>` | | | no clear standard | A | A | chosen |
| 17 | build-from-spec, seed data lacks a precondition | Say which | blocked: seed lacks `<x>` | | | no clear standard | A | A | chosen |
| 18 | make-verify, step 9, profile says `pr-commit` | Say evidence stays local | Evidence commits are not available yet. Evidence stays in `.verify-evidence/` on this machine. | | | no clear standard | A | A | chosen |
| 19 | make-verify, step 9, user answers no | Say nothing was pushed | Not pushed. The branch and the PR text (`.git/make-verify-pr.md`) are local. | | | no clear standard | A | A | chosen |
| 20 | make-verify, step 9, other host or dry run, ask | Ask before the push | Push `chore/verify-<app>`? No merge request will be opened. | | | no clear standard | A | A | chosen |
| 21 | make-verify, no shell (Claude app) | Stop | make-verify needs Claude Code to run commands. Open this repo in Claude Code and run it there. | | | no clear standard | A | A | chosen |
| 22 | make-verify, step 2, several apps | Ask which | This repo has several apps: `<list>`. Which one should I make a verify skill for? | | | no clear standard | A | A | chosen |
| 23 | make-verify, step 2, no choice | Re-ask | Choose one app from the list to continue. Nothing was generated. | | | no clear standard | A | A | chosen |
| 24 | make-verify, step 5, port in use | Stop and name the holder | Port `<port>` is in use by `<process>`. I did not stop it. Free the port or set a different one, then run make-verify again. | | | no clear standard | A | A | chosen |
| 25 | make-verify, headless browser won't start | Stop | The headless browser did not start. Command: `<command>`. Error: `<error>`. Nothing was committed. | | | no clear standard | A | A | chosen |
| 26 | make-verify, step 8, redaction still matches | Stop | Redaction still finds a secret in `<file>:<line>`. Nothing was committed. | | | no clear standard | A | A | chosen |
| 27 | make-verify, step 8, checker fails after one fix | Report a draft | The verify skill is a draft: it fails the checker. Nothing was committed. Problems: `<list>`. | | | no clear standard | A | A | chosen |
| 28 | make-verify, step 9, push refused | Stop and report | The push was refused after one retry: `<error>`. The branch is local. | | | no clear standard | A | A | chosen |
| 29 | build-from-spec, recipe needs a cheap-green change | Blocked report | BLOCKED: the verify recipe needs a change to an observable result or a removed step. The spec needs a change first. | | | no clear standard | A | A | chosen |
| 30 | verify skill, Doctor missed a failure | Gotcha line | Doctor did not catch: `<what failed>`. Add a check for it. | | | no clear standard | A | A | chosen |
| 31 | build-from-spec, verify skill not used | Review-notes line | Verify skill not used: `<reason>` | | | no clear standard | A | A | chosen |
| 32 | build-from-spec, lock lost mid-run | Blocked report | BLOCKED: the verify lock was taken by another build while this one was running. | | | no clear standard | A | A | chosen |

## Decided for you
Every row above, by tier rules (wording with no standing rule). Rows 3, 4, 9, 10, 18, 19 and 20 ask the user or change what happens, so read those first.

## Your actions
Nothing to action. Overrule a row by number to change it.
