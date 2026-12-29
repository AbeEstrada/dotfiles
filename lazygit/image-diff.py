#!/usr/bin/env python3
"""Userland git external diff renderer for lazygit with Kitty Graphics Protocol image diffs.

Renders image diffs directly inside lazygit's preview pane using Kitty Unicode
placeholders (U+10EEEE + diacritics + 24-bit RGB foreground image IDs) via
`kitten icat --unicode-placeholder --transfer-mode=memory`. Non-image files are
delegated to `git diff --no-index` (piped through diff-highlight when present).
"""

import fcntl
import hashlib
import os
import re
import shutil
import struct
import subprocess
import sys
import termios

IMAGE_EXTS = {
    ".png",
    ".jpg",
    ".jpeg",
    ".webp",
    ".gif",
    ".bmp",
    ".tif",
    ".tiff",
    ".ico",
    ".avif",
    ".heic",
    ".heif",
    ".svg",
    ".jxl",
    ".qoi",
}

DIFF_HIGHLIGHT_RELPATHS = (
    "share/git-core/contrib/diff-highlight/diff-highlight",
    "share/git/diff-highlight/diff-highlight",
    "share/doc/git/contrib/diff-highlight/diff-highlight",
    "share/git/contrib/diff-highlight/diff-highlight",
    "share/doc/packages/git/contrib/diff-highlight/diff-highlight",
)
DIFF_HIGHLIGHT_ENV = {
    "GIT_CONFIG_COUNT": "4",
    "GIT_CONFIG_KEY_0": "color.diff-highlight.oldHighlight",
    "GIT_CONFIG_VALUE_0": "#eff0eb #5a2b3d",
    "GIT_CONFIG_KEY_1": "color.diff-highlight.oldReset",
    "GIT_CONFIG_VALUE_1": "red default",
    "GIT_CONFIG_KEY_2": "color.diff-highlight.newHighlight",
    "GIT_CONFIG_VALUE_2": "#eff0eb #234a36",
    "GIT_CONFIG_KEY_3": "color.diff-highlight.newReset",
    "GIT_CONFIG_VALUE_3": "green default",
}

APC_RE = re.compile(rb"\x1b_G.*?\x1b\\", re.DOTALL)
SGR_RE = re.compile(r"\x1b\[[0-9:;]*m")
PLACEHOLDER = "\U0010eeee"


def parse_args(argv):
    width = 0
    context = 3
    i = 0
    while i < len(argv):
        arg = argv[i]
        if arg.startswith("--width="):
            try:
                width = int(arg.split("=", 1)[1])
            except ValueError:
                pass
            i += 1
        elif arg.startswith("--context="):
            try:
                context = int(arg.split("=", 1)[1])
            except ValueError:
                pass
            i += 1
        else:
            break
    return width, context, argv[i:]


def find_diff_highlight():
    env_path = os.environ.get("DIFF_HIGHLIGHT")
    if env_path:
        expanded = os.path.expanduser(env_path)
        if os.path.isfile(expanded) and os.access(expanded, os.X_OK):
            return expanded
        found = shutil.which(expanded)
        if found:
            return found

    found = shutil.which("diff-highlight")
    if found:
        return found

    prefixes = []
    git = shutil.which("git")
    if git:
        for git_bin in (git, os.path.realpath(git)):
            prefix = os.path.dirname(os.path.dirname(git_bin))
            if prefix and prefix not in prefixes:
                prefixes.append(prefix)

    for fallback in ("/usr", "/usr/local", "/opt/homebrew", "/opt/local"):
        if fallback not in prefixes:
            prefixes.append(fallback)

    for prefix in prefixes:
        for rel in DIFF_HIGHLIGHT_RELPATHS:
            candidate = os.path.join(prefix, rel)
            if os.path.isfile(candidate) and os.access(candidate, os.X_OK):
                return candidate

    return None


def supports_kitty_graphics():
    term_program = os.environ.get("TERM_PROGRAM", "").lower()
    if term_program in ("kitty", "ghostty"):
        return True
    if term_program and term_program not in ("tmux", "screen"):
        return False
    if (
        os.environ.get("KITTY_WINDOW_ID")
        or os.environ.get("KITTY_PID")
        or os.environ.get("KITTY_INSTALLATION_DIR")
        or os.environ.get("GHOSTTY_RESOURCES_DIR")
    ):
        return True
    return os.environ.get("TERM", "") in ("xterm-kitty", "xterm-ghostty")


