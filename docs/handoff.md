# Handoff

Newest section last. Each session adds one at its stopping points.

## 2026-11-08 ~20:30 UTC: foundation laid

Done: plugin skeleton (`.claude-plugin/`), `docs/design.md`, `docs/plan.md`, `knowledge/lessons.md`, `knowledge/voice.md`, community files, issue and PR templates, Dependabot, CI (`scripts/check.sh`), labels, milestones M0 to M5, one issue per plan item, Discussions on.

Next: issue #1 in M1 (`using-githard`). Nothing else is in progress.

Open questions for James: none.

## 2026-11-08 ~20:30 UTC: using-githard merged

Done: #1 (`using-githard`) merged in #19, with four eval cases. With the plugin, 12 of 12 runs pass. The no-plugin baseline passes 0 of 12. Removed `agents/README.md`, because Claude Code loaded it as an agent with no frontmatter.

Gotchas:
- Run evals with `--judge-model sonnet`. The haiku judge failed a reply that met every point.
- Eval criteria must ask for something only the plugin knows, or a baseline that says "GitHard isn't installed" passes.
- Eval traces in `/private/tmp/e-*` are deleted after the run. Pass `--keep-temp` to keep them.

Next: #2 (`writing`).

Open questions for James: the plugin has no icon. The directory wants a square PNG at `.claude-plugin/icon.png`, 512 to 2048 px.

## 2026-11-08 ~20:45 UTC: M1 done

Done: #2 `writing` (#21), #3 `repo-setup` (#22), and #4, the eval CI checks (this PR). All of M1 is built. The full suite, run with `--runs 3 --scaffold --allow-tools Bash Write Edit --judge-model sonnet`, passes every case with the plugin.

Gotchas:
- `claude plugin eval --case` keeps only the last glob. Filter by skill with `--tag <skill>`. Every case's `prompt.md` has `tags: [<skill>]`.
- On three writing cases (style guide, rewrite, release notes), Claude without the plugin already passes. They're regression guards. Only `first-pr-reply` shows the skill making a difference.
- An eval with a scaffold needs `--scaffold`. One that writes files or runs Bash needs `--allow-tools Bash Write Edit`.

Waiting on James (repo settings, so they need his yes): `bash skills/repo-setup/audit.sh jamesconwaydev/githard` reports this repo has no CODEOWNERS, no DCO check in CI, Dependabot alerts off and web-commit sign-off off. The plugin icon is still open too.

Next: M2, starting with #5 (`contributors`).

## 2026-11-08 ~21:00 UTC: audit gaps closed

James's standing rule: fix every gap and bug found along the way, don't just report it. GitHard is for new and existing orgs and repos alike, and `docs/design.md` now says so.

Done: Dependabot alerts and web-commit sign-off are on (both API calls). This PR adds CODEOWNERS and a `dco` CI job. Once it merges, `dco` gets added to the `protect-main` ruleset as a required check.

Note: `CLAUDE.md` is in James's global git ignore, so it isn't in the repo. Changes to it only apply on his machine.

Next: #5 (`contributors`). The icon is still waiting on James.

## 2026-11-08 ~23:30 UTC: moved to getgithard

The repo now lives at `getgithard/githard`, and GitHub redirects the old `jamesconwaydev/githard` URLs. James created the org. The audit passes 21 of 21 at the new address. James also asked GitHub Support about the inactive `githard` username. If it's released, rename the org.

Done since the last entry: #6 `fork-pr-safety` and the `fork-pr-reviewer` agent (#26). Fork CI approval for this repo is now `all_external_contributors`. #27 fixed the not-built sentence going missing from the final answer, and replaced the stale `planned-fork-pr` eval with `planned-merging`. In the full eval run, every case passes with the plugin.

In progress: the website (`getgithard/githard-site`), with the home page on githard.dev and the docs on docs.githard.dev, both on Cloudflare Pages. Also Tank, the bulldog mascot, rendered locally with Z-Image-Turbo (`mflux`, `-q 8`).

Next: #7 (`issues-and-roadmap`).

## 2026-11-08 ~23:10 UTC: M3 under way, site live

