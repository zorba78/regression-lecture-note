# -----------------------------------------------------------------------------
# Created : 2026-12-01
# File    : code/agent/2026-12-01/verify-notes-ch07.py
# Purpose : Verify the 2026-12-01 speaker-note revision of chapter 7
#           (07-dummy-variable.qmd) against the snapshot taken before editing.
#           Checks: (1) every byte outside `::: notes` bodies is identical,
#           (2) H2 and notes block counts are unchanged, (3) per-block multiset
#           diff of number / math / Latin / Korean-numeral tokens, (4) no div
#           fence inside a revised note body. Optionally dumps the note text of
#           both versions so the humanizer-kr audit script can compare them.
# Usage   : python code/agent/2026-12-01/verify-notes-ch07.py <before.qmd> <after.qmd> [dump_dir]
# -----------------------------------------------------------------------------

import re
import sys
from collections import Counter
from pathlib import Path

# Reuse the committed notes parser so block boundaries match earlier revisions.
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "2026-08-30"))
from notes_lib import extract_notes  # noqa: E402

# Token classes whose loss or appearance must be reported.
TOKEN_RES = [
    re.compile(r"\$[^$]+\$"),                                   # inline math
    re.compile(r"\d+(?:\.\d+)?(?:e-?\d+)?"),                    # numbers
    re.compile(r"[A-Za-z][A-Za-z0-9_]*"),                       # Latin words / symbols (year, d1, AIC, F)
    re.compile(r"(?<![가-힣])(?:하나|둘|셋|넷|한|두|세|네|다섯|여섯|열여섯|서른)(?![가-힣])"),  # Korean numerals
]


def tokens(text):
    c = Counter()
    for rx in TOKEN_RES:
        c.update(rx.findall(text))
    return c


def split(path):
    """Return (lines, notes) where notes = [(title, body_lines)]."""
    lines = Path(path).read_text(encoding="utf-8").split("\n")
    notes = [(t, lines[o + 1:c]) for t, o, c in extract_notes(lines)]
    return lines, notes


def skeleton(lines):
    """Replace each note body with a fixed marker so only non-note bytes remain."""
    out, prev = [], 0
    for _, o, c in extract_notes(lines):
        out.extend(lines[prev:o + 1])
        out.append("<<NOTE BODY>>")
        prev = c
    out.extend(lines[prev:])
    return "\n".join(out)


def main():
    before_path, after_path = sys.argv[1], sys.argv[2]
    dump_dir = Path(sys.argv[3]) if len(sys.argv) > 3 else None
    b_lines, b_notes = split(before_path)
    a_lines, a_notes = split(after_path)

    # (1) Non-note content must be byte-identical.
    same_body = skeleton(b_lines) == skeleton(a_lines)
    print(f"[1] outside-notes identical: {same_body}")

    # (2) Block counts.
    h2 = lambda ls: sum(1 for l in ls if l.startswith("## "))
    print(f"[2] H2 before/after: {h2(b_lines)}/{h2(a_lines)}  notes before/after: {len(b_notes)}/{len(a_notes)}")

    # (3) Per-block token diff and (4) fence check.
    changed, fence_hits = 0, 0
    for i, ((tb, bb), (ta, ab)) in enumerate(zip(b_notes, a_notes)):
        if bb != ab:
            changed += 1
        fence_hits += sum(1 for l in ab if l.startswith(":::"))
        tb_c, ta_c = tokens("\n".join(bb)), tokens("\n".join(ab))
        lost, new = tb_c - ta_c, ta_c - tb_c
        if lost or new:
            print(f"[3] IDX {i} ({ta}): lost={dict(lost)} new={dict(new)}")
    print(f"[3] changed blocks: {changed}/{len(a_notes)}")
    print(f"[4] div fences inside revised notes: {fence_hits}")

    # Optional dump of note text for the humanizer-kr audit (--source mode).
    if dump_dir:
        dump_dir.mkdir(parents=True, exist_ok=True)
        for tag, notes in (("before", b_notes), ("after", a_notes)):
            text = "\n\n".join("\n".join(body).strip() for _, body in notes)
            (dump_dir / f"ch07-notes-{tag}.txt").write_text(text + "\n", encoding="utf-8")
        print(f"dumped note text to {dump_dir}")


if __name__ == "__main__":
    main()