def find_kitten():
    env_path = os.environ.get("KITTEN")
    if env_path:
        expanded = os.path.expanduser(env_path)
        if os.path.isfile(expanded) and os.access(expanded, os.X_OK):
            return [expanded]
        found = shutil.which(expanded)
        if found:
            return [found]

    kitty_dir = os.environ.get("KITTY_INSTALLATION_DIR")
    if kitty_dir:
        for rel in ("../../bin/kitten", "../../MacOS/kitten", "../bin/kitten"):
            candidate = os.path.normpath(os.path.join(kitty_dir, rel))
            if os.path.isfile(candidate) and os.access(candidate, os.X_OK):
                return [candidate]

    kitten = shutil.which("kitten")
    if kitten:
        return [kitten]

    kitty = shutil.which("kitty")
    if kitty:
        for kitty_bin in (kitty, os.path.realpath(kitty)):
            sibling = os.path.join(os.path.dirname(kitty_bin), "kitten")
            if os.path.isfile(sibling) and os.access(sibling, os.X_OK):
                return [sibling]
        return [kitty, "+kitten"]

    return None


def find_outer_tty():
    """Walk parent PIDs to find lazygit's real outer Kitty TTY, distinct from its inner PTY."""
    try:
        pid = os.getpid()
        self_tty = subprocess.check_output(
            ["ps", "-o", "tty=", "-p", str(pid)], text=True, stderr=subprocess.DEVNULL
        ).strip()
        while pid > 1:
            out = subprocess.check_output(
                ["ps", "-o", "ppid=,tty=", "-p", str(pid)],
                text=True,
                stderr=subprocess.DEVNULL,
            ).strip()
            parts = out.split()
            if len(parts) < 2:
                break
            ppid, tty = int(parts[0]), parts[1]
            if tty not in ("??", "?", "") and tty != self_tty:
                path = tty if tty.startswith("/dev/") else "/dev/" + tty
                if os.path.exists(path):
                    return path
            if ppid == pid:
                break
            pid = ppid
        if self_tty not in ("??", "?", ""):
            path = self_tty if self_tty.startswith("/dev/") else "/dev/" + self_tty
            if os.path.exists(path):
                return path
    except Exception:
        pass
    return "/dev/tty" if os.path.exists("/dev/tty") else None


def get_winsize(fd):
    try:
        res = fcntl.ioctl(fd, termios.TIOCGWINSZ, b"\x00" * 8)
        return struct.unpack("HHHH", res)  # rows, cols, xpix, ypix
    except Exception:
        return 0, 0, 0, 0


def get_geometry(outer_tty, width_arg):
    # Outer Kitty window cell pixel size
    cell_w, cell_h = 10.0, 20.0
    win_rows = 0
    try:
        with open(outer_tty, "rb", buffering=0) as f:
            w_rows, w_cols, xpix, ypix = get_winsize(f.fileno())
            win_rows = w_rows
            if w_cols > 0 and w_rows > 0 and xpix > 0 and ypix > 0:
                cell_w = xpix / w_cols
                cell_h = ypix / w_rows
    except Exception:
        pass

    # Lazygit's PTY gives the exact preview pane size
    pty_rows, pty_cols, _, _ = get_winsize(sys.stdout.fileno())
    pane_cols = width_arg if width_arg > 0 else (pty_cols or int(os.environ.get("COLUMNS", 80)))
    pane_rows = pty_rows if pty_rows > 0 else (max(12, win_rows - 4) if win_rows > 8 else 30)
    return pane_cols, pane_rows, cell_w, cell_h


def fmt_size(path):
    try:
        n = os.path.getsize(path)
    except OSError:
        return "?"
    for unit in ("B", "KB", "MB", "GB"):
        if n < 1024 or unit == "GB":
            return f"{n} {unit}" if unit == "B" else f"{n:.1f} {unit}"
        n /= 1024.0
    return "?"


def make_image_id(display_path, side, file_path, file_hex, max_cols, max_rows):
    key = f"{display_path}\0{side}\0{file_hex}\0{max_cols}x{max_rows}"
    if not file_hex or set(file_hex) <= {"0", "."}:
        try:
            st = os.stat(file_path)
            key += f"\0{st.st_mtime_ns}\0{st.st_size}"
        except OSError:
            pass
    digest = hashlib.sha256(key.encode("utf-8", "surrogateescape")).digest()
    r = (digest[0] % 254) + 1  # 1..254 -> guaranteed non-zero 24-bit ID
    g = digest[1]
    b = digest[2]
    return (r << 16) | (g << 8) | b, r, g, b


