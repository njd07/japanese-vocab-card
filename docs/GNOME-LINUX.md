# GNOME & Other Linux Desktops Guide

**Japanese Vocab Card** — *Learn Vocabs for JLPT N5*

Non-Plasma Linux desktops (GNOME, Hyprland, Sway, XFCE, Cinnamon, MATE, Budgie) can use the exact same `~/jp-vocab.txt` file in two ways:

---

## Option 1: Standalone Floating Card App (All Linux Distros)
Works on **GNOME, XFCE, Hyprland, Sway, Cinnamon, and MATE** using built-in Python 3 + Tkinter.

### 1. Install Tkinter (if not already installed)
- **Fedora**: `sudo dnf install python3-tkinter google-noto-sans-cjk-jp-fonts`
- **Arch**: `sudo pacman -S tk noto-fonts-cjk`
- **Ubuntu / Debian**: `sudo apt install python3-tk fonts-noto-cjk`

### 2. Run It

**Option A — From GitHub Releases (`.tar.gz`):**
1. Download `JapaneseVocabCard-Linux-Experimental-*.tar.gz` from [Releases](https://github.com/njd07/japanese-vocab-card/releases).
2. Extract and run:
   ```bash
   tar -xzf JapaneseVocabCard-Linux-Experimental-*.tar.gz
   cd JapaneseVocabCard-Linux
   ./run-linux.sh
   ```

**Option B — From Source:**
```bash
git clone https://github.com/njd07/japanese-vocab-card.git
cd japanese-vocab-card
cp -n contents/data/jp-vocab.txt ~/jp-vocab.txt
python3 platforms/desktop-app/jp_vocab_app.py
```

Features included:
- **28px rounded translucent glass card** on GNOME/Linux (via GTK3 + Cairo, pre-installed on Fedora/Ubuntu GNOME)
- **Settings (`⚙` button or Right-click → Settings…)** to change **word interval (seconds)**, font size, card opacity, random/sequential order, pause on hover, and quiz mode
- **Examples (3–5)** viewer, **Pause / Hover-Pause**, **Prev / Next**
- Right-click menu for **Copy Japanese Word** and **Look up on Jisho.org**

### 3. Auto-start on Login (Optional)
Create `~/.config/autostart/jp-vocab.desktop`:
```ini
[Desktop Entry]
Type=Application
Name=Japanese Vocab Card
Comment=Learn Vocabs for JLPT N5
Exec=python3 /path/to/japanese-vocab-card/platforms/desktop-app/jp_vocab_app.py
Terminal=false
```

---

## Option 2: GNOME Top-Bar Widget (Executor / Argos)
1. Install the setup script:
   ```bash
   ./platforms/gnome/install-gnome.sh
   ```
2. Install the [Executor](https://extensions.gnome.org/extension/2932/executor/) GNOME Shell extension.
3. Add a command in Executor:
   - **Command**: `~/.local/bin/jp-vocab-gnome.sh`
   - **Interval**: `60` seconds

---

## Option 3: Periodic Desktop Notifications (Any DE/WM)
Run `~/.local/bin/jp-vocab-gnome.sh --notify` from a `systemd --user` timer or `cron` to pop up a notification with the word and first example sentence.
