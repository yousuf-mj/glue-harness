# Wording used by make-verify

Each section is the chosen text of that row in `docs/designs/make-verify-wording.md`. Placeholders such as `<supported surfaces>` are filled in by the skill (`web and service` in this version). Row #30 is added by spec 020.

## #1

The repo can't be reached through GitHub. Stopping.

## #2

Profile says `<code.git>`, `origin` says `<host>`. Using `origin`.

## #5

A verify skill exists. Run `make-verify refresh` to rebuild it.

## #6

This app is out of scope for v1: make-verify handles `<supported surfaces>` apps only. Found: `<list>`.

## #7

Environment not set up. Add the items below, then run make-verify again. Nothing was generated.

## #8

The app fails to start without any change from me. Command: `<command>`. Error: `<error>`. Nothing was generated.

## #9

Push `chore/verify-<app>` and open the pull request?

## #10

Pushed. I did not open a merge request. Its title and body are in `.git/make-verify-pr.md`.

## #17

blocked: seed lacks `<x>`

## #18

Evidence commits are not available yet. Evidence stays in `.verify-evidence/` on this machine.

## #19

Not pushed. The branch and the PR text (`.git/make-verify-pr.md`) are local.

## #20

Push `chore/verify-<app>`? No merge request will be opened.

## #21

make-verify needs Claude Code to run commands. Open this repo in Claude Code and run it there.

## #22

This repo has several apps: `<list>`. Which one should I make a verify skill for?

## #23

Choose one app from the list to continue. Nothing was generated.

## #24

Port `<port>` is in use by `<process>`. I did not stop it. Free the port or set a different one, then run make-verify again.

## #25

The headless browser did not start. Command: `<command>`. Error: `<error>`. Nothing was committed.

## #26

Redaction still finds a secret in `<file>:<line>`. Nothing was committed.

## #27

The verify skill is a draft: it fails the checker. Nothing was committed. Problems: `<list>`.

## #28

The push was refused after one retry: `<error>`. The branch is local.

## #30

Doctor did not catch: `<what failed>`. Add a check for it.
