#!/bin/sh
# Install what the fret-formalize skill needs, then link the skill into
# ~/.claude/skills. Safe to rerun: finished steps are skipped.
#
#   ~/src/fret          NASA FRET, cloned at a pinned commit and built
#   ~/src/.toolchains   private Node 20 (your default Node is not changed)
#
# These are the locations fretish.sh looks in by default.
# Needs: git, curl, tar, a C/C++ compiler, make, and Python 3.10-3.13.
set -eu

FRET_REPO=https://github.com/NASA-SW-VnV/fret.git
FRET_COMMIT=cf0f913cc15c41705e803593297e89cd6056b839   # v3.1.0 + 8 commits
NODE_VERSION=v20.19.6

SRC="$HOME/src"
TOOLCHAINS="$SRC/.toolchains"
SKILL_DIR=$(cd "$(dirname "$0")/.." && pwd -P)

die() { echo "ERROR: $*" >&2; exit 1; }

for tool in git curl tar make cc c++; do
  command -v "$tool" >/dev/null 2>&1 || die "$tool not found (macOS: xcode-select --install)"
done

case "$(uname -s)" in
  Darwin) os=darwin ;;
  Linux) os=linux ;;
  *) die "unsupported system: $(uname -s); see FRET's own Windows guide" ;;
esac
case "$(uname -m)" in
  arm64|aarch64) arch=arm64 ;;
  x86_64) arch=x64 ;;
  *) die "unsupported CPU: $(uname -m)" ;;
esac

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$TOOLCHAINS"

# --- Node 20 (FRET supports 16-20) ---
node_name="node-$NODE_VERSION-$os-$arch"
node_bin="$TOOLCHAINS/$node_name/bin"
if [ -x "$node_bin/node" ]; then
  echo "Node: already at $node_bin"
else
  echo "Node: downloading $node_name"
  base="https://nodejs.org/dist/$NODE_VERSION"
  curl -fsSL -o "$tmp/$node_name.tar.gz" "$base/$node_name.tar.gz"
  curl -fsSL -o "$tmp/SHASUMS256.txt" "$base/SHASUMS256.txt"
  want=$(awk -v f="$node_name.tar.gz" '$2 == f { print $1 }' "$tmp/SHASUMS256.txt")
  if command -v shasum >/dev/null 2>&1; then
    got=$(shasum -a 256 "$tmp/$node_name.tar.gz" | awk '{ print $1 }')
  else
    got=$(sha256sum "$tmp/$node_name.tar.gz" | awk '{ print $1 }')
  fi
  [ -n "$want" ] && [ "$want" = "$got" ] || die "Node checksum mismatch"
  tar xzf "$tmp/$node_name.tar.gz" -C "$TOOLCHAINS"
fi

# --- FRET ---
if [ ! -d "$SRC/fret" ]; then
  echo "FRET: cloning"
  git clone --quiet "$FRET_REPO" "$tmp/fret"
  git -C "$tmp/fret" checkout --quiet "$FRET_COMMIT"
  mv "$tmp/fret" "$SRC/fret"
else
  echo "FRET: using existing $SRC/fret (its version is left alone)"
fi

if [ -f "$SRC/fret/fret-electron/app/cli/fretCLI.main.js" ]; then
  echo "FRET: already built"
else
  # Python is only needed for the build, to compile native Node modules.
  python=
  for p in python3.12 python3.13 python3.11 python3.10 python3; do
    if command -v "$p" >/dev/null 2>&1 &&
       "$p" -c 'import sys; sys.exit(not (3,10) <= sys.version_info[:2] <= (3,13))'; then
      python=$(command -v "$p"); break
    fi
  done
  [ -n "$python" ] || die "Python 3.10-3.13 not found (macOS: brew install python@3.12)"
  mkdir "$tmp/bin" && ln -s "$python" "$tmp/bin/python3"

  log="$TOOLCHAINS/fret-install.log"
  echo "FRET: building, this takes a few minutes (log: $log)"
  (cd "$SRC/fret/fret-electron" &&
    PATH="$tmp/bin:$node_bin:$PATH" npm run fret-install) >"$log" 2>&1 ||
    { tail -20 "$log" >&2; die "FRET build failed; full log: $log"; }
fi

# --- Check ---
echo "Checking the FRET command line:"
"$SKILL_DIR/scripts/fretish.sh" 'the sw shall within 5 ticks satisfy x' ||
  die "FRET is installed but the check failed"

# --- Link the skill ---
link="$HOME/.claude/skills/fret-formalize"
if [ -e "$link" ] || [ -L "$link" ]; then
  if [ "$(cd "$link" 2>/dev/null && pwd -P)" = "$SKILL_DIR" ]; then
    echo "Skill: already installed at $link"
  else
    echo "Skill: $link already exists and is not this copy; left alone."
    echo "       To use this copy, move that one away and rerun."
  fi
else
  mkdir -p "$HOME/.claude/skills"
  ln -s "$SKILL_DIR" "$link"
  echo "Skill: linked $link -> $SKILL_DIR"
fi
echo "Done."
