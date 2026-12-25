#!/usr/bin/env bash
# Copyright 2026 James Conway
# SPDX-License-Identifier: MIT
# The checks CI can run without Claude Code: the manifests parse and agree,
# and every skill has the frontmatter Claude Code needs.
set -euo pipefail
cd "$(dirname "$0")/.."
fail=0
for f in .claude-plugin/plugin.json .claude-plugin/marketplace.json; do
  jq -e . "$f" >/dev/null || { echo "$f: not valid JSON"; fail=1; }
done
name=$(jq -r .name .claude-plugin/plugin.json)
jq -e --arg n "$name" '.plugins[] | select(.name == $n)' .claude-plugin/marketplace.json >/dev/null ||
  { echo "marketplace.json doesn't list the plugin \"$name\""; fail=1; }
for f in skills/*/SKILL.md; do
  [ -e "$f" ] || continue
  [ "$(basename "$f")" = README.md ] && continue
  head -1 "$f" | grep -qx -- '---' || { echo "$f: no frontmatter"; fail=1; continue; }
  for key in name description; do
    sed -n '2,/^---$/p' "$f" | grep -q "^$key:" || { echo "$f: frontmatter has no $key"; fail=1; }
  done
done
# Every script a skill ships parses.
for f in skills/*/*.sh; do bash -n "$f" || { echo "$f: syntax error"; fail=1; }; done

# The repo-setup templates, plus a README and a LICENSE, must pass that skill's own audit.
tmp=$(mktemp -d)
cp -R skills/repo-setup/templates/. "$tmp"
touch "$tmp/README.md" "$tmp/LICENSE"
audit=$(cd "$tmp" && bash "$OLDPWD/skills/repo-setup/audit.sh") || true
grep '^missing' <<<"$audit" && { echo "repo-setup templates fail their own audit"; fail=1; }
rm -rf "$tmp"

