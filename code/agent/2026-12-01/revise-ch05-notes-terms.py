# -----------------------------------------------------------------------------
# Created : 2026-12-01
# File    : code/agent/2026-12-01/revise-ch05-notes-terms.py
# Purpose : Chapter 5 speaker-note correction (user request 2026-12-01):
#           remove unnecessary metaphors, awkward translated words (무늬 -> 패턴)
#           and inaccurate Korean (재다 -> 측정하다 etc.) from the `::: notes`
#           blocks of 05-diagnosis-variable-selection.qmd.
#
#           Usage:
#             python -X utf8 revise-ch05-notes-terms.py apply  <deck.qmd>
#             python -X utf8 revise-ch05-notes-terms.py verify <before.qmd> <after.qmd>
#
#           `apply`  replaces each (block, old, new) pair. Every `old` string
#                    must occur exactly once in the file and lie inside the
#                    named notes block; otherwise nothing is written.
#           `verify` checks (1) text outside notes is byte-identical,
#                    (2) H2 and notes block counts, (3) per-block number /
#                    inline-math / Latin-word tokens that disappeared or appeared.
# -----------------------------------------------------------------------------

import re
import sys
from collections import Counter
from pathlib import Path

# The shared notes parser from the 2026-08-30 revision pass, so block indices
# match the ones used in earlier reports.
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "2026-08-30"))
from notes_lib import extract_notes  # noqa: E402

