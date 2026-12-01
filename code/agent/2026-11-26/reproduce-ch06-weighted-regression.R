# Date        : 2026-11-26
# Description : One-stop reproduction of every data-derived number, table and
#               R-made figure in chapter 6 (Weighted Regression) of the KINS
#               regression lecture, following the slide order of the canonical
#               deck quarto/agent/2026-08-26/06-weighted-regression.qmd.
#               Sections are headed by the exact slide title; slides that carry
#               only theory or definitions (no number computed from data) are
#               listed but skipped.
#
#               The code is moved, not rewritten, from the scripts that made
#               the deck (only the output paths and some object names changed):
#                 - code/agent/2026-08-11/make-lecture-figures.R   (fig05, seed 2026)
#                 - code/agent/2026-11-26/check-ch06-physics-wls.R (physics numbers,
#                   Monte Carlo seed 20261126)
#                 - code/agent/2026-11-26/make-ch06-physics-figures.R (4 physics figures)
#                 - code/agent/2026-11-30/make-ch06-efficiency-figures.R (efficiency
#                   example: numbers, 4 figures, rounding Monte Carlo seed 20261130,
#                   GLS with Sigma = D + u_A^2 J for assumed u_A)
#
#               Data:
#                 - docs/data/physical-measurement.csv : alr4::physics (Weisberg
#                   2014; original Weisberg, H. et al. 1978, Phys. Rev. D 17).
#                   Columns x, y, SD; SD is the standard deviation of y, so the
#                   precision weight is w = 1/SD^2 (memory/physics-data-source-
#                   and-weights.md). Same ten rows as typed in the two 2026-11-26
#                   scripts.
#                 - 152Eu efficiency calibration, 15 points typed from slide 9 of
#                   Lepy, M.-C. (2018), Fitting in gamma-ray spectrometry, ICRM
#                   GSWG course material, LNE-LNHB (no licence statement, so the
#                   values are kept in the script and not exported to docs/data)
#                 - simulated data (heteroscedasticity figure)
#
#               Outputs (only under output/agent/2026-11-26/reproduce/ch06/; the
#               figure files carry the same names as the ones the deck uses, but
#               the deck's own PNGs are never written):
#                 fig05-heteroscedasticity.png, fig-p06-physics-ols-wls.png,
#                 fig-p06-physics-wresid-linear.png, fig-p06-physics-quadratic.png,
#                 fig-p06-physics-wresid-compare.png,
#                 fig-e06-efficiency-ols-wls.png, fig-e06-wresid-quartic.png,
#                 fig-e06-wresid-compare.png, fig-e06-gls-uncertainty.png,
#                 tab-ch06-numbers.csv (columns slide, quantity, value)
#
#               Revised 2026-11-30 (second revision): the four simulated
#               attenuation-curve slides (감쇠 곡선: ...) were replaced in the deck
#               by five gamma-ray efficiency calibration slides (효율 교정 예제:
#               ...), so the attenuation blocks and their figures fig-a01/fig-a02
#               were removed from this script and the efficiency blocks added in
#               their place. The deck's old attenuation PNGs and
#               code/agent/2026-08-24/make-attenuation-figures.R are kept.
#
#               Revised 2026-12-01 (third revision): the two Lake Huron GLS slides
#               (GLS 예제: ...) were replaced in the deck by two GLS slides on the
#               efficiency data (효율 교정 예제: GLS와 상관을 무시한 WLS / 공통 성분
#               $u_A$ 의 가정), so the Lake Huron blocks, their figure
#               fig-m06-gls-lakehuron.png and library(nlme) were removed and the
#               efficiency GLS blocks added. code/agent/2026-08-28/gls-lakehuron-
#               autocorrelation.R and output/agent/2026-08-28/fig-m06-gls-lakehuron.png
#               are kept.
#
#               Revised 2026-12-01 (fourth revision): the efficiency slides were
#               reordered in the deck (다항식 차수의 선택 moved from fourth to
#               second place) and a slide 효율 교정 예제: 공분산행렬
#               $\boldsymbol\Sigma$ 의 원소 was added after 상관된 교정점과 GLS.
#               The efficiency sections were moved into the same order; x_ticks
#               and resid_panel() now sit with the data and fits because the
#               degree slide comes first. No computation, object name, recorded
#               number or output file changed.
#
#               Run   : from the project root,
#                       Rscript code/agent/2026-11-26/reproduce-ch06-weighted-regression.R
# File        : reproduce-ch06-weighted-regression.R

out_dir <- "output/agent/2026-11-26/reproduce/ch06"
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

## Palette shared by make-lecture-figures.R, make-ch06-physics-figures.R and
## make-ch06-efficiency-figures.R
COL_BLUE <- "#2a78d6"
COL_ORANGE <- "#eb6834"
COL_RED <- "#e34948"
COL_AQUA <- "#1baf7a"
INK <- "#0b0b0b"
INK2 <- "#52514e"
GRID_C <- "#e1e0d9"

## Every quoted number is printed and collected into one table, one row per
## (slide, quantity), and written to tab-ch06-numbers.csv at the end.
num <- NULL
rec <- function(slide, quantity, value) {
  cat(sprintf("\n==== %s ====\n", slide))
  print(
    data.frame(quantity = quantity, value = signif(value, 6)),
    row.names = FALSE
  )
  num <<- rbind(
    num,
    data.frame(slide = slide, quantity = quantity, value = value)
  )
}

## ============================================================================
## Slides with no data-derived result (skipped):
##   이 장의 출발점 / 등분산과 이분산: 정의
## ============================================================================

## ============================================================================
## Slide: 등분산과 이분산: 깔때기 신호
## Figure fig05-heteroscedasticity.png (from make-lecture-figures.R, fig05).
## Simulated data whose error SD grows with x (funnel shape). The original also
## saved the simulated data to data/derived-data/agent/2026-08-11/; that file
## is not rewritten here.
## ============================================================================
set.seed(2026)
n_sim <- 120
x_sim <- runif(n_sim, 0, 10)
y_sim <- 2 + 0.5 * x_sim + rnorm(n_sim, mean = 0, sd = 0.1 + 0.15 * x_sim)
sim <- data.frame(x = x_sim, y = y_sim)
fit_sim <- lm(y ~ x, data = sim)

png(
  file.path(out_dir, "fig05-heteroscedasticity.png"),
  width = 2000,
  height = 1000,
  res = 170
)
par(
  mfrow = c(1, 2),
  mar = c(4.5, 4.5, 3, 1),
  col.axis = INK2,
  col.lab = INK,
  fg = INK2
)
plot(
  sim$x,
  sim$y,
  pch = 16,
  col = INK2,
  cex = 0.9,
  panel.first = grid(col = GRID_C, lty = 1),
  main = "Error Spread Grows with x",
  xlab = "x",
  ylab = "y"
)
abline(fit_sim, col = COL_BLUE, lwd = 3)
plot(
  fitted(fit_sim),
  resid(fit_sim),
  pch = 16,
  col = INK2,
  cex = 0.9,
  panel.first = grid(col = GRID_C, lty = 1),
  main = "Funnel-Shaped Residuals",
  xlab = "Fitted values",
  ylab = "Residuals"
)
abline(h = 0, col = COL_RED, lwd = 2)
dev.off()

