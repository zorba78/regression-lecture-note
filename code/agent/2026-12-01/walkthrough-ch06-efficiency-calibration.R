# Date        : 2026-12-01
# Description : Line-by-line walkthrough of the chapter 6 gamma-ray efficiency
#               calibration example (152Eu, 15 points), written to be run from
#               top to bottom next to the slides. Each section is headed by the
#               exact slide title, in the deck order of
#               quarto/agent/2026-08-26/06-weighted-regression.qmd, and prints
#               the numbers of that slide's body and tables in the order they
#               appear on the slide. Numbers that appear only in the speaker
#               notes are left out. No figure is drawn and no file is written;
#               the full reproduction (figures, rounding Monte Carlo, notes
#               numbers) is code/agent/2026-11-26/reproduce-ch06-weighted-regression.R.
#               Every section ends with stopifnot() against the rounded values
#               printed on the slide, so a silent mismatch stops the script.
#
#               Three places where the script looks different from the slides:
#                 (a) ln E is centred before taking powers, so the coefficients
#                     differ from the slide's beta_k; the fitted curve is the same.
#                 (b) lm(weights = w) estimates sigma^2 and multiplies the
#                     standard errors by it. The slides take the recorded u as
#                     known (sigma^2 = 1), so those standard errors are computed
#                     directly from (X'WX)^{-1} (or (X' Sigma^{-1} X)^{-1}).
#                 (c) The weighted residual is (ln eta - fitted) / u.
#
#               Data  : docs/data/efficiency-calibration.csv (E_keV, efficiency,
#                       u_percent) = slide 9 of Lepy, M.-C. (2018), Fitting in
#                       gamma-ray spectrometry, ICRM GSWG course material,
#                       LNE-LNHB. The source's two fitted columns are not in the
#                       CSV and are typed below (src_unw, src_w).
#               Run   : from the project root,
#                       Rscript code/agent/2026-12-01/walkthrough-ch06-efficiency-calibration.R
# File        : walkthrough-ch06-efficiency-calibration.R

## ============================================================================
## Slide: 효율 교정 예제: 상대불확도가 기록된 자료
## Model ln eta_i = sum_{k=0}^{K} beta_k (ln E_i)^k + e_i, Var(e_i) = sigma^2 u_i^2,
## weight w_i = 1/u_i^2 (delta method: Var(ln eta) ~ Var(eta)/eta^2 = u^2).
## The degree K is not fixed yet; it is chosen on the next slide.
## ============================================================================
d <- read.csv("docs/data/efficiency-calibration.csv")
E <- d$E_keV # energy (keV)
eff <- d$efficiency # full-energy-peak efficiency eta
u_pct <- d$u_percent # relative standard uncertainty of eta (%)
n <- nrow(d)
u <- u_pct / 100 # relative standard uncertainty as a fraction
w <- 1 / u^2 # precision weight on the log scale
y <- log(eff) # response: ln eta

print(data.frame(E_keV = E, eta_x1e3 = eff * 1000, u_pct = u_pct))
cat("n =", n, "\n")
cat("u: min", min(u_pct), "%, max", max(u_pct), "%\n")
cat("u ratio 12.3/1.5 =", sprintf("%.2f", max(u) / min(u)), "\n")
cat("weight ratio 8.20^2 =", round(max(w) / min(w), 1), "\n")
stopifnot(
  n == 15,
  min(u_pct) == 1.5,
  max(u_pct) == 12.3,
  all.equal(round(max(u) / min(u), 2), 8.20),
  all.equal(round(max(w) / min(w), 1), 67.2)
)

## ============================================================================
## Slide: 효율 교정 예제: 다항식 차수의 선택
## WLS polynomials in ln E of degree K = 1, ..., 5 with the recorded u taken as
## known. Lack-of-fit X^2 = sum of squared weighted residuals, df = 15 - K - 1.
## Extra-sum-of-squares F = (X^2_{K-1} - X^2_K) / (X^2_K / df_K); it does not
## change when every u_i is multiplied by the same constant.
## ============================================================================
# (a) centre ln E before taking powers: only the coefficients change
lx0 <- mean(log(E))
xc <- log(E) - lx0
wls <- lapply(1:5, function(K) lm(y ~ poly(xc, K, raw = TRUE), weights = w))
# (c) weighted residual (ln eta - fitted) / u, i.e. sqrt(w) * raw residual
rw <- function(m) (y - fitted(m)) / u

X2K <- sapply(wls, function(m) sum(rw(m)^2))
dfK <- n - (1:5) - 1
pK <- pchisq(X2K, dfK, lower.tail = FALSE) # lack-of-fit p (upper tail)
print(data.frame(
  degree = 1:5,
  X2 = signif(X2K, 3),
  df = dfK,
  p_lack_of_fit = signif(pK, 3)
))
cat("degrees 4 and 5: X2 =", signif(X2K[4:5], 3), "vs df =", dfK[4:5], "\n")

