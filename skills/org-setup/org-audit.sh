#!/usr/bin/env bash
# Copyright 2026 James Conway
# SPDX-License-Identifier: MIT
# Audit a GitHub org against GitHard's org-setup checklist.
# Usage: bash org-audit.sh ORG [--skip "ITEM"]...
#   --skip marks an item as off on purpose (such as "verified domain" for an org with no domain):
#   it reports as skipped, never missing.
# Prints ok | missing | unknown per item. Settings only an owner can see come back unknown
# for anyone else, never ok, and so does the owner count for anyone outside the org.
# Exits 1 if anything is missing, 2 if GitHub didn't answer at all.
set -uo pipefail
org=${1:?usage: bash org-audit.sh ORG [--skip ITEM]...}; shift
skips=""
while [ $# -gt 0 ]; do case $1 in --skip) skips+="$2"$'\n'; shift 2 ;; *) echo "unknown option $1"; exit 2 ;; esac; done
missing=0
report() {
  local state=$1 name=${2%% (*}
  [ "$state" = missing ] && { grep -qxF "$2" <<<"$skips" || grep -qxF "$name" <<<"$skips"; } && state=skipped
  printf '%-8s %s\n' "$state" "$2"; [ "$state" = missing ] && missing=1; return 0
}
yes_no() { case $2 in true) report ok "$1" ;; false) report missing "$1" ;; *) report unknown "$1 (owner only)" ;; esac; }
has() { [ -n "$2" ] && [ "$2" != null ] && report ok "$1" || report missing "$1"; }
# The HTTP status line says whether a file is there; no answer at all leaves it empty.
http_code() { gh api -i "repos/$org/.github/contents/$1" 2>/dev/null | awk 'NR == 1 { print $2 }'; }

o=$(gh api "orgs/$org" 2>/dev/null) || { echo "unknown  couldn't read org $org"; exit 2; }
has "display name" "$(jq -r .name <<<"$o")"
has "description" "$(jq -r .description <<<"$o")"
has "website" "$(jq -r .blog <<<"$o")"
has "public email" "$(jq -r .email <<<"$o")"
yes_no "verified domain" "$(jq -r .is_verified <<<"$o")"
yes_no "2FA required for members" "$(jq -r .two_factor_requirement_enabled <<<"$o")"
yes_no "sign-off required on web commits" "$(jq -r .web_commit_signoff_required <<<"$o")"
case $(jq -r .default_repository_permission <<<"$o") in
  read|none) report ok "members get read access by default" ;;
  null) report unknown "default member permission (owner only)" ;;
  *) report missing "members get read access by default (it's $(jq -r .default_repository_permission <<<"$o"))" ;;
esac
yes_no "SHA-pinned actions required" "$(gh api "orgs/$org/actions/permissions" --jq .sha_pinning_required 2>/dev/null)"

if gh api "repos/$org/.github" --jq .private 2>/dev/null | grep -qx false; then
  report ok "public .github repo"
  for f in profile/README.md CONTRIBUTING.md SECURITY.md CODE_OF_CONDUCT.md; do
    case $(http_code "$f") in 200) report ok ".github has $f" ;; 404) report missing ".github has $f" ;; *) report unknown ".github has $f" ;; esac
  done
  tpl=$(http_code .github/ISSUE_TEMPLATE); [ "$tpl" = 404 ] && tpl=$(http_code ISSUE_TEMPLATE)
  case $tpl in 200) report ok ".github has default issue templates" ;; 404) report missing ".github has default issue templates" ;; *) report unknown ".github has default issue templates" ;; esac
else
  report missing "public .github repo (profile README and default community files)"
fi
# Only a member sees every owner. Anyone else sees the public ones, so their count could be short.
owners=""
[ "$(gh api "user/memberships/orgs/$org" --jq .state 2>/dev/null)" = active ] &&
  owners=$(gh api --paginate "orgs/$org/members?role=admin&per_page=100" --jq length 2>/dev/null | awk '{ n += $1 } END { if (NR) print n }')
case $owners in ''|0) report unknown "two or more owners (members only)" ;; 1) report missing "two or more owners (1)" ;; *) report ok "two or more owners" ;; esac
pins=$(gh api graphql -f query="{organization(login:\"$org\"){pinnedItems{totalCount}}}" --jq .data.organization.pinnedItems.totalCount 2>/dev/null)
case $pins in ''|null) report unknown "pinned repos" ;; 0) report missing "pinned repos" ;; *) report ok "pinned repos ($pins)" ;; esac
exit $missing
