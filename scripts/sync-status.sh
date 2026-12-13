#!/usr/bin/env bash
# Which version of th-tool each place serves, next to the newest one on Maven Central:
#   scripts/sync-status.sh                 # a table; exit 1 when a place is behind Maven Central
#   scripts/sync-status.sh --grace 3       # behind is fine while the newest jar is younger than 3 hours
# With $GITHUB_STEP_SUMMARY set, the table goes into the summary of the workflow run as well.
set -euo pipefail
GRACE_HOURS=0
[ "${1:-}" = --grace ] && GRACE_HOURS=$2

CENTRAL=https://repo1.maven.org/maven2/io/github/krm-demo/th-tool
RAW=https://raw.githubusercontent.com/krm-demo
PAGES=https://krm-demo.github.io/linux-native
get() { curl -fsSL --retry 3 "$@"; }
newest() { sort -V | tail -1; }

metadata=$(get "$CENTRAL/maven-metadata.xml")
central=$(sed -n 's|.*<version>\([0-9][0-9.]*\)</version>.*|\1|p' <<< "$metadata" | newest)

native=$(get https://api.github.com/repos/krm-demo/th-tool-native/releases/latest | jq -r .tag_name)
brew=$(get "$RAW/homebrew-native/main/Formula/th-tool.rb" | sed -n 's/^  version "\(.*\)"$/\1/p')
scoop=$(get "$RAW/scoop-native/main/bucket/th-tool.json" | jq -r .version)
apt() { get "$PAGES/apt/dists/stable/main/binary-$1/Packages" | sed -n 's/^Version: \(.*\)-1$/\1/p' | newest; }
# PyPI and npm: "not yet" until the first version beyond the npm placeholder 0.0.0 (it does not count as behind)
pypi=$(get https://pypi.org/pypi/th-tool/json 2>/dev/null | jq -r '.info.version // empty' || true)
npm=$(get https://registry.npmjs.org/th-tool/latest 2>/dev/null | jq -r '.version // empty' || true)
[ "$npm" = 0.0.0 ] && npm=
dnf() {
  local primary
  primary=$(get "$PAGES/rpm/repodata/repomd.xml" | sed -n 's|.*href="\(repodata/[^"]*-primary\.xml\.[a-z]*\)".*|\1|p')
  get "$PAGES/rpm/$primary" | case $primary in *.zst) zstd -dc ;; *.gz) gunzip -c ;; *.xz) xz -dc ;; esac | tr '<' '\n' | grep -x "arch>$1" -A3 | sed -n 's|^version .*ver="\([^"]*\)".*|\1|p' | newest
}

rows=(
  "Maven Central|io.github.krm-demo:th-tool|$central|$CENTRAL/$central/"
  "th-tool-native|latest GitHub release|$native|https://github.com/krm-demo/th-tool-native/releases/latest"
  "Homebrew|krm-demo/native/th-tool|$brew|https://github.com/krm-demo/homebrew-native/blob/main/Formula/th-tool.rb"
  "Scoop|krm-demo-native/th-tool|$scoop|https://github.com/krm-demo/scoop-native/blob/main/bucket/th-tool.json"
  "apt|amd64|$(apt amd64)|$PAGES/"
  "apt|arm64|$(apt arm64)|$PAGES/"
  "dnf / yum|x86_64|$(dnf x86_64)|$PAGES/"
  "dnf / yum|aarch64|$(dnf aarch64)|$PAGES/"
  "PyPI|th-tool|${pypi:-not yet}|https://pypi.org/project/th-tool/"
  "npm|th-tool|${npm:-not yet}|https://www.npmjs.com/package/th-tool"
)

behind=0
table="| Where | What | Version | |"$'\n'"|---|---|---|---|"
for row in "${rows[@]}"; do
  IFS='|' read -r where what version url <<< "$row"
  if [ "$version" = "$central" ]; then mark="✅"
  elif [ "$version" = "not yet" ]; then mark="(no release there yet)"
  else mark="❌ behind"; behind=$((behind + 1)); fi
  table+=$'\n'"| $where | $what | ${version:-none} $mark | $url |"
done
echo "$table"
[ -n "${GITHUB_STEP_SUMMARY:-}" ] && { echo "### th-tool on Maven Central and in the native channels"; echo; echo "$table"; } >> "$GITHUB_STEP_SUMMARY"

[ "$behind" -eq 0 ] && { echo "all in sync: th-tool $central"; exit 0; }
updated=$(sed -n 's|.*<lastUpdated>\([0-9]*\)</lastUpdated>.*|\1|p' <<< "$metadata")
age_hours=$(( ($(date -u +%s) - $(date -u -d "${updated:0:8} ${updated:8:2}:${updated:10:2}:${updated:12:2}" +%s 2>/dev/null \
  || date -u -j -f %Y%m%d%H%M%S "$updated" +%s)) / 3600 ))
if [ "$age_hours" -lt "$GRACE_HOURS" ]; then
  echo "$behind behind, but th-tool $central came to Maven Central $age_hours h ago (< $GRACE_HOURS h): the chain is still running"
  exit 0
fi
echo "$behind behind th-tool $central on Maven Central (there for $age_hours h)" >&2
exit 1
