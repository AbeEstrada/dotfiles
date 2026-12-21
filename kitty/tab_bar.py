# Equal width tabs that fill the whole tab bar, with a sliding rounded active pill.
# Used by "tab_bar_style custom" in kitty.conf; the titles still come from tab_title_template.
import time

from kitty.fast_data_types import add_timer, get_boss, mark_tab_bar_dirty, wcswidth
from kitty.rgb import Color
from kitty.tab_bar import (
    alpha_blend,
    apply_title_template,
    as_rgb,
    color_from_int,
    draw_title,
)

SLIDE_SECONDS = 0.180  # cubic ease-out slide duration, inspired by kitty-sliding-tabs
FRAME_SECONDS = 0.010  # redraw tick while a slide is in progress
INDEX_LIGHTEN = 0.50  # blend light index fg toward white (0 = white, 1 = unchanged)
INDEX_ACTIVE_ALPHA = 0.78  # blend dark active index fg gently toward active bg
LEFT_CAP, RIGHT_CAP = "", ""  # Powerline rounded caps, drawn natively by Kitty

_slides = {}  # os_window_id -> (cols, tab_id, source, target, started)
_active = {}  # os_window_id -> (tab_id, target, fg, bg, bold, italic) for this frame
_timers = {}  # os_window_id -> active timer id


def _slide_bounds(source, target, started, now):
    rem = 1.0 - min(1.0, max(0.0, (now - started) / SLIDE_SECONDS))
    ease = rem ** 3
    return tuple(round(end + (start - end) * ease) for start, end in zip(source, target))


def _schedule_frame(os_window_id):
    if os_window_id in _timers:
        return

    def _tick(_timer_id):
        _timers.pop(os_window_id, None)
        tm = get_boss().os_window_map.get(os_window_id)
        if tm is not None and not tm.tab_bar_hidden and tm.tab_bar_should_be_visible:
            tm.update_tab_bar_data()
            mark_tab_bar_dirty(os_window_id, True)
        else:
            _slides.pop(os_window_id, None)

    _timers[os_window_id] = add_timer(_tick, FRAME_SECONDS, False)


def _put_cap(line, x, cap, cols, cap_cursor, blank_cursor):
    # Clear the stray half if a cap momentarily lands on a double-width character.
    if line.width(x) == 2 and x + 1 < cols:
        line.set_char(x + 1, " ", 1, blank_cursor)
    elif line.width(x) == 0 and x > 0:
        line.set_char(x - 1, " ", 1, blank_cursor)
    line.set_char(x, cap, 1, cap_cursor)


def _index_fg(fg, bg):
    # Make the tab index slightly lighter than the title text on both dark and light tabs.
    fg_c, bg_c = color_from_int(fg >> 8), color_from_int(bg >> 8)
    if fg_c.r + fg_c.g + fg_c.b >= bg_c.r + bg_c.g + bg_c.b:
        return as_rgb(int(alpha_blend(fg_c, Color(255, 255, 255), INDEX_LIGHTEN)))
    return as_rgb(int(alpha_blend(fg_c, bg_c, INDEX_ACTIVE_ALPHA)))


def _paint_pill(screen, os_window_id, inactive_fg, inactive_bg, inactive_idx_fg, inactive_style):
    active = _active.pop(os_window_id, None)
    if active is None:
        return
    tab_id, target, active_fg, active_bg, active_bold, active_italic = active
    active_idx_fg = _index_fg(active_fg, active_bg)
    now = time.monotonic()
    old = _slides.get(os_window_id)
    if old is None or old[0] != screen.columns:
        source, started = target, now
    elif old[1] != tab_id or old[3] != target:
        source, started = _slide_bounds(old[2], old[3], old[4], now), now
    else:
        source, started = old[2], old[4]

    if source == target or now - started >= SLIDE_SECONDS:
        left, right = target
        _slides[os_window_id] = (screen.columns, tab_id, target, target, now)
    else:
        left, right = _slide_bounds(source, target, started, now)
        _slides[os_window_id] = (screen.columns, tab_id, source, target, started)
        _schedule_frame(os_window_id)

    left, right = max(0, left), min(screen.columns, right)
    if right <= left:
        return

    line = screen.line(0)
    blank = screen.cursor.copy()
    blank.fg, blank.bg = inactive_fg, inactive_bg
    blank.bold, blank.italic = inactive_style

    # Hide dividers touching the rounded pill edges so they don't clash with the caps.
    for edge in (left - 1, right):
        if 0 <= edge < screen.columns and line[edge] == "▏":
            line.set_char(edge, " ", 1, blank)

    if right - left >= 2:
        cap = blank.copy()
        cap.fg, cap.bg, cap.bold, cap.italic = active_bg, inactive_bg, False, False
        _put_cap(line, left, LEFT_CAP, screen.columns, cap, blank)
        _put_cap(line, right - 1, RIGHT_CAP, screen.columns, cap, blank)
        inner_start, inner_end = left + 1, right - 1
    else:
        inner_start, inner_end = left, right

    # Recolor the cells inside the pill in place so tab labels never shift.
    for x in range(inner_start, inner_end):
        cell = line.cursor_from(x)
        cell.bg = active_bg
        if cell.fg in (0, inactive_fg):  # preserve custom colors like the bell icon
            cell.fg = active_fg
        elif cell.fg == inactive_idx_fg:
            cell.fg = active_idx_fg
        cell.bold, cell.italic = active_bold, active_italic
        if line[x] == "▏":
            line.set_char(x, " ", 1, cell)
        else:
            line.apply_cursor(cell, x, 1)