def render_image(kitten_cmd, outer_tty, file_path, img_id, r, g, b, max_cols, max_rows, cell_w, cell_h):
    max_cols = max(4, max_cols)
    max_rows = max(2, max_rows)
    w_px = max(1, int(round(max_cols * cell_w)))
    h_px = max(1, int(round(max_rows * cell_h)))

    env = os.environ.copy()
    env["TERM"] = "xterm-kitty"

    transfer_mode = "stream" if (os.environ.get("SSH_CONNECTION") or os.environ.get("SSH_TTY")) else "memory"
    cmd = kitten_cmd + [
        "icat",
        "--unicode-placeholder",
        f"--transfer-mode={transfer_mode}",
        "--stdin=no",
        "--align=left",
        "--fit=both",
        f"--use-window-size={max_cols},{max_rows},{w_px},{h_px}",
        f"--image-id={img_id}",
        file_path,
    ]
    proc = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, env=env)
    if proc.returncode != 0 or not proc.stdout:
        return None

    apcs = APC_RE.findall(proc.stdout)
    if not apcs:
        return None

    # Upload virtual placement(s) directly to Kitty's outer TTY (bypassing lazygit's PTY)
    in_tmux = bool(os.environ.get("TMUX"))
    payload = bytearray()
    for apc in apcs:
        if in_tmux:
            payload += b"\x1bPtmux;" + apc.replace(b"\x1b", b"\x1b\x1b") + b"\x1b\\"
        else:
            payload += apc
    try:
        with open(outer_tty, "wb", buffering=0) as tty_f:
            tty_f.write(payload)
    except OSError:
        return None

    # Convert placeholder grid to semicolon-separated SGR truecolor so gocui parses it cleanly
    grid_text = APC_RE.sub(b"", proc.stdout).decode("utf-8", errors="ignore").replace("\r", "")
    fg = f"\x1b[38;2;{r};{g};{b}m"
    rows = []
    max_w = 0
    for line in grid_text.split("\n"):
        clean = SGR_RE.sub("", line)
        cols = clean.count(PLACEHOLDER)
        if cols > 0:
            rows.append((f"{fg}{clean}\x1b[39m", cols))
            if cols > max_w:
                max_w = cols
    if not rows:
        return None
    return rows, max_w


def is_real_nonempty_file(path):
    return bool(path) and path != "/dev/null" and os.path.isfile(path) and os.path.getsize(path) > 0


