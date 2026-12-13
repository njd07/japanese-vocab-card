#!/usr/bin/env python3
"""
Japanese Vocab Card — Cross-Platform Desktop Widget (GNOME / Linux / Windows / macOS)
Description: Learn Vocabs for JLPT N5

- On Linux with GTK3 + Cairo (pre-installed on Fedora/Ubuntu/Arch GNOME):
  renders a true RGBA translucent 28px rounded frosted-glass card (works on Wayland & X11).
- On Windows / macOS (or Linux without PyGObject):
  falls back to built-in Python 3 Tkinter.

Reads ~/jp-vocab.txt (japanese|romaji|meaning|ex1;;ex2;;...) on every word change
and falls back to contents/data/jp-vocab.txt if ~/jp-vocab.txt does not exist.
"""

from __future__ import annotations

import json
import math
import random
import sys
import urllib.parse
import webbrowser
from pathlib import Path

SETTINGS_PATH = Path.home() / ".config" / "jp-vocab-card" / "settings.json"

DEFAULT_SETTINGS = {
    "interval_sec": 30,
    "font_size": 28,
    "card_opacity": 0.78,
    "random_order": True,
    "pause_on_hover": True,
    "quiz_mode": False,
    "always_on_top": True,
}


def load_settings() -> dict:
    cfg = dict(DEFAULT_SETTINGS)
    try:
        if SETTINGS_PATH.is_file():
            data = json.loads(SETTINGS_PATH.read_text(encoding="utf-8"))
            if isinstance(data, dict):
                cfg.update(data)
    except Exception:
        pass
    return cfg


def save_settings(cfg: dict) -> None:
    try:
        SETTINGS_PATH.parent.mkdir(parents=True, exist_ok=True)
        SETTINGS_PATH.write_text(json.dumps(cfg, indent=2), encoding="utf-8")
    except Exception:
        pass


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


class VocabController:
    def __init__(self) -> None:
        self.cfg = load_settings()
        self.meaning_revealed = not self.cfg["quiz_mode"]
        self.user_paused = False
        self.hover_paused = False
        self.examples_open = False
        self.elapsed_ms = 0
        self.history: list[dict] = []
        self.history_idx = -1
        self.seq_idx = -1
        self.current: dict = {}

    @property
    def is_paused(self) -> bool:
        return self.user_paused or (self.cfg["pause_on_hover"] and self.hover_paused) or self.examples_open

    def pick_new_word(self, init: bool = False) -> dict:
        words = load_words()
        if len(words) == 1:
            self.seq_idx = 0
            chosen = words[0]
        elif not self.cfg["random_order"]:
            self.seq_idx = (self.seq_idx + 1) % len(words)
            chosen = words[self.seq_idx]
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
        self.set_word(chosen)
        return chosen

    def set_word(self, word: dict) -> None:
        self.current = word
        self.meaning_revealed = not self.cfg["quiz_mode"]
        self.examples_open = False
        self.elapsed_ms = 0

    def go_next(self) -> dict:
        if 0 <= self.history_idx < len(self.history) - 1:
            self.history_idx += 1
            self.set_word(self.history[self.history_idx])
            return self.current
        return self.pick_new_word()

    def go_prev(self) -> dict:
        if self.history_idx > 0:
            self.history_idx -= 1
            self.set_word(self.history[self.history_idx])
            return self.current
        return self.pick_new_word()


# ═══════════════════════════════════════════════════════════════════════════════
# Backend 1: GTK3 + Cairo Glassmorphism (GNOME / Linux Wayland & X11)
# ═══════════════════════════════════════════════════════════════════════════════