## ============================================================================
## Slides with no data-derived result (skipped):
##   등분산 위반: Gauss-Markov 복습 / 등분산 위반: 무너지는 결론 /
##   가중최소제곱(WLS): 목적함수 / 가중최소제곱(WLS): 행렬 해 /
##   가중최소제곱(WLS): 해의 유도 / 가중치를 정하는 규칙 /
##   가중치의 실무 적용: 감마선 검교정 (literature case only; no number is
##   computed from data on this slide)
## ============================================================================

## ============================================================================
## Slide: 물리 측정 예제: 표준편차가 기록된 자료
## Data table (x, y, SD) and the precision weights w = 1/SD^2.
## ============================================================================
phys <- read.csv("docs/data/physical-measurement.csv")
x <- phys$x
y <- phys$y
SD <- phys$SD
n <- nrow(phys)
w <- 1 / SD^2 # precision weight: inverse of the variance
W <- diag(w)
print(cbind(phys, w = signif(w, 3)))

s <- "물리 측정 예제: 표준편차가 기록된 자료"
rec(
  s,
  c(
    "n",
    paste0("w_", 1:10, " = 1/SD^2"),
    "w_1/w_10 (= 25/289)",
    "SD_1/SD_10 (notes: 3.4)",
    "w_10/w_1 (notes: about 1/12)",
    "min SD (notes: 5)",
    "max SD (notes: 17)"
  ),
  c(n, w, w[1] / w[10], SD[1] / SD[10], w[10] / w[1], min(SD), max(SD))
)

## ---- fits used by the following slides (from check-ch06-physics-wls.R) -----
## WLS by the matrix formula:
##   beta = (X'WX)^{-1} X'Wy
##   weighted RSS   S_W = sum w_i e_i^2                       (= X^2 when SD known)
##   sigma2_hat     = S_W / (n - p - 1)                      (scale estimated)
##   Var(beta)      = sigma2 (X'WX)^{-1}; sigma2 = sigma2_hat or 1 (SD known)
##   weighted R^2   = 1 - S_W / sum w_i (y_i - ybar_w)^2,  ybar_w = sum w y / sum w
wls <- function(X, y, w) {
  W <- diag(w)
  XtWX <- t(X) %*% W %*% X
  A <- solve(XtWX)
  b <- drop(A %*% t(X) %*% W %*% y)
  e <- drop(y - X %*% b)
  df <- length(y) - ncol(X)
  SW <- sum(w * e^2)
  s2 <- SW / df
  ybw <- sum(w * y) / sum(w)
  R2 <- 1 - SW / sum(w * (y - ybw)^2)
  # weighted hat matrix H_W = W^{1/2} X (X'WX)^{-1} X' W^{1/2}
  Wh <- diag(sqrt(w))
  h <- diag(Wh %*% X %*% A %*% t(X) %*% Wh)
  list(
    b = b,
    A = A,
    e = e,
    df = df,
    SW = SW,
    s2 = s2,
    R2 = R2,
    h = h,
    se_est = sqrt(diag(s2 * A)), # sigma^2 estimated (as lm reports)
    se_known = sqrt(diag(A)), # sigma^2 = 1 (SD known exactly)
    rw = sqrt(w) * e
  ) # weighted residual e_i / SD_i
}

X1 <- cbind(1, x)
X2 <- cbind(1, x, x^2)
ols1 <- wls(X1, y, rep(1, n))
wls1 <- wls(X1, y, w)
wls2 <- wls(X2, y, w)

# lm() fits: used as a cross-check of the matrix formulas and for the figures
m_ols1 <- lm(y ~ x)
m_wls1 <- lm(y ~ x, weights = w)
m_wls2 <- lm(y ~ x + I(x^2), weights = w)
chk <- function(a, b) {
  stopifnot(isTRUE(all.equal(unname(a), unname(b), tolerance = 1e-10)))
}
chk(ols1$b, coef(m_ols1))
chk(ols1$se_est, summary(m_ols1)$coefficients[, 2])
chk(wls1$b, coef(m_wls1))
chk(wls1$se_est, summary(m_wls1)$coefficients[, 2])
chk(wls1$R2, summary(m_wls1)$r.squared)
chk(wls1$s2, summary(m_wls1)$sigma^2)
chk(wls2$b, coef(m_wls2))
chk(wls2$se_est, summary(m_wls2)$coefficients[, 2])
chk(wls2$R2, summary(m_wls2)$r.squared)
chk(wls1$rw, weighted.residuals(m_wls1))
chk(wls2$rw, weighted.residuals(m_wls2))
chk(wls1$h, hatvalues(m_wls1))
chk(wls2$h, hatvalues(m_wls2))
cat("\nmatrix formulas agree with lm() to 1e-10\n")

## ---- figure helpers (from make-ch06-physics-figures.R) ----------------------
# curves are drawn only over the observed x range (no extrapolation)
xg <- seq(min(x), max(x), length.out = 200)

# scatter with +/- 1 SD error bars, shared by the two data panels
data_panel <- function(main) {
  par(mar = c(4.5, 4.8, 3, 1), col.axis = INK2, col.lab = INK, fg = INK2)
  # y range covers the error bars and every fitted line drawn on top
  plot(
    x,
    y,
    type = "n",
    ylim = range(c(y - SD, y + SD, fitted(m_ols1))),
    panel.first = grid(col = GRID_C, lty = 1),
    main = main,
    xlab = "x (inverse total energy)",
    ylab = "y (cross-section)"
  )
  arrows(
    x,
    y - SD,
    x,
    y + SD,
    angle = 90,
    code = 3,
    length = 0.04,
    col = INK2,
    lwd = 1.5
  )
  points(x, y, pch = 16, col = INK, cex = 1.2)
}

# weighted-residual panel
resid_panel <- function(r, main, col, cx = 0.85, pcex = 1.5) {
  par(mar = c(4.5, 4.8, 3, 1), col.axis = INK2, col.lab = INK, fg = INK2)
  # x range padded on both sides so the end-point value labels are not clipped
  plot(
    x,
    r,
    type = "n",
    ylim = c(-3, 3),
    xlim = c(0.04, 0.365),
    main = main,
    panel.first = grid(col = GRID_C, lty = 1),
    xlab = "x (inverse total energy)",
    ylab = "Weighted residual (y - fitted) / SD"
  )
  abline(h = 0, col = INK2, lwd = 1.5)
  abline(h = c(-2, 2), col = INK2, lwd = 1, lty = 3)
  o <- order(x)
  lines(x[o], r[o], col = col, lwd = 1.5, lty = 2) # joins points left to right
  # value labels, placed above positive and below negative points, on a white
  # box so the dashed joining line does not run through the digits
  lab <- sprintf("%.2f", r)
  dy <- ifelse(r >= 0, 1, -1) * 2.0 * strheight("0", cex = cx)
  bw <- strwidth(lab, cex = cx) / 2 * 1.15
  bh <- strheight("0", cex = cx) / 2 * 1.5
  rect(x - bw, r + dy - bh, x + bw, r + dy + bh, col = "white", border = NA)
  text(x, r + dy, lab, cex = cx, col = INK)
  points(x, r, pch = 16, col = col, cex = pcex) # drawn last, on top of the boxes
}

