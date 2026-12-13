<p align="center">
  <img src="assets/banner.gif" alt="Japanese Vocab Card: Learn Vocabs for JLPT N5 — frosted-glass flashcard widget for KDE Plasma 6" width="760">
</p>

<h1 align="center">
  <img src="assets/logo.png" alt="" width="36" align="absmiddle">
  Japanese Vocab Card
</h1>

<p align="center">
  <b>Learn Vocabs for JLPT N5</b> — a frosted-glass desktop flashcard, passively, while you work.<br>
  Built and released for <b>KDE Plasma 6</b>.
</p>

<p align="center">
  <img alt="License: GPL-3.0+" src="https://img.shields.io/badge/license-GPL--3.0%2B-blue">
  <img alt="KDE Plasma 6" src="https://img.shields.io/badge/KDE%20Plasma-6-1d99f3">
  <img alt="Released on Plasma 6 Wayland" src="https://img.shields.io/badge/status-Released%20(Plasma%206%20Wayland)-brightgreen">
  <img alt="JLPT N5" src="https://img.shields.io/badge/JLPT-N5-red">
</p>

<p align="center">
  <img src="assets/demo.gif" alt="The card cycling through Japanese words: hiragana, romaji and English meaning" width="640">
</p>

A new word appears every few seconds with hiragana/katakana, romaji, the English meaning, and 3–5 example sentences. Keep it on your desktop, or pin it above every window so you keep learning new words while you code, read, or browse.

## Features

- **Real frosted-glass blur.** Blurs the wallpaper behind the widget (`ShaderEffectSource` + Qt 6 `MultiEffect`) with 28 px rounded corners, a soft gradient, and a light border. Cached on the GPU while idle to keep overhead near zero.
- **1,127 beginner-level words focused on JLPT N5**, each with 3–5 example sentences and English translations (`contents/data/jp-vocab.txt`).
- **Your own words, live.** Re-reads `~/jp-vocab.txt` every time the word changes, so edits apply immediately without restarting anything.
- **Card controls.** Previous / next with a 50-word history, non-repeating random or sequential order, countdown bar, pause button (plus automatic pause on hover), and a **quiz mode** where you tap to reveal the meaning.
- **Pin on top.** Float the card above all windows on all virtual desktops. Press and hold to drag, double-click to reset position, auto-hide over fullscreen apps, or enable click-through mode.
- **Right-click menu.** Copy the Japanese word, look it up on Jisho.org, pause, pin, click-through, and open settings.
- **Settings page.** Interval, font size, card opacity, random/sequential order, progress bar, quiz mode, live blur, pinned opacity, and fullscreen behaviour.

## Screenshots

<table>
  <tr>
    <td align="center"><img src="assets/screenshot-card.png" alt="The card showing a word, romaji and meaning, with pause, pin, previous and next buttons" width="280"><br><sub>The card, with pause, pin and navigation</sub></td>
    <td align="center"><img src="assets/screenshot-examples.png" alt="Example sentences for a word" width="280"><br><sub>Example sentences</sub></td>
    <td align="center"><img src="assets/screenshot-menu.png" alt="The right-click menu" width="280"><br><sub>Right-click menu</sub></td>
  </tr>
</table>

## Video & GIF Previews

<details open>
<summary><b>Watch the 15-second intro</b></summary>
<br>
<p align="center">
  <img src="assets/intro.gif" alt="Intro animation of Japanese Vocab Card" width="640"><br>
  <sub>MP4 version: <a href="assets/intro.mp4"><code>assets/intro.mp4</code></a></sub>
</p>
</details>

<details>
<summary><b>Watch a 20-second feature tour</b> (zoom-in, examples, menu, settings, pin)</summary>
<br>
<p align="center">
  <img src="assets/tour.gif" alt="A short tour of the widget's features" width="640"><br>
  <sub>MP4 version: <a href="assets/tour.mp4"><code>assets/tour.mp4</code></a></sub>
</p>
</details>

## Platform Support

| Platform | Status | Download / Method |
|---|---|---|
| **KDE Plasma 6 on Wayland** | ✅ **Released & Tested** | `.plasmoid` or `install.sh` |
| **KDE Plasma 6 on X11** | 🧪 Experimental (untested) | `.plasmoid` or `install.sh` |
| **GNOME / Ubuntu / Other Linux** | 🧪 Experimental (untested) | Standalone Python app / GNOME script |
| **Windows 10 / 11** | 🧪 Experimental (untested) | Release `.zip` (`.exe`) or Python |
| **macOS** | 🧪 Experimental (untested) | Release `.zip` (`.app`) or Python |
| **KDE Plasma 5** | ❌ Not supported | — |

