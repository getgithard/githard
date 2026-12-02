#!/usr/bin/env bash
# Copyright 2026 James Conway
# SPDX-License-Identifier: MIT
# Merge several PRs one at a time, in the order given, each once it's green.
# Usage: bash merge-queue.sh OWNER/REPO [--method squash|merge|rebase] [--timeout-min N] PR [PR...]
# --method and --timeout-min go to every merge-when-green.sh call.
# One runner, never several in parallel: parallel pollers share one API limit and starve each other.
# A PR that fails or times out is reported and skipped. The queue carries on with the next one.
if [ -z "${GITHARD_RUNNING_COPY:-}" ]; then
  copy=$(mktemp); cp "$0" "$copy"; cp "$(dirname "$0")/merge-when-green.sh" "$copy.mwg"
  GITHARD_RUNNING_COPY=$copy GITHARD_MWG="$copy.mwg" exec bash "$copy" "$@"
fi
[ "$GITHARD_RUNNING_COPY" != "$0" ] || trap 'rm -f "$0" "$0.mwg"' EXIT
set -uo pipefail
usage="usage: bash merge-queue.sh OWNER/REPO [--method squash|merge|rebase] [--timeout-min N] PR [PR...]"
repo=${1:?$usage}; shift
opts=(); prs=()
while [ $# -gt 0 ]; do
  case $1 in
    --method|--timeout-min) [ -n "${2:-}" ] && [[ $2 != -* ]] || { echo "$1 needs a value"; exit 2; }; opts+=("$1" "$2"); shift 2 ;;
    *[!0-9]*|'') echo "not a PR number: $1"; exit 2 ;;
    *) prs+=("$1"); shift ;;
  esac
done
[ ${#prs[@]} -gt 0 ] || { echo "$usage"; exit 2; }
merged=(); left=()
for pr in "${prs[@]}"; do
  if GITHARD_RUNNING_COPY=1 bash "$GITHARD_MWG" "$repo" "$pr" ${opts[@]+"${opts[@]}"}; then merged+=("#$pr"); else left+=("#$pr"); fi
done
echo "merged: ${merged[*]:-none}"
echo "not merged: ${left[*]:-none}"
[ ${#left[@]} -eq 0 ]
