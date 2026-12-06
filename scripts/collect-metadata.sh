#!/usr/bin/env bash
# Records what th-tool reaches by reflection, resources and proxies while it runs every example of its help, with
# the tracing agent of GraalVM, into
#   src/main/resources/META-INF/native-image/io.github.krm-demo/th-tool-agent/reachability-metadata.json
# Run it after a release of th-tool that uses a new library or a new part of one (a binary fails on an example with
# MissingReflectionRegistrationError, or with a NullPointerException where the JVM has none):
#   GRAALVM_HOME=/path/to/graalvm-25 scripts/collect-metadata.sh 21.37.1
# It clones krm-demo/core-utils at that tag into core-utils/ (ignored by git) and runs its cliExamplesTest there.
set -euo pipefail
: "${GRAALVM_HOME:?GRAALVM_HOME must point to GraalVM 25}"
VERSION=${1:?which release of th-tool? scripts/collect-metadata.sh <version>}
root=$(cd "$(dirname "$0")/.." && pwd)
out="$root/src/main/resources/META-INF/native-image/io.github.krm-demo/th-tool-agent/reachability-metadata.json"
cu="$root/core-utils"
runs="$cu/th-tool/build/native-image-agent"
if [ ! -d "$cu/.git" ]; then
  git clone -q https://github.com/krm-demo/core-utils.git "$cu"
fi
git -C "$cu" fetch -q --tags
git -C "$cu" checkout -q "$VERSION"
rm -rf "$runs"
# the launcher of installDist runs on JAVA_HOME with TH_TOOL_OPTS: one directory of metadata per run of th-tool
(
  cd "$cu"
  JAVA_HOME="$GRAALVM_HOME" \
  TH_TOOL_OPTS="-agentlib:native-image-agent=config-output-dir=$runs/run-{pid}-{datetime}" \
  ORG_GRADLE_PROJECT_version="$VERSION" \
    ./gradlew --no-watch-fs :th-tool:cliExamplesTest
)
python3 "$root/scripts/merge-metadata.py" "$runs"/*/reachability-metadata.json > "$out"
echo "$(ls "$runs" | wc -l | tr -d ' ') runs of th-tool $VERSION -> $out"
git -C "$root" diff --stat -- "$out"