# (notes block index, old phrase, new phrase). Old phrases are copied verbatim
# from the deck; each must be unique in the whole file.
EDITS = [
    (0, "한 바퀴 도는 작업이기 때문입니다.",
        "진단과 선택이 번갈아 반복되는 작업이기 때문입니다."),
    (1, "그림을 확인하지 않으면 절반만 한 것입니다.",
        "그림을 확인하지 않으면 분석을 절반만 한 것입니다."),
    (2, "모형을 세울 때 깔아 둔 가정이 자료와 맞는지를 봅니다. 회귀모형을 다리가 넷인 의자라고 생각해 보시기 바랍니다. 선형성, 독립성, 정규성, 등분산성이 그 네 다리인데, 수식에서 오차가 평균 0이고 분산 시그마 제곱인 정규분포를 서로 독립적으로 따른다고 적은 부분이 네 다리를 한 줄로 압축한 문장입니다.",
        "모형을 세울 때 둔 가정이 자료와 맞는지를 봅니다. 회귀모형에는 선형성, 독립성, 정규성, 등분산성의 네 가지 가정이 있는데, 수식에서 오차가 평균 0이고 분산 시그마 제곱인 정규분포를 서로 독립적으로 따른다고 적은 부분이 이 네 가정을 한 줄로 압축한 것입니다."),
    (2, "다리 하나가 부러지면 의자가 기우뚱합니다. 다만 어느 다리가 부러졌느냐에 따라 탈이 나는 곳이 다른데,",
        "네 가정 가운데 하나라도 크게 깨지면 분석 결과를 그대로 믿기 어렵습니다. 다만 어느 가정이 깨졌느냐에 따라 문제가 생기는 곳이 다른데,"),
    (2, "잔차를 시간 순으로 늘어놓고 무늬가 있는지 봅니다. 나머지 세 다리는",
        "잔차를 시간 순으로 늘어놓고 패턴이 있는지 봅니다. 나머지 세 가정은"),
    (3, "이론적인 양이라 우리 눈에 보이지 않습니다.",
        "이론적인 양이라 직접 관측할 수 없습니다."),
    (3, "그래서 잔차에는 설명변수로 설명되지 않은 부분만 남습니다. 의사가 청진기로 들은 소리로 몸 상태를 판단하듯 우리는 잔차의 모양을 보고",
        "그래서 잔차에는 설명변수로 설명되지 않은 부분만 남습니다. 우리는 이 잔차의 모양을 보고"),
    (3, "세 번째 식의 26은 자료 서른 개의 정보에서 계수 네 개를 추정하는 데 쓰고 남은 몫입니다.",
        "세 번째 식의 26은 잔차의 자유도로, 관측 서른 개에서 추정한 계수 네 개를 뺀 값입니다."),
    (4, "흩어져 있으면 합격이고, U자나 아치가 보이면 직선으로 놓은 설정 자체가 틀린 것입니다.",
        "흩어져 있으면 문제가 없다고 보고, U자나 아치가 보이면 직선 관계로 둔 모형 설정 자체가 틀린 것입니다."),
    (4, "점들이 대각선 위에 얹혀 있으면",
        "점들이 대각선 위에 놓여 있으면"),
    (4, "끝부분의 오름은 이 한 점에 크게 기대고 있습니다.",
        "끝부분에서 추세선이 올라간 것은 이 한 점의 영향이 큽니다."),
    (6, "레버리지가 바로 그 앉은 자리입니다.",
        "레버리지는 그 앉은 자리가 축에서 얼마나 먼지에 해당합니다."),
    (7, "시소 끝에 앉은 점은 회귀직선이 자기 쪽으로 끌려오기 때문에",
        "레버리지가 큰 점은 회귀직선을 자기 쪽으로 끌어당기기 때문에"),
    (7, "그림에 무늬가 없고 퍼짐이 고르면 합격입니다.",
        "그림에 패턴이 없고 퍼짐이 고르면 오차 가정을 만족한다고 봅니다."),
    (8, "시그마 햇이 잔차의 크기를 재는 자 노릇을 하는데 이상점이 그 자를 늘려 놓는 것이고, 늘어난 자로 재면 자기 잔차가 작아 보입니다.",
        "시그마 햇은 잔차가 큰지 작은지를 판단하는 기준 역할을 하는데 이상점이 이 기준값을 키워 놓는 것이고, 커진 기준값으로 나누면 자기 잔차가 작아 보입니다."),
    (8, "그 관측을 빼고 시그마를 다시 구해서 그 자로 재는 것인데,",
        "그 관측을 빼고 시그마를 다시 구해서 그 값으로 나누는 것인데,"),
    (9, "시소 비유로 돌아가 보겠습니다. 축 근처에 앉은 아이가 아무리 힘껏 눌러도 시소는 잘 기울지 않는데 이것이 잔차가 커도 레버리지가 작은 경우입니다. 반대로 끝에 앉았는데 얌전히 있으면 역시 기울지 않으니 이것이 레버리지가 커도 잔차가 작은 경우입니다. 끝에 앉은 아이가 힘껏 누를 때, 곧 레버리지도 크고 잔차도 클 때 직선이 크게 움직입니다.",
        "세 경우를 나눠 보겠습니다. 설명변수 값이 평균 근처에 있는 점은 세로로 크게 벗어나도 직선을 크게 움직이지 못하는데 이것이 잔차가 커도 레버리지가 작은 경우입니다. 반대로 가로로 멀리 나가 있어도 직선 가까이에 있으면 역시 직선이 크게 움직이지 않으니 이것이 레버리지가 커도 잔차가 작은 경우입니다. 가로로 멀리 나가 있으면서 세로로도 크게 벗어날 때, 곧 레버리지도 크고 잔차도 클 때 직선이 크게 움직입니다."),
    (10, "붉은 점 하나씩만 다르게 얹었습니다.",
         "붉은 점만 하나씩 다르게 추가했습니다."),
    (10, "시소 축 바로 옆에서는 아무리 힘껏 눌러도 시소가 기울지 않습니다.",
         "레버리지가 작은 점이라 잔차가 커도 직선을 크게 움직이지 못합니다."),
    (10, "직선 근처에 얌전히 앉아 있어서 역시 두 선이 거의 겹칩니다. 시소 끝에 앉았지만 힘을 주지 않는 경우입니다.",
         "직선 근처에 놓여 있어서 역시 두 선이 거의 겹칩니다. 레버리지는 크지만 잔차가 작은 경우입니다."),
    (10, "여기서 가져가실 것은 한 문장입니다.",
         "여기서 기억하실 것은 한 문장입니다."),
    (11, "일률적인 합격선을 긋기보다",
         "일률적인 기준선을 긋기보다"),
    (12, "영향력을 재는 측도가 Cook 거리 하나만 있는 것은 아닙니다. 실무에서 함께 보는 값이 DFFITS인데, 이름이 어렵게 생겼지만 뜻은 그대로입니다.",
         "영향력을 나타내는 측도가 Cook 거리 하나만 있는 것은 아닙니다. 실무에서 함께 보는 값이 DFFITS인데, 이름은 낯설지만 뜻은 이름 그대로입니다."),
    (13, "의심스러운 관측 하나를 재판정에 세운다고 생각해 보시기 바랍니다. 그 관측을 빼고 나머지로만 모형을 만든 다음 그 모형에게 묻습니다. 네가 보지 못한 이 조건에서 값이 얼마나 나와야 하겠느냐. 모형이 예측값을 내놓으면 그 예측값과 실제 관측값의 차이가 큰지를 봅니다.",
         "의심스러운 관측 하나를 빼고 나머지로만 모형을 만든 다음, 그 모형으로 뺀 관측의 값을 예측합니다. 그리고 그 예측값과 실제 관측값의 차이가 큰지를 봅니다."),
    (14, "검정을 배웠으니 이제 그 검정을 믿지 말라는 이야기를 하겠습니다.",
         "검정을 배웠으니 이제 그 검정 결과를 그대로 믿으면 안 되는 경우를 이야기하겠습니다."),
    (15, "발표자 두 사람이 같은 내용을 동시에 말하면 청중은 누가 무슨 정보를 줬는지 구분하지 못하지 않겠습니까. 설명변수 둘이 거의 같은 정보를 담고 있을 때 모형이 그 상태가 됩니다. 공을 누구에게 돌려야 할지 몰라 계수 추정값이 이리저리 흔들리는 것, 곧 계수 추정값의 분산이 커지는 것입니다.",
         "설명변수 둘이 거의 같은 정보를 담고 있으면 반응변수의 변화가 둘 중 어느 변수 때문인지 자료로 구분하기 어렵습니다. 그래서 계수 추정값이 이리저리 흔들리게 되는데, 이것이 곧 계수 추정값의 분산이 커지는 것입니다."),
    (15, "VIF는 이것을 재는 도구입니다.",
         "VIF는 이것을 측정하는 도구입니다."),
    (15, "거의 다 설명되면 값이 훌쩍 뜁니다.",
         "거의 다 설명되면 값이 급격히 커집니다."),
    (17, "곡선 무늬가 보이면",
         "곡선 패턴이 보이면"),
    (17, "Q-Q에서 크게 벗어나면",
         "Q-Q 그림에서 점들이 대각선을 크게 벗어나면"),
    (18, "위 왼쪽 (a)가 합격입니다. 0을 중심으로 아무 무늬 없이",
         "위 왼쪽 (a)가 가정을 만족하는 경우입니다. 0을 중심으로 아무 패턴 없이"),
    (18, "어느 변수가 말썽인지 그때 드러납니다.",
         "어느 변수가 원인인지 그때 드러납니다."),
    (20, "퍼짐이 고르게 펴졌습니다.",
         "잔차가 고르게 퍼져 있습니다."),
    (20, "정규성 p값이 0.287로 올라가 문제가 사라졌고",
         "정규성 p값이 0.287로 올라가 정규성을 기각할 근거가 없어졌고"),
    (23, "지금 자료 점수만 보면",
         "지금 자료의 결정계수만 보면"),
    (23, "그 자료를 예측하는 성적이 뚝 떨어집니다.",
         "그 자료를 예측하는 성능이 뚝 떨어집니다."),
    (23, "대표 선수가 다음에 나올 AIC입니다.",
         "대표적인 지표가 다음에 나올 AIC입니다."),
    (24, "벌점이 붙은 성적표, AIC를 소개하겠습니다.",
         "벌점이 붙은 모형 선택 기준, AIC를 소개하겠습니다."),
    (24, "추정했는지에 매기는 벌금입니다.",
         "추정했는지에 매기는 벌점입니다."),
    (24, "지금 우리가 손에 든 자료가",
         "지금 우리가 가진 자료가"),
    (25, "대신 벌금인 뒷항이",
         "대신 벌점인 뒷항이"),
    (25, "앞쪽이 이깁니다.",
         "앞쪽 모형을 택합니다."),
    (26, "후보 모형 세 개의 성적표입니다.",
         "후보 모형 세 개를 비교한 표입니다."),
    (26, "승자가 바뀐 셈입니다.",
         "어느 기준을 보느냐에 따라 고르는 모형이 바뀐 셈입니다."),
    (27, "더 작아지니 성적이 좋아졌고,",
         "더 작아지니 모형이 나아졌고,"),
    (28, "새로운 무늬나 퍼짐이",
         "새로운 패턴이나 퍼짐이"),
    (29, "자동 탐색은 자동차 내비게이션과 같습니다. 내비게이션이 괜찮은 길을 제안하듯 후보 모형을 제안해 주지만, 최종 모형을 정하는 운전대는 여전히 여러분들이 잡고 계십니다.",
         "자동 탐색은 후보 모형을 제안해 줄 뿐이고, 최종 모형은 여전히 여러분들이 정하셔야 합니다."),
    (29, "여러 번 던진 주사위 중에 제일 잘 나온 판을 골라 놓고 이 주사위 참 잘 나온다고 말하는 것과 비슷하니, p-value는",
         "모형을 고른 자료와 p-value를 계산한 자료가 같기 때문에, p-value는"),
    (30, "복잡도에 벌점을 물려 비교합니다.",
         "복잡도에 벌점을 매겨 비교합니다."),
    (31, "이 장에서 꺼낸 도구를",
         "이 장에서 다룬 도구를"),
]


