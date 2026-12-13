#!/usr/bin/env python3
"""
Japanese Vocab Card — Cross-Platform Desktop Widget (Windows / macOS / Linux)
Description: Learn Vocabs for JLPT N5

Uses only Python 3's built-in standard library (tkinter + webbrowser).
Reads ~/jp-vocab.txt (japanese|romaji|meaning|ex1;;ex2;;...) and falls back
to the bundled contents/data/jp-vocab.txt if ~/jp-vocab.txt does not exist.
"""

from __future__ import annotations

import random
import sys
import urllib.parse
import webbrowser
from pathlib import Path
import tkinter as tk
from tkinter import font as tkfont


def find_vocab_file() -> Path:
    user_file = Path.home() / "jp-vocab.txt"
    if user_file.is_file():
        return user_file
    here = Path(__file__).resolve()
    for parent in [here.parent, here.parent.parent, here.parent.parent.parent]:
        candidate = parent / "contents" / "data" / "jp-vocab.txt"
        if candidate.is_file():
            return candidate
    if getattr(sys, "frozen", False) and hasattr(sys, "_MEIPASS"):
        frozen_cand = Path(sys._MEIPASS) / "jp-vocab.txt"
        if frozen_cand.is_file():
            return frozen_cand
    return user_file


def load_words() -> list[dict]:
    path = find_vocab_file()
    if not path.is_file():
        return [{
            "jp": "ファイルなし",
            "romaji": "fairu nashi",
            "meaning": "Create ~/jp-vocab.txt to add words",
            "examples": [],
        }]
    words: list[dict] = []
    for raw in path.read_text(encoding="utf-8", errors="replace").splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split("|")
        if len(parts) < 3:
            continue
        jp = parts[0].strip()
        romaji = parts[1].strip()
        meaning = parts[2].strip()
        examples = []
        if len(parts) >= 4:
            examples = [x.strip() for x in "|".join(parts[3:]).split(";;") if x.strip()]
        if jp:
            words.append({
                "jp": jp,
                "romaji": romaji,
                "meaning": meaning,
                "examples": examples,
            })
    return words or [{
        "jp": "ファイル空",
        "romaji": "fairu kara",
        "meaning": "Add words to ~/jp-vocab.txt",
        "examples": [],
    }]


