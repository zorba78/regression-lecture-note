# -----------------------------------------------------------------------------
# Created : 2026-12-03
# File    : code/agent/2026-12-03/comment-out-notes.py
# Purpose : Hide every speaker-script block (`::: notes` ... closing `:::`) in
#           the eight chapter decks quarto/agent/2026-08-26/0*-*.qmd by wrapping
#           it in an HTML comment, so the rendered revealjs HTML carries no
#           <aside class="notes">. One-off run (user request: "각 슬라이드 강의
#           대본 스크립트 주석 처리").
#
#           Format: one bare `<!--` line is inserted directly above the
#           `::: notes` line and one bare `-->` line directly below the block's
#           closing `:::`. No existing line is touched, so the script text stays
#           byte-for-byte identical; undoing the change means deleting exactly
#           those inserted lines (a bare `<!--` followed by `::: notes`, and a
#           bare `-->` preceded by `:::`).
#
#           Safety rules:
#           1. Lines already inside an HTML comment are skipped. 01-introduction
#              has a whole slide commented out (`<!-- ## 이 장의 정리` ...
#              `::: -->`) with a notes block inside it; HTML comments do not
#              nest, so wrapping that block again would close the outer comment
#              early and re-expose the slide.
#           2. The closing fence is found by div depth (nested `::: {...}` opens
#              a level, a bare `:::` closes one), ignoring lines inside code
#              fences, so an inner div cannot end the block early.
#           3. If any line of a block contains `-->` (or `--!>`, which also ends
#              an HTML comment in browsers) the script stops without writing:
#              that sentence would close the comment early and leak the rest.
#           4. Each file keeps its own line ending (some decks are CRLF, some
#              LF in the working tree); a file with mixed endings is refused.
#
#           Re-running is harmless: wrapped blocks sit inside a comment and are
#           skipped by rule 1.
# -----------------------------------------------------------------------------

import re
import sys
from pathlib import Path

sys.stdout.reconfigure(encoding="utf-8")

DECK_DIR = Path(__file__).resolve().parents[3] / "quarto" / "agent" / "2026-08-26"

OPEN_NOTES = re.compile(r"^:{3,}\s*\{?\s*\.?notes\}?\s*$")  # `::: notes`, `::: {.notes}`
OPEN_DIV = re.compile(r"^:{3,}\s*[^\s:]")                   # fence followed by a class/attr
CLOSE_DIV = re.compile(r"^:{3,}\s*$")                       # bare fence
CODE_FENCE = re.compile(r"^\s*(```|~~~)")


def comment_mask(lines):
    """True for every line that is (at least partly) inside an HTML comment.

    A line that opens a comment without closing it switches the region on for
    the following lines; a line containing `-->` switches it off.
    """
    mask, inside = [], False
    for line in lines:
        opens = "<!--" in line and "-->" not in line.split("<!--", 1)[1]
        mask.append(inside or "<!--" in line)
        if inside and "-->" in line:
            inside = False
        elif opens:
            inside = True
    return mask


def find_blocks(lines, mask):
    """Return [(open_idx, close_idx)] for notes blocks outside comments, plus
    the number of `::: notes` openers that already sit inside a comment."""
    blocks, already = [], 0
    i = 0
    while i < len(lines):
        if not OPEN_NOTES.match(lines[i]):
            i += 1
            continue
        if mask[i]:
            already += 1
            i += 1
            continue
        depth, j, in_code = 1, i + 1, False
        while j < len(lines):
            line = lines[j]
            if CODE_FENCE.match(line):
                in_code = not in_code
            elif not in_code and OPEN_DIV.match(line):
                depth += 1
            elif not in_code and CLOSE_DIV.match(line):
                depth -= 1
                if depth == 0:
                    break
            j += 1
        if depth != 0:
            sys.exit(f"unclosed notes block opened at line {i + 1}")
        blocks.append((i, j))
        i = j + 1
    return blocks, already


def main():
    decks = sorted(DECK_DIR.glob("0[1-8]-*.qmd"))
    assert len(decks) == 8, decks

    plans = []
    for path in decks:
        raw = path.read_bytes()
        nl = b"\r\n" if b"\r\n" in raw else b"\n"
        # Mixed endings would make split/join non-reversible; refuse them.
        if nl == b"\r\n" and raw.count(b"\n") != raw.count(b"\r\n"):
            sys.exit(f"{path.name}: mixed line endings")
        lines = raw.decode("utf-8").split(nl.decode())
        mask = comment_mask(lines)
        blocks, already = find_blocks(lines, mask)

        # Rule 3: a `-->` inside a block would end the comment early.
        for o, c in blocks:
            for k in range(o, c + 1):
                if "-->" in lines[k] or "--!>" in lines[k]:
                    sys.exit(f"{path.name}:{k + 1} contains a comment terminator - stopped, nothing written")
        plans.append((path, raw, nl, lines, blocks, already))

    # All decks passed the checks; only now write anything.
    total = 0
    for path, raw, nl, lines, blocks, already in plans:
        starts = {o for o, _ in blocks}
        ends = {c for _, c in blocks}
        out = []
        for k, line in enumerate(lines):
            if k in starts:
                out.append("<!--")
            out.append(line)
            if k in ends:
                out.append("-->")
        new = nl.decode().join(out).encode("utf-8")
        path.write_bytes(new)

        # Self-check: dropping the inserted lines must give back the original bytes.
        back = new.decode("utf-8").split(nl.decode())
        inserted = {o + 2 * n for n, (o, _) in enumerate(blocks)} | \
                   {c + 2 * n + 2 for n, (_, c) in enumerate(blocks)}
        restored = nl.decode().join(l for k, l in enumerate(back) if k not in inserted)
        assert restored.encode("utf-8") == raw, path.name
        back_mask = comment_mask(back)
        left = sum(1 for k, l in enumerate(back) if OPEN_NOTES.match(l) and not back_mask[k])
        eol = "CRLF" if nl == b"\r\n" else "LF"
        print(f"{path.name:40s} eol={eol:4s} wrapped={len(blocks):3d} "
              f"already_in_comment={already} uncommented_left={left}")
        total += len(blocks)
    print(f"total wrapped = {total}")


if __name__ == "__main__":
    main()
