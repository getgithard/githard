#!/usr/bin/env bash
# Copyright 2026 James Conway
# SPDX-License-Identifier: MIT
# Merge one PR once every check its branch's ruleset requires has passed on the PR's current head,
# and every other check that ran has passed too: an optional check that fails still stops the merge.
# Usage: bash merge-when-green.sh OWNER/REPO PR [--method squash|merge|rebase] [--timeout-min 60] [--require NAME]... [--head SHA]
#        bash merge-when-green.sh --classify < failed-job.log
# --require adds a check to the ruleset's required ones. --head refuses to merge any other head commit.
# Reruns failed jobs only when every failure looks like a download flake (a 5xx, a timeout, a reset),
# at most twice. Anything else is a real failure: it stops and says so.
# Exit: 0 merged, 1 real failure or timeout, 2 refused or GitHub didn't answer.

# Bash reads a script as it runs, so editing this file mid-run breaks the run. Run from a private copy.
if [ -z "${GITHARD_RUNNING_COPY:-}" ]; then
  copy=$(mktemp); cp "$0" "$copy"; GITHARD_RUNNING_COPY=$copy exec bash "$copy" "$@"
fi
[ "$GITHARD_RUNNING_COPY" != "$0" ] || trap 'rm -f "$0"' EXIT
set -uo pipefail
FLAKE='(HTTP|status|error)[^0-9]{0,12}5[0-9][0-9]|timed? ?out|ETIMEDOUT|ECONNRESET|connection reset|Could not resolve host|TLS handshake|unexpected EOF|Temporary failure in name resolution'
# --classify reads a failed job's log on stdin and prints flake or real. check.sh tests it.
if [ "${1:-}" = --classify ]; then grep -qiE "$FLAKE" && echo flake || echo real; exit 0; fi
repo=${1:?usage: bash merge-when-green.sh OWNER/REPO PR [--method squash] [--timeout-min 60]}
pr=${2:?usage: bash merge-when-green.sh OWNER/REPO PR [--method squash] [--timeout-min 60]}
shift 2
method=squash; timeout_min=60; extra=""; want_head=""
while [ $# -gt 0 ]; do
  [ $# -ge 2 ] || { echo "option $1 has no value"; exit 2; }
  case $1 in
    --method) method=$2 ;; --timeout-min) timeout_min=$2 ;; --head) want_head=$2 ;;
    --require) extra="$extra$2"$'\n' ;;
    *) echo "unknown option $1"; exit 2 ;;
  esac
  shift 2
done
case $method in squash|merge|rebase) ;; *) echo "--method must be squash, merge or rebase, not $method"; exit 2 ;; esac
case $timeout_min in 0) ;; ''|0*|*[!0-9]*) echo "--timeout-min must be a whole number of minutes, not $timeout_min"; exit 2 ;; esac

say() { echo "#$pr: $*"; }

# Wait out the API limit instead of reading empty answers as "done".
mind_the_limit() {
  local left reset
  read -r left reset < <(gh api rate_limit --jq '.resources.core | "\(.remaining) \(.reset)"' 2>/dev/null) || return 0
  if [ "${left:-0}" -lt 200 ]; then
    say "API limit low ($left left), waiting until $(date -r "$reset" +%H:%M 2>/dev/null || date -d "@$reset" +%H:%M)"
    sleep $(( reset - $(date +%s) + 5 ))
  fi
}

pull=$(gh api "repos/$repo/pulls/$pr" 2>/dev/null) || { say "unknown: couldn't read the PR"; exit 2; }
if [ "$(jq -r .head.repo.full_name <<<"$pull")" != "$repo" ]; then
  say "comes from a fork. Merge it by hand after review: scripts never touch a contributor's PR."; exit 2
fi
base=$(jq -r .base.ref <<<"$pull")
required=$(gh api "repos/$repo/rules/branches/$base" \
  --jq '[.[] | select(.type == "required_status_checks") | .parameters.required_status_checks[].context] | unique | .[]' 2>/dev/null) ||
  { say "unknown: couldn't read the ruleset for $base"; exit 2; }
required=$(printf '%s\n%s' "$required" "$extra" | sed '/^$/d' | sort -u)
[ -n "$required" ] || say "no required checks on $base, so it merges once nothing is failing"
reruns=0; stuck=""; waiting=""; deadline=$(( $(date +%s) + timeout_min * 60 ))

