#!/usr/bin/env bash
set -e

# Získanie absolútnej cesty k priečinku projektu (kde sa nachádza tento skript)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "=================================================="
echo "  Inštalácia aplikácie: Premietač Dominikáni"
echo "=================================================="

# 1. Detekcia správcu balíkov a inštalácia závislostí
echo "[1/4] Inštalujem systémové závislosti..."

if command -v apt-get >/dev/null 2>&1; then
    echo "Detekovaný Debian / Ubuntu / Mint (apt)"
    sudo apt-get update
    sudo apt-get install -y \
        build-essential \
        cmake \
        pkg-config \
        libgtk-4-dev \
        libsqlite3-dev \
        xdg-user-dirs
elif command -v dnf >/dev/null 2>&1; then
    echo "Detekovaná Fedora / RHEL (dnf)"
    sudo dnf install -y \
        gcc \
        cmake \
        pkgconf-pkg-config \
        gtk4-devel \
        sqlite-devel \
        xdg-user-dirs
elif command -v pacman >/dev/null 2>&1; then
    echo "Detekovaný Arch Linux / Manjaro (pacman)"
    sudo pacman -S --needed --noconfirm \
        base-devel \
        cmake \
        pkgconf \
        gtk4 \
        sqlite \
        xdg-user-dirs
elif command -v zypper >/dev/null 2>&1; then
    echo "Detekovaný openSUSE (zypper)"
    sudo zypper install -y \
        gcc \
        cmake \
        pkg-config \
        gtk4-devel \
        sqlite3-devel \
        xdg-user-dirs
elif command -v apk >/dev/null 2>&1; then
    echo "Detekovaný Alpine Linux (apk)"
    sudo apk add --no-cache \
        build-base \
        cmake \
        pkgconf \
        gtk4.0-dev \
        sqlite-dev
else
    echo "CHYBA: Nepodporovaný správca balíkov."
    echo "Nainštaluj manuálne: gcc/clang, cmake (>= 3.27), pkg-config, gtk4-dev, sqlite3-dev."
    exit 1
fi

# 2. Príprava databázy
echo "[2/4] Kontrolujem databázu piesní..."
if [ -f "$SCRIPT_DIR/database/songs.db" ]; then
    if [ ! -f "$SCRIPT_DIR/songs.db" ] || [ "$(wc -c < "$SCRIPT_DIR/songs.db")" -lt 50000 ]; then
        cp "$SCRIPT_DIR/database/songs.db" "$SCRIPT_DIR/songs.db"
        echo "Databáza songs.db bola skopírovaná do koreňa projektu."
    else
        echo "Databáza songs.db už existuje a je v poriadku."
    fi
fi

# 3. Kompilácia projektu
echo "[3/4] Kompilujem aplikáciu..."
cmake -S "$SCRIPT_DIR" -B "$SCRIPT_DIR/build"
cmake --build "$SCRIPT_DIR/build" -j"$(nproc 2>/dev/null || echo 2)"

# 4. Vytvorenie ikony na ploche a v menu aplikácií
echo "[4/4] Vytváram spúšťač (ikonu) na ploche a v menu aplikácií..."

DESKTOP_CONTENT="[Desktop Entry]
Version=1.0
Type=Application
Name=Premietač Dominikáni
Comment=Aplikácia na premietanie piesní
Exec=\"$SCRIPT_DIR/build/verzia_v2\"
Path=$SCRIPT_DIR
Icon=$SCRIPT_DIR/dominikani_logo.png
Terminal=false
Categories=AudioVideo;Utility;
StartupNotify=true
"

# Menu aplikácií (~/.local/share/applications)
APP_MENU_DIR="$HOME/.local/share/applications"
mkdir -p "$APP_MENU_DIR"
APP_DESKTOP_FILE="$APP_MENU_DIR/premietac-dominikani.desktop"
printf "%s" "$DESKTOP_CONTENT" > "$APP_DESKTOP_FILE"
chmod +x "$APP_DESKTOP_FILE"

# Plocha (podpora pre rôzne jazykové mutácie, napr. Desktop / Plocha)
if command -v xdg-user-dir >/dev/null 2>&1; then
    DESKTOP_DIR="$(xdg-user-dir DESKTOP)"
else
    DESKTOP_DIR="$HOME/Desktop"
fi

if [ -n "$DESKTOP_DIR" ] && [ -d "$DESKTOP_DIR" ]; then
    DESKTOP_FILE="$DESKTOP_DIR/Premietac-Dominikani.desktop"
    printf "%s" "$DESKTOP_CONTENT" > "$DESKTOP_FILE"
    chmod +x "$DESKTOP_FILE"

    # Pre GNOME/Nautilus označíme súbor ako dôveryhodný, aby sa dal rovno spustiť dvojklikom
    if command -v gio >/dev/null 2>&1; then
        gio set "$DESKTOP_FILE" metadata::trusted true 2>/dev/null || true
    fi
    echo "Ikona na ploche vytvorená: $DESKTOP_FILE"
else
    echo "Upozornenie: Priečinok plochy nebol nájdený, ikona bola pridaná aspoň do menu aplikácií."
fi

if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$APP_MENU_DIR" 2>/dev/null || true
fi

echo ""
echo "=================================================="
echo "  Inštalácia úspešne dokončená!"
echo "  Aplikáciu môžeš spustiť cez ikonu na ploche"
echo "  alebo z menu aplikácií (Premietač Dominikáni)."
echo "=================================================="
