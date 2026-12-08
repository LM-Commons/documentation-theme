#!/usr/bin/env bash
set -euo pipefail

OWNER="lm-commons"
REPO="documentation-theme"
BRANCH="master"
SRC="theme"
DEST="docs"
# File written inside DEST recording which branch and commit the theme came from
VERSION_FILE=".theme-version"

# Files and folders inside DEST that "update" mode never touches
PRESERVE=("docs" "projectConfig.js" "blog" "introduction.md")

usage() {
  echo "Usage: $0 [-b|--branch <name>] [-i|--install | -u|--update] [-y|--yes] [--no-self-update]" >&2
  echo "       $0 [branch] [-i|--install | -u|--update] [-y|--yes] [--no-self-update]" >&2
  exit 2
}

# Kept to restart this script with the same arguments after it updates itself
ORIG_ARGS=("$@")

# -i/--install or -u/--update skips the prompt
MODE=""
# -y/--yes skips the confirmation before "install" overwrites a non-empty DEST
ASSUME_YES=false
SELF_UPDATE=true
POSITIONAL_BRANCH_SET=false
while [[ $# -gt 0 ]]; do
  case "$1" in
    -i|--install) MODE="install"; shift ;;
    -u|--update)  MODE="update"; shift ;;
    -y|--yes)     ASSUME_YES=true; shift ;;
    --no-self-update) SELF_UPDATE=false; shift ;;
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

# Resolve the branch to its current commit, then download that exact commit so the
# recorded hash always matches the files, even if the branch moves meanwhile
# A restart after a self-update reuses the commit the first run resolved
if [[ -n "${THEME_INSTALLER_COMMIT:-}" ]]; then
  COMMIT="$THEME_INSTALLER_COMMIT"
else
  COMMIT="$(curl -fsSL -H "Accept: application/vnd.github.sha" \
    "https://api.github.com/repos/${OWNER}/${REPO}/commits/${BRANCH}")" \
    || { echo "Could not resolve branch '${BRANCH}' of ${OWNER}/${REPO}." >&2; exit 1; }
fi
if [[ ! "$COMMIT" =~ ^[0-9a-f]{40}$ ]]; then
  echo "Unexpected commit id for branch '${BRANCH}': ${COMMIT}" >&2
  exit 1
fi

# Update this script to the version at COMMIT, so it always matches the theme it installs.
# Skipped when piped into bash (there is no file to replace) and after one restart.
SELF="${BASH_SOURCE[0]:-}"
if [[ "$SELF_UPDATE" == true && -z "${THEME_INSTALLER_RESTARTED:-}" && -n "$SELF" && -f "$SELF" ]]; then
  NEW_SELF="${SELF}.new.$$"
  if curl -fsSL "https://raw.githubusercontent.com/${OWNER}/${REPO}/${COMMIT}/install-theme.sh" -o "$NEW_SELF" \
      && [[ -s "$NEW_SELF" ]]; then
    if cmp -s "$NEW_SELF" "$SELF"; then
      rm -f -- "$NEW_SELF"
    else
      [[ -x "$SELF" ]] && chmod +x "$NEW_SELF"
      # bash reads a running script as it goes: replace the file (new inode), never overwrite it in place
      mv -f -- "$NEW_SELF" "$SELF"
      echo "Updated $(basename -- "$SELF") to ${COMMIT}, restarting..."
      export THEME_INSTALLER_RESTARTED=1 THEME_INSTALLER_COMMIT="$COMMIT"
      exec bash "$SELF" ${ORIG_ARGS[@]+"${ORIG_ARGS[@]}"}
    fi
  else
    rm -f -- "$NEW_SELF"
    echo "Warning: could not download the latest $(basename -- "$SELF"); continuing with this version." >&2
  fi
fi

# Work out whether DEST already has content
DEST_HAS_CONTENT=false
if [[ -d "$DEST" && -n "$(ls -A "$DEST")" ]]; then
  DEST_HAS_CONTENT=true
fi

# Set TTY to the terminal to read answers from, so prompts also work when piped in via stdin.
# Returns 1 when there is no terminal.
find_tty() {
  if [[ -t 0 ]]; then
    TTY=/dev/stdin
  elif { : < /dev/tty; } 2>/dev/null; then
    # /dev/tty can exist yet fail to open when there is no controlling terminal
    TTY=/dev/tty
  else
    return 1
  fi
}

if [[ "$DEST_HAS_CONTENT" == true && -z "$MODE" ]]; then
  if ! find_tty; then
    echo "'$DEST' already exists and there is no terminal to ask. Re-run with --install or --update." >&2
    exit 1
  fi

  echo "'$DEST' already exists."
  echo "  [I] Install - delete it and extract a fresh copy"
  echo "  [U] Update  - overwrite everything except: ${PRESERVE[*]/#/$DEST/}"
  echo "  [C] Cancel"
  read -r -p "Choice [i/u/C]: " reply < "$TTY"
  case "$reply" in
    [iI]|[iI][nN][sS][tT][aA][lL][lL]) MODE="install" ;;
    [uU]|[uU][pP][dD][aA][tT][eE])     MODE="update" ;;
    *) echo "Aborted. '$DEST' was left untouched."; exit 1 ;;
  esac
fi

# Nothing to overwrite: just a fresh install
[[ -z "$MODE" ]] && MODE="install"

# "install" deletes DEST: confirm first when it has content, unless --yes was given
if [[ "$MODE" == "install" && "$DEST_HAS_CONTENT" == true && "$ASSUME_YES" != true ]]; then
  if ! find_tty; then
    echo "'$DEST' is not empty and there is no terminal to confirm overwriting it. Re-run with --yes to overwrite it, or with --update." >&2
    exit 1
  fi

  echo "'$DEST' is not empty. Install deletes everything in it, including: ${PRESERVE[*]/#/$DEST/}"
  read -r -p "Overwrite '$DEST'? [y/N]: " reply < "$TTY"
  case "$reply" in
    [yY]|[yY][eE][sS]) ;;
    *) echo "Aborted. '$DEST' was left untouched."; exit 1 ;;
  esac
fi

# GitHub names the archive's top-level folder "<repo>-<commit>"
TOP="${REPO}-${COMMIT}"

# Download and extract into a staging folder first
STAGE="$(mktemp -d)"
trap 'rm -rf -- "$STAGE"' EXIT

curl -fsSL "https://github.com/${OWNER}/${REPO}/archive/${COMMIT}.tar.gz" \
  | tar -xz --strip-components=2 -C "$STAGE" "${TOP}/${SRC}"

if [[ "$MODE" == "install" ]]; then
  rm -rf -- "$DEST"
  mkdir -p "$DEST"
else
  mkdir -p "$DEST"
  # Drop the protected items from the staged copy so they can't overwrite yours
  for p in "${PRESERVE[@]}"; do
    rm -rf -- "${STAGE:?}/$p"
  done
fi

# Copy everything (including dotfiles) into DEST, overwriting existing files
cp -a "$STAGE"/. "$DEST"/

# Record where the files came from
cat > "${DEST}/${VERSION_FILE}" <<EOV
repository=${OWNER}/${REPO}
branch=${BRANCH}
commit=${COMMIT}
mode=${MODE}
date=$(date -u +%Y-%m-%dT%H:%M:%SZ)
EOV

echo "Done (${MODE}): ${OWNER}/${REPO}@${BRANCH} (${COMMIT}):${SRC}/ -> ${DEST}/"