class VocabWidgetApp:
    def __init__(self) -> None:
        self.root = tk.Tk()
        self.root.title("Japanese Vocab Card — Learn Vocabs for JLPT N5")
        self.root.overrideredirect(True)
        self.root.attributes("-topmost", True)
        try:
            self.root.attributes("-alpha", 0.90)
        except tk.TclError:
            pass

        self.interval_sec = 60
        self.quiz_mode = False
        self.meaning_revealed = True
        self.user_paused = False
        self.hover_paused = False
        self.always_on_top = True
        self.examples_open = False
        self.elapsed_ms = 0
        self.history: list[dict] = []
        self.history_idx = -1
        self.current: dict = {}

        self.drag_x = 0
        self.drag_y = 0

        self.bg_color = "#1B1E28"
        self.card_border = "#485066"
        self.fg_main = "#FFFFFF"
        self.fg_sub = "#CBD5E1"
        self.fg_muted = "#94A3B8"
        self.pill_bg = "#2A3040"

        self.root.configure(bg=self.card_border)
        self.card = tk.Frame(self.root, bg=self.bg_color, padx=14, pady=10)
        self.card.pack(fill="both", expand=True, padx=1, pady=1)

        # Pick readable CJK font per platform
        available = set(tkfont.families())
        if "Noto Sans CJK JP" in available:
            jp_family = "Noto Sans CJK JP"
        elif "Hiragino Sans" in available:
            jp_family = "Hiragino Sans"
        elif "Yu Gothic UI" in available:
            jp_family = "Yu Gothic UI"
        elif "Meiryo" in available:
            jp_family = "Meiryo"
        else:
            jp_family = "Sans"

        self.jp_font = (jp_family, 24, "bold")
        self.romaji_font = ("Sans", 11)
        self.meaning_font = ("Sans", 12)
        self.small_font = (jp_family, 9)

        # Top control row (Pause | Title/Spacer | Pin | Close)
        top_row = tk.Frame(self.card, bg=self.bg_color)
        top_row.pack(fill="x")

        self.pause_btn = tk.Button(
            top_row, text="⏸", command=self.toggle_pause,
            bg=self.pill_bg, fg=self.fg_main, bd=0, relief="flat",
            activebackground="#3B4254", activeforeground="#FFFFFF",
            padx=6, pady=1, cursor="hand2"
        )
        self.pause_btn.pack(side="left")

        self.pin_btn = tk.Button(
            top_row, text="📌", command=self.toggle_topmost,
            bg="#3B4254", fg=self.fg_main, bd=0, relief="flat",
            activebackground="#4C566A", activeforeground="#FFFFFF",
            padx=6, pady=1, cursor="hand2"
        )
        self.pin_btn.pack(side="right", padx=(4, 0))

        close_btn = tk.Button(
            top_row, text="✕", command=self.root.destroy,
            bg=self.pill_bg, fg=self.fg_sub, bd=0, relief="flat",
            activebackground="#4C566A", activeforeground="#FFFFFF",
            padx=6, pady=1, cursor="hand2"
        )
        close_btn.pack(side="right")

        # Main center area (Prev | Word | Next)
        self.mid_frame = tk.Frame(self.card, bg=self.bg_color)
        self.mid_frame.pack(fill="both", expand=True, pady=(4, 4))

        self.prev_btn = tk.Button(
            self.mid_frame, text="‹", command=self.go_prev,
            bg=self.pill_bg, fg=self.fg_main, bd=0, relief="flat",
            font=("Sans", 15, "bold"), width=2, cursor="hand2"
        )
        self.prev_btn.pack(side="left", padx=(0, 6))

        self.center_frame = tk.Frame(self.mid_frame, bg=self.bg_color)
        self.center_frame.pack(side="left", fill="both", expand=True)

        self.jp_label = tk.Label(
            self.center_frame, text="", font=self.jp_font,
            bg=self.bg_color, fg=self.fg_main
        )
        self.jp_label.pack(pady=(2, 0))

        self.romaji_label = tk.Label(
            self.center_frame, text="", font=self.romaji_font,
            bg=self.bg_color, fg=self.fg_sub
        )
        self.romaji_label.pack()

        self.meaning_label = tk.Label(
            self.center_frame, text="", font=self.meaning_font,
            bg=self.bg_color, fg=self.fg_main, wraplength=240, justify="center"
        )
        self.meaning_label.pack(pady=(2, 4))

        self.ex_btn = tk.Button(
            self.center_frame, text="Examples ▾", command=self.toggle_examples,
            bg=self.pill_bg, fg=self.fg_sub, bd=0, relief="flat",
            font=("Sans", 9), padx=10, pady=2, cursor="hand2"
        )
        self.ex_btn.pack()

        self.next_btn = tk.Button(
            self.mid_frame, text="›", command=self.go_next,
            bg=self.pill_bg, fg=self.fg_main, bd=0, relief="flat",
            font=("Sans", 15, "bold"), width=2, cursor="hand2"
        )
        self.next_btn.pack(side="right", padx=(6, 0))

        # Collapsible examples panel
        self.ex_frame = tk.Frame(self.card, bg="#232836", padx=8, pady=6)
        self.ex_text = tk.Label(
            self.ex_frame, text="", font=self.small_font,
            bg="#232836", fg=self.fg_sub, justify="left", wraplength=310
        )
        self.ex_text.pack(fill="both", expand=True)

        # Progress bar
        self.progress_canvas = tk.Canvas(
            self.card, height=3, bg="#2E3440", highlightthickness=0
        )
        self.progress_canvas.pack(fill="x", pady=(4, 0))
        self.progress_bar = self.progress_canvas.create_rectangle(
            0, 0, 0, 3, fill="#E2E8F0", width=0
        )

        # Right-click context menu
        self.menu = tk.Menu(self.root, tearoff=0, bg="#252A36", fg="#FFFFFF")
        self.menu.add_command(label="Next Word", command=self.go_next)
        self.menu.add_command(label="Previous Word", command=self.go_prev)
        self.menu.add_command(label="Pause / Resume", command=self.toggle_pause)
        self.menu.add_separator()
        self.menu.add_command(label="Copy Japanese Word", command=self.copy_word)
        self.menu.add_command(label="Look up on Jisho.org", command=self.open_jisho)
        self.menu.add_command(label="Toggle Quiz Mode", command=self.toggle_quiz)
        self.menu.add_command(label="Toggle Always on Top", command=self.toggle_topmost)
        self.menu.add_separator()
        self.menu.add_command(label="Quit", command=self.root.destroy)

        # Bind drag, hover-pause, and right-click
        for widget in (self.card, self.center_frame, self.jp_label, self.romaji_label, self.meaning_label):
            widget.bind("<ButtonPress-1>", self.on_drag_start)
            widget.bind("<B1-Motion>", self.on_drag_move)
            widget.bind("<Button-3>", self.on_right_click)
            widget.bind("<Button-2>", self.on_right_click)

        self.root.bind("<Enter>", lambda _e: self.set_hover(True))
        self.root.bind("<Leave>", lambda _e: self.set_hover(False))
        self.meaning_label.bind("<Button-1>", self.on_meaning_tap)

        # Position in top-right corner
        sw = self.root.winfo_screenwidth()
        self.root.geometry(f"360x200+{max(20, sw - 390)}+48")

        self.pick_new_word(init=True)
        self.tick()

    def set_hover(self, hovering: bool) -> None:
        self.hover_paused = hovering

    def on_drag_start(self, event: tk.Event) -> None:
        self.drag_x = event.x_root - self.root.winfo_x()
        self.drag_y = event.y_root - self.root.winfo_y()

    def on_drag_move(self, event: tk.Event) -> None:
        x = event.x_root - self.drag_x
        y = event.y_root - self.drag_y
        self.root.geometry(f"+{x}+{y}")

    def on_right_click(self, event: tk.Event) -> None:
        self.menu.tk_popup(event.x_root, event.y_root)

    def on_meaning_tap(self, _event: tk.Event) -> None:
        if self.quiz_mode:
            self.meaning_revealed = not self.meaning_revealed
            self.render()

    def toggle_pause(self) -> None:
        self.user_paused = not self.user_paused
        self.pause_btn.config(text="▶" if self.user_paused else "⏸")

    def toggle_topmost(self) -> None:
        self.always_on_top = not self.always_on_top
        self.root.attributes("-topmost", self.always_on_top)
        self.pin_btn.config(bg="#3B4254" if self.always_on_top else self.pill_bg)

    def toggle_quiz(self) -> None:
        self.quiz_mode = not self.quiz_mode
        self.meaning_revealed = not self.quiz_mode
        self.render()

    def toggle_examples(self) -> None:
        if not self.current.get("examples"):
            return
        self.examples_open = not self.examples_open
        if self.examples_open:
            lines = [f"{i + 1}. {ex}" for i, ex in enumerate(self.current["examples"][:5])]
            self.ex_text.config(text="\n".join(lines))
            self.ex_frame.pack(fill="both", expand=True, pady=(4, 2))
            self.ex_btn.config(text="Hide Examples ▴")
            self.root.geometry(f"360x340+{self.root.winfo_x()}+{self.root.winfo_y()}")
        else:
            self.ex_frame.pack_forget()
            self.ex_btn.config(text=f"Examples ({len(self.current['examples'])}) ▾")
            self.root.geometry(f"360x200+{self.root.winfo_x()}+{self.root.winfo_y()}")

    def copy_word(self) -> None:
        self.root.clipboard_clear()
        self.root.clipboard_append(self.current.get("jp", ""))

    def open_jisho(self) -> None:
        q = urllib.parse.quote(self.current.get("jp", ""))
        webbrowser.open(f"https://jisho.org/search/{q}")

    def pick_new_word(self, init: bool = False) -> None:
        words = load_words()
        if len(words) == 1:
            chosen = words[0]
        else:
            chosen = random.choice(words)
            guard = 0
            while chosen["jp"] == self.current.get("jp") and guard < 12:
                chosen = random.choice(words)
                guard += 1
        if init:
            self.history = [chosen]
            self.history_idx = 0
        else:
            if self.history_idx < len(self.history) - 1:
                self.history = self.history[:self.history_idx + 1]
            self.history.append(chosen)
            if len(self.history) > 50:
                self.history.pop(0)
            self.history_idx = len(self.history) - 1
        self.show_word(chosen)

    def show_word(self, word: dict) -> None:
        self.current = word
        self.meaning_revealed = not self.quiz_mode
        self.elapsed_ms = 0
        if self.examples_open:
            self.examples_open = False
            self.ex_frame.pack_forget()
            self.root.geometry(f"360x200+{self.root.winfo_x()}+{self.root.winfo_y()}")
        self.render()

    def render(self) -> None:
        self.jp_label.config(text=self.current.get("jp", ""))
        self.romaji_label.config(text=self.current.get("romaji", ""))
        if self.meaning_revealed:
            self.meaning_label.config(text=self.current.get("meaning", ""), fg=self.fg_main)
        else:
            self.meaning_label.config(text="Tap to reveal", fg=self.fg_muted)
        exs = self.current.get("examples", [])
        if exs:
            self.ex_btn.config(text=f"Examples ({len(exs)}) ▾")
            self.ex_btn.pack()
        else:
            self.ex_btn.pack_forget()

    def go_next(self) -> None:
        if 0 <= self.history_idx < len(self.history) - 1:
            self.history_idx += 1
            self.show_word(self.history[self.history_idx])
        else:
            self.pick_new_word()

    def go_prev(self) -> None:
        if self.history_idx > 0:
            self.history_idx -= 1
            self.show_word(self.history[self.history_idx])
        else:
            self.pick_new_word()

    def tick(self) -> None:
        paused = self.user_paused or self.hover_paused or self.examples_open
        if not paused:
            self.elapsed_ms += 250
            total_ms = self.interval_sec * 1000
            frac = min(1.0, self.elapsed_ms / total_ms)
            w = max(1, self.progress_canvas.winfo_width())
            self.progress_canvas.coords(self.progress_bar, 0, 0, int(w * frac), 3)
            self.progress_canvas.itemconfig(self.progress_bar, fill="#E2E8F0")
            if self.elapsed_ms >= total_ms:
                self.elapsed_ms = 0
                self.go_next()
        else:
            self.progress_canvas.itemconfig(self.progress_bar, fill="#FBBF24")
        self.root.after(250, self.tick)

    def run(self) -> None:
        self.root.mainloop()


if __name__ == "__main__":
    VocabWidgetApp().run()