def try_run_gtk() -> bool:
    if not sys.platform.startswith("linux"):
        return False
    try:
        import gi
        gi.require_version("Gtk", "3.0")
        from gi.repository import Gtk, Gdk, GLib, Pango
        import cairo
    except Exception:
        return False

    class GtkVocabWindow(Gtk.Window):
        def __init__(self) -> None:
            super().__init__(title="Japanese Vocab Card — Learn Vocabs for JLPT N5")
            self.ctrl = VocabController()
            self.settings_win = None

            self.set_decorated(False)
            self.set_app_paintable(True)
            self.set_resizable(False)
            self.set_keep_above(bool(self.ctrl.cfg["always_on_top"]))
            self.set_skip_taskbar_hint(False)

            screen = self.get_screen()
            visual = screen.get_rgba_visual()
            if visual is not None and screen.is_composited():
                self.set_visual(visual)

            self.add_events(
                Gdk.EventMask.BUTTON_PRESS_MASK
                | Gdk.EventMask.ENTER_NOTIFY_MASK
                | Gdk.EventMask.LEAVE_NOTIFY_MASK
            )

            self._apply_css()

            outer = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4)
            outer.set_margin_top(12)
            outer.set_margin_bottom(12)
            outer.set_margin_start(14)
            outer.set_margin_end(14)
            self.add(outer)

            # Top bar: Pause (left) | Settings + Close (right)
            top_bar = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=6)
            outer.pack_start(top_bar, False, False, 0)

            self.pause_btn = Gtk.Button(label="⏸")
            self.pause_btn.get_style_context().add_class("pill-btn")
            self.pause_btn.set_tooltip_text("Pause / Resume")
            self.pause_btn.connect("clicked", self._on_pause)
            top_bar.pack_start(self.pause_btn, False, False, 0)

            drag_spacer = Gtk.EventBox()
            drag_spacer.set_visible_window(False)
            top_bar.pack_start(drag_spacer, True, True, 0)

            self.cfg_btn = Gtk.Button(label="⚙")
            self.cfg_btn.get_style_context().add_class("pill-btn")
            self.cfg_btn.set_tooltip_text("Settings")
            self.cfg_btn.connect("clicked", lambda _w: self.open_settings())
            top_bar.pack_end(self.cfg_btn, False, False, 0)

            close_btn = Gtk.Button(label="✕")
            close_btn.get_style_context().add_class("pill-btn")
            close_btn.set_tooltip_text("Close")
            close_btn.connect("clicked", lambda _w: Gtk.main_quit())
            top_bar.pack_end(close_btn, False, False, 0)

            # Main row: Prev | Word Column | Next
            mid_row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
            outer.pack_start(mid_row, True, True, 2)

            self.prev_btn = Gtk.Button(label="‹")
            self.prev_btn.get_style_context().add_class("nav-btn")
            self.prev_btn.set_valign(Gtk.Align.CENTER)
            self.prev_btn.connect("clicked", lambda _w: self._prev())
            mid_row.pack_start(self.prev_btn, False, False, 0)

            center_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=3)
            center_box.set_valign(Gtk.Align.CENTER)
            mid_row.pack_start(center_box, True, True, 0)

            self.jp_label = Gtk.Label()
            self.jp_label.set_line_wrap(True)
            self.jp_label.set_justify(Gtk.Justification.CENTER)
            self.jp_label.get_style_context().add_class("jp-text")
            center_box.pack_start(self.jp_label, False, False, 0)

            self.romaji_label = Gtk.Label()
            self.romaji_label.set_ellipsize(Pango.EllipsizeMode.END)
            self.romaji_label.get_style_context().add_class("romaji-text")
            center_box.pack_start(self.romaji_label, False, False, 0)

            meaning_evt = Gtk.EventBox()
            meaning_evt.set_visible_window(False)
            meaning_evt.connect("button-press-event", self._on_meaning_click)
            self.meaning_label = Gtk.Label()
            self.meaning_label.set_line_wrap(True)
            self.meaning_label.set_max_width_chars(30)
            self.meaning_label.set_justify(Gtk.Justification.CENTER)
            self.meaning_label.get_style_context().add_class("meaning-text")
            meaning_evt.add(self.meaning_label)
            center_box.pack_start(meaning_evt, False, False, 2)

            self.ex_btn = Gtk.Button(label="Examples ▾")
            self.ex_btn.get_style_context().add_class("ex-pill")
            self.ex_btn.set_halign(Gtk.Align.CENTER)
            self.ex_btn.connect("clicked", lambda _w: self._toggle_examples())
            center_box.pack_start(self.ex_btn, False, False, 2)

            self.next_btn = Gtk.Button(label="›")
            self.next_btn.get_style_context().add_class("nav-btn")
            self.next_btn.set_valign(Gtk.Align.CENTER)
            self.next_btn.connect("clicked", lambda _w: self._next())
            mid_row.pack_end(self.next_btn, False, False, 0)

            # Scrollable Examples panel
            self.ex_scroll = Gtk.ScrolledWindow()
            self.ex_scroll.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
            self.ex_scroll.set_min_content_height(130)
            self.ex_scroll.set_max_content_height(180)
            self.ex_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6)
            self.ex_scroll.add(self.ex_box)
            outer.pack_start(self.ex_scroll, False, False, 4)

            # Progress bar
            self.progress_bar = Gtk.ProgressBar()
            self.progress_bar.get_style_context().add_class("vocab-progress")
            outer.pack_end(self.progress_bar, False, False, 2)

            self.connect("draw", self._on_draw)
            self.connect("button-press-event", self._on_button_press)
            self.connect("enter-notify-event", lambda _w, _e: self._set_hover(True))
            self.connect("leave-notify-event", lambda _w, _e: self._set_hover(False))
            self.connect("destroy", Gtk.main_quit)

            self.set_size_request(360, 195)
            self.ctrl.pick_new_word(init=True)
            self._render()
            self.show_all()
            self.ex_scroll.hide()

            GLib.timeout_add(250, self._on_tick)

        def _apply_css(self) -> None:
            css = f"""
            .jp-text {{
                color: #ffffff;
                font-family: "Noto Sans CJK JP", Sans;
                font-size: {int(self.ctrl.cfg["font_size"])}px;
                font-weight: 500;
            }}
            .romaji-text {{
                color: rgba(255, 255, 255, 0.78);
                font-size: 13px;
            }}
            .meaning-text {{
                color: rgba(255, 255, 255, 0.94);
                font-size: 14px;
            }}
            .pill-btn {{
                background: rgba(255, 255, 255, 0.10);
                color: rgba(255, 255, 255, 0.85);
                border: 1px solid rgba(255, 255, 255, 0.20);
                border-radius: 13px;
                min-width: 24px;
                min-height: 24px;
                padding: 0 7px;
            }}
            .pill-btn:hover {{
                background: rgba(255, 255, 255, 0.24);
            }}
            .nav-btn {{
                background: rgba(255, 255, 255, 0.08);
                color: rgba(255, 255, 255, 0.85);
                border: 1px solid rgba(255, 255, 255, 0.16);
                border-radius: 16px;
                min-width: 30px;
                min-height: 30px;
                font-size: 18px;
                padding: 0;
            }}
            .nav-btn:hover {{
                background: rgba(255, 255, 255, 0.24);
            }}
            .ex-pill {{
                background: rgba(255, 255, 255, 0.14);
                color: rgba(255, 255, 255, 0.90);
                border: 1px solid rgba(255, 255, 255, 0.22);
                border-radius: 11px;
                font-size: 11px;
                padding: 2px 10px;
            }}
            .ex-pill:hover {{
                background: rgba(255, 255, 255, 0.26);
            }}
            .ex-item {{
                background: rgba(255, 255, 255, 0.09);
                color: rgba(255, 255, 255, 0.92);
                border-radius: 10px;
                padding: 6px 8px;
                font-family: "Noto Sans CJK JP", Sans;
                font-size: 12px;
            }}
            progressbar.vocab-progress trough {{
                min-height: 3px;
                background-color: rgba(255, 255, 255, 0.16);
                border-radius: 2px;
                border: none;
            }}
            progressbar.vocab-progress progress {{
                min-height: 3px;
                background-color: rgba(255, 255, 255, 0.80);
                border-radius: 2px;
            }}
            """
            provider = Gtk.CssProvider()
            provider.load_from_data(css.encode("utf-8"))
            Gtk.StyleContext.add_provider_for_screen(
                Gdk.Screen.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
            )

        def _rounded_rect(self, cr, x: float, y: float, w: float, h: float, r: float) -> None:
            r = min(r, w / 2.0, h / 2.0)
            cr.new_sub_path()
            cr.arc(x + w - r, y + r, r, -math.pi / 2, 0)
            cr.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
            cr.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
            cr.arc(x + r, y + r, r, math.pi, 3 * math.pi / 2)
            cr.close_path()

        def _on_draw(self, widget, cr) -> bool:
            alloc = widget.get_allocation()
            w, h = float(alloc.width), float(alloc.height)
            op = max(0.25, min(1.0, float(self.ctrl.cfg["card_opacity"])))

            cr.set_operator(cairo.OPERATOR_SOURCE)
            cr.set_source_rgba(0, 0, 0, 0)
            cr.paint()
            cr.set_operator(cairo.OPERATOR_OVER)

            # Translucent frosted-glass base gradient
            self._rounded_rect(cr, 0.5, 0.5, w - 1, h - 1, 28)
            pat = cairo.LinearGradient(0, 0, 0, h)
            pat.add_color_stop_rgba(0.0, 0.22, 0.25, 0.34, 0.80 * op)
            pat.add_color_stop_rgba(0.5, 0.14, 0.16, 0.23, 0.78 * op)
            pat.add_color_stop_rgba(1.0, 0.08, 0.10, 0.15, 0.86 * op)
            cr.set_source(pat)
            cr.fill_preserve()

            # Soft white glass highlight sheen
            sheen = cairo.LinearGradient(0, 0, 0, h * 0.65)
            sheen.add_color_stop_rgba(0.0, 1.0, 1.0, 1.0, 0.18 * op)
            sheen.add_color_stop_rgba(1.0, 1.0, 1.0, 1.0, 0.0)
            cr.set_source(sheen)
            cr.fill_preserve()

            # Outer thin light border
            cr.set_line_width(1.2)
            cr.set_source_rgba(1.0, 1.0, 1.0, 0.34)
            cr.stroke()

            # Inner specular rim
            self._rounded_rect(cr, 1.8, 1.8, w - 3.6, h - 3.6, 26.5)
            cr.set_line_width(1.0)
            cr.set_source_rgba(1.0, 1.0, 1.0, 0.12)
            cr.stroke()
            return False

        def _set_hover(self, hovering: bool) -> None:
            self.ctrl.hover_paused = hovering

        def _on_meaning_click(self, _w, event) -> bool:
            if event.button == 1 and self.ctrl.cfg["quiz_mode"]:
                self.ctrl.meaning_revealed = not self.ctrl.meaning_revealed
                self._render()
                return True
            return False

        def _on_button_press(self, _w, event) -> bool:
            if event.button == 3:
                self._show_menu(event)
                return True
            if event.button == 1:
                self.begin_move_drag(event.button, int(event.x_root), int(event.y_root), event.time)
                return True
            return False

        def _show_menu(self, event) -> None:
            menu = Gtk.Menu()
            items = [
                ("Next Word", lambda _m: self._next()),
                ("Previous Word", lambda _m: self._prev()),
                ("Resume Timer" if self.ctrl.user_paused else "Pause Timer", lambda _m: self._on_pause(None)),
                None,
                ("Copy Japanese Word", lambda _m: self._copy_word()),
                ("Look up on Jisho.org", lambda _m: self._open_jisho()),
                (f"{'✓ ' if self.ctrl.cfg['quiz_mode'] else ''}Quiz Mode", lambda _m: self._toggle_quiz()),
                (f"{'✓ ' if self.ctrl.cfg['always_on_top'] else ''}Always on Top", lambda _m: self._toggle_topmost()),
                ("Settings…", lambda _m: self.open_settings()),
                None,
                ("Quit", lambda _m: Gtk.main_quit()),
            ]
            for entry in items:
                if entry is None:
                    menu.append(Gtk.SeparatorMenuItem())
                else:
                    label, cb = entry
                    mi = Gtk.MenuItem(label=label)
                    mi.connect("activate", cb)
                    menu.append(mi)
            menu.show_all()
            menu.popup_at_pointer(event)

        def _on_pause(self, _w) -> None:
            self.ctrl.user_paused = not self.ctrl.user_paused
            self.pause_btn.set_label("▶" if self.ctrl.user_paused else "⏸")

        def _toggle_quiz(self) -> None:
            self.ctrl.cfg["quiz_mode"] = not self.ctrl.cfg["quiz_mode"]
            self.ctrl.meaning_revealed = not self.ctrl.cfg["quiz_mode"]
            save_settings(self.ctrl.cfg)
            self._render()

        def _toggle_topmost(self) -> None:
            self.ctrl.cfg["always_on_top"] = not self.ctrl.cfg["always_on_top"]
            self.set_keep_above(bool(self.ctrl.cfg["always_on_top"]))
            save_settings(self.ctrl.cfg)

        def _copy_word(self) -> None:
            cb = Gtk.Clipboard.get(Gdk.SELECTION_CLIPBOARD)
            cb.set_text(self.ctrl.current.get("jp", ""), -1)

        def _open_jisho(self) -> None:
            q = urllib.parse.quote(self.ctrl.current.get("jp", ""))
            webbrowser.open(f"https://jisho.org/search/{q}")

        def _toggle_examples(self) -> None:
            exs = self.ctrl.current.get("examples", [])
            if not exs:
                return
            self.ctrl.examples_open = not self.ctrl.examples_open
            if self.ctrl.examples_open:
                for child in self.ex_box.get_children():
                    self.ex_box.remove(child)
                for idx, ex in enumerate(exs[:5], 1):
                    lbl = Gtk.Label(label=f"{idx}. {ex}")
                    lbl.set_line_wrap(True)
                    lbl.set_xalign(0.0)
                    lbl.set_max_width_chars(38)
                    lbl.get_style_context().add_class("ex-item")
                    self.ex_box.pack_start(lbl, False, False, 0)
                self.ex_box.show_all()
                self.ex_scroll.show()
                self.ex_btn.set_label("Hide Examples ▴")
            else:
                self.ex_scroll.hide()
                self.ex_btn.set_label(f"Examples ({len(exs)}) ▾")
                self.resize(360, 195)

        def _next(self) -> None:
            self.ctrl.go_next()
            self._render()

        def _prev(self) -> None:
            self.ctrl.go_prev()
            self._render()

        def _render(self) -> None:
            w = self.ctrl.current
            self.jp_label.set_text(w.get("jp", ""))
            self.romaji_label.set_text(w.get("romaji", ""))
            if self.ctrl.meaning_revealed:
                self.meaning_label.set_text(w.get("meaning", ""))
            else:
                self.meaning_label.set_text("Tap meaning to reveal")
            exs = w.get("examples", [])
            if exs:
                self.ex_btn.set_label(f"Examples ({len(exs)}) ▾")
                self.ex_btn.show()
            else:
                self.ex_btn.hide()
            if not self.ctrl.examples_open:
                self.ex_scroll.hide()
                self.resize(360, 195)

        def _on_tick(self) -> bool:
            if not self.ctrl.is_paused:
                self.ctrl.elapsed_ms += 250
                total_ms = max(5, int(self.ctrl.cfg["interval_sec"])) * 1000
                self.progress_bar.set_fraction(min(1.0, self.ctrl.elapsed_ms / total_ms))
                if self.ctrl.elapsed_ms >= total_ms:
                    self.ctrl.elapsed_ms = 0
                    self.progress_bar.set_fraction(0.0)
                    self._next()
            return True

        def open_settings(self) -> None:
            if self.settings_win and self.settings_win.get_visible():
                self.settings_win.present()
                return

            win = Gtk.Window(title="Japanese Vocab Card — Settings")
            win.set_default_size(340, 260)
            win.set_keep_above(True)
            grid = Gtk.Grid(column_spacing=12, row_spacing=10)
            grid.set_border_width(14)
            win.add(grid)

            # Interval (seconds)
            grid.attach(Gtk.Label(label="Interval (seconds):", xalign=0), 0, 0, 1, 1)
            interval_spin = Gtk.SpinButton.new_with_range(5, 3600, 5)
            interval_spin.set_value(int(self.ctrl.cfg["interval_sec"]))
            grid.attach(interval_spin, 1, 0, 1, 1)

            # Font size
            grid.attach(Gtk.Label(label="Japanese font size (px):", xalign=0), 0, 1, 1, 1)
            font_spin = Gtk.SpinButton.new_with_range(18, 56, 2)
            font_spin.set_value(int(self.ctrl.cfg["font_size"]))
            grid.attach(font_spin, 1, 1, 1, 1)

            # Opacity
            grid.attach(Gtk.Label(label="Card opacity:", xalign=0), 0, 2, 1, 1)
            op_scale = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, 0.25, 1.0, 0.05)
            op_scale.set_value(float(self.ctrl.cfg["card_opacity"]))
            op_scale.set_hexpand(True)
            grid.attach(op_scale, 1, 2, 1, 1)

            # Checkboxes
            rand_chk = Gtk.CheckButton(label="Random word order")
            rand_chk.set_active(bool(self.ctrl.cfg["random_order"]))
            grid.attach(rand_chk, 0, 3, 2, 1)

            hover_chk = Gtk.CheckButton(label="Pause timer while hovering")
            hover_chk.set_active(bool(self.ctrl.cfg["pause_on_hover"]))
            grid.attach(hover_chk, 0, 4, 2, 1)

            quiz_chk = Gtk.CheckButton(label="Quiz mode (tap meaning to reveal)")
            quiz_chk.set_active(bool(self.ctrl.cfg["quiz_mode"]))
            grid.attach(quiz_chk, 0, 5, 2, 1)

            top_chk = Gtk.CheckButton(label="Always on top")
            top_chk.set_active(bool(self.ctrl.cfg["always_on_top"]))
            grid.attach(top_chk, 0, 6, 2, 1)

            save_btn = Gtk.Button(label="Apply & Save")
            grid.attach(save_btn, 0, 7, 2, 1)

            def on_save(_b) -> None:
                self.ctrl.cfg["interval_sec"] = int(interval_spin.get_value())
                self.ctrl.cfg["font_size"] = int(font_spin.get_value())
                self.ctrl.cfg["card_opacity"] = round(float(op_scale.get_value()), 2)
                self.ctrl.cfg["random_order"] = rand_chk.get_active()
                self.ctrl.cfg["pause_on_hover"] = hover_chk.get_active()
                self.ctrl.cfg["quiz_mode"] = quiz_chk.get_active()
                self.ctrl.cfg["always_on_top"] = top_chk.get_active()
                save_settings(self.ctrl.cfg)
                self.ctrl.meaning_revealed = not self.ctrl.cfg["quiz_mode"]
                self.ctrl.elapsed_ms = 0
                self.set_keep_above(bool(self.ctrl.cfg["always_on_top"]))
                self._apply_css()
                self.queue_draw()
                self._render()
                win.destroy()

            save_btn.connect("clicked", on_save)
            self.settings_win = win
            win.show_all()

    GtkVocabWindow()
    Gtk.main()
    return True