## ============================================================================
## Slide: 1차식 적합: OLS와 WLS의 두 직선
## Figure fig-p06-physics-ols-wls.png
## ============================================================================
png(
  file.path(out_dir, "fig-p06-physics-ols-wls.png"),
  width = 1800,
  height = 1100,
  res = 230
)
data_panel("Straight-line fits to the physics data (bars = +/- 1 SD)")
lines(
  xg,
  predict(m_ols1, newdata = data.frame(x = xg)),
  col = COL_BLUE,
  lwd = 3
)
lines(
  xg,
  predict(m_wls1, newdata = data.frame(x = xg)),
  col = COL_ORANGE,
  lwd = 3,
  lty = 2
)
legend(
  "topleft",
  bty = "n",
  lwd = 3,
  lty = c(1, 2),
  col = c(COL_BLUE, COL_ORANGE),
  legend = c("OLS (equal weights)", "WLS (w = 1/SD^2)"),
  text.col = INK
)
dev.off()

## ============================================================================
## Slide: 1차식 적합: 추정 결과
## OLS vs WLS straight-line coefficients and SE (sigma^2 estimated), weighted
## R^2 of the WLS line, and sigma2_hat = S_W / (n - 2).
## ============================================================================
rec(
  "1차식 적합: 추정 결과",
  c(
    "OLS b0",
    "OLS SE(b0)",
    "OLS b1",
    "OLS SE(b1)",
    "WLS b0",
    "WLS SE(b0)",
    "WLS b1",
    "WLS SE(b1)",
    "WLS weighted R2",
    "WLS sigma2_hat = S_W/8"
  ),
  c(
    ols1$b[1],
    ols1$se_est[1],
    ols1$b[2],
    ols1$se_est[2],
    wls1$b[1],
    wls1$se_est[1],
    wls1$b[2],
    wls1$se_est[2],
    wls1$R2,
    wls1$s2
  )
)

## ============================================================================
## Slide: 가중 잔차: 측정의 SD로 나눈 잔차
## Raw and weighted residuals of points 1 and 10 on the WLS straight line,
## weighted leverage h_10 and the leverage-corrected value r_w / sqrt(1 - h).
## ============================================================================
cat(
  "\nsum of squared weighted residuals equals S_W:",
  isTRUE(all.equal(sum(wls1$rw^2), wls1$SW)),
  "\n"
)
rec(
  "가중 잔차: 측정의 SD로 나눈 잔차",
  c(
    "WLS1 e_1",
    "WLS1 e_10",
    "WLS1 r_w[1]",
    "WLS1 r_w[10]",
    "WLS1 weighted leverage h_10",
    "WLS1 r_w[10]/sqrt(1-h_10)"
  ),
  c(
    wls1$e[1],
    wls1$e[10],
    wls1$rw[1],
    wls1$rw[10],
    wls1$h[10],
    wls1$rw[10] / sqrt(1 - wls1$h[10])
  )
)

## ============================================================================
## Slide: 1차식의 가중 잔차: 양 끝은 양수, 가운데는 음수
## Figure fig-p06-physics-wresid-linear.png and the ten weighted residuals,
## listed from small x to large x as on the slide.
## ============================================================================
png(
  file.path(out_dir, "fig-p06-physics-wresid-linear.png"),
  width = 1800,
  height = 1100,
  res = 230
)
resid_panel(wls1$rw, "Weighted residuals of the WLS straight line", COL_ORANGE)
dev.off()

o <- order(x)
rec(
  "1차식의 가중 잔차: 양 끝은 양수, 가운데는 음수",
  sprintf("WLS1 r_w at x = %.3f", x[o]),
  wls1$rw[o]
)

## ============================================================================
## Slide: 적합결여 검정: 잔차의 크기와 SD의 비교
## X^2 = S_W ~ chi^2(n - p - 1) when SD is known, the model is right and the
## errors are independent normal.
## ============================================================================
p_lof1 <- pchisq(wls1$SW, wls1$df, lower.tail = FALSE)
p_lof2 <- pchisq(wls2$SW, wls2$df, lower.tail = FALSE)
rec(
  "적합결여 검정: 잔차의 크기와 SD의 비교",
  c(
    "line X2",
    "line df",
    "line X2/df",
    "line p",
    "quad X2",
    "quad df",
    "quad X2/df",
    "quad p",
    "chi2(8) 0.95 quantile (notes: 15.5)"
  ),
  c(
    wls1$SW,
    wls1$df,
    wls1$SW / wls1$df,
    p_lof1,
    wls2$SW,
    wls2$df,
    wls2$SW / wls2$df,
    p_lof2,
    qchisq(0.95, 8)
  )
)

## ============================================================================
## Slide: 2차식 적합: 계수에 대해서는 선형
## Figure fig-p06-physics-quadratic.png, the WLS quadratic coefficients (SE with
## sigma^2 estimated), weighted R^2, the VIF of x and x^2 before and after
## weighted centring, and the numbers quoted in the speaker notes.
## ============================================================================
png(
  file.path(out_dir, "fig-p06-physics-quadratic.png"),
  width = 1800,
  height = 1100,
  res = 230
)
data_panel("WLS straight line and quadratic (bars = +/- 1 SD)")
lines(
  xg,
  predict(m_wls1, newdata = data.frame(x = xg)),
  col = COL_ORANGE,
  lwd = 3,
  lty = 2
)
lines(
  xg,
  predict(m_wls2, newdata = data.frame(x = xg)),
  col = COL_AQUA,
  lwd = 3
)
legend(
  "topleft",
  bty = "n",
  lwd = 3,
  lty = c(2, 1),
  col = c(COL_ORANGE, COL_AQUA),
  legend = c("Straight line", "Quadratic"),
  text.col = INK
)
dev.off()

## VIF of x and x^2. Unweighted: 1/(1 - cor^2). Weighted: same with weighted
## centring, i.e. the R^2 of the WLS regression of x on x^2 (with intercept).
vif_u <- 1 / (1 - cor(x, x^2)^2)
r2w <- summary(lm(x ~ I(x^2), weights = w))$r.squared
vif_w <- 1 / (1 - r2w)
cat(sprintf(
  "\nVIF(x, x^2): unweighted %.1f  weighted %.1f  (cor = %.4f)\n",
  vif_u,
  vif_w,
  cor(x, x^2)
))
# a centred quadratic removes most of it: x and (x - xbar_w)^2
xc <- x - sum(w * x) / sum(w)
r2wc <- summary(lm(xc ~ I(xc^2), weights = w))$r.squared
m_c <- lm(y ~ xc + I(xc^2), weights = w)
print(round(summary(m_c)$coefficients, 3))

