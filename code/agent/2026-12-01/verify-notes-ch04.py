# -----------------------------------------------------------------------------
# Created : 2026-12-01
# File    : code/agent/2026-12-01/verify-notes-ch04.py
# Purpose : Verify a speaker-notes-only rewrite of one chapter deck against a
#           snapshot taken before the edit. Checks, in order:
#             1. every line outside `::: notes` blocks is byte-identical
#             2. the number of H2 headings and of notes blocks is unchanged
#             3. per notes block, the multiset of number tokens, inline-math
#                tokens and Korean numeral phrases before vs after -- both the
#                tokens that disappeared and the ones that are new are listed,
#                so every change in a fact-bearing token is reviewable.
#           Block boundaries come from the shared parser in
#           code/agent/2026-08-30/notes_lib.py so the indices match earlier
#           revision rounds.
# Usage   : python code/agent/2026-12-01/verify-notes-ch04.py <before.qmd> <after.qmd>
# -----------------------------------------------------------------------------

import re
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "2026-08-30"))
from notes_lib import extract_notes  # noqa: E402

# Digits (with decimal point or thousands comma), inline math, and Korean
# numeral words followed by a counter. These are the tokens a wording fix must
# not alter silently.
NUM = re.compile(r"\d+(?:[.,]\d+)*")
MATH = re.compile(r"\$[^$]+\$")
KNUM = re.compile(r"(?:한|두|세|네|다섯|여섯|일곱|여덟|아홉|열|스물|서른)"
                  r"(?:\s?여섯|\s?두|\s?네)?\s?(?:개|번|배|줄|가지|단위|기간|명|단계|숟갈|쌍|칸|장)")


def tokens(text):
    return Counter(NUM.findall(text) + MATH.findall(text) + KNUM.findall(text))


def main(before_path, after_path):
    # Read raw bytes and split on b"\n" so line endings (CRLF vs LF) are part
    # of the comparison rather than normalised away.
    b_raw = Path(before_path).read_bytes().split(b"\n")
    a_raw = Path(after_path).read_bytes().split(b"\n")
    b_lines = [l.decode("utf-8") for l in b_raw]
    a_lines = [l.decode("utf-8") for l in a_raw]
    b_notes, a_notes = extract_notes(b_lines), extract_notes(a_lines)
    fails = 0

    # 2. counts
    h2 = lambda ls: sum(1 for l in ls if l.startswith("## "))
    print(f"H2     : before {h2(b_lines)}  after {h2(a_lines)}")
    print(f"notes  : before {len(b_notes)}  after {len(a_notes)}")
    if h2(b_lines) != h2(a_lines) or len(b_notes) != len(a_notes):
        print("FAIL counts differ")
        return 1

    # 1. outside-notes bytes
    def outside(raw, notes):
        drop = set()
        for _, o, c in notes:
            drop.update(range(o + 1, c))
        return b"\n".join(l for i, l in enumerate(raw) if i not in drop)

    same = outside(b_raw, b_notes) == outside(a_raw, a_notes)
    print(f"outside-notes bytes identical: {same}")
    fails += 0 if same else 1

    # 3. per-block tokens
    changed = 0
    for k, ((t, bo, bc), (_, ao, ac)) in enumerate(zip(b_notes, a_notes)):
        bt = "\n".join(b_lines[bo + 1:bc])
        at = "\n".join(a_lines[ao + 1:ac])
        if bt == at:
            continue
        changed += 1
        bpar = len([p for p in bt.split("\n\n") if p.strip()])
        apar = len([p for p in at.split("\n\n") if p.strip()])
        tb, ta = tokens(bt), tokens(at)
        lost, new = tb - ta, ta - tb
        print(f"IDX {k:2d} L{ao + 1}-{ac + 1} paragraphs {bpar}->{apar} | {t}")
        if lost:
            print(f"        lost: {dict(lost)}")
        if new:
            print(f"        new : {dict(new)}")
        if bpar != apar:
            fails += 1
    print(f"changed blocks: {changed} / {len(a_notes)}")
    print("VERIFY OK" if fails == 0 else f"VERIFY FAILED ({fails})")
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1], sys.argv[2]))
