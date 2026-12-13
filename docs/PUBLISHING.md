# Free Store & Package Publishing Guide

**Japanese Vocab Card** — *Learn Vocabs for JLPT N5*

All channels below are **100% free** for open-source (`GPL-3.0+`) distribution.

---

## 1. KDE Store (`store.kde.org` / Plasma Discover)
1. Build the `.plasmoid` package locally (ignored by git):
   ```bash
   ./scripts/package-plasmoid.sh
   ```
   Output: `dist/org.nrishan.jpvocab-1.0.0.plasmoid`
2. Sign in at [store.kde.org](https://store.kde.org) → **Add Product**:
   - **Name**: `Japanese Vocab Card`
   - **Category**: `Plasma 6 Applets`
   - **Summary / Description**: `Learn Vocabs for JLPT N5`
   - **License**: `GPL-3.0+`
   - **Source / GitHub**: `https://github.com/njd07/japanese-vocab-card`
   - **Upload File**: `dist/org.nrishan.jpvocab-1.0.0.plasmoid`
   - **Screenshots**: Upload screenshots of the desktop frosted-glass card, pinned overlay, examples view, and settings page.

---

## 2. GitHub Releases (All Platforms)
Tag a release (`v1.0.0`) on GitHub and attach:
- `org.nrishan.jpvocab-1.0.0.plasmoid` (KDE Plasma 6)
- `JapaneseVocabCard-Windows.zip` (built via PyInstaller on Windows)
- `JapaneseVocabCard-macOS.zip` (built via PyInstaller on macOS)

*(You can even automate Windows + macOS builds for free using GitHub Actions on `windows-latest` and `macos-latest` runners!)*

---

## 3. Linux Community Channels (Free)
- **Pling / OpenDesktop** (feeds KDE Store + GNOME-Look): attach the `.plasmoid` or Linux standalone archive.
- **Arch User Repository (AUR)**: submit a `PKGBUILD` (e.g. `plasma6-applets-jp-vocab-git`) pulling directly from `https://github.com/njd07/japanese-vocab-card`.

---

## 4. Windows & macOS Free Package Managers
- **Windows (`winget`)**: Open a free PR to [microsoft/winget-pkgs](https://github.com/microsoft/winget-pkgs) pointing to your `JapaneseVocabCard-Windows.zip`/`.exe` on GitHub Releases. Users can then run `winget install njd07.JapaneseVocabCard`.
- **macOS (`Homebrew Cask`)**: Create a free `njd07/homebrew-tap` repo with a Cask pointing to `JapaneseVocabCard-macOS.zip` on GitHub Releases. Users can then run `brew install --cask njd07/tap/japanese-vocab-card`.

*(Paid stores like Microsoft Store registration or Apple Mac App Store \$99/yr are not needed when using GitHub Releases + Winget + Homebrew.)*
