#!/usr/bin/env bash
# Copyright 2026 James Conway
# SPDX-License-Identifier: MIT
# Where a repo's visitors came from over the last 14 days, and the pages they read, to judge each channel on results.
# Usage: bash traffic.sh OWNER/REPO [SNAPSHOT_FILE]
# Needs push access (GitHub only shows traffic to people who can push). With SNAPSHOT_FILE, it
# also appends a dated total (with stars and clones) and a dated line per referrer, so a launch can be compared with the weeks around it,
# and prints how the totals compare with the last saved total.
set -uo pipefail
repo=${1:?usage: bash traffic.sh OWNER/REPO [SNAPSHOT_FILE]}
views=$(gh api "repos/$repo/traffic/views" 2>/dev/null) || { echo "unknown  no traffic data for $repo (push access needed)"; exit 2; }
clones=$(gh api "repos/$repo/traffic/clones" 2>/dev/null) || clones=''
refs=$(gh api "repos/$repo/traffic/popular/referrers" 2>/dev/null) || refs='[]'
stars=$(gh api "repos/$repo" --jq .stargazers_count 2>/dev/null)
# One wording for every line: "1 view from 1 person", "2 views from 2 people".
n='def n(c; one; many): "\(c) \(if c == 1 then one else many end)"; def seen: "\(n(.count; "view"; "views")) from \(n(.uniques; "person"; "people"))";'
jq -r --arg s "$stars" "$n"' "views    \(seen) in 14 days. Stars: \($s)."' <<<"$views"
if [ -n "$clones" ]; then
  jq -r "$n"' "clones   \(n(.count; "clone"; "clones")) from \(n(.uniques; "person"; "people")) in 14 days."' <<<"$clones"
else
  echo "clones   unknown (no clone data)"
fi
jq -r "$n"' if length == 0 then "referrers  none yet" else (.[] | "referrer \(.referrer): \(seen)") end' <<<"$refs"
pages=$(gh api "repos/$repo/traffic/popular/paths" 2>/dev/null) || pages='[]'
jq -r "$n"' if length == 0 then "pages    none yet" else (.[:5][] | "page    \(.path): \(seen)") end' <<<"$pages"
if [ -n "${2:-}" ]; then
  prev=$(awk -F'\t' '$2 ~ /^\(total/ { line = $0 } END { print line }' "$2" 2>/dev/null)
  IFS=$'\t' read -r pd _ pc pu _ <<<"$prev"
  if [[ $pc =~ ^[0-9]+$ && $pu =~ ^[0-9]+$ ]]; then
    jq -r --arg pd "$pd" --argjson pc "$pc" --argjson pu "$pu" "$n"' "since \($pd): \(seen), was \($pc) from \($pu)."' <<<"$views"
  fi
  d=$(date +%F)
  jq -r --arg d "$d" --arg s "$stars" --argjson c "${clones:-null}" '"\($d)\t(total, stars \($s))\t\(.count)\t\(.uniques)\t\(if $c then $c.count else "" end)\t\(if $c then $c.uniques else "" end)"' <<<"$views" >> "$2"
  jq -r --arg d "$(date +%F)" '.[] | "\($d)\t\(.referrer)\t\(.count)\t\(.uniques)"' <<<"$refs" >> "$2"
  echo "appended $(jq length <<<"$refs") referrers to $2"
fi
