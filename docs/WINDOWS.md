# Windows 10 / 11 Installation Guide

**Japanese Vocab Card** — *Learn Vocabs for JLPT N5*

Windows uses the standalone Python floating flashcard app (`platforms/desktop-app/jp_vocab_app.py`), which shares the exact same `%USERPROFILE%\jp-vocab.txt` format.

---

## Option 1: Prebuilt `.exe` (From GitHub Releases)
1. Download `JapaneseVocabCard-Windows.zip` from [GitHub Releases](https://github.com/njd07/japanese-vocab-card/releases).
2. Extract and double-click `JapaneseVocabCard.exe`.
3. *(Optional)* To start automatically with Windows:
   - Press `Win + R`, type `shell:startup`, and place a shortcut to `JapaneseVocabCard.exe` inside that folder.

---

## Option 2: Run from Source (Python 3)
1. Install Python 3 from [python.org](https://www.python.org/downloads/) (Tkinter is included by default on Windows).
2. Clone or download the repository:
   ```powershell
   git clone https://github.com/njd07/japanese-vocab-card.git
   cd japanese-vocab-card
   copy contents\data\jp-vocab.txt "%USERPROFILE%\jp-vocab.txt"
   python platforms\desktop-app\jp_vocab_app.py
   ```
   *(Tip: Use `pythonw` instead of `python` to run without a console window.)*

---

## Building the Windows `.exe` for Releases
On Windows with `pip install pyinstaller`:
```powershell
pyinstaller --onefile --windowed --name JapaneseVocabCard ^
  --add-data "contents/data/jp-vocab.txt;." ^
  platforms/desktop-app/jp_vocab_app.py
```
Upload the resulting `dist\JapaneseVocabCard.exe` to **GitHub Releases** (free) and optionally submit a manifest to **Winget** (`microsoft/winget-pkgs`, also 100% free).
