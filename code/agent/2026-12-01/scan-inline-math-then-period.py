# Date: 2026-12-01
# Overview: Survey (read-only) of the chapter decks 01-08 for slide-body lines where an
#           inline math span $...$ is immediately followed by a period and the sentence
#           continues on the same source line. Speaker notes (::: notes), YAML front matter,
#           code fences, display math ($$...$$) and HTML comments are excluded from the body.
#           Hits whose text after the period starts with math ($) or a digit are flagged as
#           HIGH risk, because the period can be misread as a multiplication dot.
# File: code/agent/2026-12-01/scan-inline-math-then-period.py
# Usage: python code/agent/2026-12-01/scan-inline-math-then-period.py  (run from repo root)

import glob
import re
import sys

sys.stdout.reconfigure(encoding="utf-8")  # Korean output on a Windows console

DECK_GLOB = "quarto/agent/2026-08-26/0*.qmd"

# Inline math: a single $ not part of $$ and not escaped, up to the next such $.
INLINE = re.compile(r"(?<![\\$])\$(?!\$)(.+?)(?<![\\$])\$(?!\$)")
TAG = re.compile(r"<[^>]+>")


def body_lines(lines):
    """Yield (line_no, text, in_comment) for slide-body lines only."""
    in_yaml = lines and lines[0].strip() == "---"
    in_code = False
    in_display = False          # inside a multi-line $$ ... $$ block
    in_comment = False          # inside a multi-line <!-- ... --> block
    div_stack = []              # 'notes' or 'other' for each open fenced div
    for i, raw in enumerate(lines, start=1):
        s = raw.strip()
        if in_yaml:
            if i > 1 and s == "---":
                in_yaml = False
            continue
        if s.startswith("```"):
            in_code = not in_code
            continue
        if in_code:
            continue
        # Fenced divs: "::: notes" opens notes, "::: {..}" / "::: word" opens other, bare ":::" closes.
        m = re.match(r"^(:{3,})\s*(.*)$", s)
        if m:
            rest = m.group(2)
            if rest == "":
                if div_stack:
                    div_stack.pop()
            else:
                div_stack.append("notes" if rest == "notes" else "other")
            continue
        if "notes" in div_stack:
            continue
        # Mask display math; a $$ count that is odd toggles the multi-line state.
        text = raw
        if in_display:
            if "$$" in text:
                text = text.split("$$", 1)[1]
                in_display = False
            else:
                continue
        text = re.sub(r"\$\$.*?\$\$", " ", text)
        if "$$" in text:
            text = text.split("$$", 1)[0]
            in_display = True
        # Track HTML comments (report hits inside them separately).
        line_in_comment = in_comment or "<!--" in text
        if "<!--" in text and "-->" not in text.split("<!--", 1)[1]:
            in_comment = True
        if in_comment and "-->" in text and "<!--" not in text.split("-->")[-1]:
            in_comment = "<!--" in text.split("-->")[-1]
        yield i, text, line_in_comment


def scan(path):
    lines = open(path, encoding="utf-8").read().splitlines()
    hits = []
    for no, text, in_comment in body_lines(lines):
        for m in INLINE.finditer(text):
            end = m.end()
            if end >= len(text) or text[end] != ".":
                continue
            after = text[end + 1:]
            rest = TAG.sub("", after).strip()
            if not rest:
                continue            # period ends the line or the list item
            lead = TAG.sub("", after).lstrip()
            high = lead[:1] == "$" or lead[:1].isdigit()
            start = max(0, end - 35)
            hits.append((no, high, in_comment, text[start:start + 60]))
    return hits


if __name__ == "__main__":
    total = high_total = 0
    for path in sorted(glob.glob(DECK_GLOB)):
        ch = path.replace("\\", "/").split("/")[-1][:2]
        for no, high, in_comment, snip in scan(path):
            total += 1
            high_total += high
            flag = "HIGH" if high else "    "
            cmt = " [in HTML comment]" if in_comment else ""
            print(f"{flag} {ch}:{no} — {snip}{cmt}")
    print(f"total {total}, high {high_total}")
