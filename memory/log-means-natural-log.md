---
name: log-means-natural-log
description: 덱에서 밑을 적지 않은 log 는 자연로그. \log 와 \ln 혼용은 고칠 대상이 아님
type: feedback
date: 2026-12-01
---

밑을 적지 않은 `\log` 는 자연로그로 읽는다. 05장 AIC 식의 `\log` 와 03·04장의 `\ln` 이 섞여 있는 것은 그대로 둔다.

**Why:** 사용자 결정(2026-12-01). "5장 AIC 식은 통계학에서 밑이 없다면 log 가 ln 이기 때문에 그대로 두어도 무방." 워커와 오케스트레이터가 두 번(05 Box-Cox 작업, 08 재작성) 이 혼용을 사용자 결정 대기 항목으로 올렸다.

**How to apply:** `\log`/`\ln` 혼용을 불일치로 보고하거나 통일하지 않는다. 밑이 10 인 로그를 쓸 때만 밑을 명시한다. 관련: [[likelihood-term-and-ch3-mle]]
