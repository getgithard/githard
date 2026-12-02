#!/usr/bin/env bash
# Copyright 2026 James Conway
# SPDX-License-Identifier: MIT
# Find claims in docs that aren't true of the released version.
# Usage: bash audit-docs.sh DOCS_PATH [--tool NAME --help-cmd "CMD"] [--no-links]
#   Links: every http(s) URL in DOCS_PATH must answer below 400. A URL that doesn't answer at all,
#          or refuses automated checks (401, 403, 429), is "unknown", not dead.
#   Files: every relative Markdown link must point at a file or folder that exists, checked from the
#          linking file's folder, and a #anchor on a Markdown file must match one of its headings.
#          This needs no network, so it runs even with --no-links. Site-root links (/path) aren't checked.
#   Flags: with --tool and --help-cmd, each `NAME subcommand` and `--flag` in a code block must
#          appear in the help text CMD prints. Run CMD against the released build, not main.
# Prints one line per untrue claim as path:line. Exits 1 if it found any.
set -uo pipefail
docs=${1:?usage: bash audit-docs.sh DOCS_PATH [--tool NAME --help-cmd CMD] [--no-links]}
shift; tool=""; help_cmd=""; links=1
while [ $# -gt 0 ]; do
  case $1 in --tool) tool=$2; shift 2 ;; --help-cmd) help_cmd=$2; shift 2 ;; --no-links) links=0; shift ;; *) echo "unknown option $1"; exit 2 ;; esac
done
files=()
while IFS= read -r f; do [ -n "$f" ] && files+=("$f"); done < <(grep -rlE . "$docs" --include='*.md' --include='*.mdx' 2>/dev/null; [ -f "$docs" ] && echo "$docs")
[ ${#files[@]} -gt 0 ] || { echo "no Markdown found in $docs"; exit 2; }
status=0

if [ $links = 1 ]; then
  # Links in prose only: URLs inside code blocks and `inline code` are examples, not links.
  found=$(awk 'FNR==1{fence=0} /^```/{fence=!fence; next} !fence { gsub(/`[^`]*`/, ""); if (match($0, /https?:\/\/[^] )"'"'"'<>`]+/)) { line=$0
      while (match(line, /https?:\/\/[^] )"'"'"'<>`]+/)) { print FILENAME":"FNR":"substr(line, RSTART, RLENGTH); line=substr(line, RSTART+RLENGTH) } } }' "${files[@]}" | sed -E 's/[.,;:]+$//' | sort -t: -k3 -u |
  while IFS= read -r hit; do
    where=${hit%%:http*}; url=${hit#"$where":}
    code=$(curl -sIL --proto-redir =http,https -o /dev/null -w '%{http_code}' --max-time 10 "$url" 2>/dev/null)
    # The URLs come from docs anyone can edit, so redirects stay on http(s).
    # Some servers refuse HEAD; ask again with GET before calling a link dead.
    [ "$code" -ge 400 ] 2>/dev/null && code=$(curl -sL --proto-redir =http,https -o /dev/null -w '%{http_code}' --max-time 10 "$url" 2>/dev/null)
    # 401, 403 and 429 mean the site refused an automated check, not that the page is gone.
    case $code in
      (000) echo "unknown  $where  $url (no answer)" ;;
      (401|403|429) echo "unknown  $where  $url ($code: refused an automated check, so open it in a browser)" ;;
      ([45]??) echo "dead     $where  $url ($code)" ;;
    esac
  done)
  [ -n "$found" ] && echo "$found"
  grep -q '^dead' <<<"$found" && status=1
fi

# A Markdown file's heading anchors, as GitHub makes them: lowercase, spaces to -, other punctuation gone.
# shortcut: duplicate headings (GitHub's -1, -2) and non-ASCII letters aren't handled; add them if docs need them.
anchors() { awk '/^```/{f=!f; next} !f && /^#{1,6} /{sub(/^#+ +/, ""); sub(/ +#+ *$/, ""); print}' "$1" |
  tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9 _-]//g; s/ /-/g'; }

# Relative links in prose: [text](path) must point at something that exists, and a #anchor on a
# Markdown file must match one of its headings. Skip URLs, mailto: and site-root paths.
rel=$(awk 'FNR==1{fence=0} /^```/{fence=!fence; next} !fence { gsub(/`[^`]*`/, ""); line=$0
    while (match(line, /\]\([^) ]+/)) { print FILENAME":"FNR":"substr(line, RSTART+2, RLENGTH-2); line=substr(line, RSTART+RLENGTH) } }' "${files[@]}")
while IFS= read -r hit; do
  [ -n "$hit" ] || continue
  where=$(cut -d: -f1,2 <<<"$hit"); target=$(cut -d: -f3- <<<"$hit"); target=${target#<}; target=${target%>}
  case $target in ''|/*|[a-zA-Z]*:*|*'{{'*) continue ;; esac
  path=${target%%#*}; path=${path%%\?*}; file=$(dirname "${where%:*}")/$path
  [ -n "$path" ] || file=${where%:*}
  if [ ! -e "$file" ]; then echo "dead     $where  $target (no such file)"; status=1; continue; fi
  anchor=""; [[ $target == *'#'* ]] && anchor=${target#*#}
  if [ -n "$anchor" ] && [ -f "$file" ] && [[ $file == *.md || $file == *.mdx ]] && ! anchors "$file" | grep -qxF -- "$anchor"; then
    echo "dead     $where  $target (no such heading)"; status=1
  fi
done <<<"$rel"

if [ -n "$tool" ] && [ -n "$help_cmd" ]; then
  help=$(bash -c "$help_cmd" 2>&1) || { echo "unknown  --help-cmd failed: $help_cmd"; exit 2; }
  # Lines inside fenced code blocks that run the tool, with their file and line number.
  runs=$(awk -v t="$tool" 'FNR==1{fence=0} /^```/{fence=!fence; next}
    fence { line=$0; sub(/^[$>] */,"",line); if (index(line, t" ")==1) print FILENAME":"FNR":"line }' "${files[@]}")
  while IFS= read -r hit; do
    [ -n "$hit" ] || continue
    where=$(cut -d: -f1,2 <<<"$hit"); cmd=$(cut -d: -f3- <<<"$hit")
    sub=$(awk '{print $2}' <<<"$cmd")
    if [ -n "$sub" ] && [[ $sub != -* ]] && ! grep -qwF -- "$sub" <<<"$help"; then
      echo "untrue   $where  \`$tool $sub\` isn't in the help text"; status=1
    fi
    while IFS= read -r flag; do
      [ -n "$flag" ] || continue
      grep -qF -- "$flag" <<<"$help" || { echo "untrue   $where  \`$flag\` isn't in the help text"; status=1; }
    done < <(grep -oE -- '--[a-z][a-z0-9-]*' <<<"$cmd" | sort -u)
  done <<<"$runs"
fi
exit $status