def read_text(path):
    # Read raw bytes so line endings and any BOM survive the round trip.
    return Path(path).read_bytes().decode("utf-8")


def block_spans(text):
    """Character spans [start, end) of each notes block body (between fences)."""
    lines = text.split("\n")
    starts = [0]
    for ln in lines:
        starts.append(starts[-1] + len(ln) + 1)
    return [(starts[o + 1], starts[c]) for _, o, c in extract_notes(lines)]


def apply(deck):
    text = read_text(deck)
    spans = block_spans(text)
    report = []
    # First pass: validate every edit against the untouched text.
    for idx, old, new in EDITS:
        n = text.count(old)
        assert n == 1, f"IDX {idx}: expected 1 occurrence, found {n}: {old[:30]}"
        pos = text.index(old)
        s, e = spans[idx]
        assert s <= pos and pos + len(old) <= e, f"IDX {idx}: phrase outside block"
        line_no = text.count("\n", 0, pos) + 1
        report.append((idx, line_no, old, new))
    # Second pass: apply. Phrases are unique and non-overlapping, so order
    # does not change what each replacement matches.
    for _, old, new in EDITS:
        text = text.replace(old, new, 1)
    Path(deck).write_bytes(text.encode("utf-8"))
    for idx, line_no, old, new in report:
        print(f"IDX {idx:2d} L{line_no:4d} | {old}\n{'':12s}-> {new}")
    print(f"applied {len(EDITS)} edits in {len({r[0] for r in report})} blocks")


