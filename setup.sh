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
echo "Creating app launcher entries..."
# Determine paths
REPO_DIR="$(pwd)"
APPLICATIONS_DIR="$HOME/.local/share/applications"
ICON_PATH="$REPO_DIR/data/more/ft_icon.jpg"
BASH_PATH="$(command -v bash)"

# Create applications directory
mkdir -p "$APPLICATIONS_DIR"

# Create launcher entries
create_launcher() {
    NAME="$1"
    FILE="$2"
    ID="$3"

    cat > "$APPLICATIONS_DIR/$ID.desktop" <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=$NAME
Comment=Launch FlashThemes
Exec=$BASH_PATH "$REPO_DIR/$FILE"
Path=$REPO_DIR
Icon=$ICON_PATH
Terminal=true
Categories=AudioVideo;
StartupNotify=false
EOF
}

create_launcher "FlashThemes (chv75)" \
    "start_v75.sh" "flashthemes-v75"

create_launcher "FlashThemes (chv75) (App Mode)" \
    "start_v75-app.sh" "flashthemes-v75-app"

create_launcher "FlashThemes (chv75)" \
    "start_v87.sh" "flashthemes-v87"

create_launcher "FlashThemes (chv75) (App Mode)" \
    "start_v87-app.sh" "flashthemes-v87-app"

# Make launchers executable
chmod +x "$APPLICATIONS_DIR"/flashthemes-*.desktop

# Refresh desktop application database if available
if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$APPLICATIONS_DIR"
fi
echo "Done with all tasks!"
echo "All 4 options to start FlashThemes are in your app launcher. If you're on ChromeOS, they're in the Linux Apps folder. For most regular distros, they're in the Multimedia category."