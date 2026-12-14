#!/usr/bin/env bash
# Copyright 2026 James Conway
# SPDX-License-Identifier: MIT
# Find claims in docs that aren't true of the released version.
# Usage: bash audit-docs.sh DOCS_PATH [--tool NAME --help-cmd "CMD"] [--no-links]
#   Links: every http(s) URL in DOCS_PATH must answer below 400. A URL that doesn't answer at all,
#          or refuses automated checks (401, 403, 429), is "unknown", not dead. So is a 404 from a
#          github.com settings page, which GitHub hides from anyone signed out.
#   Files: every relative Markdown link, inline or reference-style, must point at a file or folder that exists,
#          checked from the linking file's folder, and a #anchor on a Markdown file must match one of its headings.
#          Files under a templates/ folder are skipped: their links are for the repo they're copied to.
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
while IFS= read -r f; do [ -n "$f" ] && files+=("$f"); done < <(if [ -f "$docs" ]; then echo "$docs"; else grep -rlE . "$docs" --include='*.md' --include='*.mdx' 2>/dev/null; fi)
[ ${#files[@]} -gt 0 ] || { echo "no Markdown found in $docs"; exit 2; }
status=0

if [ $links = 1 ]; then
  # Links in prose only: URLs inside code blocks and `inline code` are examples, not links.
  # A fence is ``` or ~~~, indented up to three spaces (inside a list item, say). Fields are tab-separated: a path can hold a colon.
  read -r -d '' url_prog <<'AWK'
FNR==1{fence=0} /^ ? ? ?(```|~~~)/{fence=!fence; next} !fence { gsub(/`[^`]*`/, ""); if (match($0, /https?:\/\/[^] )"'<>`]+/)) { line=$0
      while (match(line, /https?:\/\/[^] )"'<>`]+/)) { print FILENAME":"FNR"\t"substr(line, RSTART, RLENGTH); line=substr(line, RSTART+RLENGTH) } } }
AWK
  found=$(awk "$url_prog" "${files[@]}" | sed -E 's/[.,;:]+$//' | sort -t "$(printf '\t')" -k2 -u |
  while IFS=$'\t' read -r where url; do
    code=$(curl -sIL --proto-redir =http,https -o /dev/null -w '%{http_code}' --max-time 10 "$url" 2>/dev/null)
    # The URLs come from docs anyone can edit, so redirects stay on http(s).
    # Some servers refuse HEAD; ask again with GET before calling a link dead.
    [ "$code" -ge 400 ] 2>/dev/null && code=$(curl -sL --proto-redir =http,https -o /dev/null -w '%{http_code}' --max-time 10 "$url" 2>/dev/null)
    # 401, 403 and 429 mean the site refused an automated check, not that the page is gone.
    case $code in
      (000) echo "unknown  $where  $url (no answer)" ;;
      (401|403|429) echo "unknown  $where  $url ($code: refused an automated check, so open it in a browser)" ;;
      # GitHub hides a repo's or org's settings pages behind a 404 for anyone signed out.
      (404) [[ $url =~ ^https://github\.com/[^/]+/([^/]+/)?settings([/?#]|$) ]] &&
              echo "unknown  $where  $url (404: needs a signed-in owner, so open it in a browser)" ||
              echo "dead     $where  $url (404)" ;;
      ([45]??) echo "dead     $where  $url ($code)" ;;
    esac
  done)
  [ -n "$found" ] && echo "$found"
  grep -q '^dead' <<<"$found" && status=1
fi

# A Markdown file's heading anchors, as GitHub makes them: lowercase, spaces to -, other punctuation gone.
# A link in a heading counts as its text, an image and an HTML tag as nothing. Setext headings (a line with === or ---
# under it) count too, and so does any HTML name= or id= attribute, as written.
# shortcut: non-ASCII letters, [text][ref] links in headings, setext headings longer than one line
# and a ``` fence closed by ~~~ aren't handled; add them if docs need them.
anchors() {
  local prog
  read -r -d '' prog <<'AWK'

  function slug(h,  t, n) {
    sub(/^[ \t]+/, "", h); sub(/[ \t]+$/, "", h); sub(/[ \t]+#+$/, "", h); gsub(/!\[[^]]*\]\([^)]*\)/, "", h)
    while (match(h, /\[[^]]*\]\([^)]*\)/)) { t=substr(h, RSTART+1, RLENGTH-1); h=substr(h, 1, RSTART-1) substr(t, 1, index(t, "](")-1) substr(h, RSTART+RLENGTH) }
    gsub(/<[^>]*>/, "", h); h=tolower(h); gsub(/[^a-z0-9 _-]/, "", h); gsub(/ /, "-", h)
    if (h in seen) { n=0; do { n++; t=h "-" n } while (t in seen); h=t }
    seen[h]=1
    print h }
  /^ ? ? ?(```|~~~)/ { f=!f; prev=""; next }
  f { next }
  { line=$0; gsub(/`[^`]*`/, "", line)
    while (match(line, /<[a-zA-Z][^>]*[ \t](id|name)=["'][^"']+["']/)) { t=substr(line, RSTART, RLENGTH-1); line=substr(line, RSTART+RLENGTH)
      sub(/.*["']/, "", t); print t } }
  /^ ? ? ?##?#?#?#?#?[ \t]/ { h=$0; sub(/^ *#+/, "", h); slug(h); prev=""; next }
  /^ ? ? ?(=+|-+)[ \t]*$/ && prev ~ /[^ \t]/ { slug(prev); prev=""; next }
  { prev=$0 }
AWK
  awk "$prog" "$1"
}

# Relative links in prose: [text](path) must point at something that exists, and a #anchor on a
# Markdown file must match one of its headings. Skip URLs, mailto: and site-root paths.
# A target can be <in angle brackets> with spaces, or hold one level of (parentheses); %20 is a space.
# shortcut: nested parentheses and escapes other than %20 aren't read; add them if docs need them.
read -r -d '' rel_prog <<'AWK'
FNR==1{fence=0} /^ ? ? ?(```|~~~)/{fence=!fence; next} !fence { gsub(/`[^`]*`/, ""); line=$0
    if (match(line, /^ ? ? ?\[[^]]+\]:[ \t]*(<[^>]*>|[^ \t]+)/)) {
        target=substr(line, RSTART, RLENGTH)
        sub(/^ ? ? ?\[[^]]+\]:[ \t]*/, "", target)
        print FILENAME"\t"FNR"\t"target
    }
    while (match(line, /\]\((<[^>]*>|([^() \t]|\([^() \t]*\))+)/)) { print FILENAME"\t"FNR"\t"substr(line, RSTART+2, RLENGTH-2); line=substr(line, RSTART+RLENGTH) } }
AWK
rel=$(awk "$rel_prog" "${files[@]}")
while IFS=$'\t' read -r src n target; do
  [ -n "$target" ] || continue
  where=$src:$n; target=${target#<}; target=${target%>}
  case $target in ''|/*|[a-zA-Z]*:*|*'{{'*) continue ;; esac
  # A template's links point into the repo it gets copied to, not this one.
  [[ /$src == */templates/* ]] && continue
  path=${target%%#*}; path=${path%%\?*}; path=${path//%20/ }; file=$(dirname "$src")/$path
  [ -n "$path" ] || file=$src
  if [ ! -e "$file" ]; then echo "dead     $where  $target (no such file)"; status=1; continue; fi
  anchor=""; [[ $target == *'#'* ]] && anchor=${target#*#}
  # #L12 and #L12-L20 point at lines, not headings.
  [[ $anchor =~ ^L[0-9]+(-L[0-9]+)?$ ]] && continue
  if [ -n "$anchor" ] && [ -f "$file" ] && [[ $file == *.md || $file == *.mdx ]] && ! anchors "$file" | grep -xF -- "$anchor" >/dev/null; then
    echo "dead     $where  $target (no such heading)"; status=1
  fi
done <<<"$rel"

if [ -n "$tool" ] && [ -n "$help_cmd" ]; then
  help=$(bash -c "$help_cmd" 2>&1) || { echo "unknown  --help-cmd failed: $help_cmd"; exit 2; }
  # Lines inside fenced code blocks that run the tool, with their file and line number.
  read -r -d '' runs_prog <<'AWK'
FNR==1{fence=0} /^ ? ? ?(```|~~~)/{fence=!fence; next}
    fence { line=$0; sub(/^ *([$>] *)?/,"",line); if (index(line, t" ")==1) print FILENAME":"FNR"\t"line }
AWK
  runs=$(awk -v t="$tool" "$runs_prog" "${files[@]}")
  while IFS=$'\t' read -r where cmd; do
    [ -n "$cmd" ] || continue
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