def render_image_diff(display_path, old_file, old_hex, new_file, new_hex, width_arg):
    if not supports_kitty_graphics():
        return False
    kitten_cmd = find_kitten()
    outer_tty = find_outer_tty()
    if not kitten_cmd or not outer_tty:
        return False

    has_old = is_real_nonempty_file(old_file)
    has_new = is_real_nonempty_file(new_file)
    if not has_old and not has_new:
        return False

    pane_cols, pane_rows, cell_w, cell_h = get_geometry(outer_tty, width_arg)

    if not has_old and has_new:
        avail_rows = max(4, pane_rows - 2)
        img_id, r, g, b = make_image_id(display_path, "new", new_file, new_hex, pane_cols, avail_rows)
        res = render_image(kitten_cmd, outer_tty, new_file, img_id, r, g, b, pane_cols, avail_rows, cell_w, cell_h)
        if not res:
            return False
        rows, _ = res
        print(f"\x1b[1;32m+ {display_path}\x1b[0m \x1b[2m({fmt_size(new_file)})\x1b[0m")
        for line, _ in rows:
            print(line)
        return True

    if has_old and not has_new:
        avail_rows = max(4, pane_rows - 2)
        img_id, r, g, b = make_image_id(display_path, "old", old_file, old_hex, pane_cols, avail_rows)
        res = render_image(kitten_cmd, outer_tty, old_file, img_id, r, g, b, pane_cols, avail_rows, cell_w, cell_h)
        if not res:
            return False
        rows, _ = res
        print(f"\x1b[1;31m- {display_path}\x1b[0m \x1b[2m({fmt_size(old_file)})\x1b[0m")
        for line, _ in rows:
            print(line)
        return True

    # Modified image: side-by-side when wide enough, stacked otherwise
    header = f"\x1b[1m{display_path}\x1b[0m \x1b[2m({fmt_size(old_file)} → {fmt_size(new_file)})\x1b[0m"
    if pane_cols >= 48:
        half_cols = (pane_cols - 3) // 2
        avail_rows = max(4, pane_rows - 3)
        old_id, r1, g1, b1 = make_image_id(display_path, "old", old_file, old_hex, half_cols, avail_rows)
        new_id, r2, g2, b2 = make_image_id(display_path, "new", new_file, new_hex, half_cols, avail_rows)
        left = render_image(kitten_cmd, outer_tty, old_file, old_id, r1, g1, b1, half_cols, avail_rows, cell_w, cell_h)
        right = render_image(kitten_cmd, outer_tty, new_file, new_id, r2, g2, b2, half_cols, avail_rows, cell_w, cell_h)
        if not left or not right:
            return False
        left_rows, left_w = left
        right_rows, _ = right
        pad_w = max(left_w, 3)
        sep = " \x1b[2m│\x1b[0m "
        print(header)
        print(f"\x1b[31mOld\x1b[0m{' ' * (pad_w - 3)}{sep}\x1b[32mNew\x1b[0m")
        for i in range(max(len(left_rows), len(right_rows))):
            l_str, l_cols = left_rows[i] if i < len(left_rows) else ("", 0)
            r_str, _ = right_rows[i] if i < len(right_rows) else ("", 0)
            print(f"{l_str}{' ' * max(0, pad_w - l_cols)}{sep}{r_str}")
        return True

    avail_rows = max(4, (pane_rows - 4) // 2)
    old_id, r1, g1, b1 = make_image_id(display_path, "old", old_file, old_hex, pane_cols, avail_rows)
    new_id, r2, g2, b2 = make_image_id(display_path, "new", new_file, new_hex, pane_cols, avail_rows)
    left = render_image(kitten_cmd, outer_tty, old_file, old_id, r1, g1, b1, pane_cols, avail_rows, cell_w, cell_h)
    right = render_image(kitten_cmd, outer_tty, new_file, new_id, r2, g2, b2, pane_cols, avail_rows, cell_w, cell_h)
    if not left or not right:
        return False
    print(header)
    print("\x1b[31mOld\x1b[0m")
    for line, _ in left[0]:
        print(line)
    print("\x1b[32mNew\x1b[0m")
    for line, _ in right[0]:
        print(line)
    return True


def rewrite_headers(diff_bytes, display_path, old_file, new_file):
    """Replace git's temporary diff paths in headers with the repository path."""
    old_stripped = old_file.lstrip("/") if old_file != "/dev/null" else ""
    new_stripped = new_file.lstrip("/") if new_file != "/dev/null" else ""
    if (not old_stripped or old_stripped == display_path) and (not new_stripped or new_stripped == display_path):
        return diff_bytes

    dp = display_path.encode()
    out_lines = []
    in_header = True
    for line in diff_bytes.splitlines(keepends=True):
        if in_header:
            plain = re.sub(rb"\x1b\[[0-9;]*m", b"", line)
            if plain.startswith(b"@@ "):
                in_header = False
            else:
                if old_stripped and old_stripped != display_path:
                    line = line.replace(b"a/" + old_stripped.encode(), b"a/" + dp)
                    line = line.replace(old_file.encode(), b"a/" + dp)
                if new_stripped and new_stripped != display_path:
                    line = line.replace(b"b/" + new_stripped.encode(), b"b/" + dp)
                    line = line.replace(new_file.encode(), b"b/" + dp)
        out_lines.append(line)
    return b"".join(out_lines)


def render_text_diff(display_path, old_file, new_file, context):
    cmd = [
        "git",
        "--no-pager",
        "diff",
        "--no-index",
        "--no-ext-diff",
        "--color=always",
        f"-U{context}",
        "--",
        old_file,
        new_file,
    ]
    proc = subprocess.run(cmd, stdout=subprocess.PIPE)
    if not proc.stdout:
        return
    data = rewrite_headers(proc.stdout, display_path, old_file, new_file)

    diff_highlight = find_diff_highlight()
    if diff_highlight:
        env = os.environ.copy()
        env.update(DIFF_HIGHLIGHT_ENV)
        hl = subprocess.run([diff_highlight], input=data, stdout=subprocess.PIPE, env=env)
        if hl.returncode == 0 and hl.stdout:
            data = hl.stdout

    sys.stdout.buffer.write(data)
    sys.stdout.buffer.flush()


def main():
    width, context, pos = parse_args(sys.argv[1:])
    if len(pos) < 7:
        return 0

    path, old_file, old_hex, _old_mode, new_file, new_hex, _new_mode = pos[:7]
    if path == "/dev/null":
        display_path = pos[7] if len(pos) >= 8 and pos[7] != "/dev/null" else new_file
    else:
        display_path = path

    ext = os.path.splitext(display_path)[1].lower()
    if ext not in IMAGE_EXTS:
        # Check old/new paths too in case display_path was renamed without extension
        for candidate in (new_file, old_file):
            if candidate != "/dev/null":
                cext = os.path.splitext(candidate)[1].lower()
                if cext in IMAGE_EXTS:
                    ext = cext
                    break

    if ext in IMAGE_EXTS:
        if render_image_diff(display_path, old_file, old_hex, new_file, new_hex, width):
            return 0

    render_text_diff(display_path, old_file, new_file, context)
    return 0


if __name__ == "__main__":
    sys.exit(main())
