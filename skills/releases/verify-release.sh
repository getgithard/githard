#!/usr/bin/env bash
# Copyright 2026 James Conway
# SPDX-License-Identifier: MIT
# Check a draft release before anyone publishes it.
# Usage: bash verify-release.sh OWNER/REPO TAG [--pattern GLOB] [--version-cmd "CMD"] [--smoke "CMD"]
#   Downloads every asset (or those matching --pattern), checks each against the checksum file
#   (SHA256SUMS, SHA256SUMS.txt, sha256sums.txt or a *checksums.txt), and checks each one's build
#   attestation came from OWNER/REPO, and against the attached attestation bundle (attestation.intoto.jsonl,
#   or attestation.sigstore.json on releases cut before the rename) if there is one. --version-cmd must print the tag's version (without the v);
#   --smoke must exit 0. In both, {dir} is the folder holding the downloaded assets.
# Exits 1 on the first check that fails, and prints what passed. It never publishes.
set -uo pipefail
repo=${1:?usage: bash verify-release.sh OWNER/REPO TAG [--version-cmd CMD] [--smoke CMD]}
tag=${2:?usage: bash verify-release.sh OWNER/REPO TAG [--version-cmd CMD] [--smoke CMD]}
shift 2; version_cmd=""; smoke=""; pattern=""
while [ $# -gt 0 ]; do
  case $1 in --pattern) pattern=$2; shift 2 ;; --version-cmd) version_cmd=$2; shift 2 ;; --smoke) smoke=$2; shift 2 ;; *) echo "unknown option $1"; exit 2 ;; esac
done
dir=$(mktemp -d); trap 'rm -rf "$dir"' EXIT
fail() { echo "FAIL  $*"; exit 1; }

names=$(gh release view "$tag" -R "$repo" --json assets --jq '.assets[].name')
sums=$(grep -iE '^sha256sums(\.txt)?$|checksums\.txt$' <<<"$names" | head -1)
[ -n "$sums" ] || fail "no SHA256SUMS, sha256sums.txt or *checksums.txt in $tag"
# The attestation bundle that releases.yml attaches, if this release has one. New releases call it
# attestation.intoto.jsonl so OpenSSF Scorecard counts it as provenance; releases already published
# carry attestation.sigstore.json, and both names stay valid here.
bundle=$(grep -xE 'attestation\.(intoto\.jsonl|sigstore\.json)' <<<"$names" | head -1)
gh release download "$tag" -R "$repo" -D "$dir" -p "$sums" -p "${pattern:-*}" ${bundle:+-p "$bundle"} || fail "couldn't download the assets of $tag"
# The checksum file and the release's attestation bundle vouch for the assets, and so does a
# signature next to the file it signs (jot.sig for jot). Anything else, whatever its name, is an
# asset and needs its own attestation.
proof() {
  local n=${1##*/}
  [ "$n" = "$sums" ] || [ "$n" = attestation.intoto.jsonl ] || [ "$n" = attestation.sigstore.json ] && return 0
  case $n in *.intoto.jsonl) [ -e "${1%.intoto.jsonl}" ] ;; *.sigstore.json) [ -e "${1%.sigstore.json}" ] ;;
    *.sig|*.asc|*.pem|*.minisig|*.sigstore) [ -e "${1%.*}" ] ;; *) return 1 ;; esac
}
assets=0; for f in "$dir"/*; do proof "$f" || assets=$((assets + 1)); done
[ $assets -gt 0 ] || fail "no assets matched${pattern:+ --pattern $pattern}, so there's nothing to check"
# --ignore-missing: with --pattern, only some of the listed files are here.
(cd "$dir" && { command -v sha256sum >/dev/null && sha256sum --ignore-missing -c "$sums" || shasum -a 256 --ignore-missing -c "$sums"; }) >/dev/null ||
  fail "a checksum doesn't match $sums"
echo "ok    checksums match $sums"
for f in "$dir"/*; do
  proof "$f" && continue
  gh attestation verify "$f" --repo "$repo" >/dev/null 2>&1 || fail "no valid build attestation from $repo for $(basename "$f")"
done
echo "ok    every asset has a build attestation from $repo"
# The bundle on the release is what offline verifiers use, so it has to match the assets too.
if [ -n "$bundle" ]; then
  for f in "$dir"/*; do
    proof "$f" && continue
    gh attestation verify "$f" --bundle "$dir/$bundle" --repo "$repo" >/dev/null 2>&1 || fail "$(basename "$f") doesn't match the attached $bundle"
  done
  echo "ok    every asset matches the attached $bundle"
fi
if [ -n "$version_cmd" ]; then
  out=$(bash -c "${version_cmd//\{dir\}/$dir}" 2>&1) || fail "--version-cmd failed: $out"
  grep -qF "${tag#v}" <<<"$out" || fail "--version-cmd printed \"$out\", not ${tag#v}"
  echo "ok    version prints ${tag#v}"
fi
if [ -n "$smoke" ]; then
  bash -c "${smoke//\{dir\}/$dir}" >/dev/null 2>&1 || fail "smoke test failed: $smoke"
  echo "ok    smoke test passed"
fi
echo "$tag is ready to publish: gh release edit $tag -R $repo --draft=false"
