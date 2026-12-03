#!/usr/bin/env bash
set -euo pipefail

MODE="safe"
while [ "$#" -gt 0 ]; do
  case "$1" in
    --force)
      if [ "$MODE" = "append" ]; then
        echo "Error: --force and --append cannot be used together." >&2
        exit 1
      fi
      MODE="force"
      ;;
    --append)
      if [ "$MODE" = "force" ]; then
        echo "Error: --force and --append cannot be used together." >&2
        exit 1
      fi
      MODE="append"
      ;;
    -h|--help)
      cat <<'EOF'
Usage: ./install.sh [--force | --append]

Installs g4-review to ~/.local/bin/g4-review, GEMINI.md to ~/.gemini/GEMINI.md,
and optional on-demand skills (e.g. ux-motion-polish) to ~/.gemini/config/skills/.

Options:
  (default)  Safe mode: backs up existing ~/.gemini/GEMINI.md and writes a
             reference copy (~/.gemini/GEMINI.md.gemini4-trio) without overwriting.
  --force    Backs up existing ~/.gemini/GEMINI.md and overwrites it.
  --append   Backs up existing ~/.gemini/GEMINI.md and appends new rules.
EOF
      exit 0
      ;;
    *)
      echo "Error: unknown option: $1" >&2
      exit 1
      ;;
  esac
  shift
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_GEMINI="$SCRIPT_DIR/GEMINI.md"
SRC_REVIEW="$SCRIPT_DIR/g4-review"

if [ ! -f "$SRC_GEMINI" ] || [ ! -f "$SRC_REVIEW" ]; then
  echo "Error: GEMINI.md or g4-review missing in $SCRIPT_DIR" >&2
  exit 1
fi

GEMINI_DIR="$HOME/.gemini"
BIN_DIR="$HOME/.local/bin"
TARGET_GEMINI="$GEMINI_DIR/GEMINI.md"
TARGET_REVIEW="$BIN_DIR/g4-review"

mkdir -p "$GEMINI_DIR" "$BIN_DIR"

cp "$SRC_REVIEW" "$TARGET_REVIEW"
chmod +x "$TARGET_REVIEW"
echo "✓ Installed g4-review -> $TARGET_REVIEW"

if [ ! -f "$TARGET_GEMINI" ]; then
  cp "$SRC_GEMINI" "$TARGET_GEMINI"
  echo "✓ Installed GEMINI.md -> $TARGET_GEMINI"
elif cmp -s "$SRC_GEMINI" "$TARGET_GEMINI"; then
  echo "✓ $TARGET_GEMINI is already up to date."
else
  BACKUP="${TARGET_GEMINI}.bak.$(date +%Y%m%d-%H%M%S)"
  cp "$TARGET_GEMINI" "$BACKUP"
  echo "• Existing $TARGET_GEMINI backed up -> $BACKUP"

  if [ "$MODE" = "force" ]; then
    cp "$SRC_GEMINI" "$TARGET_GEMINI"
    echo "✓ Overwrote $TARGET_GEMINI (--force)"
  elif [ "$MODE" = "append" ]; then
    if grep -qF "# 全局工作与 Gemini 4 三角协同规则" "$TARGET_GEMINI"; then
      REF_COPY="${TARGET_GEMINI}.gemini4-trio"
      cp "$SRC_GEMINI" "$REF_COPY"
      echo "• $TARGET_GEMINI contains earlier v1 Gemini 4 Trio rules; skipped duplicate append."
      echo "• Latest v2 single-agent rules saved -> $REF_COPY (compare/merge or re-run with --force to upgrade)."
    elif grep -qF "# 全局工作与单主控精简协同规则" "$TARGET_GEMINI"; then
      MISSING_SEC=0
      while IFS= read -r sec; do
        sec_name="${sec#*. }"
        if [ -n "$sec_name" ] && ! grep -qF "$sec_name" "$TARGET_GEMINI"; then
          MISSING_SEC=1
          break
        fi
      done < <(grep -E '^## [0-9]+\. ' "$SRC_GEMINI")
      if [ "$MISSING_SEC" -eq 0 ]; then
        echo "• $TARGET_GEMINI already contains the latest v2 single-agent rules; skipped append."
      else
        REF_COPY="${TARGET_GEMINI}.gemini4-trio"
        cp "$SRC_GEMINI" "$REF_COPY"
        echo "• $TARGET_GEMINI contains an earlier v2 section; skipped duplicate append."
        echo "• Latest rules reference saved -> $REF_COPY (compare/merge missing sections)."
      fi
    else
      {
        printf '\n\n'
        cat "$SRC_GEMINI"
      } >> "$TARGET_GEMINI"
      echo "✓ Appended GEMINI.md rules -> $TARGET_GEMINI (--append)"
    fi
  else
    REF_COPY="${TARGET_GEMINI}.gemini4-trio"
    cp "$SRC_GEMINI" "$REF_COPY"
    echo "• Safe mode: kept your existing $TARGET_GEMINI untouched."
    echo "• Reference copy saved -> $REF_COPY"
    echo "  Merge manually, or re-run with --append / --force."
  fi
fi

SRC_SKILLS="$SCRIPT_DIR/skills"
SKILLS_DEST="$GEMINI_DIR/config/skills"
if [ -d "$SRC_SKILLS" ]; then
  for skill_dir in "$SRC_SKILLS"/*; do
    if [ -d "$skill_dir" ]; then
      skill_name="$(basename "$skill_dir")"
      mkdir -p "$SKILLS_DEST/$skill_name"
      cp -R "$skill_dir/." "$SKILLS_DEST/$skill_name/"
      echo "✓ Installed skill $skill_name -> $SKILLS_DEST/$skill_name"
    fi
  done
fi

if ! command -v agy >/dev/null 2>&1 && [ ! -x "$HOME/.local/bin/agy" ]; then
  echo "⚠ Warning: 'agy' (Antigravity CLI) not found in PATH or ~/.local/bin/agy." >&2
fi

case ":$PATH:" in
  *":$BIN_DIR:"*) ;;
  *)
    echo "⚠ Note: $BIN_DIR is not in your current PATH."
    echo "  Add this to your shell profile: export PATH=\"\$HOME/.local/bin:\$PATH\""
    ;;
esac

"$TARGET_REVIEW" --help >/dev/null
echo "✓ Verified: $TARGET_REVIEW --help passed"