rec(
  "2차식 적합: 계수에 대해서는 선형",
  c(
    "quad b0",
    "quad SE(b0)",
    "quad b1",
    "quad SE(b1)",
    "quad b2",
    "quad SE(b2)",
    "quad weighted R2",
    "line weighted R2",
    "VIF x, x^2 (weighted)",
    "VIF after weighted centring",
    "centred quad: linear coefficient",
    "centred quad: SE of it",
    "SE(sigma2 = 1) / SE(sigma2 estimated) = 1/sqrt(sigma2_hat)",
    "points with |r_w| <= 1 on the quadratic (curve inside +/- 1 SD bar)"
  ),
  c(
    wls2$b[1],
    wls2$se_est[1],
    wls2$b[2],
    wls2$se_est[2],
    wls2$b[3],
    wls2$se_est[3],
    wls2$R2,
    wls1$R2,
    vif_w,
    1 / (1 - r2wc),
    coef(m_c)[2],
    summary(m_c)$coefficients[2, 2],
    1 / sqrt(wls2$s2),
    sum(abs(wls2$rw) <= 1)
  )
)

## ============================================================================
## Slide: 1차식과 2차식 비교: 2차항의 F 검정과 재진단
## Extra-sum-of-squares F with S_W in place of SSE (RM = line, FM = quadratic),
## and figure fig-p06-physics-wresid-compare.png.
## ============================================================================
Fq <- ((wls1$SW - wls2$SW) / 1) / (wls2$SW / wls2$df)
pFq <- pf(Fq, 1, wls2$df, lower.tail = FALSE)
chk(Fq, anova(m_wls1, m_wls2)$F[2])

# two panels shown about 820 px wide on the slide: a higher res keeps the
# tick and value labels legible at that size
png(
  file.path(out_dir, "fig-p06-physics-wresid-compare.png"),
  width = 2200,
  height = 1000,
  res = 270
)
par(mfrow = c(1, 2))
# smaller labels and points: at res 270 the default sizes made -0.77 and -1.37 collide
resid_panel(wls1$rw, "(a) Straight line", COL_ORANGE, cx = 0.7, pcex = 1.2)
resid_panel(wls2$rw, "(b) Quadratic", COL_AQUA, cx = 0.7, pcex = 1.2)
dev.off()

cat("\nweighted residuals, quadratic:", sprintf("%.2f", wls2$rw), "\n")
rec(
  "1차식과 2차식 비교: 2차항의 F 검정과 재진단",
  c(
    "S_W(line) - S_W(quad)",
    "S_W(quad)/7",
    "F",
    "p of F(1,7)",
    "t^2 of quad b2",
    "max |r_w| quadratic"
  ),
  c(
    wls1$SW - wls2$SW,
    wls2$SW / wls2$df,
    Fq,
    pFq,
    (wls2$b[3] / wls2$se_est[3])^2,
    max(abs(wls2$rw))
  )
)

## ============================================================================
## Slide: 검교정 곡선을 정하는 절차
## Only data-derived number: the calibrated range of x.
## ============================================================================
rec("검교정 곡선을 정하는 절차", c("min x", "max x"), range(x))

## ============================================================================
## Slide with no data-derived result (skipped): 역추정: 새 측정값에서 x 구하기
## ============================================================================

## ============================================================================
## Slide: 역추정: 2차 검교정 곡선의 수치 예
## f(x; b) = b0 + b1 x + b2 x^2. Given a new reading y0 with standard deviation
## SD0, x0_hat solves f(x0_hat; b_hat) = y0 (root inside the calibrated range).
## Implicit-function derivatives:
##   d x0 / d y0 = 1 / f'(x0),        f'(x0) = b1 + 2 b2 x0
##   d x0 / d b  = -(1, x0, x0^2) / f'(x0)
## Delta method, y0 independent of b_hat:
##   Var(x0_hat) ~ { Var(y0) + g' Var(b_hat) g } / f'(x0)^2,  g = (1, x0, x0^2)
## With SD known (sigma^2 = 1): Var(y0) = SD0^2, Var(b_hat) = (X'WX)^{-1}.
## ============================================================================
b <- wls2$b
y0 <- 250
SD0 <- 7 # SD0 assumed equal to the SD recorded at x = 0.207 (y = 253)
x0_of <- function(b, y0) {
  r <- polyroot(c(b[1] - y0, b[2], b[3]))
  r <- Re(r[abs(Im(r)) < 1e-9])
  r[r > 0 & r < 0.5] # root inside the calibrated range
}
x0 <- x0_of(b, y0)
fp <- b[2] + 2 * b[3] * x0
g <- c(1, x0, x0^2)
v_new <- SD0^2 / fp^2
v_curve <- drop(t(g) %*% wls2$A %*% g) / fp^2
se_x0 <- sqrt(v_new + v_curve)
# linear-curve version for reference
b1 <- wls1$b
x0_lin <- (y0 - b1[1]) / b1[2]

# check 1: numerical gradient of x0_hat with respect to (b, y0)
eps <- 1e-6
num_grad <- sapply(1:4, function(j) {
  th <- c(b, y0)
  thp <- th
  thm <- th
  thp[j] <- th[j] + eps
  thm[j] <- th[j] - eps
  (x0_of(thp[1:3], thp[4]) - x0_of(thm[1:3], thm[4])) / (2 * eps)
})
ana_grad <- c(-g / fp, 1 / fp)
cat("\ngradient analytic :", signif(ana_grad, 6), "\n")
cat("gradient numerical:", signif(num_grad, 6), "\n")
stopifnot(max(abs(num_grad - ana_grad) / abs(ana_grad)) < 1e-5)

# check 2: Monte Carlo with SD known. Truth = fitted quadratic; regenerate the
# ten calibration points and the new reading, refit, invert.
set.seed(20261126)
B <- 20000
true_y0 <- y0 # the new item's true response
sim_x0 <- replicate(B, {
  ys <- drop(X2 %*% b) + rnorm(n, 0, SD)
  bs <- drop(solve(t(X2) %*% W %*% X2, t(X2) %*% W %*% ys))
  y0s <- true_y0 + rnorm(1, 0, SD0)
  r <- x0_of(bs, y0s)
  if (length(r) == 1) r else NA
})
cat(sprintf(
  "Monte Carlo (B = %d): mean x0_hat = %.5f, NA = %d\n",
  B,
  mean(sim_x0, na.rm = TRUE),
  sum(is.na(sim_x0))
))

