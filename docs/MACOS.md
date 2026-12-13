# macOS Installation Guide

**Japanese Vocab Card** — *Learn Vocabs for JLPT N5*

macOS uses the standalone floating flashcard app (`platforms/desktop-app/jp_vocab_app.py`), reading `~/jp-vocab.txt` (or the bundled 1,127-word JLPT N5 list).

---

## Option 1: Prebuilt `.app` / `.dmg` (From GitHub Releases)
1. Download `JapaneseVocabCard-macOS.zip` (or `.dmg`) from [GitHub Releases](https://github.com/njd07/japanese-vocab-card/releases).
2. Move `JapaneseVocabCard.app` into `/Applications`.
3. On first launch, if macOS Gatekeeper warns about an unsigned free open-source app:
   - Right-click `JapaneseVocabCard.app` → **Open** → **Open**.

---

## Option 2: Run from Source (Homebrew Python)
macOS ships `Hiragino Sans` by default for crisp Japanese text.
```bash
brew install python-tk
git clone https://github.com/njd07/japanese-vocab-card.git
cd japanese-vocab-card
cp -n contents/data/jp-vocab.txt ~/jp-vocab.txt
python3 platforms/desktop-app/jp_vocab_app.py
```

---

## Building the macOS `.app` for Free Distribution
On macOS with `pip install pyinstaller`:
```bash
pyinstaller --windowed --name "JapaneseVocabCard" \
  --add-data "contents/data/jp-vocab.txt:." \
  platforms/desktop-app/jp_vocab_app.py
```
Zip `dist/JapaneseVocabCard.app` and upload it to **GitHub Releases** (free), and optionally publish a **Homebrew Cask** tap (`github.com/njd07/homebrew-tap`) so Mac users can install with `brew install --cask njd07/tap/jp-vocab-card`.

*(Note: Publishing on the Apple Mac App Store requires a paid \$99/year Apple Developer membership, whereas GitHub Releases + Homebrew Cask is 100% free.)*
