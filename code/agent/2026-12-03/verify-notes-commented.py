# -----------------------------------------------------------------------------
# Created : 2026-12-03
# File    : code/agent/2026-12-03/verify-notes-commented.py
# Purpose : Check the result of comment-out-notes.py on the eight chapter decks.
#
#           qmd checks
#             C1  no `::: notes` opener is left outside an HTML comment; count
#                 the wrapped blocks (bare `<!--` directly above `::: notes`).
#             C2  deleting the inserted lines - a bare `<!--` followed by
#                 `::: notes`, and a bare `-->` preceded by a bare `:::` - gives
#                 back `git show HEAD:<path>` byte for byte once the working
#                 copy's CRLF is folded to LF (the index stores LF; Git's
#                 core.autocrlf adds CR on checkout for some decks).
#           html checks (run after rendering)
#             C3  zero <aside class="notes">; the list of H2 slide ids equals
#                 the list in the pre-change HTML given as the second argument.
#             C5  no escaped comment markers (`&lt;!--`, `--&gt;`) in the page,
#                 and no script sentence in the visible text. Visible text is
#                 every text node outside comments, <script> and <style>; a
#                 20-character probe is taken from the first plain line of each
#                 HEAD notes block. A probe counts as leaked only if it occurs
#                 more often in the new visible text than in the old slide body
#                 (old visible text minus old <aside class="notes">), because a
#                 note may open by reading the slide body aloud (03, "두 변수
#                 사이의 관계는 ..."). The same probes run against the pre-change
#                 HTML as a control (`ctrl`): they must be found there, inside
#                 the old <aside class="notes">, or the probe is not working.
#                 The last column counts raw `::: notes` in the page: pandoc
#                 passes HTML comments through, so the script text is still in
#                 the HTML source, only not displayed.
#
# Usage   : python verify-notes-commented.py <repo-root> <pre-change-html-dir>
# -----------------------------------------------------------------------------

import re
import subprocess
import sys
from html.parser import HTMLParser
from pathlib import Path

sys.stdout.reconfigure(encoding="utf-8")

ROOT = Path(sys.argv[1])
BEFORE = Path(sys.argv[2])
DECKS = ROOT / "quarto" / "agent" / "2026-08-26"

OPEN_NOTES = re.compile(r"^:{3,}\s*\{?\s*\.?notes\}?\s*$")
OPEN_DIV = re.compile(r"^:{3,}\s*[^\s:]")
CLOSE_DIV = re.compile(r"^:{3,}\s*$")
SLIDE_ID = re.compile(r'<section id="([^"]*)" class="slide level2')
MARKUP = re.compile(r"[*$`_\[\]<>\\]")


def comment_mask(lines):
    """True for lines inside (or opening/closing) an HTML comment."""
    mask, inside = [], False
    for line in lines:
        opens = "<!--" in line and "-->" not in line.split("<!--", 1)[1]
        mask.append(inside or "<!--" in line)
        if inside and "-->" in line:
            inside = False
        elif opens:
            inside = True
    return mask


def head_notes(text):
    """Bodies of the notes blocks in HEAD that are outside comments."""
    lines = text.split("\n")
    mask = comment_mask(lines)
    out, i = [], 0
    while i < len(lines):
        if OPEN_NOTES.match(lines[i]) and not mask[i]:
            depth, j = 1, i + 1
            while depth:
                if OPEN_DIV.match(lines[j]):
                    depth += 1
                elif CLOSE_DIV.match(lines[j]):
                    depth -= 1
                j += 1
            out.append(lines[i + 1:j - 1])
            i = j
        else:
            i += 1
    return out


def probe(body):
    """First 20 characters of the first body line that has no markdown/math."""
    for line in body:
        s = line.strip()
        if len(s) >= 20 and not MARKUP.search(s[:20]):
            return s[:20]
    return None


