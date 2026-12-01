---
name: repo-setup
description: Use when creating a new GitHub repo, getting a repo ready to go public, or checking how an existing repo is set up, including community files, a license, branch protection or rulesets, DCO sign-off, Dependabot, pinned GitHub Actions, CI, issue and PR templates, CODEOWNERS, private vulnerability reporting or Discussions.
---

# Repo setup

A new GitHub repo starts with everything off: no ruleset, no private vulnerability reporting, nothing stopping a push straight to `main`. This skill gets a new repo to where you'd want it a year from now. For an existing repo, it audits it against the same list and fixes the gaps.

The reasons behind every item are in `${CLAUDE_PLUGIN_ROOT}/knowledge/lessons.md` (Repo setup).

## The checklist

| Item | Who | How |
|---|---|---|
| README, CONTRIBUTING, SECURITY, CODE_OF_CONDUCT, and the files below | you | `bash ${CLAUDE_SKILL_DIR}/fill-templates.sh DIR --project NAME --repo OWNER/REPO --owner HANDLE --contact "email ..."` copies every template, fills every placeholder, and keeps any file the repo already has. Write the README yourself. |
| LICENSE | **owner** | It's a legal choice, so ask. Offer MIT (permissive), Apache-2.0 (permissive, with a patent grant) or GPL-3.0 (changes stay open). Then fetch the text: `gh api licenses/mit --jq .body > LICENSE`, and fill in the year and name. |
| Issue templates, PR template, CODEOWNERS | you | `${CLAUDE_SKILL_DIR}/templates/.github/`. |
| Dependabot, grouped and monthly | you | `${CLAUDE_SKILL_DIR}/templates/.github/dependabot.yml`. Add an entry for the project's own package manager too. |
| CI skeleton with a DCO check | you | `${CLAUDE_SKILL_DIR}/templates/.github/workflows/ci.yml`. Swap in the project's real test command. |
| Top-level `permissions:` in every workflow | you | The templates start at `contents: read`. Grant more inside the one job that needs it. |
| Every Action pinned to a full commit SHA | you | Version in a comment: `uses: actions/checkout@<40-char sha> # v7.0.1`. Look up the SHA for a tag with `gh api repos/actions/checkout/commits/v7.0.1 --jq .sha`. |
| Ruleset: `main` is PR-only, required checks, branches don't have to be up to date | **owner** | It's a ruleset change, so ask first. Then `gh api repos/OWNER/REPO/rulesets --input ${CLAUDE_SKILL_DIR}/ruleset.json`. The check names in it must match the CI job names. |
| Private vulnerability reporting | you | `gh api -X PUT repos/OWNER/REPO/private-vulnerability-reporting` |
| Secret scanning and push protection | you | `gh api -X PATCH repos/OWNER/REPO --input -` with `{"security_and_analysis":{"secret_scanning":{"status":"enabled"},"secret_scanning_push_protection":{"status":"enabled"}}}` |
| Dependabot alerts | you | `gh api -X PUT repos/OWNER/REPO/vulnerability-alerts` |
| Sign-off required on web commits | you | `gh api -X PATCH repos/OWNER/REPO -F web_commit_signoff_required=true`. Skip it when the org already requires sign-off: GitHub then rejects the repo setting with a 422, and the org rule covers the repo anyway. Keep it out of any `PATCH` that sets other settings, so one rejection doesn't take them down too. |
| Discussions | you | `gh repo edit OWNER/REPO --enable-discussions` |

For a repo that doesn't exist yet, build its first commit in a local folder, then give the owner one command to create it and push:

```sh
bash ${CLAUDE_SKILL_DIR}/bootstrap-repo.sh OWNER/REPO /absolute/path/to/folder --description "..."
```

Agents are often blocked from creating public repos, and that's right, so the owner runs it. Then apply the settings and the ruleset. From there on, files go in through a PR like any other change.

## Setting up

Work down the table. Do every "you" row. For each "owner" row, ask in one message: say what you'd pick and why in a line, and give the exact command you'll run once they say yes. Never choose a license for them, and never apply or change a ruleset without a yes.

Finish with a short report: one line per item saying what you did, and anything still waiting on the owner.

## Auditing

Run the audit script from the repo's root:

```sh
bash ${CLAUDE_SKILL_DIR}/audit.sh OWNER/REPO
```

It prints `ok`, `missing`, `skipped` or `unknown` for each item. If the owner has decided to leave an item off, such as Discussions on a repo whose questions go elsewhere, put its name exactly as the audit prints it on its own line in `.github/audit-skip`. For an item that lists details after a colon, such as the unpinned actions, the name before the colon is enough. From then on it reports as `skipped`. Settings it can't reach (no `gh`, no network, no access) come back `unknown`. Report them as unchecked, never as fine, and give the command that would check each one. If you can't run the script, check the same items by reading the files, and say which settings you couldn't see.

Then list what's missing in the order the table gives it, with the fix for each. Offer to make the fixes. The "owner" rows still need a yes.

## Common mistakes

- **Requiring branches to be up to date before merging.** Every merge then restarts CI on every other open PR. `${CLAUDE_SKILL_DIR}/ruleset.json` leaves it off on purpose.
- **Pinning to a tag like `@v4`.** A tag can be moved to different code. Pin the SHA, and Dependabot will keep it current.
- **Weekly, ungrouped Dependabot.** It floods the PR queue. Monthly and grouped is plenty.
- **Ruleset check names that don't match a CI job.** The PR then waits forever for a check that never runs.
