<p align="center">
  <img src="assets/banner.png" alt="Japanese Vocab Card banner" width="100%">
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

A new word appears every few seconds, with hiragana/katakana, romaji, the English meaning and example sentences. Keep it on your desktop, or pin it above every window so you keep seeing new words while you code, read or browse.

## Features

- **Real frosted-glass blur.** The widget blurs the wallpaper behind it (`ShaderEffectSource` + Qt 6 `MultiEffect`) with 28 px rounded corners, a soft gradient and a light border. The blur is cached while nothing changes, to keep idle cost low.
- **1,127 beginner-level words, focused on JLPT N5**, each with 3–5 example sentences and English translations. The bundled list lives in `contents/data/jp-vocab.txt`.
- **Your own words, live.** The widget re-reads `~/jp-vocab.txt` every time the word changes, so edits show up without restarting anything.
- **Card controls.** Previous / next with a 50-word history, non-repeating random or sequential order, a countdown bar, pause (also pauses while you hover), and a **quiz mode** where you tap to reveal the meaning.
- **Pin on top.** Float the card above all windows on all virtual desktops. Press and hold to drag it, double-click to reset its position, hide it automatically over fullscreen apps, or switch on click-through mode.
- **Right-click menu.** Copy the word, look it up on Jisho.org, pause, pin, click-through, configure.
- **Settings page.** Word interval, font size, card opacity, random/sequential order, progress bar, quiz mode, live blur, pinned opacity and fullscreen behaviour.

## Screenshots

<table>
  <tr>
    <td align="center"><img src="assets/screenshot-card.png" alt="The card showing a word, romaji and meaning" width="260"><br><sub>The card</sub></td>
    <td align="center"><img src="assets/screenshot-examples.png" alt="Example sentences for a word" width="260"><br><sub>Example sentences</sub></td>
    <td align="center"><img src="assets/screenshot-menu.png" alt="The right-click menu" width="260"><br><sub>Right-click menu</sub></td>
  </tr>
</table>

<details>
<summary><b>Watch a 20-second tour</b> (zoom-in, examples, menu, settings, pin)</summary>
<br>
<img src="assets/tour.gif" alt="A short tour of the widget's features" width="640">
<br>
<sub>An MP4 version is in <a href="assets/tour.mp4"><code>assets/tour.mp4</code></a>.</sub>
</details>

## Platform support

| Platform | Status |
|---|---|
| KDE Plasma 6 on Wayland | ✅ Released & Tested |
| KDE Plasma 6 on X11 | 🧪 Experimental / Untested (pin and overlay behaviour may differ) |
| KDE Plasma 5 | ❌ Not supported |
| GNOME, other Linux desktops, Windows, macOS (standalone Python app) | 🧪 Experimental and untested. Reports welcome! |

## Installation

### KDE Plasma 6

```bash
git clone https://github.com/njd07/jp-vocab-plasmoid.git
cd jp-vocab-plasmoid
./platforms/kde/install.sh
```

Then right-click the desktop, choose **Add Widgets**, search for **Japanese Vocab Card** and drag it onto the desktop. To move or resize it, right-click the desktop and choose **Enter Edit Mode**. More detail: [docs/KDE-PLASMA.md](docs/KDE-PLASMA.md).

### Other systems (experimental)

A standalone Python/Tkinter version reads the same word file:

```bash
python3 platforms/desktop-app/jp_vocab_app.py
```

I have only tested the KDE Plasma 6 Wayland widget so far, so the standalone version is **experimental** and may need fixes on your system. Setup notes: [GNOME / Linux](docs/GNOME-LINUX.md) · [Windows](docs/WINDOWS.md) · [macOS](docs/MACOS.md).

## Your own word list (`~/jp-vocab.txt`)

One entry per line: `japanese|romaji|meaning`, optionally followed by `|` and example sentences separated by `;;`. Blank lines and lines starting with `#` are ignored.

```text
# Food & Drink
たべます|tabemasu|to eat|あさごはんに パンを たべます。 (I eat bread for breakfast.);;まいにち やさいを たべます。 (I eat vegetables every day.)
みず|mizu|water|つめたい みずを ください。 (Cold water, please.)
```

If `~/jp-vocab.txt` exists, the widget uses it. Otherwise it falls back to the bundled list.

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

## Help me test

Only **KDE Plasma 6 on Wayland** is released and tested. All other platforms (X11, GNOME, other Linux desktops, Windows, macOS) are currently **experimental**. If you try them, please [open an issue](https://github.com/njd07/jp-vocab-plasmoid/issues) with your OS, desktop and what happened.

## License

GPL-3.0+. See [LICENSE](LICENSE).