# Cubic weighted residuals: signs grouped by energy; the quartic has no such run
print(data.frame(
  E_keV = E,
  rw_cubic = round(rw(wls[[3]]), 2),
  rw_quartic = round(rw(wls[[4]]), 2)
))
neg <- E >= 344.3 & E <= 688.6 # five points
pos <- E >= 778.9 & E <= 1112.1 # five points

F4 <- (X2K[3] - X2K[4]) / (X2K[4] / dfK[4]) # degree-4 term
F5 <- (X2K[4] - X2K[5]) / (X2K[5] / dfK[5]) # degree-5 term
pF4 <- pf(F4, 1, dfK[4], lower.tail = FALSE)
pF5 <- pf(F5, 1, dfK[5], lower.tail = FALSE)
cat("F (degree-4 term) =", signif(F4, 3), " p =", signif(pF4, 3), "\n")
cat("F (degree-5 term) =", signif(F5, 3), " p =", signif(pF5, 3), "\n")
cat("calibrated range:", min(E), "to", max(E), "keV\n")
stopifnot(
  all.equal(signif(X2K, 3), c(50.1, 43.9, 6.79, 1.43, 1.15)),
  all(dfK == c(13, 12, 11, 10, 9)),
  all.equal(signif(pK, 3), c(2.81e-6, 1.62e-5, 0.815, 0.999, 0.999)),
  sum(neg) == 5,
  sum(pos) == 5,
  all(rw(wls[[3]])[neg] < 0),
  all(rw(wls[[3]])[pos] > 0),
  all.equal(signif(c(F4, pF4, F5, pF5), 3), c(37.4, 0.000113, 2.21, 0.171)),
  # the same F as R's nested-model comparison of the two WLS fits
  all.equal(F4, anova(wls[[3]], wls[[4]])$F[2]),
  min(E) == 121.8,
  max(E) == 1408
)

## ============================================================================
## Slide: 효율 교정 예제: OLS와 WLS의 두 곡선
## Degree-4 OLS (equal weights) and WLS (w = 1/u^2). The source (Lepy 2018,
## slide 9) also used a degree-4 log-log polynomial but gives neither the reason
## for degree 4 nor its weights; w = 1/u^2 is checked by reproducing its
## weighted column at the five decimals the source records.
## ============================================================================
ols4 <- lm(y ~ poly(xc, 4, raw = TRUE))
wls4 <- wls[[4]]
f_ols <- exp(unname(fitted(ols4)))
f_wls <- exp(unname(fitted(wls4)))
i <- which(E == 564.5)
cat("564.5 keV: WLS / OLS - 1 =", round(100 * (f_wls[i] / f_ols[i] - 1), 2), "%\n")
cat(
  "564.5 keV point (u =", u_pct[i], "%) vs WLS curve:",
  round(100 * (eff[i] / f_wls[i] - 1), 1), "%\n"
)

# The source's fitted values: (1) without and (2) with weighting
src_unw <- c(8.92e-3, 4.69e-3, 2.93e-3, 2.30e-3, 2.08e-3, 1.54e-3, 1.23e-3,
             1.08e-3, 9.70e-4, 8.70e-4, 7.70e-4, 7.50e-4, 6.90e-4, 6.40e-4, 5.90e-4)
src_w <- c(8.93e-3, 4.62e-3, 2.96e-3, 2.35e-3, 2.13e-3, 1.58e-3, 1.25e-3,
           1.09e-3, 9.70e-4, 8.70e-4, 7.70e-4, 7.50e-4, 6.90e-4, 6.40e-4, 5.90e-4)
m_w <- round(f_wls, 5) == round(src_w, 5)
last_digit <- round(1e5 * abs(round(f_wls, 5) - src_w)) # difference in the 5th decimal
print(data.frame(E_keV = E, wls = round(f_wls, 5), source_w = src_w, equal = m_w))
cat("weighted fit: equal to source (2) at 5 decimals:", sum(m_w), "of", n, "\n")
cat("the others differ by", last_digit[!m_w], "in the last digit, at", E[!m_w], "keV\n")
stopifnot(
  all.equal(round(100 * (f_wls[i] / f_ols[i] - 1), 2), 2.51),
  all.equal(round(100 * (eff[i] / f_wls[i] - 1), 1), -10.9),
  sum(m_w) == 13,
  all(last_digit[!m_w] == 1),
  # typing check of the unweighted column (quoted in the notes only): 15 of 15
  sum(round(f_ols, 5) == round(src_unw, 5)) == 15
)

