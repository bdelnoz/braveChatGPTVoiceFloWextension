#!/usr/bin/env bash
# ============================================================================
# PATH         : ./update-dev-version.sh
# SCRIPT NAME  : update-dev-version.sh
# AUTHOR       : Bruno DELNOZ
# EMAIL        : bruno.delnoz@protonmail.com
# TARGET USAGE : Fast local updater for unpacked Brave ChatGPT Voice Flow dev builds
# VERSION      : v11.0.0
# DATE         : 2026-06-05 12:15
# ============================================================================
# CHANGELOG:
#   v11.0.0 - 2026-06-05 12:15 - Bruno DELNOZ
#       Added:
#       - First fast local updater for ZIP packages downloaded into ./.zip.
#       - Validates manifest.json before replacing repository runtime files.
#       - Creates timestamped backup under ./.old before overwrite.
#       - Refuses AGENTS.md / CLAUDE.md package content.
#       - Supports --latest, --package, --repo, --dry-run and --help.
# ============================================================================

set -Eeuo pipefail

SCRIPT_VERSION="11.0.0"
DEFAULT_REPO_DIR="/mnt/data2_78g/Security/scripts/Projects_web/braveChatGPTVoiceFloWextension"
REPO_DIR=""
PACKAGE=""
USE_LATEST=0
DRY_RUN=0

print_help() {
    cat <<'EOF'
update-dev-version.sh - fast updater for ChatGPT Voice Flow dev ZIPs

USAGE:
  ./update-dev-version.sh --latest
  ./update-dev-version.sh --package ./.zip/braveChatGPTVoiceFlow_runtime_v11.0.0_fast_dev_update.zip
  ./update-dev-version.sh --repo /path/to/repo --latest
  ./update-dev-version.sh --dry-run --latest

WHAT IT DOES:
  - uses the repo root or the known local repo path;
  - reads ZIP packages from ./.zip by default;
  - validates manifest.json;
  - backs up current files under ./.old;
  - replaces only project runtime/doc files;
  - never touches AGENTS.md, CLAUDE.md, .git, .zip or .old.

AFTER UPDATE:
  - click the widget Developer Mode Reload Ext button;
  - if the widget disappears, click the Brave extension icon once.
EOF
}

fail() {
    printf 'ERROR: %s\n' "$*" >&2
    exit 1
}

log() {
    printf '[update-dev-version] %s\n' "$*"
}

