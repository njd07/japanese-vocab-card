# KDE Plasma 6 Installation Guide

**Japanese Vocab Card** — *Learn Vocabs for JLPT N5*

## Option 1: Install from KDE Store / Discover
1. Right-click your desktop → **Enter Edit Mode** → **Add or Manage Widgets…**
2. Click **Get New Widgets…** → **Download New Plasma Widgets**
3. Search for **Japanese Vocab Card** and click **Install**.

## Option 2: Install from `.plasmoid` Release File
Download `org.nrishan.jpvocab-*.plasmoid` from the [GitHub Releases](https://github.com/njd07/japanese-vocab-card/releases) page and run:
```bash
kpackagetool6 -t Plasma/Applet -i org.nrishan.jpvocab-*.plasmoid
```
To upgrade later:
```bash
kpackagetool6 -t Plasma/Applet -u org.nrishan.jpvocab-*.plasmoid
```

## Option 3: Install from Source (All Plasma 6 Distros)

### Prerequisites by Distro
- **Fedora KDE**: `sudo dnf install plasma-workspace qt6-qtdeclarative git` (already included on Fedora KDE Spin)
- **Arch / EndeavourOS / Manjaro**: `sudo pacman -S plasma-workspace qt6-declarative git`
- **Kubuntu / KDE Neon**: `sudo apt install plasma-workspace qml6-module-qtquick-effects git`
- **openSUSE Tumbleweed**: `sudo zypper install plasma6-workspace qt6-declarative-imports git`

### Install Steps
```bash
git clone https://github.com/njd07/japanese-vocab-card.git
cd japanese-vocab-card
./platforms/kde/install.sh
```

Then right-click your desktop → **Enter Edit Mode** → **Add or Manage Widgets…** → drag **Japanese Vocab Card** onto your desktop.

### Recommended CJK Font
For crisp Japanese rendering on Linux, install Noto Sans CJK JP if not already present:
- **Fedora**: `sudo dnf install google-noto-sans-cjk-jp-fonts`
- **Arch**: `sudo pacman -S noto-fonts-cjk`
- **Ubuntu/Debian**: `sudo apt install fonts-noto-cjk`