# ═══════════════════════════════════════════════════════════════════════════════
# Backend 2: Tkinter Fallback (Windows / macOS / Linux without GTK3)
# ═══════════════════════════════════════════════════════════════════════════════

def run_tk() -> None:
    import tkinter as tk
    from tkinter import font as tkfont

    class TkVocabApp:
        def __init__(self) -> None:
            self.ctrl = VocabController()
            self.root = tk.Tk()
            self.root.title("Japanese Vocab Card — Learn Vocabs for JLPT N5")
            self.root.overrideredirect(True)
            self.root.attributes("-topmost", bool(self.ctrl.cfg["always_on_top"]))
            try:
                self.root.attributes("-alpha", float(self.ctrl.cfg["card_opacity"]))
            except tk.TclError:
                pass

            self.drag_x = 0
            self.drag_y = 0
            self.bg_color = "#1B1E28"
            self.card_border = "#5A6580"
            self.fg_main = "#FFFFFF"
            self.fg_sub = "#CBD5E1"
            self.fg_muted = "#94A3B8"
            self.pill_bg = "#2A3040"

            self.root.configure(bg=self.card_border)
            self.card = tk.Frame(self.root, bg=self.bg_color, padx=14, pady=10)
            self.card.pack(fill="both", expand=True, padx=1, pady=1)

            available = set(tkfont.families())
            for cand in ("Noto Sans CJK JP", "Hiragino Sans", "Yu Gothic UI", "Meiryo"):
                if cand in available:
                    self.jp_family = cand
                    break
            else:
                self.jp_family = "Sans"

            top_row = tk.Frame(self.card, bg=self.bg_color)
            top_row.pack(fill="x")

            self.pause_btn = tk.Button(
                top_row, text="⏸", command=self.toggle_pause,
                bg=self.pill_bg, fg=self.fg_main, bd=0, relief="flat",
                padx=6, pady=1, cursor="hand2"
            )
            self.pause_btn.pack(side="left")

            close_btn = tk.Button(
                top_row, text="✕", command=self.root.destroy,
                bg=self.pill_bg, fg=self.fg_sub, bd=0, relief="flat",
                padx=6, pady=1, cursor="hand2"
            )
            close_btn.pack(side="right", padx=(4, 0))

            cfg_btn = tk.Button(
                top_row, text="⚙", command=self.open_settings,
                bg=self.pill_bg, fg=self.fg_sub, bd=0, relief="flat",
                padx=6, pady=1, cursor="hand2"
            )
            cfg_btn.pack(side="right")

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
                self.center_frame, text="", font=(self.jp_family, int(self.ctrl.cfg["font_size"]), "bold"),
                bg=self.bg_color, fg=self.fg_main
            )
            self.jp_label.pack(pady=(2, 0))

            self.romaji_label = tk.Label(
                self.center_frame, text="", font=("Sans", 11),
                bg=self.bg_color, fg=self.fg_sub
            )
            self.romaji_label.pack()

            self.meaning_label = tk.Label(
                self.center_frame, text="", font=("Sans", 12),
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

            self.ex_frame = tk.Frame(self.card, bg="#232836", padx=8, pady=6)
            self.ex_text = tk.Label(
                self.ex_frame, text="", font=(self.jp_family, 9),
                bg="#232836", fg=self.fg_sub, justify="left", wraplength=310
            )
            self.ex_text.pack(fill="both", expand=True)

            self.progress_canvas = tk.Canvas(self.card, height=3, bg="#2E3440", highlightthickness=0)
            self.progress_canvas.pack(fill="x", pady=(4, 0))
            self.progress_bar = self.progress_canvas.create_rectangle(0, 0, 0, 3, fill="#E2E8F0", width=0)

            self.menu = tk.Menu(self.root, tearoff=0, bg="#252A36", fg="#FFFFFF")
            self.menu.add_command(label="Next Word", command=self.go_next)
            self.menu.add_command(label="Previous Word", command=self.go_prev)
            self.menu.add_command(label="Pause / Resume", command=self.toggle_pause)
            self.menu.add_separator()
            self.menu.add_command(label="Copy Japanese Word", command=self.copy_word)
            self.menu.add_command(label="Look up on Jisho.org", command=self.open_jisho)
            self.menu.add_command(label="Settings…", command=self.open_settings)
            self.menu.add_separator()
            self.menu.add_command(label="Quit", command=self.root.destroy)

            for widget in (self.card, self.center_frame, self.jp_label, self.romaji_label, self.meaning_label):
                widget.bind("<ButtonPress-1>", self.on_drag_start)
                widget.bind("<B1-Motion>", self.on_drag_move)
                widget.bind("<Button-3>", self.on_right_click)
                widget.bind("<Button-2>", self.on_right_click)

            self.root.bind("<Enter>", lambda _e: self._set_hover(True))
            self.root.bind("<Leave>", lambda _e: self._set_hover(False))
            self.meaning_label.bind("<Button-1>", self.on_meaning_tap)

            sw = self.root.winfo_screenwidth()
            self.root.geometry(f"360x200+{max(20, sw - 390)}+48")
            self.ctrl.pick_new_word(init=True)
            self.render()
            self.tick()

        def _set_hover(self, hovering: bool) -> None:
            self.ctrl.hover_paused = hovering

        def on_drag_start(self, event) -> None:
            self.drag_x = event.x_root - self.root.winfo_x()
            self.drag_y = event.y_root - self.root.winfo_y()

        def on_drag_move(self, event) -> None:
            self.root.geometry(f"+{event.x_root - self.drag_x}+{event.y_root - self.drag_y}")

        def on_right_click(self, event) -> None:
            self.menu.tk_popup(event.x_root, event.y_root)

        def on_meaning_tap(self, _event) -> None:
            if self.ctrl.cfg["quiz_mode"]:
                self.ctrl.meaning_revealed = not self.ctrl.meaning_revealed
                self.render()

        def toggle_pause(self) -> None:
            self.ctrl.user_paused = not self.ctrl.user_paused
            self.pause_btn.config(text="▶" if self.ctrl.user_paused else "⏸")

        def toggle_examples(self) -> None:
            exs = self.ctrl.current.get("examples", [])
            if not exs:
                return
            self.ctrl.examples_open = not self.ctrl.examples_open
            if self.ctrl.examples_open:
                self.ex_text.config(text="\n".join(f"{i}. {ex}" for i, ex in enumerate(exs[:5], 1)))
                self.ex_frame.pack(fill="both", expand=True, pady=(4, 2))
                self.ex_btn.config(text="Hide Examples ▴")
                self.root.geometry(f"360x340+{self.root.winfo_x()}+{self.root.winfo_y()}")
            else:
                self.ex_frame.pack_forget()
                self.ex_btn.config(text=f"Examples ({len(exs)}) ▾")
                self.root.geometry(f"360x200+{self.root.winfo_x()}+{self.root.winfo_y()}")

        def copy_word(self) -> None:
            self.root.clipboard_clear()
            self.root.clipboard_append(self.ctrl.current.get("jp", ""))

        def open_jisho(self) -> None:
            q = urllib.parse.quote(self.ctrl.current.get("jp", ""))
            webbrowser.open(f"https://jisho.org/search/{q}")

        def go_next(self) -> None:
            self.ctrl.go_next()
            self.render()

        def go_prev(self) -> None:
            self.ctrl.go_prev()
            self.render()

        def render(self) -> None:
            w = self.ctrl.current
            self.jp_label.config(text=w.get("jp", ""), font=(self.jp_family, int(self.ctrl.cfg["font_size"]), "bold"))
            self.romaji_label.config(text=w.get("romaji", ""))
            if self.ctrl.meaning_revealed:
                self.meaning_label.config(text=w.get("meaning", ""), fg=self.fg_main)
            else:
                self.meaning_label.config(text="Tap to reveal", fg=self.fg_muted)
            exs = w.get("examples", [])
            if exs:
                self.ex_btn.config(text=f"Examples ({len(exs)}) ▾")
                self.ex_btn.pack()
            else:
                self.ex_btn.pack_forget()
            if not self.ctrl.examples_open:
                self.ex_frame.pack_forget()
                self.root.geometry(f"360x200+{self.root.winfo_x()}+{self.root.winfo_y()}")

        def open_settings(self) -> None:
            win = tk.Toplevel(self.root)
            win.title("Japanese Vocab Card — Settings")
            win.attributes("-topmost", True)
            win.configure(padx=14, pady=12)

            tk.Label(win, text="Interval (seconds):").grid(row=0, column=0, sticky="w", pady=4)
            iv_var = tk.IntVar(value=int(self.ctrl.cfg["interval_sec"]))
            tk.Spinbox(win, from_=5, to=3600, increment=5, textvariable=iv_var, width=8).grid(row=0, column=1, sticky="e")

            tk.Label(win, text="Japanese font size:").grid(row=1, column=0, sticky="w", pady=4)
            fs_var = tk.IntVar(value=int(self.ctrl.cfg["font_size"]))
            tk.Spinbox(win, from_=18, to=56, increment=2, textvariable=fs_var, width=8).grid(row=1, column=1, sticky="e")

            tk.Label(win, text="Opacity:").grid(row=2, column=0, sticky="w", pady=4)
            op_var = tk.DoubleVar(value=float(self.ctrl.cfg["card_opacity"]))
            tk.Scale(win, from_=0.25, to=1.0, resolution=0.05, orient="horizontal", variable=op_var).grid(row=2, column=1, sticky="ew")

            rand_var = tk.BooleanVar(value=bool(self.ctrl.cfg["random_order"]))
            tk.Checkbutton(win, text="Random word order", variable=rand_var).grid(row=3, column=0, columnspan=2, sticky="w")

            hover_var = tk.BooleanVar(value=bool(self.ctrl.cfg["pause_on_hover"]))
            tk.Checkbutton(win, text="Pause while hovering", variable=hover_var).grid(row=4, column=0, columnspan=2, sticky="w")

            quiz_var = tk.BooleanVar(value=bool(self.ctrl.cfg["quiz_mode"]))
            tk.Checkbutton(win, text="Quiz mode", variable=quiz_var).grid(row=5, column=0, columnspan=2, sticky="w")

            top_var = tk.BooleanVar(value=bool(self.ctrl.cfg["always_on_top"]))
            tk.Checkbutton(win, text="Always on top", variable=top_var).grid(row=6, column=0, columnspan=2, sticky="w")

            def apply_save() -> None:
                self.ctrl.cfg["interval_sec"] = max(5, iv_var.get())
                self.ctrl.cfg["font_size"] = max(18, fs_var.get())
                self.ctrl.cfg["card_opacity"] = round(op_var.get(), 2)
                self.ctrl.cfg["random_order"] = rand_var.get()
                self.ctrl.cfg["pause_on_hover"] = hover_var.get()
                self.ctrl.cfg["quiz_mode"] = quiz_var.get()
                self.ctrl.cfg["always_on_top"] = top_var.get()
                save_settings(self.ctrl.cfg)
                self.ctrl.meaning_revealed = not self.ctrl.cfg["quiz_mode"]
                self.ctrl.elapsed_ms = 0
                self.root.attributes("-topmost", bool(self.ctrl.cfg["always_on_top"]))
                try:
                    self.root.attributes("-alpha", float(self.ctrl.cfg["card_opacity"]))
                except tk.TclError:
                    pass
                self.render()
                win.destroy()

            tk.Button(win, text="Apply & Save", command=apply_save).grid(row=7, column=0, columnspan=2, pady=(8, 0))

        def tick(self) -> None:
            if not self.ctrl.is_paused:
                self.ctrl.elapsed_ms += 250
                total_ms = max(5, int(self.ctrl.cfg["interval_sec"])) * 1000
                frac = min(1.0, self.ctrl.elapsed_ms / total_ms)
                w = max(1, self.progress_canvas.winfo_width())
                self.progress_canvas.coords(self.progress_bar, 0, 0, int(w * frac), 3)
                self.progress_canvas.itemconfig(self.progress_bar, fill="#E2E8F0")
                if self.ctrl.elapsed_ms >= total_ms:
                    self.ctrl.elapsed_ms = 0
                    self.go_next()
            else:
                self.progress_canvas.itemconfig(self.progress_bar, fill="#FBBF24")
            self.root.after(250, self.tick)

        def run(self) -> None:
            self.root.mainloop()

    TkVocabApp().run()


if __name__ == "__main__":
    if not try_run_gtk():
        run_tk()