rec(
  "역추정: 2차 검교정 곡선의 수치 예",
  c(
    "y0 (input)",
    "SD0 (input)",
    "SD recorded at x = 0.207",
    "quad b0 (in the root equation)",
    "quad b1",
    "quad b2",
    "x0_hat",
    "f'(x0_hat)",
    "new-reading part SD0/f'",
    "curve part sqrt(g'(X'WX)^-1 g)/f'",
    "SE(x0_hat) delta method",
    "SD of x0_hat over 20000 simulations (seed 20261126)",
    "share of variance from the new reading (%)",
    "SE(x0_hat) if sigma^2 estimated",
    "quad sigma2_hat",
    "x0_hat from the straight line",
    "x0_hat(quad) - x0_hat(line)"
  ),
  c(
    y0,
    SD0,
    SD[x == 0.207],
    b[1],
    b[2],
    b[3],
    x0,
    fp,
    sqrt(v_new),
    sqrt(v_curve),
    se_x0,
    sd(sim_x0, na.rm = TRUE),
    100 * v_new / (v_new + v_curve),
    sqrt(wls2$s2) * se_x0,
    wls2$s2,
    x0_lin,
    x0 - x0_lin
  )
)

## ============================================================================
## Slides 효율 교정 예제 (from make-ch06-efficiency-figures.R), in deck order:
##   상대불확도가 기록된 자료 -> 다항식 차수의 선택 -> OLS와 WLS의 두 곡선 ->
##   자유도보다 작은 $X^2$ -> 상관된 교정점과 GLS (skipped) -> 공분산행렬
##   $\boldsymbol\Sigma$ 의 원소 (skipped) -> GLS 정의 (skipped) ->
##   GLS와 상관을 무시한 WLS -> 공통 성분 $u_A$ 의 가정
## Data: the 15 152Eu calibration points of slide 9 of Lepy, M.-C. (2018),
## "Fitting in gamma-ray spectrometry", ICRM Gamma-Ray Spectrometry Working
## Group course material, LNE-LNHB (energy E in keV, full-energy-peak
## efficiency, relative standard uncertainty u in %, and the source's own
## degree-4 log-log fitted values (1) without and (2) with weighting). The
## document has no licence statement, so the values live in this script only.
## Model: ln eff_i = sum_{k=0}^{K} b_k (ln E_i)^k + e_i, weight w_i = 1/u_i^2
## (delta method: Var(ln eff) ~ Var(eff)/eff^2 = u^2). The source does not say
## which weight it used; w = 1/u^2 is checked here by reproducing its column (2).
## The block runs inside local() so that its short names (E, u, w, y, n, ...)
## do not overwrite the physics objects above; rec() still writes to the
## global table through <<-.
## ============================================================================
local({
  ## ---- data and fits ---------------------------------------------------------
  E <- c(
    121.8,
    244.7,
    344.3,
    411.3,
    444,
    564.5,
    688.6,
    778.9,
    867.4,
    964.1,
    1086.5,
    1112.1,
    1212.9,
    1299.8,
    1408
  )
  eff <- c(
    8.93e-3,
    4.64e-3,
    2.95e-3,
    2.35e-3,
    2.15e-3,
    1.41e-3,
    1.26e-3,
    1.10e-3,
    9.80e-4,
    8.70e-4,
    7.70e-4,
    7.50e-4,
    6.80e-4,
    6.40e-4,
    5.90e-4
  )
  u_pct <- c(
    1.5,
    1.8,
    1.5,
    3.6,
    2.7,
    12.3,
    7.8,
    1.5,
    2.7,
    1.5,
    1.8,
    1.8,
    5.4,
    5.1,
    1.5
  )
  src_unw <- c(
    8.92e-3,
    4.69e-3,
    2.93e-3,
    2.30e-3,
    2.08e-3,
    1.54e-3,
    1.23e-3,
    1.08e-3,
    9.70e-4,
    8.70e-4,
    7.70e-4,
    7.50e-4,
    6.90e-4,
    6.40e-4,
    5.90e-4
  ) # column (1)
  src_w <- c(
    8.93e-3,
    4.62e-3,
    2.96e-3,
    2.35e-3,
    2.13e-3,
    1.58e-3,
    1.25e-3,
    1.09e-3,
    9.70e-4,
    8.70e-4,
    7.70e-4,
    7.50e-4,
    6.90e-4,
    6.40e-4,
    5.90e-4
  ) # column (2)
  n <- length(E)
  u <- u_pct / 100 # relative standard uncertainty as a fraction
  w <- 1 / u^2 # precision weight on the log scale
  y <- log(eff)
  lx <- log(E)
  # ln E is centred before taking powers (well-conditioned degree-5 design);
  # centring changes the coefficients but not the fitted curve
  lx0 <- mean(lx)
  xc <- lx - lx0

  fit_deg <- function(K, ww) lm(y ~ poly(xc, K, raw = TRUE), weights = ww)
  ols4 <- fit_deg(4, rep(1, n))
  wls <- lapply(1:5, fit_deg, ww = w) # wls[[K]] = WLS polynomial of degree K
  wls4 <- wls[[4]]
  wls3 <- wls[[3]]
  rw <- function(m) (y - fitted(m)) / u # weighted residual (ln eff - fitted) / u

  f_ols <- exp(fitted(ols4))
  f_wls <- exp(fitted(wls4))
  match5 <- function(f, src) round(f, 5) == round(src, 5) # source records 5 decimals
  g <- seq(min(xc), max(xc), length.out = 2000) # calibrated range only
  p_ols <- predict(ols4, data.frame(xc = g))
  p_wls <- predict(wls4, data.frame(xc = g))

  ## ---- figure helpers shared by the residual figures and the OLS/WLS figure ----
  x_ticks <- c(120, 200, 300, 500, 800, 1400)
  resid_panel <- function(r, main, col, pcex = 1.4) {
    par(mar = c(4.5, 4.8, 3, 1), col.axis = INK2, col.lab = INK, fg = INK2)
    plot(
      E,
      r,
      log = "x",
      type = "n",
      xaxt = "n",
      ylim = c(-3, 3),
      main = main,
      xlab = "Energy (keV)",
      ylab = "Weighted residual"
    )
    axis(1, at = x_ticks, labels = x_ticks)
    abline(v = x_ticks, h = -3:3, col = GRID_C)
    abline(h = 0, col = INK2, lwd = 1.5)
    abline(h = c(-2, 2), col = INK2, lwd = 1, lty = 3)
    lines(E, r, col = col, lwd = 1.5, lty = 2)
    points(E, r, pch = 16, col = col, cex = pcex)
  }

  ## ==========================================================================
  ## Slide: 효율 교정 예제: 상대불확도가 기록된 자료
  ## Data table (typed above) and the spread of u and of the weights.
  ## ==========================================================================
  print(data.frame(E, eff_x1000 = eff * 1000, u_pct))
  rec(
    "효율 교정 예제: 상대불확도가 기록된 자료",
    c(
      "n",
      "min u (%)",
      "max u (%)",
      "u ratio max/min (8.2)",
      "weight ratio max/min (67)"
    ),
    c(n, min(u_pct), max(u_pct), max(u) / min(u), max(w) / min(w))
  )

  ## ==========================================================================
  ## Slide: 효율 교정 예제: 다항식 차수의 선택
  ## X2, df and lack-of-fit p for degrees 1-5 (u taken as known); extra-sum-of-
  ## squares F for the degree-4 and degree-5 terms with the larger model as the
  ## full model, F = (X2_{K-1} - X2_K) / (X2_K / df_K); cubic weighted residuals;
  ## figure fig-e06-wresid-compare.png.
  ## ==========================================================================
  X2K <- sapply(wls, function(m) sum(rw(m)^2))
  dfK <- n - (1:5) - 1
  FK <- c(NA, (head(X2K, -1) - X2K[-1]) / (X2K[-1] / dfK[-1]))
  for (K in 2:5) {
    stopifnot(isTRUE(all.equal(FK[K], anova(wls[[K - 1]], wls[[K]])$F[2])))
  }
  p3 <- predict(wls3, data.frame(xc = g))
  k3 <- which.max(abs(p3 - p_wls))
  cat("\nweighted residuals (cubic):", sprintf("%.2f", rw(wls3)), "\n")
  rec(
    "효율 교정 예제: 다항식 차수의 선택",
    c(
      sprintf("degree %d: X2", 1:5),
      sprintf("degree %d: df", 1:5),
      sprintf("degree %d: lack-of-fit p", 1:5),
      "F for the degree-4 term",
      "p of that F(1, 10)",
      "F for the degree-5 term",
      "p of that F(1, 9)",
      "notes: max |cubic/quartic - 1| (%)",
      "notes: energy of that maximum (keV)"
    ),
    c(
      X2K,
      dfK,
      pchisq(X2K, dfK, lower.tail = FALSE),
      FK[4],
      pf(FK[4], 1, dfK[4], lower.tail = FALSE),
      FK[5],
      pf(FK[5], 1, dfK[5], lower.tail = FALSE),
      100 * abs(exp(p3[k3] - p_wls[k3]) - 1),
      exp(g[k3] + lx0)
    )
  )
  png(
    file.path(out_dir, "fig-e06-wresid-compare.png"),
    width = 2200,
    height = 1000,
    res = 270
  )
  par(mfrow = c(1, 2))
  resid_panel(rw(wls3), "(a) Cubic", INK2, pcex = 1.2)
  resid_panel(rw(wls4), "(b) Quartic", COL_ORANGE, pcex = 1.2)
  dev.off()

  ## ==========================================================================
  ## Slide: 효율 교정 예제: OLS와 WLS의 두 곡선
  ## Figure fig-e06-efficiency-ols-wls.png, agreement with the source columns
  ## at five decimals, and the OLS/WLS differences quoted on the slide. The
  ## Monte Carlo below (seed 20261130) draws unrounded inputs inside the
  ## table's rounding intervals; its match share is quoted in the notes of this
  ## slide and its X2 range on the next slide.
  ## ==========================================================================
  set.seed(20261130)
  round_mc <- replicate(5000, {
    e2 <- eff + runif(n, -5e-6, 5e-6)
    u2 <- u + runif(n, -5e-4, 5e-4)
    m <- lm(log(e2) ~ poly(xc, 4, raw = TRUE), weights = 1 / u2^2)
    c(sum(weighted.residuals(m)^2), sum(match5(exp(fitted(m)), src_w)))
  })
  at <- function(e) which(E == e)
  k <- which.max(abs(p_wls - p_ols))
  rec(
    "효율 교정 예제: OLS와 WLS의 두 곡선",
    c(
      "unweighted fit: points equal to source (1) at 5 decimals",
      "weighted fit: points equal to source (2) at 5 decimals",
      "max |recomputed/source (1) - 1| (%)",
      "max |recomputed/source (2) - 1| (%)",
      "WLS/OLS - 1 at 564.5 keV (%)",
      "WLS/OLS - 1 at 444 keV (%)",
      "WLS/OLS - 1 at 411.3 keV (%)",
      "WLS/OLS - 1 at 688.6 keV (%)",
      "observed/WLS - 1 at 564.5 keV (%)",
      "weight of the 564.5 keV point / weight of a u = 1.5% point",
      "notes: max |WLS/OLS - 1| over the range (%)",
      "notes: energy of that maximum (keV)",
      "notes: share of rounding draws matching all 15 of column (2)"
    ),
    c(
      sum(match5(f_ols, src_unw)),
      sum(match5(f_wls, src_w)),
      100 * max(abs(f_ols / src_unw - 1)),
      100 * max(abs(f_wls / src_w - 1)),
      100 * (f_wls / f_ols - 1)[c(at(564.5), at(444), at(411.3), at(688.6))],
      100 * (eff / f_wls - 1)[at(564.5)],
      (1.5 / 12.3)^2,
      100 * abs(exp(p_wls[k] - p_ols[k]) - 1),
      exp(g[k] + lx0),
      mean(round_mc[2, ] == n)
    )
  )

  Eg <- exp(g + lx0)
  png(
    file.path(out_dir, "fig-e06-efficiency-ols-wls.png"),
    width = 2200,
    height = 980,
    res = 230
  )
  par(
    mfrow = c(1, 2),
    mar = c(4.5, 4.8, 3, 1),
    col.axis = INK2,
    col.lab = INK,
    fg = INK2
  )
  plot(
    E,
    eff,
    log = "xy",
    type = "n",
    xaxt = "n",
    yaxt = "n",
    ylim = range(eff * (1 - u), eff * (1 + u)),
    main = "(a) Log-log view (bars = +/- u)",
    xlab = "Energy (keV)",
    ylab = expression(
      "Full-energy-peak efficiency" ~ (10^{
        -3
      })
    )
  )
  axis(1, at = x_ticks, labels = x_ticks)
  y_ticks <- c(5e-4, 1e-3, 2e-3, 5e-3, 1e-2)
  axis(2, at = y_ticks, labels = y_ticks * 1000, las = 1)
  abline(v = x_ticks, h = y_ticks, col = GRID_C)
  arrows(
    E,
    eff * (1 - u),
    E,
    eff * (1 + u),
    angle = 90,
    code = 3,
    length = 0.03,
    col = INK2,
    lwd = 1.5
  )
  lines(Eg, exp(p_ols), col = COL_BLUE, lwd = 3)
  lines(Eg, exp(p_wls), col = COL_ORANGE, lwd = 3, lty = 2)
  points(E, eff, pch = 16, col = INK, cex = 1.0)
  legend(
    "topright",
    bty = "n",
    lwd = 3,
    lty = c(1, 2),
    col = c(COL_BLUE, COL_ORANGE),
    legend = c("OLS (equal weights)", expression(WLS ~ (w == 1 / u^2))),
    text.col = INK
  )
  dev_pt <- 100 * (eff / f_wls - 1)
  lo <- 100 * (eff * (1 - u) / f_wls - 1)
  hi <- 100 * (eff * (1 + u) / f_wls - 1)
  plot(
    E,
    dev_pt,
    log = "x",
    type = "n",
    xaxt = "n",
    ylim = range(lo, hi, 4),
    main = "(b) Deviation from the WLS curve",
    xlab = "Energy (keV)",
    ylab = "Deviation from WLS curve (%)"
  )
  axis(1, at = x_ticks, labels = x_ticks)
  abline(v = x_ticks, h = seq(-20, 10, 5), col = GRID_C)
  abline(h = 0, col = COL_ORANGE, lwd = 3, lty = 2)
  lines(Eg, 100 * (exp(p_ols - p_wls) - 1), col = COL_BLUE, lwd = 3)
  arrows(
    E,
    lo,
    E,
    hi,
    angle = 90,
    code = 3,
    length = 0.03,
    col = INK2,
    lwd = 1.5
  )
  points(E, dev_pt, pch = 16, col = INK, cex = 1.0)
  i6 <- which(E == 564.5)
  text(
    E[i6] / 1.04,
    dev_pt[i6],
    "564.5 keV, u = 12.3%",
    pos = 2,
    cex = 0.8,
    col = INK
  )
  dev.off()

  ## ==========================================================================
  ## Slide: 효율 교정 예제: 자유도보다 작은 $X^2$
  ## X2 = sum of squared weighted residuals of the WLS quartic, df = 15 - 5;
  ## lower-tail probability, sigma2_hat = X2/df, and the X2 range over the
  ## rounding draws. Figure fig-e06-wresid-quartic.png.
  ## ==========================================================================
  X2 <- sum(rw(wls4)^2)
  df4 <- n - 5
  rec(
    "효율 교정 예제: 자유도보다 작은 $X^2$",
    c(
      "X2 (quartic)",
      "df",
      "max |r_w|",
      "P(chi2(10) <= X2)",
      "sigma2_hat = X2/df",
      "sigma_hat (0.379)",
      "rounding MC: min X2",
      "rounding MC: max X2",
      "notes: upper-tail p of X2"
    ),
    c(
      X2,
      df4,
      max(abs(rw(wls4))),
      pchisq(X2, df4),
      X2 / df4,
      sqrt(X2 / df4),
      min(round_mc[1, ]),
      max(round_mc[1, ]),
      pchisq(X2, df4, lower.tail = FALSE)
    )
  )
  png(
    file.path(out_dir, "fig-e06-wresid-quartic.png"),
    width = 1800,
    height = 1100,
    res = 230
  )
  resid_panel(rw(wls4), "Weighted residuals of the WLS quartic", COL_ORANGE)
  dev.off()

  ## ==========================================================================
  ## Slide with no data-derived result (skipped): 효율 교정 예제: 상관된 교정점과 GLS
  ## (covariance structure Sigma = D + u_A^2 J quoted from the source, slide 21)
  ## Slide with no fitted result (skipped): 효율 교정 예제: 공분산행렬 $\boldsymbol\Sigma$ 의 원소
  ## (3-point example: squares of the table's u = 1.5, 1.8, 12.3 % with the
  ## assumed u_A = 1.0 %, i.e. hand arithmetic, not recorded in the table; it is
  ## printed by code/agent/2026-12-01/walkthrough-ch06-efficiency-calibration.R)
  ## Slide with no data-derived result (skipped): 일반화최소제곱(GLS): 정의와 WLS와의 관계
  ## ==========================================================================

  ## ==========================================================================
  ## Slide: 효율 교정 예제: GLS와 상관을 무시한 WLS
  ## Efficiency read at 661.7 keV and its relative standard uncertainty with
  ## sigma^2 = 1: WLS (w = 1/u^2, points independent) and GLS with
  ## Sigma = D + u_A^2 J, D = diag(u^2 - u_A^2), u_A = 1.0 % (an ASSUMED value;
  ## the source does not give the split of u_i). GLS is computed two ways
  ## (matrix formula; Cholesky transform + lm) and checked against the
  ## single-source identity GLS = WLS(D), Var_GLS = Var_WLS(D) + u_A^2 e1 e1'.
  ## The notes also quote sigma2_hat-based WLS uncertainty, the D part of the
  ## GLS variance, the true (sandwich) uncertainty of the WLS reading under
  ## Sigma, and the largest shift of the GLS curve from the WLS curve.
  ## (From code/agent/2026-11-30/make-ch06-efficiency-figures.R.)
  ## ==========================================================================
  Xm <- model.matrix(wls4)
  E0 <- 661.7
  x0 <- c(1, (log(E0) - lx0)^(1:4))
  Gm <- cbind(1, g, g^2, g^3, g^4)
  se_grid <- function(V) sqrt(rowSums((Gm %*% V) * Gm))
  V_wls <- solve(t(Xm) %*% (Xm / u^2))
  b_wls <- solve(t(Xm) %*% (Xm / u^2), t(Xm) %*% (y / u^2))
  se_wls <- se_grid(V_wls)
  A_wls <- (Xm / u^2) %*% V_wls
  pr <- predict(wls4, data.frame(xc = log(E0) - lx0), se.fit = TRUE)
  sig <- summary(wls4)$sigma
  stopifnot(abs(pr$se.fit / sig - sqrt(c(t(x0) %*% V_wls %*% x0))) < 1e-12)
  uA_set <- c(0.005, 0.01, 0.013)
  gls_tab <- NULL
  se_gls <- list()
  for (uA in uA_set) {
    Dv <- u^2 - uA^2
    stopifnot(all(Dv > 0)) # u_A < min u_i
    Sg <- diag(Dv) + uA^2 # Sigma = D + u_A^2 J
    Si <- solve(Sg)
    V_g <- solve(t(Xm) %*% Si %*% Xm) # path 1: matrix formula
    b_g <- V_g %*% t(Xm) %*% Si %*% y
    R <- chol(Sg) # path 2: Cholesky transform + lm
    ys <- backsolve(R, y, transpose = TRUE)
    Xs <- backsolve(R, Xm, transpose = TRUE)
    m2 <- lm(ys ~ Xs - 1)
    V_D <- solve(t(Xm) %*% (Xm / Dv))
    b_D <- V_D %*% t(Xm) %*% (y / Dv)
    e_g <- y - Xm %*% b_g
    stopifnot(
      max(abs(b_g - coef(m2))) < 1e-10,
      max(abs(V_g - summary(m2)$cov.unscaled)) < 1e-12,
      max(abs(b_g - b_D)) < 1e-10,
      max(abs(V_g - V_D - diag(c(uA^2, rep(0, 4))))) < 1e-12,
      abs(c(t(e_g) %*% Si %*% e_g) - sum(e_g^2 / Dv)) < 1e-10
    )
    se_gls[[as.character(uA)]] <- se_grid(V_g)
    dcurve <- 100 * (exp(Gm %*% (b_g - b_wls)) - 1)
    kk <- which.max(abs(dcurve))
    low <- exp(g + lx0)[se_gls[[as.character(uA)]] < se_wls]
    gls_tab <- rbind(
      gls_tab,
      data.frame(
        uA = uA,
        eff = exp(sum(x0 * b_g)),
        rse = 100 * sqrt(c(t(x0) %*% V_g %*% x0)),
        rse_D = 100 * sqrt(c(t(x0) %*% V_D %*% x0)),
        rse_sand = 100 * sqrt(c(t(A_wls %*% x0) %*% Sg %*% (A_wls %*% x0))),
        shift = abs(dcurve[kk]),
        shift_E = exp(g[kk] + lx0),
        X2 = sum(e_g^2 / Dv),
        low_from = min(low),
        low_to = max(low)
      )
    )
  }
  cat(
    "\nGLS checks passed: matrix formula = Cholesky + lm, GLS = WLS(D),",
    "Var_GLS = Var_WLS(D) + u_A^2 e1 e1', X2_GLS = sum e^2/(u^2 - u_A^2)\n"
  )
  b1 <- gls_tab[gls_tab$uA == 0.01, ]
  rec(
    "효율 교정 예제: GLS와 상관을 무시한 WLS",
    c(
      "WLS: eff_hat at 661.7 keV",
      "WLS: relative SE (%) with sigma^2 = 1",
      "GLS (u_A = 1%): eff_hat at 661.7 keV",
      "GLS (u_A = 1%): relative SE (%)",
      "GLS (u_A = 1%): max |GLS/WLS curve - 1| (%)",
      "notes: energy of that maximum (keV)",
      "notes: WLS relative SE (%) with sigma2_hat",
      "notes: sigma2_hat",
      "notes: D part of the GLS relative SE (%)",
      "notes: sandwich relative SE (%) of the WLS reading under Sigma"
    ),
    c(
      exp(pr$fit),
      100 * pr$se.fit / sig,
      b1$eff,
      b1$rse,
      b1$shift,
      b1$shift_E,
      100 * pr$se.fit,
      sig^2,
      b1$rse_D,
      b1$rse_sand
    )
  )

  ## ==========================================================================
  ## Slide: 효율 교정 예제: 공통 성분 $u_A$ 의 가정
  ## Table for u_A = 0 (WLS), 0.5, 1.0, 1.3 %: relative SE at 661.7 keV, largest
  ## shift of the GLS curve from the WLS curve, X2 of the GLS fit (df = 10);
  ## energy range where the GLS uncertainty is below the WLS one; u_A at which
  ## X2_GLS reaches the chi2(10) lower 5 % point and df = 10.
  ## Figure fig-e06-gls-uncertainty.png. The 24-point numbers 0.337 % and
  ## 0.536 % are quoted from the source (slides 17 and 22), not recomputed.
  ## ==========================================================================
  X2_of <- function(uA) {
    Dv <- u^2 - uA^2
    b <- solve(t(Xm) %*% (Xm / Dv), t(Xm) %*% (y / Dv))
    sum((y - Xm %*% b)^2 / Dv)
  }
  df4 <- n - 5
  # energies where the uncertainty does not rise steadily with u_A = 0, 0.5, 1.0, 1.3 %
  not_rising <- apply(cbind(se_wls, do.call(cbind, se_gls)), 1, function(s) {
    any(diff(s) <= 0)
  })
  rec(
    "효율 교정 예제: 공통 성분 $u_A$ 의 가정",
    c(
      sprintf("u_A = %.1f%%: relative SE at 661.7 keV (%%)", 100 * gls_tab$uA),
      sprintf("u_A = %.1f%%: max curve shift (%%)", 100 * gls_tab$uA),
      "u_A = 0 (WLS): X2",
      sprintf("u_A = %.1f%%: X2_GLS", 100 * gls_tab$uA),
      "u_A limit: min u (%)",
      "uncertainty not rising with u_A: from (keV)",
      "uncertainty not rising with u_A: to (keV)",
      sprintf(
        "notes: u_A = %.1f%%: GLS below WLS from (keV)",
        100 * gls_tab$uA
      ),
      sprintf("notes: u_A = %.1f%%: GLS below WLS to (keV)", 100 * gls_tab$uA),
      "notes: u_A (%) where X2_GLS = chi2(10) lower 5% point",
      "notes: u_A (%) where X2_GLS = 10"
    ),
    c(
      gls_tab$rse,
      gls_tab$shift,
      X2_of(0),
      gls_tab$X2,
      min(u_pct),
      min(Eg[not_rising]),
      max(Eg[not_rising]),
      gls_tab$low_from,
      gls_tab$low_to,
      100 *
        uniroot(
          function(a) X2_of(a) - qchisq(0.05, df4),
          c(0.013, 0.01499),
          tol = 1e-12
        )$root,
      100 *
        uniroot(
          function(a) X2_of(a) - df4,
          c(0.013, 0.0149999),
          tol = 1e-12
        )$root
    )
  )

  png(
    file.path(out_dir, "fig-e06-gls-uncertainty.png"),
    width = 2000,
    height = 1000,
    res = 230
  )
  par(mar = c(4.5, 4.8, 3, 1), col.axis = INK2, col.lab = INK, fg = INK2)
  y_max <- 100 * max(se_wls, unlist(se_gls))
  plot(
    Eg,
    100 * se_wls,
    log = "x",
    type = "n",
    xaxt = "n",
    ylim = c(0.5, y_max * 1.05),
    main = "Uncertainty of the efficiency read off the curve",
    xlab = "Energy (keV)",
    ylab = "Relative standard uncertainty (%)"
  )
  axis(1, at = x_ticks, labels = x_ticks)
  abline(v = x_ticks, h = seq(0.5, 3, 0.5), col = GRID_C)
  abline(v = E0, col = INK2, lty = 3)
  text(E0, 0.62, "661.7 keV", pos = 4, cex = 0.8, col = INK)
  rug(E, col = INK, lwd = 1.5, ticksize = 0.03)
  gls_lty <- c(3, 1, 4)
  for (j in seq_along(uA_set)) {
    lines(Eg, 100 * se_gls[[j]], col = COL_AQUA, lwd = 3, lty = gls_lty[j])
  }
  lines(Eg, 100 * se_wls, col = COL_ORANGE, lwd = 3, lty = 2)
  legend(
    "topright",
    bty = "n",
    lwd = 3,
    lty = c(2, gls_lty),
    col = c(COL_ORANGE, rep(COL_AQUA, 3)),
    text.col = INK,
    cex = 0.85,
    legend = c(
      expression("WLS, points independent"),
      sapply(100 * uA_set, function(a) {
        as.expression(bquote("GLS, " * u[A] == .(sprintf("%.1f%%", a))))
      })
    )
  )
  dev.off()
})

## ============================================================================
## Slides with no data-derived result (skipped): 이 장의 정리 / 참고문헌
## ============================================================================

write.csv(
  num,
  file.path(out_dir, "tab-ch06-numbers.csv"),
  row.names = FALSE,
  fileEncoding = "UTF-8"
)
cat(
  "\nwrote",
  file.path(out_dir, "tab-ch06-numbers.csv"),
  "with",
  nrow(num),
  "rows\n"
)
cat("figures written to", out_dir, "\n")