# Tokens that must survive a wording edit: numbers, inline math, Latin words.
TOKEN = re.compile(r"\$[^$]+\$|[A-Za-z][A-Za-z0-9\-']*|\d+(?:[.,]\d+)*")


def outside_notes(text):
    spans = block_spans(text)
    out, prev = [], 0
    for s, e in spans:
        out.append(text[prev:s])
        prev = e
    out.append(text[prev:])
    return out, [text[s:e] for s, e in spans]


def verify(before, after):
    tb, ta = read_text(before), read_text(after)
    ob, nb = outside_notes(tb)
    oa, na = outside_notes(ta)
    print("outside-notes identical:", ob == oa)
    h2b = sum(1 for l in tb.split("\n") if l.startswith("## "))
    h2a = sum(1 for l in ta.split("\n") if l.startswith("## "))
    print(f"H2 before/after: {h2b}/{h2a}   notes before/after: {len(nb)}/{len(na)}")
    changed = [i for i, (x, y) in enumerate(zip(nb, na)) if x != y]
    print(f"changed blocks: {len(changed)}/{len(na)} -> {changed}")
    print("fence lines inside revised notes:",
          sum(1 for b in na for l in b.split("\n") if l.startswith(":::")) -
          sum(1 for b in nb for l in b.split("\n") if l.startswith(":::")))
    for i in changed:
        cb, ca = Counter(TOKEN.findall(nb[i])), Counter(TOKEN.findall(na[i]))
        lost, gained = cb - ca, ca - cb
        print(f"IDX {i:2d} lost={dict(lost)} gained={dict(gained)}")


if __name__ == "__main__":
    if sys.argv[1] == "apply":
        apply(sys.argv[2])
    elif sys.argv[1] == "verify":
        verify(sys.argv[2], sys.argv[3])