# Template workflows pin the same SHA as this repo's own workflows for any action both use.
for t in skills/*/templates/.github/workflows/*.yml; do
  grep -ho 'uses: [^@ ]*@[0-9a-f]\{40\}' "$t" | while read -r _ ref; do
    own=$(grep -ho "uses: ${ref%@*}@[0-9a-f]\{40\}" .github/workflows/*.yml | head -1)
    [ -z "$own" ] || [ "$own" = "uses: $ref" ] || echo "$t: $ref differs from .github/workflows (${own#uses: })"
  done
done | grep . && fail=1

# Eval cases: each has a tagged prompt and typed graders, and its scaffold runs.
# The evals themselves need Claude credentials, so they run locally (evals/README.md).
for d in evals/*/*/; do
  [[ $d == evals/results/* ]] && continue
  [ -f "$d/prompt.md" ] || { echo "$d: no prompt.md"; fail=1; continue; }
  sed -n '2,/^---$/p' "$d/prompt.md" | grep -q '^tags:' || { echo "$d/prompt.md: no tags"; fail=1; }
  ls "$d"graders/*.md >/dev/null 2>&1 || { echo "$d: no graders"; fail=1; }
  for g in "$d"graders/*.md; do
    [ -e "$g" ] && ! sed -n '2,/^---$/p' "$g" | grep -q '^type:' && { echo "$g: no type"; fail=1; }
  done
  if [ -f "$d/scaffold.sh" ]; then
    s=$(mktemp -d)
    (cd "$s" && bash "$OLDPWD/$d/scaffold.sh") >/dev/null 2>&1 || { echo "$d/scaffold.sh: failed"; fail=1; }
    rm -rf "$s"
  fi
done

# repo-setup's audit flags every gap in its audit-existing scaffold.
s=$(mktemp -d)
audit=$(cd "$s" && bash "$OLDPWD/evals/repo-setup/audit-existing/scaffold.sh" >/dev/null && bash "$OLDPWD/skills/repo-setup/audit.sh") || true
rm -rf "$s"
for item in CONTRIBUTING SECURITY CODE_OF_CONDUCT CODEOWNERS "PR template" "issue templates" \
  "Dependabot watches GitHub Actions" "Dependabot runs monthly" "Dependabot groups updates" \
  "Actions pinned to full commit SHAs" "workflows set top-level permissions: .github/workflows/test.yml" "DCO sign-off check in CI"; do
  grep -q "^missing  $item" <<<"$audit" || { echo "audit.sh didn't flag: $item"; fail=1; }
done
# An item listed in .github/audit-skip reports as skipped, not missing.
s=$(mktemp -d); mkdir "$s/.github"; echo SECURITY > "$s/.github/audit-skip"
audit=$(cd "$s" && bash "$OLDPWD/skills/repo-setup/audit.sh") || true
rm -rf "$s"
grep -q '^skipped  SECURITY$' <<<"$audit" || { echo "audit.sh ignored .github/audit-skip"; fail=1; }
# An audit-skip line matches an item by its name, the part before ": ", while the item lists details.
s=$(mktemp -d); mkdir -p "$s/.github/workflows"
printf 'Actions pinned to full commit SHAs\nworkflows set top-level permissions\n' > "$s/.github/audit-skip"
printf 'on: push\njobs:\n  t:\n    runs-on: ubuntu-latest\n    steps:\n      - uses: actions/checkout@v4\n' > "$s/.github/workflows/ci.yml"
audit=$(cd "$s" && bash "$OLDPWD/skills/repo-setup/audit.sh") || true
rm -rf "$s"
for item in "Actions pinned to full commit SHAs: actions/checkout@v4" "workflows set top-level permissions: .github/workflows/ci.yml"; do
  grep -qxF "skipped  $item" <<<"$audit" || { echo "audit-skip didn't match by name: $item"; fail=1; }
done
# merge-when-green.sh reruns download flakes and nothing else.
mwg=skills/merging/merge-when-green.sh
for log in "curl: (22) The requested URL returned error: 503" "Error: connect ETIMEDOUT 140.82.112.4:443" "fatal: unable to access: Could not resolve host: github.com"; do
  [ "$(echo "$log" | bash $mwg --classify)" = flake ] || { echo "merge-when-green.sh missed a flake: $log"; fail=1; }
done
for log in "AssertionError: expected 3 to equal 4" "npm ERR! Missing script: test" "error TS2322: Type 'string' is not assignable"; do
  [ "$(echo "$log" | bash $mwg --classify)" = real ] || { echo "merge-when-green.sh called a real failure a flake: $log"; fail=1; }
done
# audit-docs.sh ignores URLs inside code: they're examples.
s=$(mktemp -d); printf '```\nhttps://example.invalid/x\n```\nSee `https://example.invalid/y`.\n- item\n  ```\n  https://example.invalid/z\n  ```\n~~~\nhttps://example.invalid/w\n~~~\n' > "$s/a.md"
[ -z "$(bash skills/docs-honesty/audit-docs.sh "$s" 2>&1)" ] || { echo "audit-docs.sh checked URLs inside code"; fail=1; }
rm -rf "$s"

# audit-docs.sh checks relative links with no network: only the missing file is dead.
s=$(mktemp -d); mkdir "$s/sub"; echo '# X' > "$s/b.md"; touch "$s/sub/c.md"
printf '%s\n' '[ok](b.md) [anchor](b.md#x) [up](../b.md) [gone](gone.md) [url](https://x.example) [root](/x)' \
  '[mail](mailto:a@b.example) [tpl]({{REPO_URL}}/x) `[code](nope.md)`' '```' '[fenced](nope2.md)' '```' > "$s/a.md"
printf '[back](../b.md) [ok](./c.md?raw=1)\n' > "$s/sub/c2.md"
rc=0; got=$(bash skills/docs-honesty/audit-docs.sh "$s" --no-links 2>&1) || rc=$?; rm -rf "$s"
{ [ $rc = 1 ] && [ "$(grep -c '^dead' <<<"$got")" = 2 ] && grep -q 'a.md:1  gone.md (no such file)' <<<"$got" &&
  grep -q 'a.md:1  ../b.md (no such file)' <<<"$got"; } || { echo "audit-docs.sh relative links: exit $rc, got $got"; fail=1; }
# Reference-style definitions are checked too, except inside code fences; good and external targets stay quiet.
s=$(mktemp -d); printf '# Guide\n' > "$s/b.md"
printf '%s\n' '[ok]: b.md#guide' '  [missing]: gone.md' '[bad-anchor]: b.md#no-such-heading' \
  '[external]: https://example.invalid/' '```' '[fenced]: fenced-gone.md' '```' > "$s/a.md"
rc=0; got=$(bash skills/docs-honesty/audit-docs.sh "$s" --no-links 2>&1) || rc=$?; rm -rf "$s"
{ [ $rc = 1 ] && [ "$(grep -c '^dead' <<<"$got")" = 2 ] &&
  grep -q 'a.md:2  gone.md (no such file)' <<<"$got" &&
  grep -q 'a.md:3  b.md#no-such-heading (no such heading)' <<<"$got" &&
  ! grep -qE 'b.md#guide|example.invalid|fenced-gone' <<<"$got"; } ||
  { echo "audit-docs.sh reference definitions: exit $rc, got $got"; fail=1; }
# A template's relative links point into the repo it's copied to, so audit-docs.sh leaves them alone.
s=$(mktemp -d); mkdir -p "$s/skill/templates"; echo '[guide](CONTRIBUTING.md)' > "$s/skill/templates/GOVERNANCE.md"
rc=0; got=$(bash skills/docs-honesty/audit-docs.sh "$s" --no-links 2>&1) || rc=$?; rm -rf "$s"
{ [ $rc = 0 ] && [ -z "$got" ]; } || { echo "audit-docs.sh checked a template's links: exit $rc, got $got"; fail=1; }
# audit-docs.sh checks a #anchor against the target file's headings, as GitHub slugs them.
s=$(mktemp -d); printf '%s\n' '# Guide' '## Code review' '## The `.github` repo' '```' '## Not a heading' '```' > "$s/b.md"
printf '%s\n' '## Usage' '[a](b.md#code-review) [b](b.md#the-github-repo) [c](#usage) [d](b.md#gone) [e](#missing) [f](b.md#not-a-heading)' > "$s/a.md"
rc=0; got=$(bash skills/docs-honesty/audit-docs.sh "$s" --no-links 2>&1) || rc=$?; rm -rf "$s"
{ [ $rc = 1 ] && [ "$(grep -c '^dead' <<<"$got")" = 3 ] && grep -q 'b.md#gone (no such heading)' <<<"$got" &&
  grep -q '#missing (no such heading)' <<<"$got" && grep -q 'b.md#not-a-heading (no such heading)' <<<"$got"; } ||
  { echo "audit-docs.sh anchors: exit $rc, got $got"; fail=1; }
# audit-docs.sh gives repeated headings -1, -2 suffixes as GitHub does.
s=$(mktemp -d); printf '%s\n' '## Example' '## Example' '## Example' > "$s/b.md"
printf '%s\n' '[a](b.md#example) [b](b.md#example-1) [c](b.md#example-2) [d](b.md#example-3)' > "$s/a.md"
rc=0; got=$(bash skills/docs-honesty/audit-docs.sh "$s" --no-links 2>&1) || rc=$?; rm -rf "$s"
{ [ $rc = 1 ] && [ "$(grep -c '^dead' <<<"$got")" = 1 ] && grep -q 'b.md#example-3 (no such heading)' <<<"$got"; } ||
  { echo "audit-docs.sh repeated headings: exit $rc, got $got"; fail=1; }
# A new slug skips the suffixed anchors already handed out, so a heading that reuses one gets the next free -N.
s=$(mktemp -d); printf '%s\n' '## Example' '## Example' '## Example 1' > "$s/b.md"
printf '%s\n' '[a](b.md#example) [b](b.md#example-1) [c](b.md#example-1-1) [d](b.md#example-2)' > "$s/a.md"
rc=0; got=$(bash skills/docs-honesty/audit-docs.sh "$s" --no-links 2>&1) || rc=$?; rm -rf "$s"
{ [ $rc = 1 ] && [ "$(grep -c '^dead' <<<"$got")" = 1 ] && grep -q 'b.md#example-2 (no such heading)' <<<"$got"; } ||
  { echo "audit-docs.sh suffixed-anchor slug: exit $rc, got $got"; fail=1; }
# audit-docs.sh treats indented and ~~~ fences as code: no links checked, no headings collected, commands still read.
s=$(mktemp -d)
printf '%s\n' '- item' '  ```' '  [fenced](nope.md)' '  ## Not a heading' '  $ jot push' '  ```' '~~~' '[tilde](nope2.md)' '## Nor this' 'jot sync' '~~~' \
  '[a](#not-a-heading) [b](#nor-this)' > "$s/a.md"
rc=0; got=$(bash skills/docs-honesty/audit-docs.sh "$s" --no-links --tool jot --help-cmd "printf list" 2>&1) || rc=$?; rm -rf "$s"
{ [ $rc = 1 ] && [ "$(grep -c '^dead' <<<"$got")" = 2 ] && grep -q '#not-a-heading (no such heading)' <<<"$got" && grep -q '#nor-this (no such heading)' <<<"$got" &&
  grep -q 'a.md:5  .jot push. isn.t in the help' <<<"$got" && grep -q 'a.md:10  .jot sync. isn.t in the help' <<<"$got"; } ||
  { echo "audit-docs.sh fences: exit $rc, got $got"; fail=1; }
# audit-docs.sh slugs a heading that holds a link by the link's text, as GitHub does.
s=$(mktemp -d); printf '%s\n' '## [Install](https://x.example) now' '## Run `jot` with [the docs](b.md) open' > "$s/b.md"
printf '%s\n' '[a](b.md#install-now) [b](b.md#run-jot-with-the-docs-open) [c](b.md#installhttpsxexample-now)' > "$s/a.md"
rc=0; got=$(bash skills/docs-honesty/audit-docs.sh "$s" --no-links 2>&1) || rc=$?; rm -rf "$s"
{ [ $rc = 1 ] && [ "$(grep -c '^dead' <<<"$got")" = 1 ] && grep -q 'b.md#installhttpsxexample-now (no such heading)' <<<"$got"; } ||
  { echo "audit-docs.sh headings with links: exit $rc, got $got"; fail=1; }
# audit-docs.sh counts setext headings and HTML name= and id= attributes as anchors.
s=$(mktemp -d); printf '%s\n' 'Setup guide' '===========' '' 'Second part' '---' '' 'Plain text.' '' '---' '' '<a name="old-name"></a>' \
  '<h3 align="center" id="custom">X</h3>' "<a id='single'></a>" '`<a id="in-code">`' > "$s/b.md"
printf '%s\n' '[a](b.md#setup-guide) [b](b.md#second-part) [c](b.md#old-name) [d](b.md#custom) [e](b.md#single) [f](b.md#plain-text) [g](b.md#in-code)' > "$s/a.md"
rc=0; got=$(bash skills/docs-honesty/audit-docs.sh "$s" --no-links 2>&1) || rc=$?; rm -rf "$s"
{ [ $rc = 1 ] && [ "$(grep -c '^dead' <<<"$got")" = 2 ] && grep -q 'b.md#plain-text (no such heading)' <<<"$got" && grep -q 'b.md#in-code (no such heading)' <<<"$got"; } ||
  { echo "audit-docs.sh setext and HTML anchors: exit $rc, got $got"; fail=1; }
# audit-docs.sh reads %20, <angle bracket> targets and one level of (parentheses), and leaves #L12 line anchors alone.
s=$(mktemp -d); printf '# X\n' > "$s/b.md"; touch "$s/my file.md" "$s/a(1).md"
printf '%s\n' '[a](my%20file.md) [b](<my file.md>) [c](b.md#L12) [d](b.md#L3-L9) [e](a(1).md) (see [f](b.md)) [g](<gone file.md>) [h](b.md#L12x)' > "$s/a.md"
rc=0; got=$(bash skills/docs-honesty/audit-docs.sh "$s" --no-links 2>&1) || rc=$?; rm -rf "$s"
{ [ $rc = 1 ] && [ "$(grep -c '^dead' <<<"$got")" = 2 ] && grep -q 'a.md:1  gone file.md (no such file)' <<<"$got" && grep -q 'b.md#L12x (no such heading)' <<<"$got"; } ||
  { echo "audit-docs.sh link targets: exit $rc, got $got"; fail=1; }
# audit-docs.sh keeps the file and line right when a path has a colon in it.
s=$(mktemp -d); mkdir "$s/a:b"; printf '%s\n' '[gone](gone.md)' '```' 'jot sync' '```' > "$s/a:b/a.md"
rc=0; got=$(bash skills/docs-honesty/audit-docs.sh "$s" --no-links --tool jot --help-cmd "printf list" 2>&1) || rc=$?; rm -rf "$s"
{ [ $rc = 1 ] && [ "$(wc -l <<<"$got")" -eq 2 ] && grep -q 'a:b/a.md:1  gone.md (no such file)' <<<"$got" && grep -q 'a:b/a.md:3  .jot sync. isn.t in the help' <<<"$got"; } ||
  { echo "audit-docs.sh paths with a colon: exit $rc, got $got"; fail=1; }
# audit-docs.sh given one file reports each finding once.
s=$(mktemp -d); echo '[gone](gone.md)' > "$s/a.md"
rc=0; got=$(bash skills/docs-honesty/audit-docs.sh "$s/a.md" --no-links 2>&1) || rc=$?; rm -rf "$s"
{ [ $rc = 1 ] && [ "$(grep -c '^dead' <<<"$got")" = 1 ]; } || { echo "audit-docs.sh single file: exit $rc, got $got"; fail=1; }
# audit-docs.sh flags a subcommand and a flag the help text doesn't list, and passes the ones it does.
s=$(mktemp -d); mkdir "$s/docs"
printf '```sh\n$ jot list --json\njot sync --watch\n```\n' > "$s/docs/usage.md"
audit=$(bash skills/docs-honesty/audit-docs.sh "$s/docs" --no-links --tool jot --help-cmd "printf 'list --json'") || true
rm -rf "$s"
grep -q 'jot sync. isn.t in the help' <<<"$audit" && grep -q -- '--watch. isn.t in the help' <<<"$audit" && ! grep -q -- '--json' <<<"$audit" ||
  { echo "audit-docs.sh got the flag check wrong: $audit"; fail=1; }
# openssf-badge: the criteria table has every level's prerequisite, and add-spdx.sh adds then finds nothing to add.
awk -F'\t' '$1=="achieve_silver" && $2=="gold" && $3=="MUST" {found=1} END {exit !found}' skills/openssf-badge/criteria.tsv ||
  { echo "criteria.tsv lost achieve_silver"; fail=1; }
s=$(mktemp -d); here=$PWD
( cd "$s" && git init -q && printf '#!/bin/sh\necho hi\n' > a.sh && git add a.sh &&
  bash "$here/skills/openssf-badge/add-spdx.sh" "Test" MIT >/dev/null && sed -n 1p a.sh | grep -q '^#!' &&
  grep -q 'SPDX-License-Identifier: MIT' a.sh && bash "$here/skills/openssf-badge/add-spdx.sh" "Test" MIT --check ) ||
  { echo "add-spdx.sh didn't add headers cleanly"; fail=1; }
rm -rf "$s"
# add-spdx.sh can add lines to itself mid-run without breaking, and every file here outside the
# templates (which go into other people's repos) carries the lines.
s=$(mktemp -d)
( cd "$s" && git init -q && grep -v '^# \(Copyright\|SPDX\)' "$here/skills/openssf-badge/add-spdx.sh" > add-spdx.sh && git add add-spdx.sh &&
  bash add-spdx.sh "Test" MIT >/dev/null 2>&1 && grep -q 'SPDX-License-Identifier: MIT' add-spdx.sh ) || { echo "add-spdx.sh broke while adding lines to itself"; fail=1; }
rm -rf "$s"
bash skills/openssf-badge/add-spdx.sh "James Conway" MIT --check . ':!skills/*/templates/*' || { echo "files above need: bash skills/openssf-badge/add-spdx.sh \"James Conway\" MIT . ':!skills/*/templates/*'"; fail=1; }
python3 -c "import ast,sys; ast.parse(open('skills/openssf-badge/csp-headers.py').read())" || { echo "csp-headers.py doesn't parse"; fail=1; }
# agent-toolkit: a TypeScript repo gets the TypeScript language server, and --apply writes only vetted plugins.
s=$(mktemp -d); here=$PWD
( cd "$s" && git init -q && echo '{}' > package.json && echo 'x' > a.ts && git add -A &&
  bash "$here/skills/agent-toolkit/toolkit.sh" . --apply >/dev/null &&
  jq -e '.enabledPlugins["typescript-lsp@claude-plugins-official"] == true' .claude/settings.json >/dev/null ) ||
  { echo "toolkit.sh didn't set up a TypeScript repo"; fail=1; }
rm -rf "$s"
grep -v '^#' skills/agent-toolkit/vetted.tsv | awk -F'\t' 'NF != 5 {bad=1; print "vetted.tsv row has " NF " fields: " $1} END {exit bad}' || fail=1
# fill-templates.sh leaves no placeholder behind.
s=$(mktemp -d); bash skills/repo-setup/fill-templates.sh "$s" --project jot --repo jotco/jot --owner sam --contact "email c@jot.dev" >/dev/null ||
  { echo "fill-templates.sh left a placeholder"; fail=1; }
grep -qx 'To report a problem, email c@jot.dev. Only the maintainers read it.' "$s/CODE_OF_CONDUCT.md" ||
  { echo "fill-templates.sh garbled the contact line: $(grep 'report a problem' "$s/CODE_OF_CONDUCT.md")"; fail=1; }
# &, # and \ in a value stay literal, never sed syntax.
t=$(mktemp -d); bash skills/repo-setup/fill-templates.sh "$t" --project jot --repo jotco/jot --owner sam --contact 'email c@jot.dev or #help & \1#w /dev/null' >/dev/null
grep -qF 'email c@jot.dev or #help & \1#w /dev/null. Only' "$t/CODE_OF_CONDUCT.md" || { echo "fill-templates.sh mangled a contact with sed characters"; fail=1; }
rm -rf "$t"
rm -rf "$s"
# Every tool the Brewfile lists is on the PATH (brew "python@3" provides python3).
while read -r tool; do
  command -v "$tool" >/dev/null || { echo "Brewfile lists $tool, but it isn't installed"; fail=1; }
done < <(sed -nE 's/^brew "([a-z]+)(@3)?".*/\1\2/p' Brewfile | sed 's/^python@3$/python3/')
# next-version.sh: stdin commits, LAST_TAG arg
nv=skills/releases/next-version.sh
nvcase() { # want tag stdin
  local got; got=$(printf '%s\n' "$3" | bash $nv "$2" 2>/dev/null || true)
  [ "$got" = "$1" ] || { echo "next-version.sh $2 with '$3': want '$1', got '$got'"; fail=1; }
}
nvcase v0.1.3 v0.1.2 'fix: a'
nvcase v0.2.0 v0.1.2 'feat: b'
nvcase "breaking v1.0.0" v0.1.2 'feat!: c'
nvcase none v0.1.2 'docs: d'
nvcase githard--v0.2.0 githard--v0.1.0 'feat: e'
nvcase v0.1.3 v0.1.2 'perf(core): f'
nvcase v0.2.0 v0.1.2 $'fix: a\nfeat(x): b'
nvcase "breaking v1.0.0" v0.1.2 $'fix: a\n\nBREAKING CHANGE: gone'
nvcase "breaking v3.0.0" v2.4.1 'fix(api)!: x'
nvcase none v0.1.2 'this fix: is prose'
rc=0; printf 'fix: a\n' | bash $nv main >/dev/null 2>&1 || rc=$?; [ $rc = 2 ] || { echo "next-version.sh accepted a bad tag"; fail=1; }
[ -z "$(printf 'fix: a\n' | bash $nv v1.2 2>/dev/null || true)" ] || { echo "next-version.sh printed for a bad tag"; fail=1; }
nvnl() { # want tag text: stdin without a trailing newline
  local got; got=$(printf '%s' "$3" | bash $nv "$2" 2>/dev/null || true)
  [ "$got" = "$1" ] || { echo "next-version.sh no-newline '$3': want '$1', got '$got'"; fail=1; }
}
nvnl "breaking v2.0.0" v1.2.3 'feat!: x'
nvnl v1.2.4 v1.2.3 'fix: a'
nvcase "breaking v1.0.0" v0.1.2 'BREAKING CHANGE:'
nvcase "breaking v1.0.0" v0.1.2 'BREAKING CHANGE:text'
nvcase "breaking v1.0.0" v0.1.2 'BREAKING-CHANGE: x'
nvcase "breaking v1.0.0" v0.1.2 'Feat!: x'
nvcase v0.1.3 v0.1.2 'FIX: y'
nvcase "breaking v1.0.0" v0.1.2 $'fix: a\n* feat!: b'
nvcase "breaking v1.0.0" v0.1.2 $'fix: a\n- feat!: b'
nvcase v0.2.0 v0.1.2 $'* feat: b'
rc=0; printf 'fix: a\n' | bash $nv v01.2.3 >/dev/null 2>&1 || rc=$?; [ $rc = 2 ] || { echo "next-version.sh accepted a leading-zero tag"; fail=1; }
rc=0; got=$(set -o pipefail; (echo 'feat!: x'; seq 1 8000 | sed 's/^/fix: /') | bash "$nv" v1.2.3 2>/dev/null) || rc=$?
{ [ "$got" = "breaking v2.0.0" ] && [ $rc = 0 ]; } || { echo "next-version.sh on a long pipe: got '$got', exit $rc"; fail=1; }
# unanswered.sh against a stand-in gh that answers "api [--paginate] PATH --jq F" from fixture files.
ud=$(mktemp -d); mkdir "$ud/bin"
cat > "$ud/bin/gh" <<'GH'
#!/usr/bin/env bash
# "api [-X M] [--paginate [--slurp]] PATH" answers from <PATH>.json and "pr list" from pr_list.json,
# with any --jq applied. A fixture holding several arrays stands for several pages. Every call is logged.
# A fixture that isn't JSON is printed as it is, --silent prints nothing, and "release download"
# copies the files in release/ into the -D folder.
printf '%s\n' "$*" >> "$GH_FIXTURES/calls"
s=""; if [ "$1" = api ]; then shift; [ "$1" = -X ] && shift 2; [ "$1" = -i ] && shift; [ "$1" = --paginate ] && shift; [ "$1" = --slurp ] && { s=1; shift; }; key=$1; else key="$1 $2"; fi
f=$GH_FIXTURES/$(printf '%s' "$key" | tr -c 'A-Za-z0-9' _).json; [ -f "$f" ] || exit 1
q=.; quiet=""; d=""; while [ $# -gt 0 ]; do case $1 in --jq) q=$2 ;; --silent) quiet=1 ;; -D) d=$2 ;; esac; shift; done
[ -z "$d" ] || cp "$GH_FIXTURES"/release/* "$d"/
[ -z "$quiet" ] || exit 0
if ! jq -e . "$f" >/dev/null 2>&1; then cat "$f"
elif [ -n "$s" ]; then jq -s . "$f"; else jq -r "$q" "$f"; fi
GH
# curl answers from curl_<URL>.json, so the network is never touched. sleep returns at once.
cat > "$ud/bin/curl" <<'CURL'
#!/usr/bin/env bash
# With -w (a status-code check), the fixture holds the code, and no fixture means no answer.
w=""; for a; do url=$a; [ "$a" = -w ] && w=1; done
f=$GH_FIXTURES/curl_$(printf '%s' "$url" | tr -c 'A-Za-z0-9' _).json
if [ -f "$f" ]; then cat "$f"; else [ -z "$w" ] || printf 000; exit 7; fi
CURL
printf '#!/bin/sh\n:\n' > "$ud/bin/sleep"
chmod +x "$ud/bin/curl" "$ud/bin/sleep"
chmod +x "$ud/bin/gh"
fx() { printf '%s' "$2" > "$ud/$(printf '%s' "$1" | tr -c 'A-Za-z0-9' _).json"; }
fx 'repos/o/r/pulls?state=open&per_page=100' '[]'
fx 'repos/o/r' '{"full_name":"o/r"}'
fx 'repos/o/r/issues?state=open&per_page=100' '[
  {"number":5,"comments":0,"author_association":"NONE","user":{"login":"sam","type":"User"},"html_url":"u5"},
  {"number":6,"comments":0,"author_association":"OWNER","user":{"login":"me","type":"User"},"html_url":"u6"},
  {"number":7,"comments":0,"author_association":"NONE","user":{"login":"dependabot[bot]","type":"Bot"},"html_url":"u7"},
  {"number":8,"comments":0,"author_association":"NONE","user":{"login":"pat","type":"User"},"html_url":"u8","pull_request":{}}]'
got=$(GH_FIXTURES=$ud PATH="$ud/bin:$PATH" bash skills/contributors/unanswered.sh o/r 2>&1) && rc=0 || rc=$?
{ [ $rc = 1 ] && [ "$got" = "unanswered  issue #5 @sam  u5" ]; } ||
  { echo "unanswered.sh on a new outside issue with no comments: exit $rc, got '$got'"; fail=1; }
# the latest comment is read across every page: here it's on page two, and from outside
fx 'repos/o/r/issues?state=open&per_page=100' '[{"number":9,"comments":101,"author_association":"NONE","user":{"login":"sam","type":"User"},"html_url":"u9"}]'
fx 'repos/o/r/issues/9/comments?per_page=100' '[{"author_association":"OWNER","user":{"login":"me","type":"User"},"html_url":"c1"}]
  [{"author_association":"NONE","user":{"login":"sam","type":"User"},"html_url":"c2"},{"author_association":"NONE","user":{"login":"ci","type":"Bot"},"html_url":"c3"}]'
got=$(GH_FIXTURES=$ud PATH="$ud/bin:$PATH" bash skills/contributors/unanswered.sh o/r 2>&1) && rc=0 || rc=$?
{ [ $rc = 1 ] && [ "$got" = "unanswered  issue #9 @sam  c2" ]; } ||
  { echo "unanswered.sh on a reply past the first page: exit $rc, got '$got'"; fail=1; }
# an outside issue whose only comments are from bots is still waiting, and names its author
fx 'repos/o/r/issues?state=open&per_page=100' '[{"number":10,"comments":1,"author_association":"NONE","user":{"login":"sam","type":"User"},"html_url":"u10"},
  {"number":11,"comments":1,"author_association":"NONE","user":{"login":"bot2","type":"Bot"},"html_url":"u11"},
  {"number":12,"comments":1,"author_association":"NONE","user":{"login":"bot2","type":"Bot"},"html_url":"u12"}]'
fx 'repos/o/r/issues/10/comments?per_page=100' '[{"author_association":"NONE","user":{"login":"ci","type":"Bot"},"html_url":"c4"}]'
fx 'repos/o/r/issues/11/comments?per_page=100' '[{"author_association":"NONE","user":{"login":"ci","type":"Bot"},"html_url":"c5"}]'
fx 'repos/o/r/issues/12/comments?per_page=100' '[{"author_association":"NONE","user":{"login":"pat","type":"User"},"html_url":"c6"}]'
got=$(GH_FIXTURES=$ud PATH="$ud/bin:$PATH" bash skills/contributors/unanswered.sh o/r 2>&1) && rc=0 || rc=$?
{ [ $rc = 1 ] && [ "$got" = "unanswered  issue #10 @sam  u10
unanswered  issue #12 @pat  c6" ]; } ||
  { echo "unanswered.sh on issues with only bot comments, or bot-opened: exit $rc, got '$got'"; fail=1; }
A=$(printf 'a%.0s' {1..40})
stub() { GH_FIXTURES=$ud PATH="$ud/bin:$PATH" "$@"; }
# merge-when-green.sh refuses a fork PR: those are merged by hand after fork-pr-safety
H=$(printf 'e%.0s' {1..40})
fx 'repos/o/r/pulls/7' "{\"merged\":false,\"state\":\"open\",\"base\":{\"ref\":\"main\"},\"head\":{\"sha\":\"$H\",\"repo\":{\"full_name\":\"devon/r\"}}}"
fx 'repos/o/r/rules/branches/main' '[]'; fx rate_limit '{"resources":{"core":{"remaining":5000,"reset":0}}}'; fx 'pr merge' '{}'
fx "repos/o/r/commits/$H/check-runs?per_page=100" '{"check_runs":[{"name":"ci","status":"completed","conclusion":"success","details_url":"x/runs/1"}]}'
rc=0; stub bash $mwg o/r 7 --head "$H" --timeout-min 1 >/dev/null 2>&1 || rc=$?
[ $rc = 2 ] || { echo "merge-when-green.sh didn't refuse a fork PR: exit $rc"; fail=1; }
# approve-runs.sh --head approves only at the commit that was read, and refuses once the PR moves on
fx 'repos/o/r/pulls/9' "{\"head\":{\"sha\":\"$H\"}}"; fx "repos/o/r/actions/runs?status=action_required&head_sha=$H&per_page=100" '{"workflow_runs":[{"id":11}]}'
fx 'repos/o/r/actions/runs/11/approve' '{}'
: > "$ud/calls"; rc=0; stub bash skills/fork-pr-safety/approve-runs.sh o/r 9 --head "$A" >/dev/null 2>&1 || rc=$?
{ [ $rc = 2 ] && ! grep -q approve "$ud/calls"; } || { echo "approve-runs.sh approved runs after the head moved: exit $rc"; fail=1; }
: > "$ud/calls"; rc=0; stub bash skills/fork-pr-safety/approve-runs.sh o/r 9 --head "$H" >/dev/null 2>&1 || rc=$?
{ [ $rc = 0 ] && grep -qx 'api -X POST repos/o/r/actions/runs/11/approve' "$ud/calls"; } || { echo "approve-runs.sh --head didn't approve at the head: exit $rc"; fail=1; }
# approve-runs.sh --dry-run names the runs and approves none
: > "$ud/calls"; rc=0; got=$(stub bash skills/fork-pr-safety/approve-runs.sh o/r 9 --head "$H" --dry-run 2>&1) || rc=$?
{ [ $rc = 0 ] && grep -q 'would approve run 11' <<<"$got" && ! grep -q approve "$ud/calls"; } || { echo "approve-runs.sh --dry-run approved runs or didn't list them: exit $rc"; fail=1; }
# unanswered.sh says unknown and exits 2 when it can't read a PR's replies, the issue list, or an issue's comments
ua_case() { local want=$1 what=$2 rc=0 got; got=$(stub bash skills/contributors/unanswered.sh o/r --now 2026-11-18 2>&1) || rc=$?
  { [ $rc = 2 ] && [ "$got" = "$want" ]; } || { echo "unanswered.sh on $what: exit $rc, got '$got'"; fail=1; }; }
fx 'repos/o/r/issues?state=open&per_page=100' '[]'
fx 'repos/o/r/pulls?state=open&per_page=100' '[{"number":21,"author_association":"NONE","user":{"login":"sam","type":"User"},"updated_at":"2026-11-17T00:00:00Z","html_url":"p21"}]'
ua_case "unknown     #21 @sam  couldn't read replies  p21" "unreadable PR replies"
fx 'repos/o/r/pulls?state=open&per_page=100' '[]'
fx 'repos/o/r/issues?state=open&per_page=100' 'not json'
ua_case "unknown     couldn't list issues for o/r" "an issue list that isn't JSON"
fx 'repos/o/r/issues?state=open&per_page=100' '[{"number":13,"comments":2,"author_association":"NONE","user":{"login":"sam","type":"User"},"html_url":"u13"}]'
ua_case "unknown     #13  couldn't read comments" "unreadable issue comments"
# unanswered.sh counts quiet days from --now: 45 days back is 45, a second short of 44 is 43
fx 'repos/o/r/issues?state=open&per_page=100' '[]'; fx 'repos/o/r/pulls/20/reviews' '[]'
fx 'repos/o/r/issues/20/comments' '[{"author_association":"MEMBER"}]'
for d in 2026-10-04T00:00:00Z:45 2026-10-05T00:00:01Z:43; do
  fx 'repos/o/r/pulls?state=open&per_page=100' "[{\"number\":20,\"author_association\":\"NONE\",\"user\":{\"login\":\"sam\",\"type\":\"User\"},\"updated_at\":\"${d%:*}\",\"html_url\":\"p20\"}]"
  got=$(stub bash skills/contributors/unanswered.sh o/r --now 2026-11-18 2>&1) || true
  [ "$got" = "check-in    #20 @sam  quiet for ${d##*:} days  p20" ] || { echo "unanswered.sh day count from ${d%:*}: got '$got'"; fail=1; }
done
# traffic.sh lists the five most-visited pages, or says there are none
fx 'repos/o/r/traffic/views' '{"count":9,"uniques":3}'; fx 'repos/o/r/traffic/popular/referrers' '[]'
fx 'repos/o/r/traffic/popular/paths' "[$(for i in 1 2 3 4 5 6; do printf '{"path":"/p%s","count":%s,"uniques":1},' $i $i; done | sed 's/,$//')]"
got=$(stub bash skills/growth/traffic.sh o/r 2>&1 | grep '^page ')
[ "$got" = "page    /p1: 1 view from 1 person
$(for i in 2 3 4 5; do echo "page    /p$i: $i views from 1 person"; done)" ] || { echo "traffic.sh didn't list five pages: got $got"; fail=1; }
fx 'repos/o/r/traffic/popular/paths' '[]'
stub bash skills/growth/traffic.sh o/r 2>&1 | grep -qx 'pages    none yet' || { echo "traffic.sh didn't say there are no pages yet"; fail=1; }
# scorecard-check.sh --min sets the exit code from the overall score, against a stand-in curl
fx 'curl_https://api.securityscorecards.dev/projects/github.com/o/r' '{"score":7.3,"date":"2026-11-01","repo":{"commit":"abcdef1234"},"checks":[]}'
for c in ":0" "--min 7:0" "--min 7.5:1" "--min 10:1" "--min ten:2" "--min 11:2" "--min 10.5:2"; do
  read -ra a <<<"${c%:*}"; rc=0; stub bash skills/security-baseline/scorecard-check.sh o/r ${a[@]+"${a[@]}"} >/dev/null 2>&1 || rc=$?
  [ $rc = "${c##*:}" ] || { echo "scorecard-check.sh ${c%:*} on 7.3: exit $rc, wanted ${c##*:}"; fail=1; }
done
# issue-health.sh counts a writers-wanted issue toward the pool
fx 'graphql' '{"data":{"repository":{"owner":{"projectsV2":{"totalCount":0}}}}}'
fx 'issue list' '[{"number":3,"title":"Write the sync page","body":"Done when: it ships","milestone":{"title":"M1"},"issueType":{"name":"Task"},"assignees":[],"labels":[{"name":"writers wanted"}]}]'
stub bash skills/issues-and-roadmap/issue-health.sh o/r 1 2>&1 | grep -qx 'pool     1 ready to pick up, target 1' ||
  { echo "issue-health.sh didn't count a writers-wanted issue in the pool"; fail=1; }
# merge-when-green.sh, end to end against the stand-ins: each case is "PR flags:exit:what it prints".
B=$(printf 'b%.0s' {1..40}); fx rate_limit '{"resources":{"core":{"remaining":10,"reset":0}}}'
pr() { fx "repos/o/r/pulls/$1" "{\"merged\":$2,\"state\":\"$3\",\"base\":{\"ref\":\"main\"},\"head\":{\"sha\":\"$4\",\"repo\":{\"full_name\":\"o/r\"}}}"; }
runs() { fx "repos/o/r/commits/$1/check-runs?per_page=100" "{\"check_runs\":[{\"name\":\"ci\",\"status\":\"completed\",\"conclusion\":\"$2\",\"details_url\":\"$3\"}]}"; }
mwg_case() {
  local want_rc=$1 want=$2; shift 2; rc=0; got=$(stub bash $mwg o/r "$@" 2>&1) || rc=$?
  { [ $rc = "$want_rc" ] && grep -q -- "$want" <<<"$got"; } || { echo "merge-when-green.sh $*: exit $rc, wanted $want_rc and '$want', got: $got"; fail=1; }
}
pr 31 false open "$B"; runs "$B" success https://github.com/o/r/actions/runs/5
mwg_case 0 "green on bbbbbbb, merging" 31 --require ci --method squash
pr 32 true closed "$B"; mwg_case 0 "already merged" 32
pr 33 false closed "$B"; mwg_case 1 "closed without merging" 33
pr 34 false open "$B"; mwg_case 2 "head moved" 34 --head "$A"
C=$(printf 'c%.0s' {1..40}); pr 35 false open "$C"; runs "$C" failure https://github.com/o/r/actions/runs/6
fx 'run view' 'AssertionError: expected 3 to equal 4'; mwg_case 1 "real failure in: ci" 35
fx 'run view' 'curl: (22) The requested URL returned error: 503'; fx 'run rerun' '{}'
mwg_case 1 "still failing after 2 reruns: ci" 35
D=$(printf 'd%.0s' {1..40}); pr 36 false open "$D"; runs "$D" failure https://ci.example/runs/1
mwg_case 1 "not a GitHub Actions run" 36
# A failing check the ruleset doesn't require still stops the merge.
F=$(printf 'f%.0s' {1..40}); pr 38 false open "$F"; fx 'run view' 'total 88.81% of statements, minimum 90%'
fx "repos/o/r/commits/$F/check-runs?per_page=100" '{"check_runs":[{"name":"ci","status":"completed","conclusion":"success"},{"name":"coverage","status":"completed","conclusion":"failure","details_url":"https://github.com/o/r/actions/runs/8"}]}'
mwg_case 1 "real failure in: coverage" 38 --require ci
# Two checks with one name: either failing or unfinished stops it, in either order. 3.1 isn't 3.10.
G=$(printf '9%.0s' {1..40}); pr 39 false open "$G"; fx 'run view' 'AssertionError'
for c in 'failure success' 'success failure'; do
  read -r c1 c2 <<<"$c"; fx "repos/o/r/commits/$G/check-runs?per_page=100" "{\"check_runs\":[{\"name\":\"test\",\"status\":\"completed\",\"conclusion\":\"$c1\",\"details_url\":\"https://github.com/o/r/actions/runs/8\"},{\"name\":\"test\",\"status\":\"completed\",\"conclusion\":\"$c2\",\"details_url\":\"https://github.com/o/r/actions/runs/9\"}]}"
  mwg_case 1 "real failure in: test" 39
done
fx "repos/o/r/commits/$G/check-runs?per_page=100" '{"check_runs":[{"name":"test","status":"in_progress","conclusion":null},{"name":"test","status":"completed","conclusion":"success"}]}'
echo 0 > "$ud/tick"; rc=0; got=$(GH_FIXTURES=$ud PATH="$ud/clock:$ud/bin:$PATH" bash $mwg o/r 39 --timeout-min 1 2>&1) || rc=$?
{ [ $rc = 1 ] && grep -q 'still waiting on: test' <<<"$got"; } || { echo "merge-when-green.sh with a duplicate still running: exit $rc, got: $got"; fail=1; }
fx "repos/o/r/commits/$G/check-runs?per_page=100" '{"check_runs":[{"name":"3.1","status":"completed","conclusion":"failure","details_url":"https://github.com/o/r/actions/runs/8"},{"name":"3.10","status":"completed","conclusion":"success"}]}'
mwg_case 1 "real failure in: 3.1" 39
mwg_case 1 "timed out after 0 minutes" 31 --timeout-min 0
# A check left in_progress after its run finished is named once, with the job rerun, and never merged.
# date jumps 31 seconds a call here, so the one-minute timeout passes in a few loops.
E=$(printf 'e%.0s' {1..40}); pr 37 false open "$E"; fx 'repos/o/r/actions/runs/7' '{"status":"completed"}'
fx "repos/o/r/commits/$E/check-runs?per_page=100" '{"check_runs":[{"name":"ci","status":"in_progress","conclusion":null,"details_url":"https://github.com/o/r/actions/runs/7","id":777}]}'
mkdir -p "$ud/clock"; echo 0 > "$ud/tick"
printf '#!/bin/sh\n[ "$1" = +%%s ] || exec /bin/date "$@"\nn=$(cat "%s/tick"); echo $((n + 31)) > "%s/tick"; echo $((1000000 + n))\n' "$ud" "$ud" > "$ud/clock/date"; chmod +x "$ud/clock/date"
: > "$ud/calls"; rc=0; got=$(GH_FIXTURES=$ud PATH="$ud/clock:$ud/bin:$PATH" bash $mwg o/r 37 --require ci --timeout-min 1 2>&1) || rc=$?
{ [ $rc = 1 ] && [ "$(grep -c 'ci looks stuck' <<<"$got")" = 1 ] && grep -q 'gh run rerun --job 777 -R o/r' <<<"$got" &&
  grep -q 'timed out after 1 minute, still waiting on: ci' <<<"$got" && ! grep -q 'pr merge' "$ud/calls"; } ||
  { echo "merge-when-green.sh on a stuck check: exit $rc, got: $got"; fail=1; }
# Two jobs from one live run cost one probe a pass, not one each.
fx 'repos/o/r/actions/runs/7' '{"status":"in_progress"}'
fx "repos/o/r/commits/$E/check-runs?per_page=100" '{"check_runs":[{"name":"a","status":"in_progress","details_url":"https://github.com/o/r/actions/runs/7","id":1},{"name":"b","status":"in_progress","details_url":"https://github.com/o/r/actions/runs/7","id":2}]}'
echo 0 > "$ud/tick"; : > "$ud/calls"; GH_FIXTURES=$ud PATH="$ud/clock:$ud/bin:$PATH" bash $mwg o/r 37 --timeout-min 1 >/dev/null 2>&1 || true
[ "$(grep -c 'actions/runs/7' "$ud/calls")" = "$(grep -c 'check-runs' "$ud/calls")" ] ||
  { echo "merge-when-green.sh probed one run more than once a pass: $(grep -c 'actions/runs/7' "$ud/calls") probes, $(grep -c 'check-runs' "$ud/calls") passes"; fail=1; }
mwg_case 2 "couldn't read the PR" 99
mwg_case 2 "has no value" 31 --method
mwg_case 2 "unknown option" 31 --colour red
mwg_case 2 "--method must be squash, merge or rebase" 31 --method sqaush
mwg_case 2 "--timeout-min must be a whole number" 31 --timeout-min soon
mwg_case 2 "--timeout-min must be a whole number" 31 --timeout-min 08
# merge-queue.sh runs them in order and reports both lists.
rc=0; got=$(stub bash skills/merging/merge-queue.sh o/r 32 33 2>&1) || rc=$?
{ [ $rc = 1 ] && grep -q '^merged: #32$' <<<"$got" && grep -q '^not merged: #33$' <<<"$got"; } ||
  { echo "merge-queue.sh: exit $rc, got $got"; fail=1; }
rc=0; stub bash skills/merging/merge-queue.sh o/r >/dev/null 2>&1 || rc=$?; [ $rc = 2 ] || { echo "merge-queue.sh with no PRs: exit $rc"; fail=1; }
# merge-queue.sh hands --method and --timeout-min to every merge, and won't take a flag value as a PR.
: > "$ud/calls"; rc=0; stub bash skills/merging/merge-queue.sh o/r --method rebase --timeout-min 5 31 >/dev/null 2>&1 || rc=$?
{ [ $rc = 0 ] && grep -q '^pr merge 31 -R o/r --rebase' "$ud/calls"; } || { echo "merge-queue.sh --method rebase: exit $rc, calls: $(grep 'pr merge' "$ud/calls")"; fail=1; }
# ...and --timeout-min too: PR 37's check never finishes, and the fast clock makes one minute pass.
echo 0 > "$ud/tick"; got=$(GH_FIXTURES=$ud PATH="$ud/clock:$ud/bin:$PATH" bash skills/merging/merge-queue.sh o/r --timeout-min 1 37 2>&1) || true
grep -q 'timed out after 1 minute,' <<<"$got" || { echo "merge-queue.sh didn't pass --timeout-min on: $got"; fail=1; }
for c in "--method 31" "--timeout-min" "31 --colour" "abc"; do rc=0; read -ra a <<<"$c"; stub bash skills/merging/merge-queue.sh o/r "${a[@]}" >/dev/null 2>&1 || rc=$?
  [ $rc = 2 ] || { echo "merge-queue.sh $c: exit $rc, wanted 2"; fail=1; }; done

# ai-policy-check.sh prints the lines that mention AI, and never reads silence as permission.
fx 'repos/o/r/contents/CONTRIBUTING.md' $'# Contributing\nRun the tests.\nAI-generated code must be disclosed in the PR.'
got=$(stub bash skills/growth/ai-policy-check.sh o/r 2>&1)
[ "$got" = $'== CONTRIBUTING.md\n3:AI-generated code must be disclosed in the PR.' ] || { echo "ai-policy-check.sh: got '$got'"; fail=1; }
fx 'repos/o/r/contents/CONTRIBUTING.md' $'AI help is fine.\e]0;pwned\a'
stub bash skills/growth/ai-policy-check.sh o/r 2>&1 | grep -q $'\e' && { echo "ai-policy-check.sh printed a control character"; fail=1; }
fx 'repos/o/r/contents/CONTRIBUTING.md' 'Run the tests.'
stub bash skills/growth/ai-policy-check.sh o/r 2>&1 | grep -q '^no policy found' || { echo "ai-policy-check.sh didn't say no policy found"; fail=1; }
# A policy that lives only in AGENTS.md or .github/AGENTS.md still counts.
fx 'repos/o/r/contents/AGENTS.md' $'# Agents\nAI-written PRs are closed without review.'
fx 'repos/o/r/contents/.github/AGENTS.md' $'Run the tests.\nTell us when an LLM wrote the change.'
got=$(stub bash skills/growth/ai-policy-check.sh o/r 2>&1)
[ "$got" = $'== AGENTS.md\n2:AI-written PRs are closed without review.\n== .github/AGENTS.md\n2:Tell us when an LLM wrote the change.' ] ||
  { echo "ai-policy-check.sh with AGENTS.md: got '$got'"; fail=1; }
rc=0; stub bash skills/growth/ai-policy-check.sh o/none >/dev/null 2>&1 || rc=$?; [ $rc = 2 ] || { echo "ai-policy-check.sh on a missing repo: exit $rc"; fail=1; }

# badge-status.sh: all Met means nothing blocks silver; one unanswered MUST blocks it.
met=$(grep -v '^#' skills/openssf-badge/criteria.tsv | jq -R -s '[split("\n")[] | select(length > 0) | split("\t") | {key: "\(.[0])_status", value: "Met"}] | from_entries + {name: "notes", badge_level: "passing", tiered_percentage: 195}')
fx 'curl_https://www.bestpractices.dev/projects/7.json' "$met"
rc=0; got=$(stub bash skills/openssf-badge/badge-status.sh 7 2>&1) || rc=$?
{ [ $rc = 0 ] && grep -q '^target   silver$' <<<"$got" && grep -q 'nothing blocks silver' <<<"$got"; } || { echo "badge-status.sh with every criterion Met: exit $rc, got $got"; fail=1; }
must=$(awk -F'\t' '$2 == "silver" && $3 == "MUST" {print $1; exit}' skills/openssf-badge/criteria.tsv)
should=$(awk -F'\t' '$2 == "silver" && $3 == "SHOULD" {print $1; exit}' skills/openssf-badge/criteria.tsv)
fx 'curl_https://www.bestpractices.dev/projects/7.json' "$(jq --arg m "${must}_status" --arg s "${should}_status" 'del(.[$m]) | .[$s] = "Unmet"' <<<"$met")"
rc=0; got=$(stub bash skills/openssf-badge/badge-status.sh 7 silver 2>&1) || rc=$?
{ [ $rc = 1 ] && grep -q "^answer    silver   $must" <<<"$got" && grep -q "^should    silver   $should" <<<"$got"; } || { echo "badge-status.sh with $must unanswered: exit $rc, got $got"; fail=1; }
for c in "7 platinum" "8"; do rc=0; read -ra a <<<"$c"; stub bash skills/openssf-badge/badge-status.sh "${a[@]}" >/dev/null 2>&1 || rc=$?
  [ $rc = 2 ] || { echo "badge-status.sh $c: exit $rc, wanted 2"; fail=1; }; done

# check-headers.sh passes hardened headers and names each one a weak site misses.
fx 'curl_https://good.example' $'HTTP/2 301\r\nlocation: /\r\n\r\nHTTP/2 200\r\ncontent-security-policy: default-src \'self\'; script-src \'self\' \'wasm-unsafe-eval\'; frame-ancestors \'none\'\r\nstrict-transport-security: max-age=31536000\r\nx-content-type-options: nosniff\r\nreferrer-policy: strict-origin-when-cross-origin\r\n'
fx 'curl_https://weak.example' $'HTTP/2 200\r\ncontent-security-policy: script-src * \'unsafe-inline\'\r\nstrict-transport-security: max-age=600\r\n'
rc=0; got=$(stub bash skills/openssf-badge/check-headers.sh https://good.example 2>&1) || rc=$?
{ [ $rc = 0 ] && [ "$got" = "ok       every URL sends hardened headers" ]; } || { echo "check-headers.sh on a hardened site: exit $rc, got $got"; fail=1; }
rc=0; got=$(stub bash skills/openssf-badge/check-headers.sh https://weak.example 2>&1) || rc=$?
{ [ $rc = 1 ] && [ "$(grep -c '^missing' <<<"$got")" = 4 ] && grep -q '^note' <<<"$got"; } || { echo "check-headers.sh on a weak site: exit $rc, got $got"; fail=1; }
rc=0; stub bash skills/openssf-badge/check-headers.sh >/dev/null 2>&1 || rc=$?; [ $rc = 2 ] || { echo "check-headers.sh with no URL: exit $rc"; fail=1; }
rc=0; got=$(stub bash skills/openssf-badge/check-headers.sh https://silent.example 2>&1) || rc=$?
{ [ $rc = 2 ] && grep -q "^unknown  https://silent.example (no answer)$" <<<"$got" && ! grep -q "^ok" <<<"$got"; } || { echo "check-headers.sh on a silent site: exit $rc, got $got"; fail=1; }
rc=0; got=$(stub bash skills/openssf-badge/check-headers.sh https://weak.example https://silent.example 2>&1) || rc=$?
{ [ $rc = 1 ] && grep -q "^unknown" <<<"$got"; } || { echo "check-headers.sh with a weak and a silent site: exit $rc, got $got"; fail=1; }

# org-audit.sh: a set-up org passes, --skip turns a gap into skipped, and an empty one is flagged.
fx 'orgs/o' '{"name":"O","description":"d","blog":"https://o.example","email":"hi@o.example","is_verified":false,"two_factor_requirement_enabled":true,"web_commit_signoff_required":true,"default_repository_permission":"read"}'
fx 'repos/o/.github' '{"private":false}'; fx 'graphql' '{"data":{"organization":{"pinnedItems":{"totalCount":3}}}}'
for f in profile/README.md CONTRIBUTING.md SECURITY.md CODE_OF_CONDUCT.md .github/ISSUE_TEMPLATE; do fx "repos/o/.github/contents/$f" $'HTTP/2.0 200 OK\n\n{}'; done
fx 'user/memberships/orgs/o' '{"state":"active","role":"member"}'; fx 'orgs/o/members?role=admin&per_page=100' '[{"login":"a"},{"login":"b"}]'
fx 'orgs/o/actions/permissions' '{"sha_pinning_required":true}'
rc=0; got=$(stub bash skills/org-setup/org-audit.sh o --skip "verified domain" 2>&1) || rc=$?
{ [ $rc = 0 ] && grep -q '^skipped  verified domain$' <<<"$got" && grep -q '^ok       pinned repos (3)$' <<<"$got" &&
  grep -qx 'ok       SHA-pinned actions required' <<<"$got" && ! grep -q '^missing' <<<"$got"; } ||
  { echo "org-audit.sh on a set-up org: exit $rc, got $got"; fail=1; }
# The SHA-pinning check: false is missing (and skippable), no answer at all is unknown, never missing.
fx 'orgs/o/actions/permissions' '{"sha_pinning_required":false}'
rc=0; got=$(stub bash skills/org-setup/org-audit.sh o --skip "verified domain" 2>&1) || rc=$?
grep -qx 'missing  SHA-pinned actions required' <<<"$got" || { echo "org-audit.sh with sha_pinning_required false: got $got"; fail=1; }
rc=0; got=$(stub bash skills/org-setup/org-audit.sh o --skip "verified domain" --skip "SHA-pinned actions required" 2>&1) || rc=$?
{ [ $rc = 0 ] && grep -qx 'skipped  SHA-pinned actions required' <<<"$got"; } ||
  { echo "org-audit.sh --skip of SHA-pinned actions: exit $rc, got $got"; fail=1; }
rm "$ud/orgs_o_actions_permissions.json"
got=$(stub bash skills/org-setup/org-audit.sh o --skip "verified domain" 2>&1)
grep -qx 'unknown  SHA-pinned actions required (owner only)' <<<"$got" || { echo "org-audit.sh with no actions permissions answer: got $got"; fail=1; }
fx 'orgs/o/actions/permissions' '{"sha_pinning_required":true}'
fx 'orgs/e' '{"name":null,"default_repository_permission":"write"}'; fx 'graphql' '{}'
rc=0; got=$(stub bash skills/org-setup/org-audit.sh e 2>&1) || rc=$?
{ [ $rc = 1 ] && grep -q '^unknown  2FA required for members (owner only)$' <<<"$got" && grep -q "^missing  members get read access by default (it's write)$" <<<"$got" &&
  grep -q '^missing  public .github repo' <<<"$got" && grep -q '^unknown  pinned repos$' <<<"$got"; } || { echo "org-audit.sh on an empty org: exit $rc, got $got"; fail=1; }
for c in "none" "o --colour"; do rc=0; read -ra a <<<"$c"; stub bash skills/org-setup/org-audit.sh "${a[@]}" >/dev/null 2>&1 || rc=$?
  [ $rc = 2 ] || { echo "org-audit.sh $c: exit $rc, wanted 2"; fail=1; }; done
# org-audit.sh counts owners only when the caller is a member, since anyone else sees just the public ones.
fx 'graphql' '{"data":{"organization":{"pinnedItems":{"totalCount":3}}}}'
rc=0; got=$(stub bash skills/org-setup/org-audit.sh o 2>&1) || rc=$?
grep -qx 'ok       two or more owners' <<<"$got" || { echo "org-audit.sh with two owners: got $got"; fail=1; }
fx 'orgs/o/members?role=admin&per_page=100' '[{"login":"a"}]'
rc=0; got=$(stub bash skills/org-setup/org-audit.sh o --skip "verified domain" 2>&1) || rc=$?
{ [ $rc = 1 ] && grep -qx 'missing  two or more owners (1)' <<<"$got"; } || { echo "org-audit.sh with one owner: exit $rc, got $got"; fail=1; }
rc=0; got=$(stub bash skills/org-setup/org-audit.sh o --skip "verified domain" --skip "two or more owners" 2>&1) || rc=$?
{ [ $rc = 0 ] && grep -qx 'skipped  two or more owners (1)' <<<"$got"; } || { echo "org-audit.sh --skip by name: exit $rc, got $got"; fail=1; }
fx 'orgs/w' '{"name":"W","description":"d","blog":"https://w.example","email":"hi@w.example","is_verified":true,"two_factor_requirement_enabled":true,"web_commit_signoff_required":true,"default_repository_permission":"write"}'
fx 'user/memberships/orgs/w' '{"state":"active","role":"member"}'; fx 'orgs/w/members?role=admin&per_page=100' '[{"login":"a"},{"login":"b"}]'
rc=0; got=$(stub bash skills/org-setup/org-audit.sh w --skip "members get read access by default" 2>&1) || rc=$?
grep -qx 'skipped  members get read access by default (it'"'"'s write)' <<<"$got" || { echo "org-audit.sh --skip of the write default: got $got"; fail=1; }
for c in '[{"login":"a"}][{"login":"b"}]|ok       two or more owners' '[]|unknown  two or more owners (members only)'; do
  fx 'orgs/o/members?role=admin&per_page=100' "${c%%|*}"
  got=$(stub bash skills/org-setup/org-audit.sh o 2>&1) || true
  grep -qxF "${c#*|}" <<<"$got" || { echo "org-audit.sh with owners ${c%%|*}: wanted ${c#*|}, got $got"; fail=1; }
done
rm "$ud/user_memberships_orgs_o.json"
rc=0; got=$(stub bash skills/org-setup/org-audit.sh o --skip "verified domain" 2>&1) || rc=$?
{ [ $rc = 0 ] && grep -qx 'unknown  two or more owners (members only)' <<<"$got"; } || { echo "org-audit.sh trusted the owners a non-member sees: exit $rc, got $got"; fail=1; }
# A .github file that answers 404 is missing; one GitHub gives no answer for is unknown; neither is ok.
fx 'repos/o/.github/contents/SECURITY.md' $'HTTP/2.0 404 Not Found\n\n{"message":"Not Found"}'; fx 'repos/o/.github/contents/CONTRIBUTING.md' ''
rc=0; got=$(stub bash skills/org-setup/org-audit.sh o --skip "verified domain" 2>&1) || rc=$?
{ [ $rc = 1 ] && grep -qx 'missing  .github has SECURITY.md' <<<"$got" && grep -qx 'unknown  .github has CONTRIBUTING.md' <<<"$got" &&
  ! grep -qE '^ok +\.github has (SECURITY|CONTRIBUTING)' <<<"$got"; } || { echo "org-audit.sh with a 404 and a silent file: exit $rc, got $got"; fail=1; }

# The bootstrap scripts push to local bare repos standing in for github.com.
mkdir -p "$ud/remote/o"; git init -q --bare "$ud/remote/o/.github.git"; git init -q --bare "$ud/remote/o/new.git"
gitstub() { GIT_CONFIG_COUNT=3 GIT_CONFIG_KEY_0="url.$ud/remote/.insteadOf" GIT_CONFIG_VALUE_0=https://github.com/ \
  GIT_CONFIG_KEY_1=user.name GIT_CONFIG_VALUE_1=Test GIT_CONFIG_KEY_2=user.email GIT_CONFIG_VALUE_2=test@example.com stub "$@"; }
p=$(mktemp -d); mkdir "$p/profile"; echo '# O' > "$p/profile/README.md"; fx 'repo create' '{}'; fx 'pr create' 'https://github.com/o/.github/pull/1'
rm -f "$ud/repos_o__github.json"
got=$(gitstub bash skills/org-setup/bootstrap-dotgithub.sh o "$p" 2>&1)
{ grep -q '^created o/.github$' <<<"$got" && grep -q '^pushed to' <<<"$got" && git -C "$ud/remote/o/.github.git" show main:profile/README.md | grep -q '^# O$'; } ||
  { echo "bootstrap-dotgithub.sh didn't create and push: $got"; fail=1; }
git -C "$ud/remote/o/.github.git" symbolic-ref HEAD refs/heads/main; fx 'repos/o/.github' '{"private":false}'; echo more > "$p/SECURITY.md"
got=$(gitstub bash skills/org-setup/bootstrap-dotgithub.sh o "$p" 2>&1)
grep -q 'pull/1' <<<"$got" || { echo "bootstrap-dotgithub.sh didn't open a PR when main took no push: $got"; fail=1; }
rc=0; gitstub bash skills/org-setup/bootstrap-dotgithub.sh o "$ud/bin" >/dev/null 2>&1 || rc=$?; [ $rc = 2 ] || { echo "bootstrap-dotgithub.sh without a profile: exit $rc"; fail=1; }
l=$(mktemp -d); git -C "$l" init -q -b main; GIT_CONFIG_COUNT=2 GIT_CONFIG_KEY_0=user.name GIT_CONFIG_VALUE_0=T GIT_CONFIG_KEY_1=user.email GIT_CONFIG_VALUE_1=t@e.x git -C "$l" commit -q --allow-empty -m first
fx 'repos/o/new/branches' '[]'
got=$(gitstub bash skills/repo-setup/bootstrap-repo.sh o/new "$l" --private --description "a notes app" 2>&1)
{ grep -q '^created  o/new$' <<<"$got" && grep -q '^pushed   main' <<<"$got" && git -C "$ud/remote/o/new.git" rev-parse -q --verify main >/dev/null; } ||
  { echo "bootstrap-repo.sh didn't create and push: $got"; fail=1; }
fx 'repos/o/new' '{}'; fx 'repos/o/new/branches' '[{"name":"main"}]'
got=$(gitstub bash skills/repo-setup/bootstrap-repo.sh o/new "$l" 2>&1)
{ grep -q '^exists   o/new$' <<<"$got" && grep -q '^skipped' <<<"$got"; } || { echo "bootstrap-repo.sh pushed to a repo with commits: $got"; fail=1; }
for c in "--colour" ""; do rc=0; e=$(mktemp -d); git -C "$e" init -q; read -ra a <<<"$c"
  gitstub bash skills/repo-setup/bootstrap-repo.sh o/new "$([ -z "$c" ] && echo "$e" || echo "$l")" ${a[@]+"${a[@]}"} >/dev/null 2>&1 || rc=$?; rm -rf "$e"
  [ $rc = 2 ] || { echo "bootstrap-repo.sh ${c:-on a folder with no commits}: exit $rc"; fail=1; }; done
rm -rf "$p" "$l"

# save-point.sh drafts a section from what gh reports.
fx 'user' '{"login":"me"}'; fx 'pr list' '[{"number":3,"title":"feat: x","headRefName":"feat/x"}]'
fx 'run list' '[{"status":"in_progress","name":"ci","headBranch":"feat/x","databaseId":8}]'
fx 'issue list' '[{"number":4,"title":"Write docs"}]'; fx 'repos/o/r/pulls?state=open&per_page=100' '[]'
fx 'repos/o/r/issues?state=open&per_page=100' '[]'
got=$(stub bash skills/save-point/save-point.sh o/r 2>&1)
for line in '### o/r' '- Open PR #3: feat: x (`feat/x`)' '- Still running: ci on `feat/x` (run 8)' '- Assigned to me: #4 Write docs'; do
  grep -qxF -- "$line" <<<"$got" || { echo "save-point.sh didn't print: $line"; fail=1; }
done
rc=0; stub bash skills/save-point/save-point.sh >/dev/null 2>&1 || rc=$?; [ $rc = 2 ] || { echo "save-point.sh with no repo: exit $rc"; fail=1; }
# save-point.sh lists open bot PRs by account type: any bot, not only Dependabot. The pulls listing
# also holds the own human PR #3, and a human outside PR #7 that a maintainer has answered.
own='{"number":3,"title":"feat: x","user":{"login":"me","type":"User"},"author_association":"MEMBER","updated_at":"2099-01-01T00:00:00Z"}'
human='{"number":7,"title":"fix: a human PR","user":{"login":"someone","type":"User"},"author_association":"NONE","updated_at":"2099-01-01T00:00:00Z"}'
bot5='{"number":5,"title":"Bump the actions group with 4 updates","user":{"login":"dependabot[bot]","type":"Bot"},"author_association":"NONE","updated_at":"2099-01-01T00:00:00Z"}'
bot6='{"number":6,"title":"chore: sync labels","user":{"login":"github-actions[bot]","type":"Bot"},"author_association":"NONE","updated_at":"2099-01-01T00:00:00Z"}'
fx 'repos/o/r/pulls?state=open&per_page=100' "[$own,$bot5,$bot6,$human]"
fx 'repos/o/r/issues/7/comments' '[{"author_association":"MEMBER"}]'; fx 'repos/o/r/pulls/7/reviews' '[]'
got=$(stub bash skills/save-point/save-point.sh o/r 2>&1)
for line in '- Open PR #3: feat: x (`feat/x`)' '- Bot PR #5: Bump the actions group with 4 updates' '- Bot PR #6: chore: sync labels'; do
  grep -qxF -- "$line" <<<"$got" || { echo "save-point.sh didn't print: $line"; fail=1; }
done
[ "$(grep -c 'PR #3' <<<"$got")" = 1 ] && ! grep -q 'Bot PR #3' <<<"$got" || { echo "save-point.sh printed PR #3 other than once"; fail=1; }
grep -q 'PR #7' <<<"$got" && { echo "save-point.sh listed a human PR"; fail=1; }
[ "$(grep -c 'Bot PR #5' <<<"$got")" = 1 ] || { echo "save-point.sh printed a bot PR twice"; fail=1; }
# With no bot PR open, the own PR still prints once and no bot line appears.
fx 'repos/o/r/pulls?state=open&per_page=100' "[$own,$human]"
got=$(stub bash skills/save-point/save-point.sh o/r 2>&1)
{ [ "$(grep -c 'PR #3' <<<"$got")" = 1 ] && grep -qxF -- '- Open PR #3: feat: x (`feat/x`)' <<<"$got" && ! grep -q 'Bot PR' <<<"$got" && ! grep -q 'PR #7' <<<"$got"; } || { echo "save-point.sh with no bot PR: got '$got'"; fail=1; }
# A failed bot listing says so, and the own PR list still prints.
rm -f "$ud/repos_o_r_pulls_state_open_per_page_100.json"
got=$(stub bash skills/save-point/save-point.sh o/r 2>&1)
{ grep -qxF -- '- Open bot PRs: unknown' <<<"$got" && grep -qxF -- '- Open PR #3: feat: x (`feat/x`)' <<<"$got"; } || { echo "save-point.sh with a failed bot listing: got '$got'"; fail=1; }
fx 'repos/o/r/pulls?state=open&per_page=100' '[]'

# verify-release.sh checks sums, attestations, version and smoke test, and stops at a bad sum.
mkdir "$ud/release"; printf '#!/bin/sh\necho "jot 1.2.0"\n' > "$ud/release/jot"
(cd "$ud/release" && { command -v sha256sum >/dev/null && sha256sum jot || shasum -a 256 jot; } > checksums.txt)
fx 'release view' '{"assets":[{"name":"jot"},{"name":"checksums.txt"}]}'; fx 'release download' '{}'; fx 'attestation verify' '{}'
rc=0; got=$(stub bash skills/releases/verify-release.sh o/r v1.2.0 --pattern jot --version-cmd "sh {dir}/jot" --smoke "sh {dir}/jot" 2>&1) || rc=$?
{ [ $rc = 0 ] && [ "$(grep -c '^ok' <<<"$got")" = 4 ] && grep -q 'is ready to publish' <<<"$got"; } || { echo "verify-release.sh on a good release: exit $rc, got $got"; fail=1; }
# An attestation bundle on the release vouches for the assets; it isn't checked as one itself,
# but every asset is checked against it.
echo '{}' > "$ud/release/attestation.sigstore.json"; : > "$ud/calls"
fx 'release view' '{"assets":[{"name":"jot"},{"name":"checksums.txt"},{"name":"attestation.sigstore.json"}]}'
rc=0; got=$(stub bash skills/releases/verify-release.sh o/r v1.2.0 2>&1) || rc=$?
{ grep -q 'attestation verify .*/jot --bundle .*/attestation.sigstore.json' "$ud/calls" &&
  grep -q '^ok    every asset matches the attached attestation.sigstore.json$' <<<"$got"; } || { echo "verify-release.sh didn't check the bundle: $got"; fail=1; }
# The renamed bundle (attestation.intoto.jsonl, which Scorecard counts as provenance) gets the same treatment.
rm "$ud/release/attestation.sigstore.json"; echo '{}' > "$ud/release/attestation.intoto.jsonl"; : > "$ud/calls"
fx 'release view' '{"assets":[{"name":"jot"},{"name":"checksums.txt"},{"name":"attestation.intoto.jsonl"}]}'
rc=0; got=$(stub bash skills/releases/verify-release.sh o/r v1.2.0 2>&1) || rc=$?
{ [ $rc = 0 ] && grep -q 'attestation verify .*/jot --bundle .*/attestation.intoto.jsonl' "$ud/calls" &&
  grep -q '^ok    every asset matches the attached attestation.intoto.jsonl$' <<<"$got" &&
  ! grep -q 'attestation verify [^ ]*attestation.intoto.jsonl --repo' "$ud/calls"; } ||
  { echo "verify-release.sh didn't check the intoto bundle: exit $rc, got $got"; fail=1; }
rm "$ud/release/attestation.intoto.jsonl"
fx 'release view' '{"assets":[{"name":"jot"},{"name":"checksums.txt"}]}' 
{ [ $rc = 0 ] && grep -q 'attestation verify .*/jot ' "$ud/calls" && ! grep -q 'attestation verify [^ ]*sigstore.json --repo' "$ud/calls"; } ||
  { echo "verify-release.sh with a bundle asset: exit $rc, got $got"; fail=1; }
# A signature-looking file with nothing beside it to sign is an asset like any other.
echo '{}' > "$ud/release/jot.sig"; echo x > "$ud/release/installer.pem"; : > "$ud/calls"
stub bash skills/releases/verify-release.sh o/r v1.2.0 >/dev/null 2>&1 || true
{ grep -q 'attestation verify .*/installer.pem ' "$ud/calls" && ! grep -q 'attestation verify .*/jot.sig ' "$ud/calls"; } ||
  { echo "verify-release.sh exempted the wrong files: $(grep 'attestation verify' "$ud/calls")"; fail=1; }
rm -f "$ud/release/attestation.sigstore.json" "$ud/release/jot.sig" "$ud/release/installer.pem"
rc=0; got=$(stub bash skills/releases/verify-release.sh o/r v1.3.0 --version-cmd "sh {dir}/jot" 2>&1) || rc=$?
{ [ $rc = 1 ] && grep -q 'not 1.3.0' <<<"$got"; } || { echo "verify-release.sh missed a wrong version: exit $rc, got $got"; fail=1; }
# verify-release.sh also finds a lowercase sha256sums.txt.
mv "$ud/release/checksums.txt" "$ud/release/sha256sums.txt"; fx 'release view' '{"assets":[{"name":"jot"},{"name":"sha256sums.txt"}]}'
rc=0; got=$(stub bash skills/releases/verify-release.sh o/r v1.2.0 2>&1) || rc=$?
{ [ $rc = 0 ] && grep -q 'checksums match sha256sums.txt' <<<"$got"; } || { echo "verify-release.sh missed sha256sums.txt: exit $rc, got $got"; fail=1; }
mv "$ud/release/sha256sums.txt" "$ud/release/checksums.txt"; fx 'release view' '{"assets":[{"name":"jot"},{"name":"checksums.txt"}]}'
echo tampered >> "$ud/release/jot"
rc=0; got=$(stub bash skills/releases/verify-release.sh o/r v1.2.0 2>&1) || rc=$?
{ [ $rc = 1 ] && grep -q "checksum doesn't match" <<<"$got"; } || { echo "verify-release.sh missed a bad checksum: exit $rc, got $got"; fail=1; }
rm -f "$ud/release_view.json"; rc=0; stub bash skills/releases/verify-release.sh o/r v1.2.0 >/dev/null 2>&1 || rc=$?
[ $rc = 1 ] || { echo "verify-release.sh with no checksum file: exit $rc"; fail=1; }
# audit.sh reads the GitHub settings when it's given a repo.
fx 'repos/o/r' '{"full_name":"o/r","default_branch":"main","has_discussions":true,"web_commit_signoff_required":false,"security_and_analysis":{"secret_scanning":{"status":"enabled"},"secret_scanning_push_protection":{"status":"enabled"}}}'
fx 'repos/o/r/rules/branches/main' '[{"type":"pull_request"},{"type":"required_status_checks","parameters":{"strict_required_status_checks_policy":true}}]'
fx 'repos/o/r/private-vulnerability-reporting' '{"enabled":false}'; fx 'repos/o/r/vulnerability-alerts' '{}'
s=$(mktemp -d); cp -R skills/repo-setup/templates/. "$s"; touch "$s/README.md" "$s/LICENSE"
got=$(cd "$s" && GH_FIXTURES=$ud PATH="$ud/bin:$PATH" bash "$here/skills/repo-setup/audit.sh" o/r 2>&1) || true; rm -rf "$s"
for line in 'ok       main is PR-only' 'ok       required status checks' "missing  branches don't have to be up to date (strict policy is on)" \
  'missing  private vulnerability reporting' 'ok       Discussions' 'ok       Dependabot alerts' 'ok       secret scanning with push protection' \
  'missing  sign-off required on web commits'; do
  grep -qxF "$line" <<<"$got" || { echo "audit.sh o/r didn't print: $line"; fail=1; }
done
# audit-docs.sh calls a 404 dead, and a 403 or no answer unknown.
s=$(mktemp -d); printf 'See https://a.example/gone, https://b.example/login and https://c.example/slow.\nAlso https://d.example/ok.\n' > "$s/a.md"
fx 'curl_https://a.example/gone' 404; fx 'curl_https://b.example/login' 403; fx 'curl_https://d.example/ok' 200
rc=0; got=$(stub bash skills/docs-honesty/audit-docs.sh "$s" 2>&1) || rc=$?; rm -rf "$s"
{ [ $rc = 1 ] && grep -q '^dead .*a.example/gone (404)' <<<"$got" && grep -q '^unknown .*b.example/login (403' <<<"$got" &&
  grep -q '^unknown .*c.example/slow (no answer)' <<<"$got" && ! grep -q d.example <<<"$got"; } || { echo "audit-docs.sh link check: exit $rc, got $got"; fail=1; }
# GitHub answers 404 to a settings page when you're signed out, so that's unknown, not dead.
s=$(mktemp -d); echo 'Add it at https://github.com/o/r/settings/secrets/actions.' > "$s/a.md"; fx 'curl_https://github.com/o/r/settings/secrets/actions' 404
rc=0; got=$(stub bash skills/docs-honesty/audit-docs.sh "$s" 2>&1) || rc=$?; rm -rf "$s"
{ [ $rc = 0 ] && grep -q '^unknown .*o/r/settings/secrets/actions (404: needs a signed-in owner' <<<"$got"; } || { echo "audit-docs.sh on a settings URL: exit $rc, got $got"; fail=1; }
rc=0; stub bash skills/docs-honesty/audit-docs.sh "$ud/bin" >/dev/null 2>&1 || rc=$?; [ $rc = 2 ] || { echo "audit-docs.sh with no Markdown: exit $rc"; fail=1; }
# issue-health.sh names each gap, and says how far the pool is below target.
fx 'issue list' '[{"number":5,"title":"Fix sync","body":"It breaks.","milestone":null,"issueType":null,"assignees":[],"labels":[]}]'
rc=0; got=$(stub bash skills/issues-and-roadmap/issue-health.sh o/r 2>&1) || rc=$?
{ [ $rc = 1 ] && grep -qxF 'needs    #5 Fix sync  (no type, no milestone, no "Done when")' <<<"$got" &&
  grep -qx 'pool     0 ready to pick up, target 10: scope 10 more' <<<"$got"; } || { echo "issue-health.sh on a bare issue: exit $rc, got $got"; fail=1; }
# With a board, an issue needs a card on it with a Size. With no board, nobody is asked for one.
ok='"milestone":{"title":"M1"},"issueType":{"name":"Task"},"assignees":[],"labels":[],"body":"Done when: x"'
fx 'issue list' "[{\"number\":1,\"title\":\"Sized\",$ok},{\"number\":2,\"title\":\"Off the board\",$ok},{\"number\":3,\"title\":\"Unsized\",$ok}]"
fx 'graphql' '{"data":{"repository":{"owner":{"projectsV2":{"totalCount":1}},"issues":{"nodes":[{"number":1,"projectItems":{"nodes":[{"fieldValueByName":{"name":"S"}}]}}]}}}}
{"data":{"repository":{"owner":{"projectsV2":{"totalCount":1}},"issues":{"nodes":[{"number":2,"projectItems":{"nodes":[]}},{"number":3,"projectItems":{"nodes":[{"fieldValueByName":null}]}}]}}}}'
got=$(stub bash skills/issues-and-roadmap/issue-health.sh o/r 1 2>&1 | grep '^needs') || true
[ "$got" = 'needs    #2 Off the board  (not on the board)
needs    #3 Unsized  (no size)' ] || { echo "issue-health.sh board cards: got $got"; fail=1; }
fx 'graphql' '{"data":{"repository":{"owner":{"projectsV2":{"totalCount":0}},"issues":{"nodes":[{"number":2,"projectItems":{"nodes":[]}}]}}}}'
got=$(stub bash skills/issues-and-roadmap/issue-health.sh o/r 1 2>&1) || true
grep -q '^needs' <<<"$got" && { echo "issue-health.sh asked for cards with no board: got $got"; fail=1; }
rm "$ud/graphql.json"; rc=0; got=$(stub bash skills/issues-and-roadmap/issue-health.sh o/r 0 2>&1) || rc=$?
{ [ $rc = 2 ] && grep -q "^unknown  board cards (GitHub didn't answer" <<<"$got"; } || { echo "issue-health.sh when the board query fails: exit $rc, got $got"; fail=1; }
rm -f "$ud/issue_list.json"; rc=0; stub bash skills/issues-and-roadmap/issue-health.sh o/r >/dev/null 2>&1 || rc=$?
[ $rc = 2 ] || { echo "issue-health.sh when GitHub doesn't answer: exit $rc"; fail=1; }
# traffic.sh appends a dated total and a line per referrer to the snapshot file.
fx 'repos/o/r/traffic/popular/referrers' '[{"referrer":"news.example","count":4,"uniques":2}]'
stub bash skills/growth/traffic.sh o/r "$ud/snap.tsv" >/dev/null 2>&1
{ [ "$(wc -l < "$ud/snap.tsv" | tr -d ' ')" = 2 ] && grep -q $'\tnews.example\t4\t2$' "$ud/snap.tsv"; } || { echo "traffic.sh snapshot: $(cat "$ud/snap.tsv")"; fail=1; }
rm -f "$ud/repos_o_r_traffic_views.json"; rc=0; stub bash skills/growth/traffic.sh o/r >/dev/null 2>&1 || rc=$?
[ $rc = 2 ] || { echo "traffic.sh without push access: exit $rc"; fail=1; }
# traffic.sh compares today's totals with the last saved total: nothing on the first run, then "since DATE: ..."
fx 'repos/o/r/traffic/views' '{"count":24,"uniques":11}'; fx 'repos/o/r/traffic/popular/referrers' '[]'
fx 'repos/o/r/traffic/popular/paths' '[]'; rm -f "$ud/repos_o_r_traffic_clones.json"
: > "$ud/cmp.tsv"; first=$(stub bash skills/growth/traffic.sh o/r "$ud/cmp.tsv" 2>&1)
grep -q '^since ' <<<"$first" && { echo "traffic.sh compared on the first run: $first"; fail=1; }
awk -F'\t' 'END { exit !(NR == 1 && NF == 6 && $2 ~ /^\(total, stars / && $3 == 24 && $4 == 11) }' "$ud/cmp.tsv" ||
  { echo "traffic.sh first run wrote: $(cat "$ud/cmp.tsv")"; fail=1; }
d1=$(awk -F'\t' 'NR == 1 { print $1 }' "$ud/cmp.tsv")
fx 'repos/o/r/traffic/views' '{"count":30,"uniques":13}'
got=$(stub bash skills/growth/traffic.sh o/r "$ud/cmp.tsv" 2>&1 | grep '^since ' || true)
[ "$got" = "since $d1: 30 views from 13 people, was 24 from 11." ] || { echo "traffic.sh second run: got '$got', wanted since $d1"; fail=1; }
# An older file with several total lines and referrer lines compares only with its latest total line.
fx 'repos/o/r/traffic/views' '{"count":24,"uniques":11}'
printf '2026-11-01\t(total, stars 3)\t10\t2\t\t\n2026-11-10\t(total, stars 3)\t20\t5\t4\t2\n2026-11-10\tnews.example\t4\t2\n' > "$ud/cmp.tsv"
got=$(stub bash skills/growth/traffic.sh o/r "$ud/cmp.tsv" 2>&1 | grep '^since ' || true)
[ "$got" = 'since 2026-11-10: 24 views from 11 people, was 20 from 5.' ] || { echo "traffic.sh comparison with several totals: got '$got'"; fail=1; }
tail -1 "$ud/cmp.tsv" | awk -F'\t' '{ exit !(NF == 6 && $1 ~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/ && $2 ~ /^\(total, stars / && $3 == 24 && $4 == 11 && $5 == "" && $6 == "") }' ||
  { echo "traffic.sh appended total changed shape: $(tail -1 "$ud/cmp.tsv")"; fail=1; }
# traffic.sh shows clones in the same wording as views, says unknown when GitHub doesn't answer, and records them in the snapshot total
fx 'repos/o/r/traffic/views' '{"count":9,"uniques":3}'
fx 'repos/o/r/traffic/clones' '{"count":12,"uniques":9}'
got=$(stub bash skills/growth/traffic.sh o/r 2>&1 | grep '^clones ')
[ "$got" = 'clones   12 clones from 9 people in 14 days.' ] || { echo "traffic.sh clones line: got '$got'"; fail=1; }
fx 'repos/o/r/traffic/clones' '{"count":1,"uniques":1}'
stub bash skills/growth/traffic.sh o/r 2>&1 | grep -qx 'clones   1 clone from 1 person in 14 days.' || { echo "traffic.sh one clone wording"; fail=1; }
fx 'repos/o/r/traffic/clones' '{"count":12,"uniques":9}'
stub bash skills/growth/traffic.sh o/r "$ud/clones.tsv" >/dev/null 2>&1
grep -q $'\t(total, stars .*\t9\t3\t12\t9$' "$ud/clones.tsv" || { echo "traffic.sh snapshot clone columns: $(cat "$ud/clones.tsv")"; fail=1; }
rm -f "$ud/repos_o_r_traffic_clones.json"; got=$(stub bash skills/growth/traffic.sh o/r 2>&1)
{ grep -qx 'clones   unknown (no clone data)' <<<"$got" && grep -q '^views    ' <<<"$got"; } || { echo "traffic.sh with no clone data: got $got"; fail=1; }
# scorecard-check.sh sorts each check below 10 into fixable, needs others or not scored.
fx 'curl_https://api.securityscorecards.dev/projects/github.com/o/r' '{"score":6,"date":"2026-11-01","repo":{"commit":"abcdef1"},"checks":[{"name":"Pinned-Dependencies","score":5,"reason":"r1"},{"name":"Code-Review","score":0,"reason":"r2"},{"name":"Signed-Releases","score":-1,"reason":"r3"},{"name":"License","score":10,"reason":"r4"}]}'
got=$(stub bash skills/security-baseline/scorecard-check.sh o/r 2>&1)
[ "$got" = 'score    6/10, from commit abcdef1 on 2026-11-01
not scored   Signed-Releases: n/a. r3
needs others Code-Review: 0/10. r2
fixable      Pinned-Dependencies: 5/10. r1' ] || { echo "scorecard-check.sh check list: got $got"; fail=1; }
rc=0; stub bash skills/security-baseline/scorecard-check.sh o/none >/dev/null 2>&1 || rc=$?; [ $rc = 2 ] || { echo "scorecard-check.sh with no result: exit $rc"; fail=1; }
# Error paths answer "unknown" with exit 2, never a clean report.
for c in "--now" "--now 18-11-2026" "--now 2026-13-45"; do rc=0; read -ra a <<<"$c"; stub bash skills/contributors/unanswered.sh o/r "${a[@]}" >/dev/null 2>&1 || rc=$?
  [ $rc = 2 ] || { echo "unanswered.sh $c: exit $rc, wanted 2"; fail=1; }; done
rc=0; stub bash skills/contributors/unanswered.sh o/none >/dev/null 2>&1 || rc=$?; [ $rc = 2 ] || { echo "unanswered.sh on a repo that won't answer: exit $rc"; fail=1; }
fx 'repos/o/q/pulls/1' '{"base":{"ref":"main"},"head":{"sha":"x","repo":{"full_name":"o/q"}}}'
rc=0; got=$(stub bash $mwg o/q 1 2>&1) || rc=$?
{ [ $rc = 2 ] && grep -q "couldn't read the ruleset" <<<"$got"; } || { echo "merge-when-green.sh with no ruleset answer: exit $rc, got $got"; fail=1; }
# Dynamic analysis: every script, run with odd arguments, may refuse them but never hit a bash or jq
# runtime error. It runs in a scratch folder against the stand-ins, so nothing outside it changes.
long=$(printf 'x%.0s' {1..5000}); fz=$(mktemp -d)
for f in skills/*/*.sh; do
  for args in "" "''" "' '" "-" "--" "'*'" "o/r" "o/r ''" "o/r 1 --head" "o/r --now" "o/r --min" "o/r 1 --dry-run --head" "'o/r;id' '1;id'" "o/r -1" "$long"; do
    eval "set -- $args"
    err=$(cd "$fz" && GH_FIXTURES=$ud PATH="$ud/bin:$PATH" bash "$here/$f" "$@" 2>&1 >/dev/null </dev/null) || true
    grep -qiE 'unbound variable|syntax error|command not found|integer expression|bad substitution|ambiguous redirect|division by 0|jq: error' <<<"$err" &&
      { echo "$f ${args:0:40}: $(grep -iE 'unbound|syntax|not found|integer|substitution|redirect|division|jq: error' <<<"$err" | head -1)"; fail=1; }
  done
done
rm -rf "$fz"
rm -rf "$ud"
exit $fail
