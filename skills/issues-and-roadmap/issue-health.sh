#!/usr/bin/env bash
# Copyright 2026 James Conway
# SPDX-License-Identifier: MIT
# Check a repo's open issues for the metadata people need to pick one up.
# Usage: bash issue-health.sh OWNER/REPO [POOL_TARGET]
# One line per open issue that lacks a type, a milestone, or a "Done when" line, or, when the
# repo's owner has a project board, a card on one with a Size.
# Then the pool: open, unassigned issues labelled "good first issue", "help wanted" or "writers wanted"
# that say "Done when". Below POOL_TARGET (default 10) it says so and exits 1.
# If GitHub doesn't answer, it says "unknown" and exits 2 rather than reporting a clean repo.
set -uo pipefail
repo=${1:?usage: bash issue-health.sh OWNER/REPO [POOL_TARGET]}
target=${2:-10}
issues=$(gh issue list -R "$repo" --state open --limit 500 --json number,title,body,milestone,assignees,labels,issueType 2>/dev/null) ||
  { echo "unknown  couldn't list issues for $repo"; exit 2; }
# The jq and GraphQL programs live in heredocs: kcov counts each line of a multi-line quoted string
# as a statement that never runs, which made covered code look untested.

# Board cards for every open issue in one paginated query. An owner with no boards isn't asked for cards.
read -r -d '' q <<'GRAPHQL'
query($owner:String!,$name:String!,$endCursor:String){repository(owner:$owner,name:$name){
  owner{...on ProjectV2Owner{projectsV2(first:1){totalCount}}}
  issues(states:OPEN,first:100,after:$endCursor){pageInfo{hasNextPage endCursor}
    nodes{number projectItems(first:20){nodes{fieldValueByName(name:"Size"){...on ProjectV2ItemFieldSingleSelectValue{name}}}}}}}}
GRAPHQL
read -r -d '' gaps_on_board <<'JQ'
.data.repository
| if (.owner.projectsV2.totalCount // 0) == 0 then empty else .issues.nodes[]
  | if (.projectItems.nodes | length) == 0 then "\(.number)\tnot on the board"
    elif ([.projectItems.nodes[].fieldValueByName.name // empty] | length) == 0 then "\(.number)\tno size"
    else empty end end
JQ
board_unknown=0
if cards=$(gh api --paginate graphql -f owner="${repo%%/*}" -f name="${repo#*/}" -f query="$q" --jq "$gaps_on_board" 2>/dev/null); then
  cards=$(jq -Rn '[inputs | select(length > 0) | split("\t") | {(.[0]): .[1]}] | add // {}' <<<"$cards")
else
  echo "unknown  board cards (GitHub didn't answer: the token may need read:project, gh auth refresh -s read:project)"
  cards='{}'; board_unknown=1
fi

read -r -d '' needs <<'JQ'
.[] |
[ (if .issueType == null then "no type" else empty end),
  (if .milestone == null then "no milestone" else empty end),
  (if ((.body // "") | test("done when"; "i")) then empty else "no \"Done when\"" end),
  ($cards[.number | tostring] // empty) ] as $gaps
| select($gaps | length > 0)
| "needs    #\(.number) \(.title[0:60])  (\($gaps | join(", ")))"
JQ
read -r -d '' ready <<'JQ'
[.[] | select((.assignees | length) == 0)
| select(any(.labels[]; .name | IN("good first issue", "help wanted", "writers wanted")))
| select((.body // "") | test("done when"; "i"))] | length
JQ
status=0
lines=$(jq -r --argjson cards "$cards" "$needs" <<<"$issues")
[ -n "$lines" ] && { echo "$lines"; status=1; }

pool=$(jq "$ready" <<<"$issues")
if [ "$pool" -lt "$target" ]; then
  echo "pool     $pool ready to pick up, target $target: scope $((target - pool)) more"; status=1
else
  echo "pool     $pool ready to pick up, target $target"
fi
# Couldn't see the board and found nothing else: that's unknown, never a clean bill.
[ $status = 0 ] && [ $board_unknown = 1 ] && exit 2
exit $status
