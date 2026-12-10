# Custom slanted-powerline tab bar: focused window's cwd (basename) on the far left.
# Requires: tab_bar_style custom   (tab_powerline_style still applies)
import os

from kitty.fast_data_types import Screen, get_boss
from kitty.tab_bar import (
    DrawData,
    ExtraData,
    TabBarData,
    as_rgb,
    draw_tab_with_powerline,
    powerline_symbols,
)


def _focused_cwd(os_window_id: int) -> str:
    tm = get_boss().os_window_map.get(os_window_id)
    tab = tm.active_tab if tm else None
    return (tab.get_cwd_of_active_window() if tab else "") or ""


def _label(cwd: str) -> str:
    if not cwd:
        return ""
    if cwd == os.path.expanduser("~"):
        return "~"
    return os.path.basename(cwd.rstrip(os.sep)) or cwd


def draw_tab(
    draw_data: DrawData,
    screen: Screen,
    tab: TabBarData,
    before: int,
    max_tab_length: int,
    index: int,
    is_last: bool,
    extra_data: ExtraData,
) -> int:
    if index == 1:  # first tab: draw the cwd segment once, before it
        label = _label(_focused_cwd(draw_data.os_window_id))
        if label:
            orig = (screen.cursor.fg, screen.cursor.bg, screen.cursor.bold, screen.cursor.italic)
            tab_bg = orig[1]
            seg_fg = as_rgb(int(draw_data.active_fg))
            seg_bg = as_rgb(int(draw_data.active_bg))

            screen.cursor.fg, screen.cursor.bg = seg_fg, seg_bg
            screen.cursor.bold, screen.cursor.italic = True, False
            screen.draw(" ")
            screen.draw(label)
            screen.draw(" ")

            # Arrow into the first tab (powerline only pads a tab starting at col 0)
            screen.cursor.bold = False
            screen.cursor.fg, screen.cursor.bg = seg_bg, tab_bg
            screen.draw(powerline_symbols.get(draw_data.powerline_style, ("\ue0b0", "\ue0b1"))[0])
            screen.draw(" ")

            screen.cursor.fg, screen.cursor.bg, screen.cursor.bold, screen.cursor.italic = orig
            before = screen.cursor.x  # keep cwd out of the title's width budget

    return draw_tab_with_powerline(
        draw_data, screen, tab, before, max_tab_length, index, is_last, extra_data
    )
