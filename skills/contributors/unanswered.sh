#!/usr/bin/env bash
# Copyright 2026 James Conway
# SPDX-License-Identifier: MIT
# List open PRs and issues from outside contributors that are owed something.
# Usage: bash unanswered.sh OWNER/REPO [--now YYYY-MM-DD]
#   unanswered  no comment or review from a maintainer yet (PRs), an outside issue with no
#               comments at all, or an outside comment with no maintainer reply after it
#               (issues: claims, questions)
#   check-in    no activity for 30+ days: a person should check in
#   decide      no activity for 60+ days: close it, or finish it with credit
# Bots and maintainers' own PRs are skipped. An empty or failed API answer
# means "unknown", never "nothing owed", so it exits 2 instead of 0.
set -uo pipefail
repo=${1:?usage: bash unanswered.sh OWNER/REPO}
epoch() { date -u -j -f %Y-%m-%dT%H:%M:%SZ "$1" +%s 2>/dev/null || date -u -d "$1" +%s; }
now=$(date -u +%s)
# midnight, spelled out: macOS date -j fills a missing time with the current one
if [ "${2:-}" = --now ]; then
  [[ ${3:-} =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] && now=$(epoch "${3}T00:00:00Z") || { echo "--now needs a date as YYYY-MM-DD"; exit 2; }
fi
maint='^(OWNER|MEMBER|COLLABORATOR)$'

read -r -d '' open_prs <<'JQ'
.[] | select(.user.type != "Bot" and (.author_association | test($maint) | not)) | [.number, .user.login, .updated_at, .html_url] | @tsv
JQ
prs=$(gh api --paginate "repos/$repo/pulls?state=open&per_page=100" | jq -r --arg maint "$maint" "$open_prs" 2>/dev/null) ||
  { echo "unknown  couldn't list PRs for $repo"; exit 2; }
# No open PRs is fine, but only if the repo answers; the issue check below still runs.
[ -z "$prs" ] && { gh api "repos/$repo" --jq .full_name >/dev/null 2>&1 || { echo "unknown  no answer for $repo"; exit 2; }; }

days_since() { local t; t=$(epoch "$1"); echo $(( (now - t) / 86400 )); }

status=0
while IFS=$'\t' read -r n who updated url; do
  [ -n "$n" ] || continue
  replies=$( { gh api --paginate "repos/$repo/issues/$n/comments" --jq '.[].author_association' &&
    gh api --paginate "repos/$repo/pulls/$n/reviews" --jq '.[].author_association'; } 2>/dev/null) ||
    { echo "unknown     #$n @$who  couldn't read replies  $url"; status=2; continue; }
  if ! grep -qE "$maint" <<<"$replies"; then echo "unanswered  #$n @$who  $url"; [ $status = 0 ] && status=1; fi
  d=$(days_since "$updated")
  if [ "$d" -ge 60 ]; then echo "decide      #$n @$who  quiet for $d days  $url"; [ $status = 0 ] && status=1
  elif [ "$d" -ge 30 ]; then echo "check-in    #$n @$who  quiet for $d days  $url"; [ $status = 0 ] && status=1; fi
done <<<"$prs"
# An outside issue nobody has commented on yet is owed a first reply.
read -r -d '' fresh_issues <<'JQ'
.[] | select(.pull_request == null and .comments == 0
  and .user.type != "Bot" and (.author_association | test($maint) | not)) | [.number, .user.login, .html_url] | @tsv
JQ
fresh=$(gh api --paginate "repos/$repo/issues?state=open&per_page=100" 2>/dev/null | jq -r --arg maint "$maint" "$fresh_issues" 2>/dev/null) ||
  { echo "unknown     couldn't list issues for $repo"; exit 2; }
while IFS=$'\t' read -r n who url; do
  [ -n "$n" ] || continue
  echo "unanswered  issue #$n @$who  $url"; [ $status = 0 ] && status=1
done <<<"$fresh"
# Issues whose latest comment is from outside, with no maintainer reply after it: a claim or a question nobody answered.
read -r -d '' commented_issues <<'JQ'
.[] | select(.pull_request == null and .comments > 0)
  | [.number, .user.type, .author_association, .user.login, .html_url] | @tsv
JQ
issues=$(gh api --paginate "repos/$repo/issues?state=open&per_page=100" 2>/dev/null | jq -r "$commented_issues" 2>/dev/null) ||
  { echo "unknown     couldn't list issues for $repo"; exit 2; }
read -r -d '' last_comment <<'JQ'
[.[][] | select(.user.type != "Bot")] | last | values | "\(.author_association) \(.user.login) \(.html_url)"
JQ
while IFS=$'\t' read -r n it ia iw iu <&3; do
  [ -n "$n" ] || continue
  # every page, so the latest comment on a long thread isn't lost past the first 100
  last=$(gh api --paginate --slurp "repos/$repo/issues/$n/comments?per_page=100" 2>/dev/null | jq -r "$last_comment") ||
    { echo "unknown     #$n  couldn't read comments"; status=2; continue; }
  # only bots have replied: the issue itself is the latest human post, unless a bot opened it
  if [ -z "$last" ]; then [ "$it" = Bot ] && continue; last="$ia $iw $iu"; fi
  read -r assoc who url <<<"$last"
  if ! grep -qE "$maint" <<<"$assoc"; then echo "unanswered  issue #$n @$who  $url"; [ $status = 0 ] && status=1; fi
done 3<<<"$issues"
exit $status