---

## Installation

### 1. KDE Plasma 6 (Released)

**Option A — From GitHub Releases (`.plasmoid`):**
1. Download `org.nrishan.jpvocab-*.plasmoid` from [Releases](https://github.com/njd07/japanese-vocab-card/releases).
2. Install it:
   ```bash
   kpackagetool6 -t Plasma/Applet -i org.nrishan.jpvocab-*.plasmoid
   ```

**Option B — From Source (Fedora, Arch, Kubuntu, openSUSE):**
```bash
git clone https://github.com/njd07/japanese-vocab-card.git
cd japanese-vocab-card
./platforms/kde/install.sh
```

Then right-click your desktop → **Enter Edit Mode** → **Add or Manage Widgets…** → search **Japanese Vocab Card** and drag it onto your desktop. Full guide: [docs/KDE-PLASMA.md](docs/KDE-PLASMA.md).

---

### 2. GNOME, Ubuntu & Other Linux Desktops (Experimental)

1. Install Tkinter + CJK font if needed:
   - **Ubuntu / Debian**: `sudo apt install python3-tk fonts-noto-cjk`
   - **Fedora**: `sudo dnf install python3-tkinter google-noto-sans-cjk-jp-fonts`
   - **Arch**: `sudo pacman -S tk noto-fonts-cjk`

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
python3 platforms/desktop-app/jp_vocab_app.py
```
*(For a GNOME top-bar ticker instead, run `./install-gnome.sh` or `./platforms/gnome/install-gnome.sh`.)* Full guide: [docs/GNOME-LINUX.md](docs/GNOME-LINUX.md).

---

### 3. Windows 10 / 11 (Experimental)

**Option A — Prebuilt `.exe` (No Python needed):**
1. Download `JapaneseVocabCard-Windows-Experimental-*.zip` from [Releases](https://github.com/njd07/japanese-vocab-card/releases).
2. Extract it and double-click **`JapaneseVocabCard.exe`**.

**Option B — From Source:**
```powershell
git clone https://github.com/njd07/japanese-vocab-card.git
cd japanese-vocab-card
pythonw platforms\desktop-app\jp_vocab_app.py
```
Full guide: [docs/WINDOWS.md](docs/WINDOWS.md).

---

### 4. macOS (Experimental)

**Option A — Prebuilt `.app`:**
1. Download `JapaneseVocabCard-macOS-Experimental-*.zip` from [Releases](https://github.com/njd07/japanese-vocab-card/releases).
2. Extract and move **`JapaneseVocabCard.app`** to `/Applications` (right-click → **Open** on first launch).

**Option B — From Source:**
```bash
brew install python-tk
git clone https://github.com/njd07/japanese-vocab-card.git
cd japanese-vocab-card
python3 platforms/desktop-app/jp_vocab_app.py
```
Full guide: [docs/MACOS.md](docs/MACOS.md).

---

## Your Own Word List (`~/jp-vocab.txt`)

One entry per line: `japanese|romaji|meaning`, optionally followed by `|` and example sentences separated by `;;`. Blank lines and `#` comments are ignored:

```text
# Food & Drink
たべます|tabemasu|to eat|あさごはんに パンを たべます。 (I eat bread for breakfast.);;まいにち やさいを たべます。 (I eat vegetables every day.)
みず|mizu|water|つめたい みずを ください。 (Cold water, please.)
```

If `~/jp-vocab.txt` exists, the widget uses it automatically; otherwise it falls back to the bundled 1,127-word list.

## Controls

| Action | How |
|---|---|
| Next / previous word | `›` / `‹` buttons |
| Show example sentences | Click the card or the **Examples** button |
| Pause or resume | Pause button, or hover over the card |
| Quiz mode | Enable in settings, then tap the card to reveal the meaning |
| Pin on top | Pin button, or right-click → **Pin on Top (All Desktops)** |
| Move a pinned card | Press and hold, then drag |
| Reset pinned position | Double-click the pinned card |
| Click-through | Right-click → **Click-Through (Pinned)** |

## Help Me Test

Only **KDE Plasma 6 on Wayland** is released and tested so far. All other platforms (X11, GNOME/Linux, Windows, macOS) are **experimental**. If you try them, please [open an issue](https://github.com/njd07/japanese-vocab-card/issues) with your OS, desktop environment, and what happened.

*(Maintainer publishing notes: [docs/PUBLISHING.md](docs/PUBLISHING.md))*

## License

GPL-3.0+. See [LICENSE](LICENSE).
