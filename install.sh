#!/bin/sh
# Installs the native binary of th-tool (Linux, macOS) from the GitHub releases of krm-demo/th-tool-native:
#   curl -fsSL https://raw.githubusercontent.com/krm-demo/th-tool-native/main/install.sh | sh
#   curl -fsSL .../install.sh | sh -s -- 21.37.1                 a given version
#   curl -fsSL .../install.sh | TH_TOOL_BIN=/usr/local/bin sh     another directory (default: ~/.local/bin)
# It downloads one archive, checks its SHA-256 and puts the binary "th-tool" into the directory. Nothing else is
# changed: if the directory is not in PATH yet, it tells what to add to your shell profile.
set -eu

REPO=${TH_TOOL_REPO:-https://github.com/krm-demo/th-tool-native}
VERSION=${1:-}
DIR=${TH_TOOL_BIN:-$HOME/.local/bin}

fail() { echo "th-tool install: $*" >&2; exit 1; }

case "$(uname -s)" in
  Linux)  os=linux ;;
  Darwin) os=macos ;;
  *) fail "no native binary for $(uname -s): on Windows use Scoop: https://github.com/krm-demo/scoop-native" ;;
esac
case "$(uname -m)" in
  x86_64|amd64)  arch=x64 ;;
  arm64|aarch64) arch=arm64 ;;
  *) fail "no native binary for the processor $(uname -m)" ;;
esac

if [ -z "$VERSION" ]; then
  # the latest release redirects to .../releases/tag/<version>
  VERSION=$(curl -fsSI "$REPO/releases/latest" | tr -d '\r' | sed -n 's|^[Ll]ocation: .*/tag/||p')
  [ -n "$VERSION" ] || fail "could not find the latest release of $REPO"
fi

name="th-tool-$VERSION-$os-$arch"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
echo "downloading $name.tar.gz"
curl -fsSL -o "$tmp/$name.tar.gz" "$REPO/releases/download/$VERSION/$name.tar.gz" \
  || fail "no $name.tar.gz in the release $VERSION"
curl -fsSL -o "$tmp/checksums.txt" "$REPO/releases/download/$VERSION/th-tool-$VERSION-checksums.txt" \
  || fail "no checksums in the release $VERSION"

expected=$(awk -v f="$name.tar.gz" '$2 == f {print $1}' "$tmp/checksums.txt")
if command -v sha256sum > /dev/null; then actual=$(sha256sum "$tmp/$name.tar.gz" | cut -d' ' -f1)
else actual=$(shasum -a 256 "$tmp/$name.tar.gz" | cut -d' ' -f1); fi
[ -n "$expected" ] && [ "$expected" = "$actual" ] || fail "the SHA-256 of $name.tar.gz does not match the release"

tar -xzf "$tmp/$name.tar.gz" -C "$tmp"
mkdir -p "$DIR"
install -m 755 "$tmp/$name/th-tool" "$DIR/th-tool"
echo "installed $DIR/th-tool"
"$DIR/th-tool" --version

case ":$PATH:" in
  *":$DIR:"*) ;;
  *) echo
     echo "$DIR is not in PATH yet. Add this line to your shell profile (~/.zshrc, ~/.bashrc) and open a new terminal:"
     echo "  export PATH=\"$DIR:\$PATH\"" ;;
esac
