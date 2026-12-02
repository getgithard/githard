# Skills

Each skill has its own folder here, `skills/<name>/SKILL.md`, plus any reference files it needs.

## Reading the output

Most scripts print one line per check, starting with a status word:

- `ok`: the check passed.
- `missing`: something the check looks for is absent or wrong, such as a header or a file.
- `skipped`: the check did not run on purpose, such as a plugin that is not in `vetted.tsv`.
- `unknown`: the check could not decide, usually because GitHub or the network did not answer, or because only an owner can see the setting. `unknown` is never reported as `ok`, and it never counts as a pass: a check that could not run must not look like one that passed. `audit.sh` exits 1 only for `missing` lines, so an `unknown` line leaves its exit code alone and the lines must be read; `org-audit.sh` exits 2 when GitHub does not answer at all.

Most scripts exit 0 when everything is clean, 1 when something needs fixing, and 2 when the check could not be made (no answer from GitHub, or a bad argument). The header comment of each script says which codes it uses.

Not every script follows the pattern. `audit-docs.sh` prints `dead` for a link or a command that does not exist, and exits 1:

```
dead     docs/a.md:3  nope.md (no such file)
```

Scripts that make changes or print a value rather than report checks work differently, and so does `docs-honesty/audit-docs.sh` (see above): `org-setup/bootstrap-dotgithub.sh`, `repo-setup/bootstrap-repo.sh`, `repo-setup/fill-templates.sh`, `openssf-badge/add-spdx.sh`, `releases/next-version.sh`, `merging/merge-queue.sh`.

Built so far:

- [`using-githard`](using-githard/SKILL.md): the front door. It works out which skill fits your request, and tells you plainly when that skill isn't built yet.
- [`writing`](writing/SKILL.md): anything people will read, such as READMEs, docs, release notes and replies to contributors. It uses your project's own style guide if you have one, and GitHard's voice if you don't.
- [`repo-setup`](repo-setup/SKILL.md): gets a new repo ready to go public, or audits an existing one. It ships the community files, templates, CI and ruleset, plus `audit.sh`, which tells you what's missing.
- [`agent-toolkit`](agent-toolkit/SKILL.md): picks the Claude Code plugins, MCP servers and language servers a project needs, from the vetted list in `vetted.tsv`. `toolkit.sh --apply` writes them into `.claude/settings.json` without touching what's there.
- [`contributors`](contributors/SKILL.md): claims, replies, reactions, quiet PRs, thanks, an AI policy and "writers wanted" issues. `unanswered.sh` lists the outside PRs still waiting on you.
- [`fork-pr-safety`](fork-pr-safety/SKILL.md): reviews a fork PR before its CI runs, and approves only the runs on the commit that was read. It ships `review-checklist.md` and `approve-runs.sh`.
- [`issues-and-roadmap`](issues-and-roadmap/SKILL.md): milestones, a sized project board, sub-issues and blocked-by links, and starter issues a stranger can finish. `issue-health.sh` flags issues nobody could pick up, and counts the pool.
- [`merging`](merging/SKILL.md): merges when the ruleset's required checks pass on the head commit, reruns only download flakes, and runs PRs one at a time. Ships `merge-when-green.sh` and `merge-queue.sh`.
- [`releases`](releases/SKILL.md): running release notes, cutting only after the last fix, a draft-only release workflow with checksums and build attestations, `verify-release.sh` before publishing, and the list for after it ships.
- [`docs-honesty`](docs-honesty/SKILL.md): docs that only describe the release, with real output. `audit-checklist.md` and `audit-docs.sh` find dead links and commands or flags the released help doesn't list.
- [`org-setup`](org-setup/SKILL.md): the org's profile README and `.github` repo, a verified domain, pins and member defaults, with every setting handed to the owner. `org-audit.sh` checks an org, and `bootstrap-dotgithub.sh` is the one command the owner runs.
- [`security-baseline`](security-baseline/SKILL.md): OpenSSF Scorecard measured weekly, honest about the checks only other people can satisfy, secret scanning, secrets handling, and unsigned upstreams. `scorecard-check.sh` lists what's fixable.
- [`growth`](growth/SKILL.md): your own surfaces first, Show and tell only where it's alive, never spam on strangers' repos, giving back within each project's AI policy (`ai-policy-check.sh`), and measuring every channel (`traffic.sh`).
- [`save-point`](save-point/SKILL.md): a running handoff file, decisions written where the next session reads them, and a fixed order for starting a session. `save-point.sh` drafts the facts from GitHub.
- [`openssf-badge`](openssf-badge/SKILL.md): the OpenSSF Best Practices badge from setup to gold. `badge-status.sh` reads a project's real answers, `levels.md` maps every criterion, and there are templates for silver's documents plus `add-spdx.sh`, `csp-headers.py` and `check-headers.sh` for gold.
- [`agent-toolkit`](agent-toolkit/SKILL.md): picks the Claude Code plugins, MCP servers and language servers a project needs, only from the official marketplace or a vetted list, and records them in the repo's `.claude/settings.json` so everyone gets the same tools.

Why each skill exists, the order they were built in and what "done" meant for each are in [`docs/design.md`](../docs/design.md) and [`docs/plan.md`](../docs/plan.md).