## ============================================================================
## Slide: 효율 교정 예제: 자유도보다 작은 $X^2$
## Weighted residuals of the WLS quartic; X^2 against chi^2(10) in the LOWER
## tail, and sigma2_hat = X^2 / df as the scatter relative to the recorded u.
## ============================================================================
X2 <- sum(rw(wls4)^2)
df4 <- 15 - 4 - 1
cat("X2 =", round(X2, 2), " df =", df4, "\n")
cat("max |r_w| =", sprintf("%.3f", max(abs(rw(wls4)))), "\n")
cat("P{chi2(10) <= X2} =", signif(pchisq(X2, df4), 3), "\n")
cat("sigma2_hat = X2/10 =", round(X2 / df4, 3), "; sqrt =", round(sqrt(X2 / df4), 3), "\n")
stopifnot(
  all.equal(round(X2, 2), 1.43),
  df4 == 10,
  all.equal(round(max(abs(rw(wls4))), 3), 0.940),
  all.equal(signif(pchisq(X2, df4), 3), 0.000873),
  all.equal(round(X2 / df4, 3), 0.143),
  all.equal(round(sqrt(X2 / df4), 3), 0.379)
)

## ============================================================================
## Slide: 효율 교정 예제: 상관된 교정점과 GLS
## No number on this slide. Cov(ln eta_i, ln eta_j) = (u_N,i^2 + u_I,i^2) delta_ij
## + u_A^2 (source slide 21), so Sigma = D + u_A^2 J: the 15 points of one
## source share the error of the certificate activity A (a random intercept).
## ============================================================================

## ============================================================================
## Slide: 효율 교정 예제: 공분산행렬 $\boldsymbol\Sigma$ 의 원소
## Sigma_ij = u_i^2 (i = j), u_A^2 (i != j). D = diag(u_i^2 - u_A^2) removes the
## common part in advance, so the diagonal of Sigma is the recorded u_i^2.
## Three-point example in %^2: the points at 121.8, 244.7, 564.5 keV with the
## ASSUMED u_A = 1.0 % (the source does not give the split of u_i).
## ============================================================================
uA_pct <- 1.0
k3 <- match(c(121.8, 244.7, 564.5), E)
D3 <- diag(u_pct[k3]^2 - uA_pct^2)
J3 <- matrix(1, 3, 3) # all-ones matrix J
S3 <- D3 + uA_pct^2 * J3
cat("u (%):", u_pct[k3], "\n")
cat("D (%^2):\n"); print(D3)
cat("u_A^2 J (%^2):\n"); print(uA_pct^2 * J3)
cat("Sigma (%^2):\n"); print(S3)
stopifnot(
  all(u_pct[k3] == c(1.5, 1.8, 12.3)),
  all.equal(diag(D3), c(1.25, 2.24, 150.29)),
  all.equal(diag(S3), c(2.25, 3.24, 151.29)),
  all.equal(S3[row(S3) != col(S3)], rep(1.00, 6))
)

## ============================================================================
## Slide: 일반화최소제곱(GLS): 정의와 WLS와의 관계
## No number on this slide. beta_GLS = (X' Sigma^{-1} X)^{-1} X' Sigma^{-1} y;
## with a diagonal Sigma it is WLS with W = Sigma^{-1}.
## ============================================================================

## ============================================================================
## Slide: 효율 교정 예제: GLS와 상관을 무시한 WLS
## Efficiency read off the degree-4 curve at 661.7 keV (137Cs) and its relative
## standard uncertainty with sigma^2 = 1, for WLS (points independent) and for
## GLS with the full 15 x 15 Sigma = D + u_A^2 J, u_A = 1.0 % (assumed).
## ============================================================================
X <- outer(xc, 0:4, "^") # design matrix 1, xc, ..., xc^4 (centred, see (a))
x0 <- (log(661.7) - lx0)^(0:4) # the same row at E0 = 661.7 keV

# WLS: W = diag(1/u^2); (b) Var(beta) = (X'WX)^{-1} because sigma^2 = 1
W <- diag(1 / u^2)
V_wls <- solve(t(X) %*% W %*% X)
b_wls <- V_wls %*% t(X) %*% W %*% y
stopifnot(all.equal(c(b_wls), unname(coef(wls4)))) # same fit as lm(weights = w)

# GLS: Sigma = D + u_A^2 J, then the GLS formula as written on the slides
uA <- 0.01
D <- diag(u^2 - uA^2)
Sigma <- D + uA^2 * matrix(1, n, n)
Si <- solve(Sigma)
V_gls <- solve(t(X) %*% Si %*% X)
b_gls <- V_gls %*% t(X) %*% Si %*% y