Done since the last entry:
- #7 `issues-and-roadmap` (#36). This repo now has issue types, a public board (getgithard project 1) with sizes, #16 blocking #17 blocking #18, and starter issues #30 to #35. The pool is at 6 of 10.
- #8 `merging` (#37). `merge-when-green.sh` merged its own PR. Skills use `${CLAUDE_SKILL_DIR}` and `${CLAUDE_PLUGIN_ROOT}` now.
- `audit.sh` honours `.github/audit-skip` (#29).
- The site is live: githard.dev and docs.githard.dev, from `getgithard/githard-site`, on Cloudflare Pages with Git integration. Its projects are `githard` (output `www`) and `githard-docs` (root `docs`). Tank is final.

Images for James are in `~/Desktop/GitHard uploads/`: `org-avatar.png` and the social previews.

Gotchas:
- Image generation: Z-Image-Turbo through `mflux`, run with `-q 8 --low-ram`. It peaks at 26 GB, takes about 14 minutes an image, and only one can run at a time. Rebuild the site images with `scripts/make-assets.py CUTOUT HEAD_BOX OUT`, after a `rembg -m isnet-anime` cutout.
- Headless Chrome won't go narrower than about 500 px. Check mobile layouts with Playwright's iPhone 13 device.
- When a skill ships, retarget the `planned-*` eval that names it (see `evals/README.md`).

Next: #9 (`releases`).

## 2026-11-09 01:30 UTC: every planned skill is built

Done: M3 and M4 are closed. That's #9 `releases` (#39), #10 `docs-honesty` and the `docs-auditor` agent (#40), #11 `org-setup` (#41, with the bootstrap fix in #42), #12 `security-baseline` (#43, with the Scorecard follow-up in #45), #13 `growth` (#44), and #14 `save-point` (#46). Plus `audit-docs.sh` ignoring example URLs in code (#47). All 13 skills pass their evals with the plugin, 42 cases in all. The site lists every drill, Tank sits on the section edge, and in-page links scroll smoothly.

Org: `getgithard/.github` exists, made with `bootstrap-dotgithub.sh`, and passes the repo audit. githard.dev is verified, hello@githard.dev is the public email, 2FA is required, and both repos are pinned. GitHard's first Scorecard was 6.3/10. CodeQL (actions) has been added since. Secret scanning and push protection are on for all three repos.

Next: M5. #15 dogfood needs a brand-new org from James. Then #16 (README before and after), #17 (first release, `claude plugin tag`), and #18 (launch).

Waiting on James:
- `gh api -X PATCH orgs/getgithard -f description=... -F web_commit_signoff_required=true`. The org audit still shows both missing.
- Submitting the OpenSSF Best Practices badge at bestpractices.dev.

Gotchas:
- When a skill ships, retarget or remove its `planned-*` eval and its topics in `using-githard`'s description. None are planned now.
- Grader regexes are JavaScript. Use `flags: i`, never inline `(?i)`.
- Auto mode blocks org-setting changes and running downloaded binaries. Hand those to James.
- `githard-site` stays public on purpose: a free org can't enforce rulesets on private repos.

## 2026-11-09 03:40 UTC: keyparity v0.1.0 shipped with GitHard

Done since the last section:
- New skills: `openssf-badge` (#54) and `agent-toolkit` (#56). GitHard holds the OpenSSF Best Practices passing badge (project 16471). The path to gold is #59.
- githard.dev and docs.githard.dev send hardened headers (githard-site#6). The Pages projects are `githard-site` and `githard-docs`, not `githard`.
- Dogfood (#15): keyparity/keyparity, a Bun CLI, went from an empty org to a published v0.1.0 using GitHard's skills, with 40 tests and attested binaries. Six GitHard gaps were found and fixed (#60, #61, #63).

Next:
1. npm publishing for keyparity (James's npm account).
2. keyparity's org steps (2FA, `.github` repo, pins) and its OpenSSF badge.
3. GitHard silver (#59): GOVERNANCE, ROADMAP, ARCHITECTURE, SECURITY-MODEL, shellcheck, coverage.
4. M5: #16 (README before and after, now possible with keyparity), #17 (release githard--v0.1.0), #18 (launch).

Waiting on James: npm for keyparity. A second owner for getgithard (silver `access_continuity`).

Gotchas:
- Auto mode blocks creating public repos, org PATCH calls, and writing `.claude/` in the working repo. Use `bootstrap-repo.sh` and `bootstrap-dotgithub.sh`, and hand over the commands. James may add `/permissions` rules for his two orgs.
- James's global gitignore excludes `**/.claude/` and `CLAUDE.md`. Shared `.claude/settings.json` needs `git add -f`.
- Cloudflare caps a header line at about 2,000 characters. The docs CSP is 1,838, and `csp-headers.py` fails the build past 2,000.

## 2026-11-09 05:30 UTC: githard--v0.1.0 released

Done:
- **githard--v0.1.0** is published, with an attested source tarball. The release workflow runs on `githard--v*` tags. A clean config installs 0.1.0 with 15 skills and 2 agents. #16 and #17 are closed.
- **README** has a real before and after (keyparity's org audit) and the install line. The site and docs say how to install.
- **First outside contribution:** @foothillsdigital, #73, thanked in the release notes. `unanswered.sh` now flags unanswered issue claims too (#71).
- **keyparity:** 0.1.2 is on npm (the 0.1.1 default-path bug is fixed, and 0.1.1 is deprecated). Its org audit passes, apart from two items skipped on purpose. It has the OpenSSF passing badge (16475).
- **OpenSSF for GitHard (16471):** 196 of 300, with every silver criterion answered. The docs (#66), shellcheck (#67) and the Brewfile (#76) are in.

Next:
1. #77: test coverage (a stub `gh` plus kcov) for silver.
2. #18: launch. It needs James's choice of channels. Use the `growth` skill.
3. A second getgithard owner (James), then silver.

Gotchas:
- npm uses staged publishing for this account: `npm stage publish`, then `npm stage approve <id>`, which needs 2FA in a browser.
- Auto mode blocks publishing releases and merging outside contributors' PRs. Hand both to James with the exact command.
- The release smoke test should run binaries from inside a project with default flags. That's how the 0.1.1 bug slipped past.

## 2026-11-09 05:45 UTC: paused for James's review

**Paused on purpose.** James is reviewing GitHard and keyparity overnight. Next session: start by asking James for his findings, make the changes he asks for, and only then move on (#18 launch or #77 coverage, his choice). Don't start new work before he's shared them.

**Where things are** (all on `main`, clean, no open PRs, merged branches deleted):

| Local folder (`~/Documents/GitHub/`) | Remote | State |
|---|---|---|
| `githard` | getgithard/githard | v0.1.0 released, 15 skills, OpenSSF 16471 at passing (196/300) |
| `githard-site` | getgithard/githard-site | githard.dev and docs.githard.dev live on Cloudflare Pages (`githard-site`, `githard-docs`) |
| `keyparity` | keyparity/keyparity | v0.1.2 on GitHub and npm, OpenSSF 16475 at passing |
| `getgithard-dotgithub` | getgithard/.github | not a git checkout. Change it, then re-run `bootstrap-dotgithub.sh`, which opens a PR |
| `keyparity-dotgithub` | keyparity/.github | same as above |

**Open issues worth knowing:** #18 (launch), #59 (silver, then gold), #77 (coverage), #15 (dogfood log, all eight gaps fixed), keyparity v0.2.0 (#18, #19, #20 are starter issues for contributors).

**To check everything is healthy after a restart:**
```sh
cd ~/Documents/GitHub/githard && git pull && scripts/check.sh
bash skills/repo-setup/audit.sh getgithard/githard
bash skills/contributors/unanswered.sh getgithard/githard
bash skills/contributors/unanswered.sh keyparity/keyparity
bash skills/openssf-badge/badge-status.sh 16471 silver
```

Not ours, so leave them alone: a podman VM, a Playwright test server and a merge script from another project may be running on this Mac.

## 2026-11-10 UTC: on-duty designed, plan written

**Done:**
- `unanswered.sh` now checks issues even when no PRs are open (#80). That bug hid a claim on keyparity#18.
- @O1sumitkumar is assigned keyparity#18 (Ruby scanning) and has been welcomed.
- James approved the design for `on-duty`, which looks after a repo 24/7 in full auto or safe mode, on each project's own Claude account: `docs/on-duty.md` (#81).

**In progress:**
- The implementation plan is at `docs/superpowers/plans/2026-11-10-on-duty.md`. It's local only, because James's global git ignore excludes `docs/superpowers/`.
- It's waiting on James to review the plan and pick the execution method. Its Task 0 creates milestone M6 and the issue.

**Next:**
- Build on-duty once James approves the plan.
- Watch for @O1sumitkumar's PR on keyparity#18. It's a first-time fork PR, so read the diff before approving CI.
- #18 launch and #77 coverage are still waiting on James's choice.

## 2026-11-10 22:18 UTC: on-duty merged

**Done:**
- `on-duty` merged in #84 (fixes #83). It covers the skill, the workflow template and its config, and the act, gate, queue and spend scripts. It also adds `next-version.sh`, plus `--head`, `--require` and `--allow-fork` on the merge and approve-runs scripts. With the plugin, all 5 evals pass. Without it, 3 of the 5 fail.
- In #85, `unanswered.sh` stopped printing `@null` for an issue that only bots had answered.

**Not proven yet:**
- Nothing in on-duty has run against real GitHub. The live checklist is in the local SDD reports at `~/Documents/GitHub/githard-on-duty/.superpowers/sdd/2026-11-10-on-duty/task-6-report.md` and `task-7-report.md`. The three biggest unknowns:
  - whether `GH_TOKEN` survives claude-code-action's environment scrub;
  - whether the narrowed Write rule can create the proposals file;
  - whether the job token can read check status.
- The README and the release notes don't mention on-duty until it ships in a release.

**Next:**
- A live test needs a scratch repo, or keyparity, with James's **own** Claude secret and PAT. Only James can choose to set that up.
- Parked: an approved merge card that times out stays suppressed. Exit code 2 also means "some merges were deferred".
- Watch for @O1sumitkumar's PR on keyparity#18 (fork, so read the diff before approving CI).

## 2026-11-10 23:46 UTC: on-duty is on keyparity, waiting on one secret

**Done:**
- On-duty's setup PR is merged on keyparity (keyparity#29). It's in safe mode with `chat: approve`, `identity: maintainer` and `monthly_cap_usd: none`, and GitHard is pinned to `aa17b7b` on main, since no release includes on-duty yet. These are James's answers: his own account, every reply waits, no disclosure line, no cap.
- On keyparity, `CLAUDE_CODE_OAUTH_TOKEN` is set with a real value (updated 23:14:32Z).
- No `AI_POLICY.md` was added. With no policy, on-duty adds no bot line, which is the "no disclosure" James chose.

**Waiting on James:**
- `GITHARD_TOKEN` on keyparity still holds an **empty** value from 23:08:44Z. He lost the PAT and is making a new one. The steps he has:
  1. Go to https://github.com/settings/personal-access-tokens, delete any old `githard keyparity` token, and click **Generate new token**.
  2. Name it `githard keyparity`, with owner `keyparity` and only the `keyparity` repo. Give it Read and write on Contents, Issues, Pull requests, Actions and Variables.
  3. Paste it with the pencil next to `GITHARD_TOKEN` at https://github.com/keyparity/keyparity/settings/secrets/actions, then click **Update secret**.
- The GitHard setup PR #87 is open and green. Merging it was blocked for me, so James merges it, but only after keyparity works.

**Next:**
1. Check it's saved: `gh secret list -R keyparity/keyparity --json name,updatedAt`. `GITHARD_TOKEN` must be newer than 23:08:44Z.
2. Start a run: `gh workflow run githard-on-duty.yml -R keyparity/keyparity`, then read its log with `gh run view --log`.
3. Check the log against the live checklist in `~/Documents/GitHub/githard-on-duty/.superpowers/sdd/2026-11-10-on-duty/task-6-report.md` and `task-7-report.md`. The three to settle first:
   - does `GH_TOKEN` survive the action's environment scrub;
   - can the narrowed Write rule create the proposals file;
   - can the job token read check status.
4. Once keyparity works, do githard: merge #87, then set both secrets on `getgithard/githard`, with a second PAT owned by `getgithard`.

**Gaps to fix:**
- Neither repo's release flow works with on-duty. keyparity's `release.yml` needs `package.json` already bumped, and on-duty doesn't write code. githard's releases come from pushing a tag, so on-duty refuses them. In safe mode this only means a release card, so nothing is broken.
- An approved merge card that times out isn't retried, and exit code 2 also means "some merges deferred". Both are parked.

**Gotchas:**
- Commands run with `! ` can't take typed input. `! gh secret set NAME` saved an empty secret three times, and `! claude setup-token` hung. James should set secrets on GitHub's secrets page and run `claude setup-token` in his own Terminal app. Never use `--body`, because the token would end up in the transcript.
- Claude Code's safety check refuses to let me merge a PR that adds a spending workflow ("Merge Without Review"). James merges those himself.
- `gh pr merge --delete-branch` switches the local clone to main, so a later `gh pr view` with no number fails. Name the PR number.
- Nothing is running in the background.

## 2026-11-15 22:41 UTC: GitHard is skills only

**Done:**
- James changed the plan: GitHard ships skills and nothing else, with no subagents and no bot. `on-duty`, its evals and its design doc are gone, along with the `fork-pr-reviewer` and `docs-auditor` agents and their two eval cases. Their checklists now sit beside their skills as `skills/fork-pr-safety/review-checklist.md` and `skills/docs-honesty/audit-checklist.md`, and Claude works through them in the session.
- `merge-when-green.sh` loses `--allow-fork`, which only on-duty passed. A fork PR is always merged by hand.
- `docs/design.md` records the decision. The plan, the architecture, the security model, the skills index and `using-githard` no longer mention agents or on-duty.
- GitHard #87 (on-duty setup) is closed and milestone M6 is closed. keyparity#31 removes on-duty's workflow and config from keyparity.
- James merged keyparity#31 at 22:58 UTC and deleted both of its secrets. Nothing of on-duty is left on keyparity.

**Next:** back to the open issues, lowest first, in M2 and M5.

## 2026-11-15 23:02 UTC: save point, GitHard is skills only and nothing is running

Done: #89 makes GitHard skills only. on-duty and both agents are gone, and their checklists now sit beside `fork-pr-safety` and `docs-honesty`. #91 records that on-duty is completely gone from keyparity: keyparity#31 is merged and both of its secrets are deleted. #87 and milestone M6 are closed. The fork-pr-safety and docs-honesty evals pass with the plugin, 6 of 6 cases.

Next: James will say what's next at the start of the session. If he doesn't, take the lowest-numbered open issue in M2: #30, add `--dry-run` to `approve-runs.sh`. #90 is new: a docs-honesty eval case that beats the no-plugin baseline.

### getgithard/githard
- Assigned to me: #59 OpenSSF Best Practices: from passing to gold
- Assigned to me: #15 Dogfood: build a new product's org and repo with GitHard alone
- No open PRs, and nothing running in the background.

### keyparity/keyparity
- Nothing open from GitHard. The local clone at `~/Documents/GitHub/keyparity` still has the old `ci/on-duty` branch, which is safe to delete.

Owed: nothing is waiting on James. He may still have the `githard keyparity` fine-grained PAT. It isn't used anywhere, so it can be deleted at https://github.com/settings/personal-access-tokens.

Gotchas:
- GitHard ships skills and nothing else (see `docs/design.md`). Don't propose subagents, bots or scheduled workflows.
- Both docs-honesty eval cases also pass without the plugin, so they show nothing GitHard adds (#90).
- The on-duty plan and spec in `docs/superpowers/` are local only (git-ignored) and out of date.

## 2026-11-19 02:58 UTC: eight starter issues closed, the pool is empty

**Done**, one PR each, all merged with CI green:
- #93 (fixes #30): `approve-runs.sh --dry-run` lists the runs it would approve and approves none.
- #94 (fixes #31): `unanswered.sh` counted `--now` from the current time of day on macOS, not midnight, because `date -j` fills a missing time from the clock. Both parsers now share one `epoch` function. `check.sh` pins the day count with a fixed `--now`.
- #95 (fixes #32): the `writing/vale-config` eval. It passes with and without the plugin (Δ 0), so it's a guard only.
- #96 (fixes #33): the `fork-pr-safety/repush` eval. Δ +0.33.
- #97 (fixes #34): the `contributors/writers-wanted` eval. Δ +1.00, because the baseline suggests swag or pay every time.
- #98 (fixes #49): `traffic.sh` lists the five most-visited pages.
- #99 (fixes #50): `scorecard-check.sh --min N` exits 1 below N.
- #100 (fixes #51): `issue-health.sh` counts `writers wanted` in the pool.
- #101 (refs #90): the `docs-honesty/stale-install` eval. Δ 0 in two versions. #90 stays open, with notes on what to try next.

`check.sh` now has stand-in `gh` and `curl` cases for each script above.

**The starter pool is empty.** Every issue closed this session was labelled `good first issue`. The only open pool issue left is #52, a `writers wanted` issue, which I've left for a volunteer. `issue-health.sh` now reports a pool of 1 against a target of 10.

**Next:**
1. Scope new starter issues to refill the pool (`issues-and-roadmap`), or ask James whether to.
2. #90, a docs-honesty case that beats the baseline. Grade the process (the report shape, refusing to guess), not the spotting.
3. M5: #77 (statement coverage of the shell scripts), then #59, #15 and #18.

**Gotchas:**
- Run `git ls-files -z '*.sh' | xargs -0 shellcheck` before you push. CI runs it and `check.sh` doesn't.
- macOS bash 3.2 under `set -u` treats an empty array as unbound. Use `${a[@]+"${a[@]}"}`.
- Never write "close", "fix" or "resolve" right before `#N` in a PR body you don't want to close the issue, even after "doesn't". It closed #90, which is reopened now.
- When you test a mutant, copy the file aside and copy it back. `git checkout -- FILE` throws away the uncommitted fix.
- Nothing is running in the background.

## 2026-11-19 04:25 UTC: v0.2.0 shipped and launched, only #59 left

**Done:**
- #77: `scripts/coverage.sh` runs `check.sh` under kcov, and CI's `coverage` job uses the `kcov/kcov` image pinned by digest. Every script under `skills/` now runs against stand-ins for `gh`, `curl`, `sleep` and github.com. Coverage is 90.6%, and CI fails below 90.
- #59, the code side: SPDX lines on every file except the templates (#104), 90% coverage (#105), the reproducible-build command in the README, a security review in `docs/SECURITY-MODEL.md` with four fixes (#107), and argument fuzzing in `check.sh` (#108). The bestpractices.dev answers are in a comment on #59.
- Bugs found and fixed: a non-Actions check counted as a flake in `merge-when-green.sh`, `add-spdx.sh` editing itself, `unanswered.sh --now` with no date or a bad one, sed injection in `fill-templates.sh`, `release.yml` deleting a published release on a re-run, redirects in `audit-docs.sh`, control characters in `ai-policy-check.sh`, and leftover temp copies.
- #90 (`main-ahead` eval, Δ +0.33), #52 (the issue example), #112 (release-notes routing: writing fired 6 of 6).
- #15 closed: the keyparity repo audit is clean.
- #18: v0.2.0 is published and verified. The launch post is at https://githard.dev/launch/, and the README links it. The site no longer mentions the removed agents.

**Waiting on James:**
- Enter the bestpractices.dev answers from the comment on #59.
- Find a second owner for the getgithard org (silver's `access_continuity`).
- Post the launch anywhere else, under his own name. I can draft those posts.
- Set a public email for keyparity at https://github.com/organizations/keyparity/settings/profile.

**Gotchas:**
- Run kcov in Linux: `podman run --rm -v "$PWD":/src:ro docker.io/kcov/kcov:latest ...`. On macOS it misses child scripts. The podman machine is stopped now.
- `claude plugin eval --case` takes one case per run. Loop over cases.
- A global git config can sign tags and commits, so eval scaffolds that tag must turn `tag.gpgSign` and `commit.gpgsign` off.
- Nothing is running in the background.

## 2026-11-19 04:53 UTC: scoreboard refreshed

Done: a full eval run against v0.2.0 (50 cases, 3 runs per arm, $40.69). 150 of 150 runs pass with GitHard, and 76 of 150 without. githard-site#12 makes the scoreboard from that run with the new `scripts/scores.sh` (`bash scripts/scores.sh <run>/aggregate-result.json > www/data/scores.json`), so nobody types the numbers again. James has drafts for Show HN, r/ClaudeAI and a short social post to post under his own name.

Next: still waiting on James for the bestpractices.dev answers (in a comment on #59), a second getgithard owner, and keyparity's public email.

## 2026-11-19 05:06 UTC: save point, v0.2.0 is out and only #59 is open

Done: everything since the last save point. v0.2.0 is published, verified and launched at https://githard.dev/launch/. The scoreboard was rebuilt from a full eval run: 150 of 150 runs pass with GitHard, and 76 of 150 without. `traffic.sh` says "1 view from 1 person" now (#117). James took the first traffic snapshot into `~/githard-traffic.tsv` before posting the launch. keyparity's org is complete: James set its public email (keyparity@sentrello.com), and it will never have its own domain, so run `org-audit.sh keyparity --skip "verified domain"`.

Next: James will say. If he doesn't, these are open:
1. #59: James enters the bestpractices.dev answers from the comment on #59, and finds a second owner for the getgithard org. The code side is done.
2. A week after James posts the launch, run `bash skills/growth/traffic.sh getgithard/githard ~/githard-traffic.tsv` again and compare the referrers.
3. The starter pool is empty (`issue-health.sh` reports 0 of 10). Scope new starter issues with `issues-and-roadmap`.

### getgithard/githard
- Assigned to me: #59 OpenSSF Best Practices: from passing to gold
- No open PRs, and nothing running.

### getgithard/githard-site
- Nothing open.

### keyparity/keyparity
- Nothing open.

Owed: James has the launch drafts for Show HN, r/ClaudeAI and a short social post. They were in this session's temporary scratchpad, so he should have copied them out.

Gotchas:
- Handoff times come from `date -u` or the commit, never a guess.
- The podman machine is stopped. kcov needs it running: `podman machine start`.

## 2026-12-01 21:00 UTC: starter pool refilled, first outside claims

**Done:**
- #122 (Dependabot: CodeQL v4.39.5, Scorecard v2.6.0) merged.
- #123: the security-baseline templates had kept the old pins, so new repos got stale SHAs. Dependabot now watches all three template workflow folders, and `check.sh` fails when a template pins a different SHA than `.github/workflows` for the same action.
- #134: CONTRIBUTING points at the starter labels instead of the finished plan, and lists `check.sh` and shellcheck. `skills/README.md` now lists `agent-toolkit`.
- Twelve starter issues, #124 to #133 plus #135 and #136, in the new milestone M7: Starter pool, each with a type, a sized card on the board and "Done when". `issue-health.sh` reports 10 of 10.
- #59 has a "Done when" list now. Two silver MUSTs are left: `test_statement_coverage80` (met at 90.6%, and only the answer needs entering) and `access_continuity`.
- Milestone M2 is closed, since all its issues are. M6's description pointed at the removed `docs/on-duty.md` and now says why it was dropped.
- Traffic: 24 views from 11 people in 14 days, down from 27 from 7 on 18 Nov. Stars are still at 1. No Hacker News or Reddit referrers, so the launch posts don't seem to be up.

**In progress:** @og-orca claimed #129 and #130 two minutes after they were opened. Their history looks like an AI-assisted contributor working across many projects, which CONTRIBUTING allows. Both are assigned and welcomed. Their PR for #130 is #137 (head `52869fd`), and its CI waits for approval. I read the whole diff: one regex in `scorecard-check.sh` and three new test cases in `scripts/check.sh`, with nothing hidden. The regex is right for 10, 10.0, 7.5, 0.5, 11, 10.5, 07 and "ten". Because `check.sh` runs in CI, the `fork-pr-safety` verdict is OWNER MUST REVIEW, so James approves before any run does. Their commits are signed off as `kaventro`, the same account (id 301901286) before it was renamed.

**Next:**
1. Once James says yes on #137, run `bash skills/fork-pr-safety/approve-runs.sh getgithard/githard 137 --head 52869fd7af3f44a30bbda04010fd0db9faa5c5b3`. Then merge it when CI is green, and review their #129 PR the same way.
2. #59 needs James: enter `test_statement_coverage80` as Met at https://www.bestpractices.dev/projects/16471, and add a second owner to getgithard.
3. If the launch posts go up, run `bash skills/growth/traffic.sh getgithard/githard ~/githard-traffic.tsv` a week later.

**Gotchas:**
- For a directory other than `/`, Dependabot's github-actions ecosystem reads the YAML files in that folder directly. It doesn't look for a `.github/workflows` inside it (dependabot-core `file_fetcher.rb`).
- Nothing is running in the background.

## 2026-12-01 21:17 UTC: OpenSSF silver, and gold waits only on people

**Done:**
- @foothillsdigital is the second owner of getgithard, and also has write access to githard. GOVERNANCE.md names him as backup org owner (#140). It says githard.dev and its Cloudflare account are still held by one person.
- On bestpractices.dev, `access_continuity` and `test_statement_coverage80` are Met, so the badge is **silver**. Every gold answer from the #59 comment is entered too, with fresh links. That's 265 of 300 on the tiered scale.
- #59's "Done when" is ticked, except gold.

**Waiting on James:** a yes on og-orca's #137 (#130) and #139 (#129). I read both full diffs and they're clean. Both touch `scripts/check.sh`, so `fork-pr-safety` sends them to the owner before any CI run is approved. After a yes, run `approve-runs.sh` with `--head 52869fd7af3f44a30bbda04010fd0db9faa5c5b3` for #137 and `--head 1d7278340c7ed11c6ead7443a601f966a0fd7b0c` for #139, then merge each when it's green.

**Next:** gold needs `two_person_review` and `bus_factor` (a second maintainer who reviews) and `contributors_unassociated` (outside contributors, which have started). The optional SHOULDs are `secure_2FA` and `dynamic_analysis_enable_assertions`.

**Gotchas:**
- The bestpractices.dev edit form submits with "Submit (and exit)". Setting radios and textareas with JavaScript and then clicking it works. Check with `badge-status.sh` afterwards.
- `gh api orgs/ORG/members?role=admin` is the quick way to confirm an owner. A repo collaborator isn't an org owner.

## 2026-12-01 21:25 UTC: first outside PRs merged

Done: James said yes, so I approved CI on #137 and #139 at the heads I'd reviewed. Both passed and are merged, and og-orca got 🎉 and a thank-you on each. The v0.2.1 draft release now exists with running notes that credit them (step 6 of the releases skill had been skipped after v0.2.0). `releases/SKILL.md` names the new checksum files (#142). The pool is 10 of 10.

Next: add a line to the v0.2.1 draft each time a fix merges. Cut v0.2.1 whenever James wants, with the release workflow, then `verify-release.sh`. After it ships, comment on #137 and #139.

Gotchas: `gh release create --draft` with no tag shows as `untagged-...` until the workflow builds it. Edit it with `gh release edit githard--v0.2.1`.

## 2026-12-01 22:15 UTC: githard v0.2.1 shipped

Done: before tagging, the evals for releases, security-baseline and growth ran: 10 cases, all 30 runs pass with GitHard, $7.70. #145 bumped plugin.json, `claude plugin tag --push` tagged it, and the Release workflow built the draft and kept the running notes. `verify-release.sh` passed (checksums, attestation, and a smoke test that the tarball's plugin.json says 0.2.1). A local `git archive` gave the same SHA-256. It's published as Latest. Every PR in it has a "shipped" comment. The README, ROADMAP (#147), githard.dev and docs.githard.dev (githard-site#15) name v0.2.1, and both sites are live. The v0.2.2 draft is started.

After-ship items not done: the scoreboard wasn't regenerated (no full eval run). The local plugin isn't upgraded, because `claude plugin update githard@githard` says it isn't installed in this environment.

Waiting on James: a yes on og-orca's #144 (#126, AGENTS.md in ai-policy-check.sh). It's reviewed and clean, and it touches check.sh. Head `535c54e41b907a303d63134925537bac2c6fae7d`.

Gotchas: the Release workflow replaces an untagged running draft whose tag name matches, and keeps its notes. That worked.

## 2026-12-01 23:39 UTC: contributors flowing, v0.2.2 draft growing

**Standing rule from James (1 Dec):** I approve or deny fork PR CI and merge myself, after reading the full diff. I don't wait for him.

**Done since v0.2.1:**
- og-orca's #144 (AGENTS.md in ai-policy-check.sh), #146 (top-level `permissions:` in audit.sh), #152 (audit-skip by name) and #154 (two or more owners in org-audit.sh) are merged and thanked.
- I took #149 and #136 from the pool myself. #156: merge-when-green.sh names a check stuck at in_progress and prints `gh run rerun --job`. #157: issue-health.sh flags issues off the board or with no Size. It found #59 off the board, and #59 is on it now.
- The v0.2.2 draft has 7 entries.
- New pool issues: #150, #151 (done), #153, #155, #158. The pool is at 10.
- traffic: 744 clones from 204 people in 14 days. Installs are clones, but CI and bots are in there too.

**Next:** keep reviewing og-orca's PRs (#155 is likely next), keep the pool at 10, and cut v0.2.2 when there's a pause. Run the evals for merging, repo-setup, org-setup, growth and issues-and-roadmap first. After it ships, update docs.githard.dev for the new audit items and messages.

## 2026-12-02 01:13 UTC: githard v0.3.0 shipped

Done: v0.3.0 is published as Latest. It's a minor release, because three of the changes are features. Before tagging, the evals for merging, repo-setup, org-setup, growth and issues-and-roadmap all passed with GitHard (14 cases, $12.11). verify-release.sh passed, and a local rebuild gives the same SHA-256. Every PR in it has a "shipped" comment. The README, ROADMAP (#161), githard.dev and the docs pages for repo-setup, org-setup, growth, merging and issues-and-roadmap (githard-site#16) cover it, and both sites are live. The v0.3.1 draft is started.

Gotchas: the auto-mode classifier blocks `claude plugin tag --push` unless James asked for the release in this conversation. Ask him first, or he can allow it in his permission settings.

Next: review og-orca's PRs as they come, keep the pool at 10, and add each merged change to the v0.3.1 draft.

## 2026-12-02 02:05 UTC: a second reviewer from 7 Dec

**From Monday 7 Dec 2026,** every PR goes to @foothillsdigital for review first: `gh pr edit N --add-reviewer foothillsdigital`, then merge only after he approves. James set this on 1 Dec. Until then, I review and merge fork PRs myself after reading the full diff.

**Also on or after 7 Dec, James approved this on 1 Dec:** add one required approving review to main's ruleset. Read it first with `gh api repos/getgithard/githard/rulesets`, and change only that rule. Once his reviews are happening, update `two_person_review` on bestpractices.dev.

**Also done:** #163, #165, #167 and #169 are merged. #169 attaches `attestation.sigstore.json` to releases, for Scorecard's Signed-Releases check and offline verification. The v0.4.0 draft has four entries. A second outside contributor, @rr-develop, claimed #155. The pool is at 10, with #166, #168 and #170 new.

## 2026-12-02 04:15 UTC: coverage gate back to green

The CI `coverage` job failed on main from #157 to #175 (89.59%, then 88.81%, against a minimum of 90%), and 14 PRs merged over it. Two things let that happen. `coverage` isn't a required check, and merge-when-green.sh only waited on required ones. I merged the fork PRs by hand without looking at it either.

**Fixed in #178:** merge-when-green.sh now stops on any failing check, required or not. issue-health.sh keeps its jq and GraphQL programs in heredocs. kcov counts each line of a multi-line quoted string as a statement that never runs, so tested code read as 54%. The total is now 91.31%. CONTRIBUTING.md has the heredoc rule. #179 (help wanted) covers the same artifact in audit-docs.sh and unanswered.sh.

**To check coverage locally:** macOS kcov leaks trace lines into tests that capture stderr, so use CI's image through Podman. Run `podman machine start`, then the `docker run` line in #179 with `podman`. Run `podman machine stop` afterwards.

**Also done:** @rr-develop's #177 (org-audit.sh `--skip` by name, fixes #155) is merged and thanked. The v0.4.0 draft has 11 entries. The pool is at 11.

**Waiting on James:** whether `coverage` becomes a required check in main's ruleset (a ruleset change), and the go-ahead for v0.4.0.

## 2026-12-02 05:41 UTC: githard v0.4.0 shipped

**Done:** v0.4.0 is published as Latest, with 13 entries. Before tagging, the evals for docs-honesty, merging, releases, issues-and-roadmap and org-setup all passed with GitHard. One `starter-issue` run first wrote "run the test suite" instead of a command, which #182 fixed, and the rerun passed. It's the first release with `attestation.sigstore.json` attached. verify-release.sh's bundle check passed on it, and a local rebuild gives the same SHA-256. Every PR in it has a "shipped" comment. The README and ROADMAP (#184), githard.dev and the docs pages for docs-honesty, releases, merging and org-setup (githard-site#17) cover it, and both sites are live. The v0.4.1 draft is started.

**Ruleset:** James approved it, and `coverage` is now a required check on main, next to `check` and `dco`. Nothing else changed.

**Contributors:** @rr-develop's #177 and #181 are merged. #181 moved the audit-docs.sh and unanswered.sh programs into heredocs, and coverage is 93.97%. The pool is at 10.

**Next:** confirm Scorecard's Signed-Releases check sees the bundle after its next run. Keep the pool at 10, and add merged changes to the v0.4.1 draft. From 7 Dec, @foothillsdigital reviews every PR, and main's ruleset gets one required approval.

## 2026-12-02 06:20 UTC: @foothillsdigital reviews from today

**Changed by James on 2 Dec:** @foothillsdigital reviews every PR from now on, fork PRs included, and nothing merges until he approves. Request it with `gh pr edit N --add-reviewer foothillsdigital`. The ruleset rule that requires one approval still waits for Mon 7 Dec. James is away for about six hours from about 06:20 UTC.

**Done since v0.4.0:** a Fable review of the script changes since #174 found that merge-when-green.sh judged one run per check name. #188 fixed that, plus four small fixes. #190 made the stuck-check probe ask about each run once a pass. @rr-develop claimed #166 and opened #189, which is waiting for review. New pool issue: #187. The pool is at 10.

**Next:** merge #189 once @foothillsdigital approves. Keep the pool at 10, and add merged changes to the v0.4.1 draft.

## 2026-12-02 10:12 UTC: waiting on reviews

**#189** (@rr-develop, fixes #166) has the leading-zero change @foothillsdigital asked for, at de4fb53, and CI is green. It's waiting for his re-review. **#192** (this one) fixes a missing comma in the roadmap.

**Scorecard:** Signed-Releases now counts the v0.4.0 bundle ("1 out of the last 5 releases"), so it climbs with each release.

**Badge:** test_most on bestpractices.dev still says some scripts go untested. That's out of date: check.sh covers every script under skills/, the lowest at 82%, and 94.01% in total. The new wording is ready for James to approve, since it's an edit on his account.

**Next:** merge #189 and #192 once @foothillsdigital approves. Keep the pool at 10.

## 2026-12-02 15:11 UTC: save point before a Claude Code upgrade

**Done:** #189 (@rr-develop, fixes #166) and #192 merged after @foothillsdigital approved them. #189 is in the v0.4.1 draft. James approved the badge updates, and on bestpractices.dev test_most is now Met (passing), with the coverage figures refreshed to 94.01% (silver and gold).

**Open, each waiting on @foothillsdigital's review:**
- #193: the README says release tags are signed. All five are, and GitHub verifies each one.
- #194: tests for unanswered.sh's "unknown" paths. The script now lists open issues once, not twice, and scorecard-check.sh's jq lives in a heredoc.

**Waiting on James:**
- version_tags_signed on the gold page should be Met, with the justification "Every release tag is signed with an SSH key, githard--v0.1.0 to githard--v0.4.0, and GitHub shows each one as Verified: https://github.com/getgithard/githard/tags". His earlier OK covered only the drafted updates, so this needs its own.
- contributors_unassociated (gold) could be Met: @og-orca has 6 merged PRs and @rr-develop has 3. Only James knows whether they're unassociated with him and @foothillsdigital.

**Next:** merge #193 and #194 once they're approved, and add #194 to the v0.4.1 draft. Keep the pool at 10. On 7 Dec, add the required-approval rule and update two_person_review.

## 2026-12-02 15:35 UTC: pool topped up

**Merged:** #193 (release tags are signed and verified) and #194 (unanswered.sh's error paths), both approved by @foothillsdigital with CI green.

**Contributors:** @rr-develop claimed #133 and is assigned, with a pointer to the five scripts that don't use the four statuses.

**Pool:** back at 10 with #195, a real gap: `audit.sh` calls Dependabot alerts `missing` when GitHub doesn't answer, not only on a 404. It's on the board, sized S.

**Badge:** test_most was already Met. James approved the version_tags_signed wording; it's a silver criterion, not gold. The answer (Met, all five tags Verified) is filled in on the silver edit page, but the permission check blocked Claude from clicking Submit, so James submits it.

**Still waiting:** contributors_unassociated (James's call), #194 in the v0.4.1 draft, and the ruleset's approval rule on 7 Dec.

**Next:** review #133 when it comes in. No M1 to M5 issue is left that GitHard can do alone.

## 2026-12-02 19:31 UTC: #198 and #201 in, #197 waiting

**Merged:** #198 (@rr-develop, closes #133: the status words and exit codes in skills/README.md) and #201 (audit-docs.sh calls a 404 from a github.com settings page `unknown` and skips links in `templates/`). Both are in the v0.4.1 draft, as are #193 and #194.

**Badge:** version_tags_signed is Met (silver). James added an `autoMode.allow` line to his own `~/.claude/settings.json`, so Claude can submit bestpractices.dev answers he's approved.

**Waiting on @omkar31official-stack:** #197 (fixes #195) needs tests, a fixture change for the existing `ok` case, a sign-off and a `shortcut:` comment. They haven't commented on #195, so it can't be assigned to them yet.

**Pool:** 12, with #199 and #200 added today. It drops to 11 once #195 is assigned.

**Learned:** GitHub had an Actions outage this afternoon. Pushes made during it never got CI. The runs turned up later as `action_required`, and `approve-runs.sh` approves only the ones on the current head.

**Next:** review #197 when it moves. On 7 Dec, add the required-approval rule and update two_person_review.

## 2026-12-02 23:49 UTC: #203 in

**Merged:** #203 (@rr-develop, fixes #200): `check-headers.sh` exits 2 when a URL doesn't answer. It's in the v0.4.1 draft.

**Waiting on @omkar31official-stack:** #197 (fixes #195), unchanged since the review asked for tests, a sign-off and a `shortcut:` comment.

**Pool:** 11, target 10.

**Note:** contributor code isn't run on James's Mac (the permission check blocks a local checkout of a fork PR). Read the diff, approve the CI runs with `approve-runs.sh`, and let CI test it.

**Next:** review #197 when it moves. On 7 Dec, add the required-approval rule and update two_person_review.

## 2026-12-03 03:32 UTC: githard v0.4.1 shipped

**Done:** v0.4.1 is published as Latest, with eight changes (#188, #189, #190, #193, #194, #198, #201, #203), three of them from @rr-develop. Before tagging, the evals for contributors, docs-honesty, merging, openssf-badge, releases and security-baseline passed with GitHard: 22 cases, all 66 runs, $18.50. #205 bumped plugin.json. The tag is signed and Verified. `verify-release.sh` passed, including a smoke test that the tarball's plugin.json says 0.4.1, and a local `git archive --format=tar.gz` gives the same SHA-256. Every PR in it has a "shipped" comment. The README and ROADMAP (#206), githard.dev and docs.githard.dev (githard-site#18) name v0.4.1, and both sites are live. The v0.4.2 draft is started.

**Installed copy:** the marketplace update pulled 0.4.1 into the plugin cache. A new session loads it.

**Waiting on @omkar31official-stack:** #197 (fixes #195), unchanged since review.

**Pool:** 11, target 10.

**Next:** review #197 when it moves. On 7 Dec, add the required-approval rule to main's ruleset and update two_person_review on bestpractices.dev.

## 2026-12-03 14:33 UTC: quiet, restarting for a Claude Code update

**Done since the last save point:** #208 (what to do when a push gets no CI at all) is merged and in the v0.4.2 draft. `main` is at 1d224cb. No other PR is open except #197.

**Waiting on @omkar31official-stack:** #197 (fixes #195), unchanged since 2 Dec 16:21 UTC. It still needs tests (the `ok` fixture as `HTTP/2.0 204 No Content`, a 404 case, a no-fixture case), a sign-off and a `shortcut:` comment. #195 can't be assigned until they comment on it.

**Pool:** 11, target 10.

**Watcher:** the background poll (every 10 minutes, for comments, new issues, PR pushes and reviews) ends with this session. A new session should start one again.

**James's calls:** on or after 7 Dec, the required-approval rule on main's ruleset, then two_person_review on bestpractices.dev. Whenever he likes: contributors_unassociated (gold).

**Next:** start the watcher, then review #197 when it moves. The new session loads plugin 0.4.1.

## 2026-12-04 UTC: #187 assigned

**Assigned:** #187 (reference-style link definitions in `audit-docs.sh`) to @NginxL, a first-time contributor who said the work is AI-assisted. The reply pointed out that a definition can carry a title after the target.

**Pool:** 10, on target.

**Next:** review @NginxL's PR for #187 and #197 when either moves.

## 2026-12-05 06:20 UTC: site scan fixed, stopping for the night

**Done:**
- githard-site#19 is merged and live. A Fable 5.2 scan of both sites found a stale audit montage (now 12 missing on Day 1, 23 for 23 on Day 30), copy saying a skill might not be built, a missing `og:image` on docs pages, an 874 KB hero image (now a 77 KB WebP) and two over-broad live regions. The scoreboard now names the plugin version it was measured on (v0.2.0; the eval cases haven't changed since).
- Cloudflare, with James's go-ahead: a redirect rule sends `https://www.githard.dev/*` to `https://githard.dev/` (it was a 522), Always Use HTTPS is on for the zone, and Web Analytics is off for githard.dev (the CSP was blocking its beacon, so it recorded nothing).
- #187 is assigned to @NginxL. #209 is merged.

**Waiting:**
- @NginxL: draft #210 (fixes #187). Review the full diff and approve its CI runs once it's marked ready.
- @omkar31official-stack: #197 (fixes #195), unchanged since 2 Dec 16:21 UTC.
- githard-site#14 (Dependabot, Starlight): waiting on the title-weight fix foothillsdigital asked for.

**Left on purpose:** the docs CSP line is 162 characters under the 2,000 limit in `csp-headers.py`, so a few more inline-style hashes will fail the build. CI doesn't check the site's GitHard version against the latest tag, because that would fail unrelated PRs after every release.

**Note:** Node here is 22.14, too old for Astro (needs 22.23.4 or later), so the docs build only runs in CI.

**Pool:** 10, on target.

**James's calls:** on or after 7 Dec, the required-approval rule on main's ruleset, then two_person_review on bestpractices.dev. Whenever he likes: contributors_unassociated (gold).

**Next:** start the watcher, then review #210 and #197 when they move, and look at githard-site#14.

## 2026-12-06 15:31 UTC: #212 merged

**Done:** #212 from @rr-develop (fixes #199) is merged as 933a2e6. `org-audit.sh` now reads the status line from `gh api -i`, so a `.github` file is `missing` only on a 404 and `unknown` on any other answer. I read the diff, approved CI on head 71f42f6 only, and @foothillsdigital approved it before the merge. #199 is closed and assigned to @rr-develop.

**Waiting on @omkar31official-stack:** #197 (fixes #195), unchanged.

**Waiting on @NginxL:** draft #210 (fixes #187), unchanged since 5 Dec. Review it once it's marked ready.

**James's calls:** on or after 7 Dec, the required-approval rule on main's ruleset, then two_person_review on bestpractices.dev.

**Next:** review #210 and #197 when they move, and look at githard-site#14.

## 2026-12-06 16:40 UTC: keyparity built out, waiting on reviews

James asked for the keyparity org to be run like GitHard: the wiki stands in for a website (there will never be one), a logo, issues and milestones through v1.0, a project, Discussions, @foothillsdigital on the same footing, tight security, then Fable 5.2 scans with every finding fixed. The decisions are in memory (`keyparity-buildout`).

**Done in keyparity:**
- @foothillsdigital is an org owner and admin on both repos. Both GitHard audits (`org-audit.sh keyparity --skip "verified domain"`, `audit.sh keyparity/keyparity`) are clean.
- Brand: a key whose shaft and bit make "=", drawn in SVG. It's the org avatar, the README and profile header, and the social preview. Source and PNGs: `~/Desktop/keyparity-images/`, and `.github/assets/` in the repo.
- Wiki: eight pages plus sidebar and footer, fixed after the content scan. Editing is limited to people with push access. The repo homepage, the org website and npm's `homepage` point to it.
- Issues #37 to #57 (21 new), each with a type, labels, milestone and size. v0.3.0 and v1.0.0 are new milestones. The public "keyparity roadmap" project (org project 1) has every open issue, and auto-adds new ones. Pool: 22, target 10.
- Discussions: #58 welcome (pinned) and #59 asking what to check next.
- Merged: #33, #34 (Dependabot), #36 (logo, wiki links, AI policy, README fixes), keyparity/.github#1 (profile, AI policy).
- Settings: release immutability on. Each binary on v0.1.0 to v0.1.2 now has a `.intoto.jsonl` provenance bundle (`verify-release.sh` passes on v0.1.2). The org only allows GitHub-owned actions plus `oven-sh/setup-bun` and `ossf/scorecard-action`, and requires SHA pins. The org fork-PR approval is `all_external_contributors`. New repos get "GitHub recommended" security. Members can't create repos. Code scanning is on for keyparity/.github. Dependabot security updates are on for both repos.

**Waiting on @foothillsdigital:** keyparity #35 (re-review: the release check now fails closed, Bun pinned), #60 (no runtime deps), #61 (control characters in file names), #62 (line numbers in one pass), #63 and keyparity/.github#2 (him as code owner), #64 (below).

**First outside contributor:** @dkgulati2611 opened #64 for #55. I read the diff, approved its CI on 35441a9, assigned #55, and thanked them. Merge after @foothillsdigital approves. It and #44 both edit the `generate-template` action.

**GitHard:** #214 (release template should name the bundle `.intoto.jsonl`, so Scorecard counts provenance, 10 not 8). keyparity #35 still uses `attestation.sigstore.json`. Follow #214 there once it lands.

**James's calls:**
- npm: set up trusted publishing for keyparity (it's #53), and deprecate the stray `0.0.0-stage`: `npm deprecate keyparity@0.0.0-stage "placeholder, use 0.1.2 or later"`.
- Ruby support is on main but not released. The README and wiki leave it out until the next release, so cut v0.1.3 when convenient, then add Ruby back to both.

**7 Dec, both orgs:** add `required_approving_review_count: 1` to main's ruleset. For keyparity (ruleset 26824821) also set `require_last_push_approval: true` and `strict_required_status_checks_policy: true`, and add `analyze (actions)` and `analyze (javascript-typescript)` as required checks. Don't turn on code-owner review. Then update two_person_review on bestpractices.dev.

**Gotchas:**
- Chrome's `file_upload` only takes files this session can read: copy images into the scratchpad first, not the Desktop.
- `gh pr merge --match-head-commit` needs the full SHA.
- Scorecard alerts on keyparity (Maintained, Code-Review, SAST) clear with time and reviews. Fuzzing is #51.

**Next:** merge each keyparity PR as @foothillsdigital approves it (#64 after its CI). On 7 Dec, the ruleset changes above. Then review #210 and #197 in GitHard when they move.

## 2026-12-06 17:20 UTC: keyparity v0.1.3 shipped (binaries), npm next session

**Done:**
- Merged keyparity #60 (no runtime deps), #61 (control characters in file names), #62 (line numbers in one pass), #63 and keyparity/.github#2 (@foothillsdigital as code owner), and #64, the first outside contribution, from @dkgulati2611 (fixes #55). Each was approved by @foothillsdigital on its final head.
- #35 merged after @foothillsdigital's change request. Bun is now pinned in one `.bun-version` (1.4.5) that both `ci.yml` and `release.yml` read, so release binaries embed the Bun CI tested.
- #65 bumped to 0.1.3. The Release workflow built the draft from main e1e162c. `verify-release.sh` passed on every asset (checksums, attestations, the attached `attestation.sigstore.json`, version), plus a smoke test that finds a Ruby `ENV[]` and exits 2 on a bad `--path`. v0.1.3 is published as Latest and immutable. Each PR in it has a "shipped" comment.

**Next session (James said yes to npm):**
1. James sets up npm trusted publishing for `keyparity` (it's #53) and publishes 0.1.3 to npm, or he publishes it by hand. Also `npm deprecate keyparity@0.0.0-stage "placeholder, use 0.1.2 or later"`.
2. Once `npm view keyparity version` says 0.1.3: put Ruby back in the README's language list and the wiki's How-it-works table, and move every `0.1.2` and `v0.1.2` to 0.1.3 (README install URL; wiki Home, Install, Use-it-in-CI pins, _Footer). @foothillsdigital asked for this in his #65 review.
3. 7 Dec, both orgs: the required-approval ruleset changes from the 16:40 section.

**Waiting:** nothing in keyparity. In GitHard, #210 (draft, @NginxL) and #197 (changes requested).

**Gotchas:** the README and wiki still say 0.1.2 and leave out Ruby, on purpose: `npx keyparity` installs 0.1.2 until npm is published. The release notes say so too.

## 2026-12-06 23:52 UTC: keyparity 0.1.3 on npm with provenance

**Done:**
- keyparity #66 (fixes #53): `.github/workflows/npm-publish.yml`. Run it by hand from `main` (**Actions**, **npm publish**, type the version). It refuses unless the GitHub release is published, builds that tag with the Bun in `.bun-version`, runs typecheck, tests and the npm build, then **stages** the version with `npm stage publish`. It runs in the `npm` environment (limited to `main`) and guards on npm 11.15.0+.
- npmjs.com, done in Chrome with James's security key:
  - Trusted publisher `keyparity/keyparity`, `npm-publish.yml`, environment `npm`. It may stage only: "Allow npm publish" and "Allow npm dist-tag" are off.
  - Publishing access: "Require two-factor authentication and disallow tokens".
- 0.1.3 was staged by the workflow and approved by James. It's `latest` on npm with SLSA provenance and no dependencies. In a fresh folder, `npm audit signatures` says "1 package has a verified attestation". The CLI finds a Ruby `ENV[]` and exits 2 on a bad `--path`. The trusted publisher is validated, well before npm's 8 Dec 23:38 UTC deadline.
- Wiki: points at 0.1.3, Ruby is back in How-it-works, and Install shows `npm audit signatures`. The v0.1.3 release notes now say npm has it.

**Waiting on @foothillsdigital:** keyparity #67 (README: v0.1.3 download URL, Ruby back in the language list), nothing else.

**James's calls:**
- `~/.npmrc` still holds a classic npm auth token, which a config check printed into the session. It can't publish keyparity any more, but it has npm account access. Revoke it at https://www.npmjs.com/settings/jamesconway/tokens and delete the `_authToken` line.
- `0.0.0-stage` is the placeholder npm made the first time the package was staged. Leave it, or deprecate it after `npm login`: `npm deprecate keyparity@0.0.0-stage "placeholder, use 0.1.3 or later"`.

**Next release, in order:** bump `package.json` in a PR, merge, run **Release**, then `verify-release.sh`, publish the GitHub release, run **npm publish**, approve on https://www.npmjs.com/settings/jamesconway/staged-packages (it's in the account menu, not a tab on the package page; the Approve button appears once npm's automated review stops saying "Validating"), and check with `npm audit signatures`.

**Gotchas:**
- After approval, the npm metadata shows the version a minute or two before the tarball stops returning 404. Use `npm install --prefer-online` to skip a cached 404.
- npm's package settings ask for the security key again on every save.

**Next:** merge #67 once approved. On 7 Dec, the ruleset changes from the 16:40 section, for both orgs.

## 2026-12-07 04:16 UTC: evening review pass done, nothing waiting

**Done:**
- keyparity #67 (README: v0.1.3 download, Ruby back) and GitHard #217 (the 23:52 save point) merged, each approved by @foothillsdigital on its final head.
- James revoked the npm token that was printed into the session, and deprecated `keyparity@0.0.0-stage`.
- GitHard #219 from @rr-develop (fixes #168): repeated headings get GitHub's `-1`, `-2` anchors in `audit-docs.sh`. @foothillsdigital spotted an edge case, filed as #220, and @lb1192176991-lab fixed it in #221: a new slug skips suffixed anchors already handed out (`## Example` twice then `## Example 1` gives `example-1-1`).
- keyparity #68 from @dkgulati2611 (fixes #44): `generate-template` takes `--ignore` and `--include-tests`, like `audit`. Unreleased, so the README and wiki don't mention them yet. @foothillsdigital's nit (build the ignore list in one place) is keyparity #69, good first issue, v0.2.0, XS.
- Every fork PR's diff was read in full before its CI was approved with `approve-runs.sh --head`.

**Changed:** @NginxL's account is gone from GitHub, and their draft #210 with it. #187 is unassigned with a comment that it's open again.

**Waiting:** nothing from @foothillsdigital. In GitHard, #197 is still on its author (changes requested).

**Next:** it's 7 Dec, so the ruleset changes from the 2026-12-06 16:40 section, both orgs: `required_approving_review_count: 1` on main. For keyparity ruleset 26824821, also `require_last_push_approval: true`, `strict_required_status_checks_policy: true`, and required checks `analyze (actions)` and `analyze (javascript-typescript)`, without code-owner review. Then update two_person_review on bestpractices.dev. These are ruleset changes, so confirm with James first.

**Gotchas:**
- `users/foothillsdigital/events` includes his reviews on other orgs. Filter on `getgithard/` and `keyparity/` when watching it.
- A deleted account's PR returns 404 from `gh pr view` and the issues API, but its timeline still loads.
- No background jobs left running.

## 2026-12-07 14:49 UTC: rulesets on, two PRs from outside and one of mine waiting on review

**Done:**
- James approved the 7 Dec ruleset changes. `main` in getgithard/githard (ruleset 26811798) and keyparity/keyparity (26824821) now needs one approving review. keyparity also has `require_last_push_approval`, strict status checks, and `analyze (actions)` and `analyze (javascript-typescript)` as required checks. Code-owner review is still off.
- James approved turning on `sha_pinning_required` for the getgithard org. Every workflow in githard, githard-site and .github was checked for pins first. keyparity already had it.
- GOVERNANCE.md and CONTRIBUTING.md now say every PR needs an approval from someone other than its author (this PR).
- The share of changes reviewed by a non-author: 12 of 17 PRs in v0.4.1, and 12 of 12 since. That's enough for `two_person_review` Met.
- @NginxL's account is back, along with their draft #210. #187 has a comment saying it's still theirs.

**Waiting on @foothillsdigital:**
- GitHard #223 from @h55n (fixes #218, org-audit checks `sha_pinning_required`). The diff was read in full and passes `check.sh`, shellcheck and validate locally. CI was approved with `approve-runs.sh --head faab18c`. `dco` got stuck at `in_progress` after its run finished, and a rerun of job 146710183963 was requested.
- keyparity #70 from @dkgulati2611 (fixes #19, PHP `getenv`/`$_ENV`). The diff was read in full and CI is green. The auto-mode classifier blocked running fork code locally, so CI is the only test run.
- keyparity #71 (mine, fixes #39): `gh` runs in the `--path` folder when there's no `--repo`. The wiki's Usage.md and FAQ.md describe 0.1.3 and need updating when 0.2.0 ships.
- GitHard #222, this save point.

**Badge:** `two_person_review` is Met on project 16471 (submitted 14:52 UTC, confirmed in the project JSON). `bus_factor` is still Unmet. Gold also needs `contributors_unassociated`.

**Next:** merge the four PRs as they get approved, one at a time. Then keyparity #20 (org and environment secrets), which builds on #71's `cwd` change. The keyparity good-first-issues and GitHard's M7 pool stay open for contributors.

## 2026-12-07 15:58 UTC: save point for the day, keyparity v0.2.0 down to good first issues

**Merged today, each approved by @foothillsdigital on its final head:**
- GitHard #223 (@h55n, fixes #218) and #222 (the morning save point).
- keyparity #70 (@dkgulati2611, fixes #19, PHP), #71 (fixes #39, `gh` runs in `--path`), #72 (fixes #20, `--org` and `--env` for secrets) and #73 (fixes #40, destructured `process.env` and `env?.NAME`).

Also merged: keyparity #74 (fixes #43, workflow `vars.NAME` checked against repo, org and environment variables). It renames #72's unreleased `secretIn` to `foundIn`, which needs a line in the 0.2.0 release notes. It also makes every audit test inject every `gh` lookup, so no test reaches the network.

**Waiting:** keyparity #75, from @foothillsdigital's note on #74. A token that can read secrets but not variables failed the whole audit. Now the variables are reported as unchecked, with the reason, and the secrets check still runs.

**Wiki for keyparity 0.2.0:** the exact Usage.md and FAQ.md text for #71, #72 and #74 is in a comment on keyparity #43. Apply it when 0.2.0 ships, not before.

**Ruleset notes:** keyparity's strict and last-push rules mean every merge puts the next open PR behind `main`. Update its branch and ask for a fresh approval. The PR's own code doesn't change. Fork PRs are merged by hand (`gh pr merge --squash --match-head-commit`), because `merge-when-green.sh` refuses them on purpose.

**Next:** merge #75. keyparity v0.2.0 has eight open issues, all good first issues kept for contributors: #37, #38, #41, #42, #52, #56, #57 and #69. Cut 0.2.0 once they're merged, or once James decides to ship without them. After that, the help-wanted issues in v0.3.0 (#45 to #49). GitHard: nothing to build. The M7 pool is at 10, and #59 gold still needs `bus_factor` and `contributors_unassociated`.

**Gotchas:** `claude plugin validate .` warns that CLAUDE.md at the plugin root isn't loaded as context. That's expected: it's this repo's dev guide, not plugin content.

## 2026-12-14 02:23 UTC: save point for the night, seven fork PRs reviewed or queued

**Done:**
- GitHard #226 (@rr-develop, fixes #153): `traffic.sh` shows clones and adds two clone columns to the snapshot total. Approved by @foothillsdigital on `8c292ef`, CI green, diff read in full, then merged with `--match-head-commit`.
- His non-blocking nit on #226 is in this PR. A `/plugin install` clones the marketplace's repo, which is only this repo when the plugin is its own marketplace, so `skills/growth/SKILL.md` now says a clone "can count" one.
- GitHard #224 (@h55n, fixes #214, the attestation bundle renamed to `attestation.intoto.jsonl`): diff read in full. It touches `.github/workflows/release.yml`, but only a filename in a `workflow_dispatch` job. James said yes, so its runs on `c5919dc` were approved with `approve-runs.sh --head`. @foothillsdigital approved it on 7 Dec.

**Waiting:**
- GitHard #224: CI and CodeQL running (runs 47859472750 and 47859472840). Merge it when they're green: `gh pr merge 224 -R getgithard/githard --squash --match-head-commit c5919dc6d5cc15dbb0a3a36f21c3a96bf32900db`.
- keyparity fork PRs, none reviewed and none with CI approved yet: #76 (@YUCAVALCANTE, fixes #69, a shared scan ignore list), #77 (@dkgulati2611, fixes #38, workflow secret names ignore case), #78 (@gdev8584, fixes #56, lower-case env var names), #79 (@dkgulati2611, fixes #45 and #46, audit config and ignored names) and #80 (@dkgulati2611, fixes #47, Actions annotations). @foothillsdigital and James are requested on all five.
- Owed replies: each of those five PRs, keyparity issue #69's comment from @YUCAVALCANTE, and githard issue #214's comment from @h55n.

**Next:** merge #224 once its CI is green. Then read each keyparity diff in full, approve its CI with `approve-runs.sh --head`, and reply. Start with #76, #77 and #78, since they're v0.2.0. Once #76 to #78 merge, v0.2.0 has #37, #41, #42, #52 and #57 left.

**Gotchas:**
- Some of these PRs will collide. #77 and #78 both change how case is handled. #79's ignored names probably overlap #76's shared ignore list. keyparity's ruleset requires branches to be up to date, so whichever PR lands second needs the contributor to click **Update branch**. Don't click it for them.
- `gh pr merge --match-head-commit` needs the full 40-character SHA. A short one fails with "Could not coerce value".
- `users/foothillsdigital/events` showed only his #226 review after 7 Dec. That feed is the quickest way to check on him.
- No background jobs left running.

## 2026-12-20 22:59 UTC: #224 merged, all five keyparity fork PRs reviewed

**Done:**
- GitHard #224 (@h55n, fixes #214) merged at `c5919dc` with `--match-head-commit`, and thanked on the PR.
- keyparity #76, #77, #78, #79 and #80: every diff read in full. None touches a workflow, a dependency or `package.json`. CI approved on each reviewed head with `approve-runs.sh --head`, and each has an approving review from James with a note on merge order.
- keyparity #69: assigned to @YUCAVALCANTE and answered, pointing at #76.
- GitHard #197: nudged @omkar31official-stack about the `check.sh` failure, since nothing had moved since 2 Dec.
- Running the fork branches' tests locally was blocked by auto mode, so CI is the only test run on them. That's the safer place for untrusted code anyway.

**Waiting:**
- @foothillsdigital's review on keyparity #76 to #80 and on GitHard #227 (this branch). He was active on other orgs at 22:50 UTC today. #77 and #78 are already green and `CLEAN`; #76, #79 and #80 had CodeQL still running.
- GitHard #210 (@NginxL) is still a draft. #197 is waiting on its author.

**Next:** once he approves, merge in this order: #76, #77, #78 (v0.2.0), then #79, then #80 (v0.3.0). Each merge puts the next behind main. The contributor clicks **Update branch**, and keyparity's last-push rule then needs his re-approval. #79 and #80 both edit the audit action line in `src/index.ts`, so #80 will conflict. When #79 lands, put its suggested `keyparity.json` text on the wiki's Usage page.

**Gotchas:**
- My approval makes keyparity PRs show `CLEAN`, but the rule in memory is to wait for @foothillsdigital anyway.
- No background jobs left running.

## 2026-12-20 23:23 UTC: save point, waiting on keyparity contributors

**Done since the last section:**
- @foothillsdigital reviewed everything at 23:08 to 23:11 UTC. He approved GitHard #227 and keyparity #76 to #79, and requested changes on #80.
- keyparity #76 (fixes #69) merged. GitHard #227 merged, and its branch is deleted.
- #77 and #78 went `behind` when #76 landed. @dkgulati2611 and @gdev8584 have been asked to click **Update branch**.
- #80: he asked for a fallback annotation when an entry has no refs. I replied on the PR that `compare()` in `src/validator.ts` marks any entry with empty `refs` as `unused`, so `ci-missing` and `local-missing` always have a ref. @dkgulati2611 can choose between a fallback with a test and a one-line comment naming that rule.

**Waiting:**
- #77 and #78: each contributor's **Update branch**, then CI, then his re-approval (keyparity requires approval of the last push). If a fork's CI waits again, approve it with `approve-runs.sh --head` on the new head, after checking that the only new commit is the merge from `main`.
- #79: approved by both of us. It merges after #77 and #78, then needs its own **Update branch**.
- #80: the contributor's reply, a rebase after #79, and his re-review.
- GitHard #197 (nudged today) and #210 (still a draft).

**Next:** merge #77, then #78, then #79, each with `--match-head-commit` and the full SHA, one at a time. When #79 lands, put its `keyparity.json` text on the wiki's Usage page.

**Gotchas:**
- GraphQL hit its rate limit this session, so `gh pr merge` and `gh pr view` failed. REST still works: `gh api -X PUT repos/OWNER/REPO/pulls/N/merge -f merge_method=squash -f sha=FULL_SHA`.
- No background jobs left running.

## 2026-12-23 22:18 UTC: keyparity #77 merged, #79 and #80 re-approved

**Done:**
- GitHard #124 and #127: both assigned to @rr-develop, who asked for them (#127 had waited since 14 Dec). Each got a reply.
- keyparity #77 (@dkgulati2611, fixes #38): his only new commit was a merge from `main`, checked against `git merge-tree` and found clean. CI approved on that head, green, then merged with the full SHA. #38 is closed.
- keyparity #79 and #80: new commits read in full. #79's merge is clean, and 168eedf adds `--no-include-tests` and a README note on untrusted `keyparity.json`. #80's merge resolves the `src/index.ts` import conflict correctly, and ce8c546 adds the no-refs fallback @foothillsdigital asked for, with a test. CI approved on both heads, approved by James, and his re-review requested.
- keyparity #78: @gdev8584 asked again to click **Update branch**, since #77 also changes case handling.

**Waiting:**
- @foothillsdigital: GitHard #228 (this branch), keyparity #79 and #80.
- keyparity #78: the contributor's **Update branch**, CI, then his re-approval.
- GitHard #197 (author), #210 (draft), #124 and #127 (@rr-develop).

**Next:** merge #78, then #79, then #80, one at a time, each after its **Update branch** and re-approval. When #79 lands, put its `keyparity.json` text on the wiki's Usage page. GitHard has nothing to build: the M7 issues are kept for contributors, and #59 gold waits on James's call about `contributors_unassociated`.

**Gotchas:**
- To check that a fork's merge from `main` hides no edits: `git merge-tree --write-tree M^1 M^2` should print the same tree as `git rev-parse M^{tree}`. If it doesn't, read `git show M` (the combined diff) for the conflict resolution.
- No background jobs left running.

## 2026-12-23 22:58 UTC: save point, keyparity #78 to #80 approved and waiting on Update branch

**Done since the last section:**
- @foothillsdigital re-approved keyparity #79 (at `168eedf`) and #80 (at `ce8c546`) at 22:25 UTC, and withdrew his changes request on #80. His approval on #78 (at `4ab1a33`) still stands.
- GitHard #228 (the previous save point) was approved by him and merged. Its branch is deleted.
- bestpractices.dev: James confirmed @og-orca and @rr-develop have no connection to him or @foothillsdigital, so `contributors_unassociated` (gold) is Met, checked in the project JSON. Gold now stands at 74%. `bus_factor` is still Unmet, since only James merges day to day. @og-orca's GitHub account now returns 404.

**Waiting:**
- keyparity #78 (@gdev8584): asked twice to click **Update branch**, most recently after #77 merged. Then CI (approve it with `approve-runs.sh --head` once the only new commit is checked as a clean merge from `main`) and his re-approval.
- keyparity #79 and #80 (@dkgulati2611): both `behind` and approved. Each needs **Update branch** after the PR before it lands, then CI and re-approval.
- GitHard #124 and #127 (@rr-develop, assigned today), #197 (its author), #210 (draft).

**Next:** start with `bash skills/contributors/unanswered.sh getgithard/githard` and the open keyparity PRs. Then merge in order: #78, then #79, then #80, one at a time, each with the full head SHA. When #79 lands, put its `keyparity.json` text on the wiki's Usage page. Once #78 merges, keyparity v0.2.0 has #37, #41, #42, #52 and #57 left.

**Gotchas:**
- `unanswered.sh` needs `keyparity/keyparity`, not `getgithard/keyparity`.
- In zsh, `set -- $p` doesn't split words. Use `${p%/*}` and `${p##*/}` to split an `owner/repo/N` string.
- No background jobs left running.

## 2026-12-23 23:28 UTC: #229 merged, #230 and keyparity #78 waiting on review

**Done since the last section:**
- GitHard #229 (the previous save point) merged after @foothillsdigital approved it.
- GitHard #230 (@rr-develop, fixes #124): `save-point.sh` now lists open bot PRs. Whole diff read, fork CI approved on `b7c9d6e`, green, approved by James, his review requested.
- keyparity #78: the PR allows maintainer edits, so I clicked **Update branch** via the API rather than ask @gdev8584 a third time. The new head `cc41633` is GitHub's own merge from `main`. CI approved and green, his re-review requested, and a comment on the PR says so.

**Waiting:**
- @foothillsdigital: GitHard #230, keyparity #78.
- keyparity #79 and #80: approved, still `behind`. Both allow maintainer edits too.
- GitHard #127 (@rr-develop), #197 (its author), #210 (draft).

**Next:** merge #230 and keyparity #78 once he approves, each with the full head SHA. Then update #79's branch the same way (`gh api -X PUT repos/keyparity/keyparity/pulls/79/update-branch -f expected_head_sha=SHA`), approve its CI, request his re-review, merge; then #80. When #79 lands, put its `keyparity.json` text on the wiki's Usage page.

**Gotchas:**
- A maintainer's **Update branch** makes James the last pusher, so only @foothillsdigital's approval counts for that push.
- No background jobs left running.

## 2026-12-24 00:17 UTC: keyparity #78 to #80 merged, wiki brought up to date

**Done since the last section:**
- GitHard #230 (@rr-develop, fixes #124) and #231 (save point) merged after @foothillsdigital approved them.
- keyparity #78, #79 and #80 merged, one at a time, each at its full head SHA after his re-approval. #38, #45, #46 and #47 are closed.
- #79 and #78 got **Update branch** from James via the API (both allow maintainer edits). #80 conflicted in `src/index.ts` once #79 landed, so James resolved it in `0d25d70` (both imports, both options, the config-aware `runAudit` feeding `--format github`) and pushed it to the fork. Typecheck clean, 84 tests pass, CI green.
- keyparity wiki, Usage page (`c6eb7f2`, `08d9c42`): `keyparity.json`, `--ignore-name`, `--no-include-tests`, `--format github`, and `--org` and `--env`, which were never documented. npm still has 0.1.3, which has none of these, so each is marked *Next release*.

**Waiting:**
- GitHard #197 (its author, nudged 20 Dec), #210 (draft), #127 (@rr-develop).
- keyparity has no open PRs. v0.2.0 has #37, #41, #42, #52 and #57 left, all good first issues.

**Next:** nothing to build. The open issues in both repos are kept for contributors, and #59 gold needs `bus_factor`, which only changes if someone besides James merges day to day. When v0.2.0 ships, drop the *Next release* marks on the wiki's Usage page and bump the version pinned on the Use it in CI page.

**Gotchas:**
- When `update-branch` returns 422 "merge conflict", clone, merge `origin/main` into the PR head, resolve, run `bun run typecheck` and `bun test`, and push to the fork's branch (`head.repo.full_name`, `head.ref`).
- The wiki has no PR flow: pushes go live at once.
- No background jobs left running.

## 2026-12-24 09:17 UTC: #233 merged, overnight watch

**Done since the last section:**
- James was away overnight. He chose to hold keyparity's release until v0.2.0, and to leave the open issues for contributors.
- GitHard #232 (save point) merged.
- GitHard #233 (@rr-develop, fixes #127): `traffic.sh` now compares the 14-day totals with the last snapshot. `coverage` failed at first: the new test used `{4}` in an awk regex, which the awk in the `kcov/kcov` image doesn't support. Changes requested with the exact line, @rr-develop pushed it, all five checks passed, @foothillsdigital re-approved, merged.
- Nothing else moved in either repo between 00:46 and 08:30 UTC.

**Waiting:**
- GitHard #197 (its author, nudged 20 Dec), #210 (draft).
- keyparity: no open PRs. v0.2.0 has #37, #41, #42, #52 and #57 left.

**Next:** keep watching both repos for contributor PRs, comments and fork CI. When v0.2.0 ships, drop the *Next release* marks on the wiki's Usage page.

**Gotchas:**
- Don't use `{n}` intervals in awk in `check.sh`: `coverage` runs it under a different awk in the kcov image. Spell the repeats out.
- Pushing a fix to a contributor's fork branch was blocked by auto mode's classifier. Request the change in a review instead.
- No background jobs left running.

## 2026-12-25 03:24 UTC: save point, quiet since #234

**Done since the last section:**
- GitHard #234 (save point) merged.
- Both repos watched from 09:48 UTC on 24 Dec to now. Nothing changed: no new PRs, comments or fork runs.
- Decided: when a contributor's PR needs a fix, ask for it in a review instead of pushing to their fork. Resolving an **Update branch** conflict on an approved PR is the exception.

**Waiting:**
- GitHard #197 (@omkar31official-stack): changes requested on 2 Dec, nudged on 20 Dec, no reply.
- GitHard #210 (@NginxL): still a draft. Its two runs from 5 Dec wait on approval and should stay that way until it's marked ready.
- keyparity: no open PRs. v0.2.0 has #37, #41, #42, #52 and #57 left, all for contributors.

**Next:** watch both repos for contributor PRs, comments and fork CI. If #197 is still silent in the new year, James has agreed we take it over: tell its author on the PR, then fix #195 ourselves in a new PR that credits theirs (keep their commit, or add a `Co-authored-by` line for them). When v0.2.0 ships, drop the *Next release* marks on the wiki's Usage page.

**Gotchas:**
- The watcher (in the session's scratchpad) diffs open PRs, recently updated issues and waiting runs every 10 minutes. #210's old waiting runs are part of its baseline, not a change.
- No background jobs left running.
