# Japanese Vocab Card (Plasma 6 Plasmoid)

A frosted-glass desktop flashcard widget for **KDE Plasma 6** designed for learning **common JLPT N5 vocabulary**. It displays one Japanese word at a time (kana, romaji, and English meaning) and rotates automatically so you pick up vocabulary passively while working.

## Features

- **Real Frosted-Glass Blur**: Captures the desktop wallpaper behind the widget via `ShaderEffectSource` and applies Qt 6's `MultiEffect` blur with 28px rounded corners, a soft white gradient, and a crisp glass border (falls back cleanly to a translucent card in panels or `plasmoidviewer`).
- **Live Word List (`~/jp-vocab.txt`)**: Re-reads `~/jp-vocab.txt` on every word change so edits take effect immediately without restarting Plasma. Includes **1,100+ common JLPT N5 words** with **3–5 example sentences each** as a default fallback.
- **Example Sentences & Quick Actions**: Click the card (or `Examples ▾`) to view 3–5 example sentences, pause/resume the timer (with automatic pause on hover), copy the Japanese word, or look it up on Jisho.org.
- **Pin on Top (All Desktops)**: Pin the card into an always-on-top floating overlay across all virtual desktops with press-and-hold drag, fullscreen auto-hide, and click-through mode.
- **Smooth Transitions & Navigation**: Fade-out/fade-in word transitions, non-repeating random selection, and **Prev (`‹`) / Next (`›`)** buttons with history navigation.
- **Configurable (Right-click → Configure)**:
  - Word change interval (seconds)
  - Japanese font size (px)
  - Card opacity
  - Random vs. sequential order
  - Countdown progress bar toggle
  - **Quiz mode** (tap the card to reveal the English meaning)
  - Live blur toggle for animated/video wallpapers

## Word List Format (`~/jp-vocab.txt`)

One word per line in `japanese|romaji|meaning` format. Blank lines and `#` comments are ignored:

```text
# Food & Drink
たべます|tabemasu|to eat
のみます|nomimasu|to drink
みず|mizu|water
```

## Installation (KDE Plasma 6)

### From source
```bash
git clone https://github.com/njd07/jp-vocab-plasmoid.git
cd jp-vocab-plasmoid
kpackagetool6 -t Plasma/Applet -i .
```

To upgrade an existing install:
```bash
kpackagetool6 -t Plasma/Applet -u .
```

Copy the starter JLPT N5 word list if you don't already have `~/jp-vocab.txt`:
```bash
cp contents/data/jp-vocab.txt ~/jp-vocab.txt
```

Then right-click your desktop → **Enter Edit Mode** → **Add or Manage Widgets…** → search for **Japanese Vocab Card** and drag it onto your desktop.

### Packaging for KDE Store (`.plasmoid`)
```bash
zip -r org.nrishan.jpvocab.plasmoid metadata.json contents/
```

---

## Using the Same `~/jp-vocab.txt` on GNOME

GNOME doesn't use Plasma `.plasmoid` widgets, but you can use the exact same `~/jp-vocab.txt` file on GNOME in two easy ways:

1. **Top-bar widget (with [Executor](https://extensions.gnome.org/extension/2932/executor/) or [Argos](https://extensions.gnome.org/extension/1176/argos/))**:
   Save this script as `~/.local/bin/jp-vocab-gnome.sh` and `chmod +x` it:
   ```bash
   #!/usr/bin/env bash
   grep -v -E '^\s*(#|$)' "$HOME/jp-vocab.txt" | shuf -n 1 | awk -F'|' '{print $1 " (" $2 ") — " $3}'
   ```
   Point **Executor** to run `~/.local/bin/jp-vocab-gnome.sh` every `60` seconds.

2. **Desktop notifications (systemd user timer)**:
   Run the same script with `notify-send` on a 1-minute `systemd --user` timer to show passive vocabulary popups on any Linux desktop.

## License

GPL-3.0+ — see [LICENSE](LICENSE).