rse_wls <- 100 * sqrt(c(t(x0) %*% V_wls %*% x0))
rse_gls <- 100 * sqrt(c(t(x0) %*% V_gls %*% x0))
cat("661.7 keV, eta_hat (x1e-3): WLS", signif(exp(sum(x0 * b_wls)) * 1000, 3),
    " GLS", signif(exp(sum(x0 * b_gls)) * 1000, 3), "\n")
cat("661.7 keV, relative standard uncertainty: WLS", round(rse_wls, 2),
    "%  GLS", round(rse_gls, 2), "%\n")

# Box on the slide: with an intercept column, GLS = WLS with D, and
# Var(beta_GLS) = (X'D^{-1}X)^{-1} + u_A^2 e1 e1'
V_D <- solve(t(X) %*% solve(D) %*% X)
b_D <- V_D %*% t(X) %*% solve(D) %*% y
e1 <- c(1, 0, 0, 0, 0)
stopifnot(
  all.equal(b_gls, b_D),
  all.equal(V_gls, V_D + uA^2 * e1 %*% t(e1))
)

# Largest shift of the GLS curve from the WLS curve over the calibrated range
g <- seq(min(xc), max(xc), length.out = 2000) # same grid as the reproduce script
G <- outer(g, 0:4, "^")
shift <- max(abs(100 * (exp(G %*% (b_gls - b_wls)) - 1)))
cat("max |GLS curve / WLS curve - 1| =", signif(shift, 3), "%\n")

# Third line of the box: Var = x0'(X'D^{-1}X)^{-1}x0 (shrinks as points are
# averaged) + u_A^2 (does not shrink)
rse_D <- 100 * sqrt(c(t(x0) %*% V_D %*% x0))
cat("1.37 = sqrt(", round(rse_D, 3), "^2 + 1.00^2 ) =",
    round(sqrt(rse_D^2 + 1.00^2), 2), "%\n")
stopifnot(
  all.equal(signif(exp(sum(x0 * b_wls)) * 1000, 3), 1.31),
  all.equal(signif(exp(sum(x0 * b_gls)) * 1000, 3), 1.31),
  all.equal(round(rse_wls, 2), 1.16),
  all.equal(round(rse_gls, 2), 1.37),
  all.equal(signif(shift, 3), 0.0644),
  all.equal(round(rse_D, 3), 0.942),
  all.equal(round(sqrt(rse_D^2 + 1.00^2), 2), 1.37)
)

## ============================================================================
## Slide: 효율 교정 예제: 공통 성분 $u_A$ 의 가정
## The same GLS for u_A = 0 (= WLS), 0.5, 1.0, 1.3 %: uncertainty at 661.7 keV,
## largest curve shift from WLS, and X^2 of the GLS fit, e' Sigma^{-1} e (df 10).
## u_A must stay below min u_i = 1.5 % so that D is positive definite. The
## 24-point numbers 0.337 % and 0.536 % are quoted from the source, not computed.
## ============================================================================
uA_set <- c(0, 0.005, 0.010, 0.013)
tab <- NULL
se_grid <- NULL # one column per u_A: relative SE along the grid g
for (a in uA_set) {
  S <- diag(u^2 - a^2) + a^2 * matrix(1, n, n)
  Si <- solve(S)
  V <- solve(t(X) %*% Si %*% X)
  b <- V %*% t(X) %*% Si %*% y
  e <- y - X %*% b
  tab <- rbind(tab, data.frame(
    uA_pct = 100 * a,
    rse_661.7 = round(100 * sqrt(c(t(x0) %*% V %*% x0)), 2),
    max_shift_pct = signif(max(abs(100 * (exp(G %*% (b - b_wls)) - 1))), 3),
    X2 = round(c(t(e) %*% Si %*% e), 2)
  ))
  # diag(G V G') without forming the 2000 x 2000 matrix
  se_grid <- cbind(se_grid, sqrt(rowSums((G %*% V) * G)))
}
print(tab)
cat("u_A limit: min u =", min(u_pct), "%\n")
# energies where the uncertainty does not rise steadily with u_A
not_rising <- apply(se_grid, 1, function(s) any(diff(s) <= 0))
cat("uncertainty not rising with u_A: about", round(range(exp(g[not_rising] + lx0))),
    "keV\n")
stopifnot(
  all.equal(tab$rse_661.7, c(1.16, 1.22, 1.37, 1.48)),
  all.equal(tab$max_shift_pct, c(0, 0.0113, 0.0644, 0.213)),
  all.equal(tab$X2, c(1.43, 1.48, 1.71, 2.32)),
  min(u_pct) == 1.5,
  all(round(range(exp(g[not_rising] + lx0))) == c(134, 239))
)

cat("\nAll slide numbers reproduced.\n")
