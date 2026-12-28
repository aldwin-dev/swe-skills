#!/bin/sh
# Validate one FRETish sentence with the FRET CLI and print its formalizations.
#
# Usage:  fretish.sh 'the sw shall always satisfy x'
#         fretish.sh -l pt 'the sw shall always satisfy x'     (one logic only)
#
# Logics: ft-fin (future time, finite trace), ft-inf (future time, infinite
# trace), pt (past time, SMV syntax). Default: all three.
#
# Exit 0: the sentence parsed; formulas are on stdout.
# Exit 1: FRET rejected the sentence; the parser message is on stdout.
# Exit 2: FRET or a usable Node could not be found.
#
# Environment overrides:
#   FRET_HOME   path to fret/fret-electron   (default ~/src/fret/fret-electron)
#   FRET_NODE   directory holding node + npm (default: newest Node 20 under
#               ~/src/.toolchains, else whatever is on PATH)

FRET_HOME="${FRET_HOME:-$HOME/src/fret/fret-electron}"

if [ -z "$FRET_NODE" ]; then
  FRET_NODE=$(ls -d "$HOME"/src/.toolchains/node-v20*/bin 2>/dev/null | sort | tail -1)
fi
[ -n "$FRET_NODE" ] && PATH="$FRET_NODE:$PATH" && export PATH

if [ ! -f "$FRET_HOME/app/cli/fretCLI.main.js" ]; then
  echo "SETUP ERROR: FRET CLI not found under $FRET_HOME (set FRET_HOME, or build FRET with 'npm run fret-install')."
  exit 2
fi
if ! command -v npm >/dev/null 2>&1; then
  echo "SETUP ERROR: npm not found (set FRET_NODE to a Node 16-20 bin directory)."
  exit 2
fi
major=$(node -p 'process.versions.node.split(".")[0]' 2>/dev/null)
if [ -n "$major" ] && { [ "$major" -lt 16 ] || [ "$major" -gt 20 ]; }; then
  echo "WARNING: FRET supports Node 16-20; found Node $major. Results may be unreliable." >&2
fi

logics="ft-fin ft-inf pt"
if [ "$1" = "-l" ]; then
  logics="$2"
  shift 2
fi

if [ $# -ne 1 ] || [ -z "$1" ]; then
  echo "usage: fretish.sh [-l ft-fin|ft-inf|pt] '<FRETish sentence>'"
  exit 2
fi

errfile=$(mktemp)
trap 'rm -f "$errfile"' EXIT

echo "FRETish: $1"
for logic in $logics; do
  # stderr is kept aside: a rejection's parser message arrives there, but so do
  # harmless database-lock stack traces when the FRET desktop app is open, so
  # it is only shown when FRET fails.
  if [ "$logic" = "pt" ]; then
    out=$(npm run --prefix "$FRET_HOME" --silent start-cli -- formalize -l pt -lang smv "$1" 2>"$errfile")
  else
    out=$(npm run --prefix "$FRET_HOME" --silent start-cli -- formalize -l "$logic" "$1" 2>"$errfile")
  fi
  status=$?
  first=$(printf '%s\n' "$out" | sed -n '1p')
  if [ $status -ne 0 ] || [ -z "$first" ]; then
    msg=$(grep -m1 '^Error: ' "$errfile" | sed 's/^Error: //')
    [ -z "$msg" ] && msg=$(sed -n '1p' "$errfile")
    echo "REJECTED: ${msg:-FRET printed nothing (exit $status)}"
    exit 1
  fi
  echo "$logic: $first"
done
