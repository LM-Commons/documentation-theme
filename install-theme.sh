#!/usr/bin/env bash
set -euo pipefail

OWNER="lm-commons"
REPO="documentation-theme"
BRANCH="master"
SRC="theme"
DEST="docs"

# Folders inside DEST that "update" mode never touches
PRESERVE=("docs" "config")

usage() {
  echo "Usage: $0 [-b|--branch <name>] [-r|--replace | -u|--update]" >&2
  echo "       $0 [branch] [-r|--replace | -u|--update]" >&2
  exit 2
}

# -r/--replace or -u/--update skips the prompt
MODE=""
POSITIONAL_BRANCH_SET=false
while [[ $# -gt 0 ]]; do
  case "$1" in
    -r|--replace) MODE="replace"; shift ;;
    -u|--update)  MODE="update"; shift ;;
    -b|--branch)
      [[ $# -ge 2 && -n "$2" ]] || { echo "Missing value for $1" >&2; usage; }
      BRANCH="$2"; shift 2 ;;
    --branch=*)   BRANCH="${1#--branch=}"; shift ;;
    -*)           echo "Unknown option: $1" >&2; usage ;;
    *)
      # A bare argument is treated as the branch name (only one allowed)
      if [[ "$POSITIONAL_BRANCH_SET" == true ]]; then
        echo "Unexpected argument: $1" >&2; usage
      fi
      BRANCH="$1"; POSITIONAL_BRANCH_SET=true; shift ;;
  esac
done

# Work out whether DEST already has content
DEST_HAS_CONTENT=false
if [[ -d "$DEST" && -n "$(ls -A "$DEST")" ]]; then
  DEST_HAS_CONTENT=true
fi

if [[ "$DEST_HAS_CONTENT" == true && -z "$MODE" ]]; then
  # Read from the terminal so this also works when piped in via stdin
  if [[ -t 0 ]]; then
    TTY=/dev/stdin
  elif [[ -r /dev/tty ]]; then
    TTY=/dev/tty
  else
    echo "'$DEST' already exists and there is no terminal to ask. Re-run with --replace or --update." >&2
    exit 1
  fi

  echo "'$DEST' already exists."
  echo "  [R] Replace - delete it and extract a fresh copy"
  echo "  [U] Update  - overwrite everything except: ${PRESERVE[*]/#/$DEST/}"
  echo "  [C] Cancel"
  read -r -p "Choice [r/u/C]: " reply < "$TTY"
  case "$reply" in
    [rR]|[rR][eE][pP][lL][aA][cC][eE]) MODE="replace" ;;
    [uU]|[uU][pP][dD][aA][tT][eE])     MODE="update" ;;
    *) echo "Aborted. '$DEST' was left untouched."; exit 1 ;;
  esac
fi

# Nothing to replace or update: just a fresh extract
[[ -z "$MODE" ]] && MODE="replace"

# GitHub names the archive's top-level folder "<repo>-<branch>",
# with any "/" in the branch name replaced by "-"
TOP="${REPO}-${BRANCH//\//-}"

# Download and extract into a staging folder first
STAGE="$(mktemp -d)"
trap 'rm -rf -- "$STAGE"' EXIT

curl -fsSL "https://github.com/${OWNER}/${REPO}/archive/refs/heads/${BRANCH}.tar.gz" \
  | tar -xz --strip-components=2 -C "$STAGE" "${TOP}/${SRC}"

if [[ "$MODE" == "replace" ]]; then
  rm -rf -- "$DEST"
  mkdir -p "$DEST"
else
  mkdir -p "$DEST"
  # Drop the protected folders from the staged copy so they can't overwrite yours
  for p in "${PRESERVE[@]}"; do
    rm -rf -- "${STAGE:?}/$p"
  done
fi

# Copy everything (including dotfiles) into DEST, overwriting existing files
cp -a "$STAGE"/. "$DEST"/

echo "Done (${MODE}): ${OWNER}/${REPO}@${BRANCH}:${SRC}/ -> ${DEST}/"