def draw_tab(
    draw_data, screen, tab, before, max_tab_length, index, is_last, extra_data
):
    tm = get_boss().os_window_map[draw_data.os_window_id]
    num_tabs = len(tm.tab_bar.last_laid_out_tabs)
    q, r = divmod(screen.columns, num_tabs)
    width = q + (index <= r)  # the first r tabs get the leftover cells
    end = before + width
    if extra_data.for_layout:  # kitty is only measuring, so just move the cursor
        screen.cursor.x = end
        return end - 1

    if tab.is_active:  # capture active style and target span for the pill overlay
        _active[draw_data.os_window_id] = (
            tab.tab_id,
            (before, end),
            screen.cursor.fg,
            screen.cursor.bg,
            screen.cursor.bold,
            screen.cursor.italic,
        )

    # Draw every tab in inactive colors first so titles stay anchored while the pill slides.
    inactive_fg = as_rgb(int(draw_data.inactive_fg))
    inactive_bg = as_rgb(int(draw_data.inactive_bg))
    inactive_idx_fg = _index_fg(inactive_fg, inactive_bg)
    inactive_style = tm.tab_bar.inactive_font_style
    screen.cursor.fg, screen.cursor.bg = inactive_fg, inactive_bg
    screen.cursor.bold, screen.cursor.italic = inactive_style

    if width > 2:  # reserve 1 cell on each edge for dividers and rounded pill caps
        screen.draw("▏" if index > 1 else " ")
        inner_width = width - 2
        base_data = draw_data._replace(
            active_fg=draw_data.inactive_fg, active_bg=draw_data.inactive_bg
        )
        base_tab = tab._replace(active_fg=None, active_bg=None)
        pad = inner_width - wcswidth(
            apply_title_template(base_data, base_tab, index, inner_width)
        )
        screen.draw(" " * (max(0, pad) // 2))  # center the title
        title_start = screen.cursor.x
        draw_title(base_data, screen, base_tab, index, inner_width)
        title_end = min(screen.cursor.x, end - 1)
        screen.cursor.fg, screen.cursor.bg = inactive_fg, inactive_bg
        screen.cursor.bold, screen.cursor.italic = inactive_style
        # Lighten the leading "1:" index prefix so it is easier to read.
        prefix = f"{index}:"
        line = screen.line(0)
        for x in range(title_start, title_end - len(prefix) + 1):
            if all(line[x + j] == ch for j, ch in enumerate(prefix)):
                idx_cursor = screen.cursor.copy()
                idx_cursor.fg = inactive_idx_fg
                line.apply_cursor(idx_cursor, x, len(prefix))
                break
        if pad < 0:  # too long, cut it with an ellipsis inside the right cap
            screen.cursor.x = end - 2
            screen.draw("…")
    screen.draw(" " * (end - screen.cursor.x))

    if is_last:  # all tabs are drawn; paint the sliding rounded pill over the row
        _paint_pill(
            screen,
            draw_data.os_window_id,
            inactive_fg,
            inactive_bg,
            inactive_idx_fg,
            inactive_style,
        )
    return end - 1  # the tab's last cell, kitty hit tests the returned end inclusively
