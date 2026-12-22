echo "Installing git and git-lfs..."
# Detect distribution
if [ -f /etc/os-release ]; then
    . /etc/os-release
else
    echo "Cannot detect Linux distribution."
    exit 1
fi

# Run package manager commands with appropriate privileges
run_root() {
    if [ "$EUID" -eq 0 ]; then
        "$@"
    elif command -v sudo >/dev/null 2>&1; then
        sudo "$@"
    else
        echo "Error: sudo or root privileges required."
        exit 1
    fi
}

echo "Detected distribution: $PRETTY_NAME"

# Install dependencies
case " $ID $ID_LIKE " in
    *" debian "*|*" ubuntu "*)
        run_root apt-get update
        run_root apt-get install -y git git-lfs
        ;;
    *" fedora "*|*" rhel "*)
        if command -v dnf >/dev/null 2>&1; then
            run_root dnf install -y git git-lfs
        else
            run_root yum install -y git git-lfs
        fi
        ;;
    *" arch "*)
        run_root pacman -Sy --needed --noconfirm git git-lfs
        ;;
    *" opensuse "*|*" suse "*)
        run_root zypper refresh
        run_root zypper install -y git git-lfs
        ;;
    *" alpine "*)
        run_root apk update
        run_root apk add git git-lfs
        ;;
    *" void "*)
        run_root xbps-install -S git git-lfs
        ;;
    *)
        echo "Unsupported distribution: $ID"
        echo "Please install git and git-lfs manually."
        exit 1
        ;;
esac

echo "Initializing Git LFS..."
git lfs install
echo "Creating .flashthemes/setup in home directory..."
cd ~
mkdir -p .flashthemes/setup
echo "Moving into .flashthemes/setup directory..."
cd .flashthemes/setup
echo "Cloning..."
GIT_LFS_SKIP_SMUDGE=1 git clone https://github.com/fidgetsetc/flashthemes-linux
echo "Moving into flashthemes-linux directory..."
cd flashthemes-linux
echo "Pulling Git LFS (Large File Storage) files (includes Chromium binaries)"
git lfs pull

# Determine paths
REPO_DIR="$(pwd)"
APPLICATIONS_DIR="$HOME/.local/share/applications"
ICON_PATH="$REPO_DIR/data/more/ft_icon.jpg"

# Create applications directory
mkdir -p "$APPLICATIONS_DIR"

# Escape strings for Desktop Entry files
desktop_escape() {
    local value="$1"
    value="${value//\\/\\\\}"
    value="${value//\$/\\$}"
    value="${value//\`/\\\`}"
    value="${value//\"/\\\"}"
    printf '%s' "$value"
}

# Create launcher entries
create_launcher() {
    local NAME="$1"
    local FILE="$2"
    local ID="$3"

    local SCRIPT_PATH="$REPO_DIR/$FILE"

    if [ ! -f "$SCRIPT_PATH" ]; then
        echo "Warning: $SCRIPT_PATH does not exist. Skipping launcher."
        return
    fi

    local ESCAPED_NAME
    local ESCAPED_SCRIPT
    local ESCAPED_DIR
    local ESCAPED_ICON

    ESCAPED_NAME="$(desktop_escape "$NAME")"
    ESCAPED_SCRIPT="$(desktop_escape "$SCRIPT_PATH")"
    ESCAPED_DIR="$(desktop_escape "$REPO_DIR")"
    ESCAPED_ICON="$(desktop_escape "$ICON_PATH")"

    cat > "$APPLICATIONS_DIR/$ID.desktop" <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=$ESCAPED_NAME
Comment=Launch FlashThemes
Exec=/usr/bin/bash "$ESCAPED_SCRIPT"
Path=$ESCAPED_DIR
Icon=$ESCAPED_ICON
Terminal=false
Categories=AudioVideo;
StartupNotify=true
EOF

    chmod 755 "$APPLICATIONS_DIR/$ID.desktop"

    echo "Created launcher: $ID.desktop"
}

# Create all four launchers
create_launcher "FlashThemes (chv75)" \
    "start_v75.sh" "flashthemes-v75"

create_launcher "FlashThemes (chv75) (App Mode)" \
    "start_v75-app.sh" "flashthemes-v75-app"

create_launcher "FlashThemes (chv87)" \
    "start_v87.sh" "flashthemes-v87"

create_launcher "FlashThemes (chv87) (App Mode)" \
    "start_v87-app.sh" "flashthemes-v87-app"

# Refresh desktop application database if available
if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$APPLICATIONS_DIR"
fi
echo "Done with all tasks!"
echo "All 4 options to start FlashThemes are in your app launcher. If you're on ChromeOS, they're in the Linux Apps folder. For most regular distros, they're in the Multimedia category."