if [[ $# -eq 0 ]]; then
    print_help
    exit 0
fi

while (($#)); do
    case "$1" in
        --repo)
            shift
            [[ $# -gt 0 ]] || fail "--repo needs a path"
            REPO_DIR="$1"
            ;;
        --package)
            shift
            [[ $# -gt 0 ]] || fail "--package needs a ZIP path"
            PACKAGE="$1"
            ;;
        --latest)
            USE_LATEST=1
            ;;
        --dry-run|--simulate)
            DRY_RUN=1
            ;;
        --help|-h)
            print_help
            exit 0
            ;;
        *)
            fail "Unknown argument: $1"
            ;;
    esac
    shift
done

if [[ -z "$REPO_DIR" ]]; then
    if [[ -f "./manifest.json" && -f "./content-autosend.js" ]]; then
        REPO_DIR="$(pwd)"
    elif [[ -d "$DEFAULT_REPO_DIR" ]]; then
        REPO_DIR="$DEFAULT_REPO_DIR"
    else
        fail "Run from the repo root or pass --repo /path/to/repo"
    fi
fi

[[ -d "$REPO_DIR" ]] || fail "Repo directory does not exist: $REPO_DIR"
[[ -f "$REPO_DIR/manifest.json" ]] || fail "manifest.json not found in repo: $REPO_DIR"
[[ -f "$REPO_DIR/content-autosend.js" ]] || fail "content-autosend.js not found in repo: $REPO_DIR"

ZIP_DIR="$REPO_DIR/.zip"
OLD_DIR="$REPO_DIR/.old"
mkdir -p "$ZIP_DIR" "$OLD_DIR"

if [[ "$USE_LATEST" -eq 1 ]]; then
    mapfile -t zip_candidates < <(find "$ZIP_DIR" -maxdepth 1 -type f -name 'braveChatGPTVoiceFlow_runtime_v*.zip' -printf '%f\n' | sort -V)
    [[ ${#zip_candidates[@]} -gt 0 ]] || fail "No braveChatGPTVoiceFlow runtime ZIP found in $ZIP_DIR"
    PACKAGE="$ZIP_DIR/${zip_candidates[-1]}"
fi

[[ -n "$PACKAGE" ]] || { print_help; exit 0; }
[[ -f "$PACKAGE" ]] || fail "Package not found: $PACKAGE"

command -v unzip >/dev/null 2>&1 || fail "unzip command not found"
command -v python3 >/dev/null 2>&1 || fail "python3 command not found"

TMP_DIR="$(mktemp -d /tmp/cgvf-update.XXXXXXXXXX)"
cleanup() { rm -rf "$TMP_DIR"; }
trap cleanup EXIT

log "Repo: $REPO_DIR"
log "Package: $PACKAGE"

unzip -q "$PACKAGE" -d "$TMP_DIR/pkg"

if find "$TMP_DIR/pkg" \( -name 'AGENTS.md' -o -name 'CLAUDE.md' \) | grep -q .; then
    fail "Package contains AGENTS.md or CLAUDE.md; refusing"
fi

PKG_ROOT="$TMP_DIR/pkg"
if [[ ! -f "$PKG_ROOT/manifest.json" ]]; then
    first_dir="$(find "$TMP_DIR/pkg" -mindepth 1 -maxdepth 1 -type d | head -n 1 || true)"
    if [[ -n "$first_dir" && -f "$first_dir/manifest.json" ]]; then
        PKG_ROOT="$first_dir"
    fi
fi

[[ -f "$PKG_ROOT/manifest.json" ]] || fail "manifest.json not found in package"
[[ -f "$PKG_ROOT/content-autosend.js" ]] || fail "content-autosend.js not found in package"
[[ -f "$PKG_ROOT/background.js" ]] || fail "background.js not found in package"
[[ -f "$PKG_ROOT/autosend-style.css" ]] || fail "autosend-style.css not found in package"

PKG_VERSION="$(PKG_ROOT_FOR_PY="$PKG_ROOT" python3 - <<'PYJSON'
import json, os, pathlib
p = pathlib.Path(os.environ['PKG_ROOT_FOR_PY']) / 'manifest.json'
data = json.loads(p.read_text(encoding='utf-8'))
print(data.get('version', 'UNKNOWN'))
PYJSON
)"
[[ "$PKG_VERSION" != "UNKNOWN" ]] || fail "Package manifest has no version"

log "Package version: $PKG_VERSION"

FILES=(
  manifest.json
  background.js
  content-autosend.js
  autosend-style.css
  README.md
  SPECIFICATIONS_GLOBAL.md
  CHANGELOG.md
  update-dev-version.sh
)

BACKUP_DIR="$OLD_DIR/backup_before_v${PKG_VERSION}_$(date +%Y-%m-%d_%H%M%S)"

if [[ "$DRY_RUN" -eq 1 ]]; then
    log "DRY RUN: would create backup: $BACKUP_DIR"
else
    mkdir -p "$BACKUP_DIR"
fi

for rel in "${FILES[@]}"; do
    if [[ -f "$PKG_ROOT/$rel" ]]; then
        if [[ -f "$REPO_DIR/$rel" ]]; then
            if [[ "$DRY_RUN" -eq 1 ]]; then
                log "DRY RUN: would backup $rel"
            else
                mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
                cp -a "$REPO_DIR/$rel" "$BACKUP_DIR/$rel"
            fi
        fi
        if [[ "$DRY_RUN" -eq 1 ]]; then
            log "DRY RUN: would install $rel"
        else
            cp -a "$PKG_ROOT/$rel" "$REPO_DIR/$rel"
        fi
    fi
done

if [[ -d "$PKG_ROOT/icons" ]]; then
    if [[ "$DRY_RUN" -eq 1 ]]; then
        log "DRY RUN: would backup/install icons/"
    else
        mkdir -p "$BACKUP_DIR/icons" "$REPO_DIR/icons"
        find "$REPO_DIR/icons" -maxdepth 1 -type f -exec cp -a {} "$BACKUP_DIR/icons/" \;
        cp -a "$PKG_ROOT/icons/." "$REPO_DIR/icons/"
    fi
fi

if [[ "$DRY_RUN" -eq 1 ]]; then
    log "DRY RUN complete. No files changed."
else
    chmod +x "$REPO_DIR/update-dev-version.sh" || true
    log "Updated repo to package version $PKG_VERSION"
    log "Backup created: $BACKUP_DIR"
    log "Next: click Reload Ext in Developer Mode, or click the Brave extension icon once if the widget disappears."
fi
