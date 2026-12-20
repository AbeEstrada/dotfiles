# Equal width tabs that fill the whole tab bar: one tab 100%, two 50% each, and so on.
# Used by "tab_bar_style custom" in kitty.conf; the titles still come from tab_title_template.
from kitty.fast_data_types import get_boss, wcswidth
from kitty.tab_bar import apply_title_template, as_rgb, draw_title


def draw_tab(
    draw_data, screen, tab, before, max_tab_length, index, is_last, extra_data
):
    num_tabs = len(
        get_boss().os_window_map[draw_data.os_window_id].tab_bar.last_laid_out_tabs
    )
    q, r = divmod(screen.columns, num_tabs)
    width = q + (index <= r)  # the first r tabs get the leftover cells
    end = before + width
    if extra_data.for_layout:  # kitty is only measuring, so just move the cursor
        screen.cursor.x = end
        return end - 1
    fg, bg = screen.cursor.fg, screen.cursor.bg
    if index > 1:  # a thin divider on the left edge, in the tab bar background color
        screen.cursor.fg = as_rgb(int(draw_data.inactive_fg))
        screen.draw("▏")
        screen.cursor.fg = fg
    pad = (end - screen.cursor.x - wcswidth(apply_title_template(draw_data, tab, index, width)))
    screen.draw(" " * (max(0, pad) // 2))  # center the title
    draw_title(draw_data, screen, tab, index, width)
    screen.cursor.fg, screen.cursor.bg = fg, bg
    if pad < 0:  # too long, cut it with an ellipsis
        screen.cursor.x = end - 1
        screen.draw("…")
    screen.draw(" " * (end - screen.cursor.x))
    return end - 1  # the tab's last cell, kitty hit tests the returned end inclusively