while [ "$(date +%s)" -lt "$deadline" ]; do
  mind_the_limit
  pull=$(gh api "repos/$repo/pulls/$pr" 2>/dev/null) || { sleep 30; continue; }   # empty answer: unknown, ask again
  case $(jq -r '.merged, .state' <<<"$pull" | paste -sd' ' -) in
    "true "*) say "already merged"; exit 0 ;;
    *closed) say "closed without merging"; exit 1 ;;
  esac
  head=$(jq -r .head.sha <<<"$pull")
  [ -z "$want_head" ] || [ "$head" = "$want_head" ] || { say "head moved to ${head:0:7}, not merging"; exit 2; }
  runs=$(gh api "repos/$repo/commits/$head/check-runs?per_page=100" \
    --jq '.check_runs[] | [.name, .status, (.conclusion // "-"), ([.details_url // "" | capture("/actions/runs/(?<id>[0-9]+)").id] | first // "-"), .id] | @tsv' 2>/dev/null) ||
    { sleep 30; continue; }
  pending=0; failed=""; failed_runs=""; waiting=""; done_runs=""; live_runs=""
  names=$(printf '%s\n%s' "$required" "$(cut -f1 <<<"$runs")" | sed '/^$/d' | sort -u)
  while read -r name; do
    [ -n "$name" ] || continue
    # Every run with this name counts: two workflows can each have a "build". Judge the worst one:
    # unfinished first, then failed. ENVIRON keeps the match a plain string (3.1 isn't 3.10).
    rows=$(N=$name awk -F'\t' '$1 == ENVIRON["N"]' <<<"$runs")
    row=$(awk -F'\t' 'NF && $2 != "completed"' <<<"$rows" | head -1)
    [ -n "$row" ] || row=$(awk -F'\t' 'NF && $3 != "success" && $3 != "skipped" && $3 != "neutral"' <<<"$rows" | head -1)
    [ -n "$row" ] || row=$(head -1 <<<"$rows")
    case $(cut -f2,3 <<<"$row" | tr '\t' ' ') in
      "completed success"|"completed skipped"|"completed neutral") ;;
      "completed "*) failed="$failed $name"; failed_runs="$failed_runs $(cut -f4 <<<"$row")" ;;
      *) pending=1; waiting="$waiting $name"
        # GitHub sometimes leaves a check in_progress after its run has finished. Say so once, with the fix.
        run=$(cut -f4 <<<"$row")
        # A matrix shares one run, so ask about each run once a pass, not once a job.
        if [ -n "$row" ] && [ -n "$run" ] && [ "$run" != - ] && [[ " $stuck " != *" $name "* ]]; then
          if [[ " $live_runs " != *" $run "* ]] && [[ " $done_runs " != *" $run "* ]]; then
            if [ "$(gh api "repos/$repo/actions/runs/$run" --jq .status 2>/dev/null)" = completed ]; then done_runs="$done_runs $run"; else live_runs="$live_runs $run"; fi
          fi
          [[ " $done_runs " == *" $run "* ]] && stuck="$stuck $name" &&
            say "$name looks stuck: its run finished, but the check still says $(cut -f2 <<<"$row"). Rerun that one job: gh run rerun --job $(cut -f5 <<<"$row") -R $repo"
        fi ;;
    esac
  done <<<"$names"

  if [ -z "$failed" ] && [ $pending = 0 ]; then
    say "green on ${head:0:7}, merging"
    gh pr merge "$pr" -R "$repo" --"$method" --match-head-commit "$head" && exit 0
    sleep 30; continue   # a push landed or GitHub was slow: look again
  fi
  if [ -n "$failed" ]; then
    for id in $(tr ' ' '\n' <<<"$failed_runs" | sort -u); do
      [ "$id" != - ] || { say "failed:$failed (not a GitHub Actions run, can't rerun)"; exit 1; }
      # shortcut: a log that shows a flake anywhere counts as a flake. Tighten FLAKE if real failures slip through.
      gh run view "$id" -R "$repo" --log-failed 2>/dev/null | grep -qiE "$FLAKE" ||
        { say "real failure in:$failed"; exit 1; }
    done
    [ $reruns -lt 2 ] || { say "still failing after 2 reruns:$failed"; exit 1; }
    reruns=$((reruns + 1)); say "download flake in:$failed, rerunning failed jobs ($reruns of 2)"
    for id in $(tr ' ' '\n' <<<"$failed_runs" | sort -u); do gh run rerun "$id" -R "$repo" --failed >/dev/null; done
  fi
  sleep 30
done
say "timed out after $timeout_min minute$([ "$timeout_min" = 1 ] || echo s)${waiting:+, still waiting on:$waiting}"; exit 1
