#!/bin/bash
set -euo pipefail

usage() {
    echo "Usage: $0 --usb | --remote"
    exit 1
}

if [ $# -eq 0 ]; then
    usage
fi

DEST_TYPE=""
for arg in "$@"; do
    case $arg in
        --usb)
            DEST_TYPE="usb"
            DEST_PATH="/run/media/$USER/Elements/ggijs/arch-full-backups/$(date +%Y-%m-%d)"
            ;;
        --remote)
            DEST_TYPE="remote"
            DEST_PATH="dec:/home/ggijs/backups/arch-full-backups/$(date +%Y-%m-%d)"
            ;;
        *)
            usage
            ;;
    esac
done

DATE=$(date +%Y-%m-%d-%H%M%S)
ARCHIVE_NAME="arch-backup-$DATE.tar.gz"

TAR_CMD=(sudo tar
        --exclude=/dev
        --exclude=/proc
        --exclude=/sys
        --exclude=/tmp
        --exclude=/run
        --exclude=/mnt
        --exclude=/media
        --exclude=/lost+found
        --exclude="$HOME/.local/share"
        --exclude="$HOME/.npm"
        --exclude="$HOME/.yarn"
        --exclude="$HOME/.cargo"
        --exclude="$HOME/.nuget"
        --exclude="$HOME/.mix"
        --exclude="$HOME/.hex"
        --exclude="$HOME/.bun"
        --exclude="$HOME/.bundle"
        --exclude="$HOME/.nv"
        --exclude="$HOME/.nvidia-settings-rc"
        --exclude="$HOME/.fly"
        --exclude="$HOME/tmp"
        --exclude="$HOME/.steampath"
        --exclude="$HOME/.steampid"
        --exclude="$HOME/.wine"
        --exclude="$HOME/.xsession-errors*"
        --exclude="$HOME/.histfile"
        --exclude="$HOME/.zcompdump"
        --exclude="$HOME/Downloads"
        --exclude='**/.venv'
        --exclude='**/node_modules'
        --exclude="*.iso"
        -czvpf - /home/ggijs)

if [ "$DEST_TYPE" = "usb" ]; then
    mkdir -p "$DEST_PATH"
    echo "Creating backup directly on USB at $DEST_PATH/$ARCHIVE_NAME..."
    "${TAR_CMD[@]}" > "$DEST_PATH/$ARCHIVE_NAME"
    echo "Backup written to USB at $DEST_PATH/$ARCHIVE_NAME"
elif [ "$DEST_TYPE" = "remote" ]; then
    REMOTE_HOST="${DEST_PATH%%:*}"
    REMOTE_DIR="${DEST_PATH#*:}"
    echo "Streaming backup directly to $REMOTE_HOST:$REMOTE_DIR/$ARCHIVE_NAME..."
    "${TAR_CMD[@]}" | ssh "$REMOTE_HOST" "mkdir -p '$REMOTE_DIR' && cat > '$REMOTE_DIR/$ARCHIVE_NAME'"
    echo "Backup streamed to remote at $REMOTE_HOST:$REMOTE_DIR/$ARCHIVE_NAME"
fi
