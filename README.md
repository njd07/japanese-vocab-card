# Japanese Vocab Card — Learn Vocabs for JLPT N5

**Learn Vocabs for JLPT N5** passively while you work. A frosted-glass desktop flashcard widget built for **KDE Plasma 6** (with real wallpaper blur, always-on-top pinning, and example sentences), plus standalone support for **GNOME, other Linux desktops, Windows, and macOS** sharing the same `~/jp-vocab.txt` vocabulary file.

<!-- DEMO GIF & SCREENSHOTS PLACEHOLDER
![Japanese Vocab Card Demo](assets/demo.gif)
-->

## Features

- **Real Frosted-Glass Blur (KDE Plasma 6)**: Captures the desktop wallpaper behind the widget via `ShaderEffectSource` + Qt 6 `MultiEffect` blur with 28px rounded corners, soft white gradient, and light border (cached on GPU when static for zero idle overhead).
- **1,127 JLPT N5 Words + 3–5 Example Sentences Each**: Bundled starter list in `contents/data/jp-vocab.txt`, plus live reloading from `~/jp-vocab.txt` on every word change without restarting.
- **Interactive Card Controls**:
  - Click the card (or `Examples ▾`) to view **3–5 example sentences** for the current word.
  - **Pause / Resume** button + automatic **pause on hover**.
  - **Prev (`‹`) / Next (`›`)** navigation with 50-word history and non-repeating random order.
  - **Copy Japanese Word** and **Look up on Jisho.org** from the right-click menu.
  - **Quiz Mode** (tap to reveal meaning) and countdown progress bar.
- **Pin on Top (All Desktops)**: Float the card above all windows across all virtual desktops with press-and-hold drag, double-click position reset, fullscreen auto-hide, and click-through mode.

## Word List Format (`~/jp-vocab.txt`)

One entry per line (`japanese|romaji|meaning` or with optional examples `|ex1;;ex2;;ex3`). Blank lines and `#` comments are ignored:

```text
# Food & Drink
たべます|tabemasu|to eat|あさごはんに パンを たべます。 (I eat bread for breakfast.);;まいにち やさいを たべます。 (I eat vegetables every day.)
みず|mizu|water|つめたい みずを ください。 (Cold water, please.)
```

## Installation Guides by OS

- **KDE Plasma 6 (Fedora, Arch, Kubuntu, openSUSE)**: [docs/KDE-PLASMA.md](docs/KDE-PLASMA.md)
- **GNOME & Other Linux Desktops (XFCE, Hyprland, Sway, Cinnamon, MATE)**: [docs/GNOME-LINUX.md](docs/GNOME-LINUX.md)
- **Windows 10 / 11**: [docs/WINDOWS.md](docs/WINDOWS.md)
- **macOS**: [docs/MACOS.md](docs/MACOS.md)
- **Free Store & Package Publishing Guide (KDE Store, GitHub Releases, Winget, Homebrew, AUR)**: [docs/PUBLISHING.md](docs/PUBLISHING.md)

### Quick Install (KDE Plasma 6)
```bash
git clone https://github.com/njd07/jp-vocab-plasmoid.git
cd jp-vocab-plasmoid
./platforms/kde/install.sh
```

### Quick Run (GNOME / Linux / Windows / macOS Standalone Widget)
```bash
python3 platforms/desktop-app/jp_vocab_app.py
```

## License

GPL-3.0+ — see [LICENSE](LICENSE).