class Visible(HTMLParser):
    """Collect text nodes outside <script>/<style>; comments are dropped by
    HTMLParser (handle_comment is not overridden). Also remembers the text of
    <aside class="notes"> separately for the control check."""

    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.skip = 0
        self.aside = 0
        self.text, self.aside_text = [], []

    def handle_starttag(self, tag, attrs):
        if tag in ("script", "style"):
            self.skip += 1
        if tag == "aside" and ("class", "notes") in attrs:
            self.aside += 1
        elif tag == "aside" and self.aside:
            self.aside += 1

    def handle_endtag(self, tag):
        if tag in ("script", "style") and self.skip:
            self.skip -= 1
        if tag == "aside" and self.aside:
            self.aside -= 1

    def handle_data(self, data):
        if not self.skip:
            self.text.append(data)
            if self.aside:
                self.aside_text.append(data)


def visible(path):
    # Whitespace is collapsed because pandoc may re-wrap long lines in the HTML.
    v = Visible()
    v.feed(path.read_text(encoding="utf-8"))
    squash = lambda parts: re.sub(r"\s+", " ", "".join(parts))
    return squash(v.text), squash(v.aside_text)


tot = {"wrapped": 0, "left": 0, "c2_fail": 0, "aside": 0, "slides_after": 0,
       "slides_before": 0, "esc": 0, "leak": 0, "probes": 0, "control_hit": 0}
print(f"{'deck':36s} wrap left C2   aside H2(b/a) same_ids esc probes leak ctrl "
      f"raw_'::: notes'_in_html")
for qmd in sorted(DECKS.glob("0[1-8]-*.qmd")):
    rel = qmd.relative_to(ROOT).as_posix()
    raw = qmd.read_bytes().decode("utf-8")
    nl = "\r\n" if "\r\n" in raw else "\n"
    lines = raw.split(nl)
    mask = comment_mask(lines)

    # C1
    left = sum(1 for k, l in enumerate(lines) if OPEN_NOTES.match(l) and not mask[k])
    wrapped = sum(1 for k, l in enumerate(lines[:-1]) if l == "<!--" and OPEN_NOTES.match(lines[k + 1]))

    # C2: drop inserted lines by pattern (independent of the writer's indices)
    keep = [l for k, l in enumerate(lines)
            if not (l == "<!--" and k + 1 < len(lines) and OPEN_NOTES.match(lines[k + 1]))
            and not (l == "-->" and k > 0 and CLOSE_DIV.match(lines[k - 1]))]
    head = subprocess.run(["git", "-C", str(ROOT), "show", f"HEAD:{rel}"],
                          capture_output=True, check=True).stdout
    c2 = "\n".join(keep).encode("utf-8") == head
    removed = len(lines) - len(keep)

    # C3
    html = qmd.with_suffix(".html")
    page = html.read_text(encoding="utf-8")
    old = (BEFORE / html.name).read_text(encoding="utf-8")
    aside = page.count('<aside class="notes"')
    ids_after, ids_before = SLIDE_ID.findall(page), SLIDE_ID.findall(old)

    # C5
    esc = page.count("&lt;!--") + page.count("--&gt;")
    vis, _ = visible(html)
    old_vis, old_aside = visible(BEFORE / html.name)
    probes = [p for p in (probe(b) for b in head_notes(head.decode("utf-8"))) if p]
    # A probe can also occur in the slide body (a note that opens by reading the
    # slide aloud). So a leak is a probe seen MORE often in the new visible text
    # than in the old visible text with the old <aside class="notes"> taken out.
    leak = [p for p in probes
            if vis.count(p) > old_vis.count(p) - old_aside.count(p)]
    ctrl = sum(1 for p in probes if p in old_aside)
    in_comments = page.count("::: notes")

    print(f"{qmd.stem:36s} {wrapped:4d} {left:4d} {'OK' if c2 else 'FAIL'}({removed:3d}) "
          f"{aside:5d} {len(ids_before):3d}/{len(ids_after):3d} {str(ids_before == ids_after):8s} "
          f"{esc:3d} {len(probes):6d} {len(leak):4d} {ctrl:4d} {in_comments:4d}")
    for p in leak:
        print(f"    LEAK: {p}")
    tot["wrapped"] += wrapped; tot["left"] += left; tot["c2_fail"] += (not c2)
    tot["aside"] += aside; tot["slides_after"] += len(ids_after)
    tot["slides_before"] += len(ids_before); tot["esc"] += esc
    tot["leak"] += len(leak); tot["probes"] += len(probes); tot["control_hit"] += ctrl
print("TOTAL", tot)
