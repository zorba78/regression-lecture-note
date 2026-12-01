# Date        : 2026-11-26
# Revised     : 2026-12-01 - follows the rewritten chapter 8 deck: Galton slope
#               (ch 1), the efficiency-calibration example and its GLS
#               uncertainty (ch 6) and the interaction F test (ch 7) added;
#               numbers the deck no longer quotes (n = 30 in the notes, the
#               lack-of-fit p-values) dropped.
# Description : Reproduce, from the raw data, every data-derived number that
#               chapter 8 (Summary) of the KINS regression lecture quotes in its
#               slide bodies and speaker notes (::: notes), in slide order, and
#               write them to a three-column table (slide, quantity, value).
#               Chapter 8 has no figures; it only repeats results of chapters
#               1 to 7, so each number is recomputed here directly rather than
#               taken from the other chapters' scripts.
#
#               Deck : quarto/agent/2026-08-26/08-summary.qmd
#               Data : docs/data/galton.csv - Galton's family records, n = 898
#                      docs/data/ice.csv  - ice cream consumption, n = 30
#                        (identical copy of the CNU lecture-note chapter 7
#                        example ice.csv.csv, written by
#                        code/agent/2026-08-31/export-data.R)
#                      docs/data/physical-measurement.csv - alr4::physics
#                        (Weisberg 2014), x4 = 0.225, third column is the
#                        standard deviation SD of y, so the weight is 1/SD^2
#                      docs/data/efficiency-calibration.csv - 152Eu efficiency
#                        calibration, 15 points (Lepy 2018, slide 9); u is the
#                        relative standard uncertainty in percent, w = 1/u^2
#                      datasets::anscombe - Anscombe (1973) quartet, base R
#               Methods follow the earlier check scripts:
#                 reproduce-ch01-introduction.R (ch 1),
#                 verify-simple-regression-inference.R (ch 3),
#                 verify-multiple-regression.R (ch 4),
#                 check-ch05-links.R (ch 5), check-ch06-physics-wls.R and
#                 code/agent/2026-12-01/walkthrough-ch06-efficiency-calibration.R
#                 (ch 6), dummy-interaction-fit.R (ch 7).
#               Output: output/agent/2026-11-26/reproduce/ch08/tab-ch08-numbers.csv
#               Run from the repository root:
#                 Rscript code/agent/2026-11-26/reproduce-ch08-summary.R
# File        : reproduce-ch08-summary.R

out_dir <- "output/agent/2026-11-26/reproduce/ch08"
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

galton <- read.csv("docs/data/galton.csv")
ice    <- read.csv("docs/data/ice.csv")
phys   <- read.csv("docs/data/physical-measurement.csv")
eff    <- read.csv("docs/data/efficiency-calibration.csv")
n      <- nrow(ice)                                 # 30 observation periods

## ---- Chapter 1: Galton, child height on mid-parent height ------------------
# Galton (1886) transmutation: mother's and daughters' statures x 1.08,
# mid-parent = (father + 1.08 * mother) / 2. A slope below 1 is the
# "regression towards the mean" behind the name.
galton$midparent <- (galton$father + 1.08 * galton$mother) / 2
galton$child     <- ifelse(galton$gender == "F", 1.08 * galton$height, galton$height)
b1_galton <- unname(coef(lm(child ~ midparent, data = galton))[2])
cat("ch1: Galton n =", nrow(galton), " slope =", b1_galton, "\n")

## ---- Chapter 3: simple regression IC ~ temp ------------------------------
# Sample covariance  cov(y, x) = sum((y - ybar)(x - xbar)) / (n - 1)
# Correlation        r = cov(y, x) / (s_y s_x)
# Slope, intercept   b1 = Sxy / Sxx,  b0 = ybar - b1 xbar
# R^2 (formula 5)    1 - SSE / SST; equals r^2 with one x
y <- ice$IC; x <- ice$temp
cov_yx <- sum((y - mean(y)) * (x - mean(x))) / (n - 1)
r      <- cov_yx / (sd(y) * sd(x))
b1     <- sum((y - mean(y)) * (x - mean(x))) / sum((x - mean(x))^2)
b0     <- mean(y) - b1 * mean(x)
e1     <- y - (b0 + b1 * x)
R2_1   <- 1 - sum(e1^2) / sum((y - mean(y))^2)
cat("ch3: cov =", cov_yx, " r =", r, " r^2 =", r^2, "\n")
cat("     b0 =", b0, " b1 =", b1, " R2 =", R2_1, " R2 - r^2 =", R2_1 - r^2, "\n")
cat("     lm() check: coef =", coef(lm(IC ~ temp, data = ice)),
    " R2 =", summary(lm(IC ~ temp, data = ice))$r.squared, "\n")

## ---- Chapter 4: full model IC ~ price + income + temp ---------------------
# adj R^2 = 1 - {SSE / (n - p - 1)} / {SST / (n - 1)},  p = 3
fit_full <- lm(IC ~ price + income + temp, data = ice)
R2_full  <- summary(fit_full)$r.squared
aR2_full <- summary(fit_full)$adj.r.squared
cat("ch4: full model R2 =", R2_full, " adj R2 =", aR2_full, "\n")

## ---- Chapter 5: Cook's distance of the full model, backward elimination ---
# D_i = r_i^2 h_ii / {(p + 1)(1 - h_ii)}, r_i the standardized residual.
# step() drops one predictor at a time while extractAIC = n ln(SSE/n) + 2(p+1)
# (the AIC* scale of the chapter 5 deck) decreases.
D        <- cooks.distance(fit_full)
fit_sel  <- step(fit_full, direction = "backward", trace = 0)
sel_vars <- paste(attr(terms(fit_sel), "term.labels"), collapse = ", ")
cat("ch5: max Cook D =", max(D), " at obs", which.max(D),
    "; backward elimination keeps:", sel_vars, "\n")

## ---- Chapter 6 (a): physics calibration data, WLS with w = 1/SD^2 ---------
# Lack-of-fit statistic X^2 = sum(r_w^2), r_w = (y - yhat)/SD = sqrt(w) e.
# With SD known and the model correct, X^2 ~ chi-square(n - p - 1).
w        <- 1 / phys$SD^2
fit_lin  <- lm(y ~ x, data = phys, weights = w)
fit_quad <- lm(y ~ x + I(x^2), data = phys, weights = w)
X2_lin   <- sum(weighted.residuals(fit_lin)^2);  df_lin  <- df.residual(fit_lin)
X2_quad  <- sum(weighted.residuals(fit_quad)^2); df_quad <- df.residual(fit_quad)
cat("ch6: linear    X2 =", X2_lin,  " df =", df_lin,  "\n")
cat("     quadratic X2 =", X2_quad, " df =", df_quad, "\n")
# Sign pattern behind the "U-shaped weighted residuals" remark in the notes
cat("     weighted residuals, linear   :", sprintf("%.2f", weighted.residuals(fit_lin)), "\n")
cat("     weighted residuals, quadratic:", sprintf("%.2f", weighted.residuals(fit_quad)), "\n")

## ---- Chapter 6 (b): efficiency calibration, degree and GLS ----------------
# ln eta_i = sum_{k=0}^{K} beta_k (ln E_i)^k + e_i, Var(e_i) = u_i^2 (sigma^2 = 1).
# ln E is centred before taking powers; this changes the coefficients but not
# the fitted curve or the variance of a value read off it.
# Degree: extra-sum-of-squares F = (X2_{K-1} - X2_K) / (X2_K / (15 - K - 1)).
u   <- eff$u_percent / 100
ye  <- log(eff$efficiency)
lx0 <- mean(log(eff$E_keV))
xc  <- log(eff$E_keV) - lx0
X2K <- sapply(1:5, function(K)
  sum(weighted.residuals(lm(ye ~ poly(xc, K, raw = TRUE), weights = 1 / u^2))^2))
dfK <- nrow(eff) - (1:5) - 1
F4  <- (X2K[3] - X2K[4]) / (X2K[4] / dfK[4])
F5  <- (X2K[4] - X2K[5]) / (X2K[5] / dfK[5])
pF4 <- pf(F4, 1, dfK[4], lower.tail = FALSE)
pF5 <- pf(F5, 1, dfK[5], lower.tail = FALSE)
cat("ch6: efficiency X2 by degree 1-5 =", signif(X2K, 3),
    "; F4 =", F4, "p =", pF4, "; F5 =", F5, "p =", pF5, "\n")
# Relative standard uncertainty of ln eta read off the degree-4 curve at
# 661.7 keV: WLS with W = diag(1/u^2) (points independent) and GLS with
# Sigma = D + u_A^2 J, D = diag(u^2 - u_A^2), u_A = 1.0 % (set for illustration).
Xe    <- outer(xc, 0:4, "^")
x0    <- (log(661.7) - lx0)^(0:4)
uA    <- 0.01
Sigma <- diag(u^2 - uA^2) + uA^2 * matrix(1, nrow(eff), nrow(eff))
rse_wls <- 100 * sqrt(c(t(x0) %*% solve(t(Xe) %*% diag(1 / u^2) %*% Xe) %*% x0))
rse_gls <- 100 * sqrt(c(t(x0) %*% solve(t(Xe) %*% solve(Sigma) %*% Xe) %*% x0))
cat("     661.7 keV relative standard uncertainty: WLS", rse_wls, "%  GLS", rse_gls, "%\n")

## ---- Chapter 7: parallel-lines model with two year dummies ----------------
# IC = b0 + b1 temp + b2 d1 + b3 d2; factor(year) creates d1, d2 (year 0 base).
# Interaction model adds temp x d1, temp x d2; partial F(2, 24) for the two terms.
fit_dum <- lm(IC ~ temp + factor(year), data = ice)
fit_int <- lm(IC ~ temp * factor(year), data = ice)
R2_dum  <- summary(fit_dum)$r.squared
aR2_dum <- summary(fit_dum)$adj.r.squared
F_int   <- anova(fit_dum, fit_int)
cat("ch7: dummy model R2 =", R2_dum, " adj R2 =", aR2_dum,
    " number of dummies =", length(coef(fit_dum)) - 2,
    "; interaction partial F =", F_int$F[2], "p =", F_int$`Pr(>F)`[2], "\n")

## ---- Checklist slide: Anscombe quartet, same fitted line for all four -----
ans <- sapply(1:4, function(k) coef(lm(anscombe[[paste0("y", k)]] ~ anscombe[[paste0("x", k)]])))
cat("Anscombe intercepts:", ans[1, ], "\n")
cat("Anscombe slopes    :", ans[2, ], "\n")

## ---- Table in slide order --------------------------------------------------
s3 <- "핵심 공식 정리: 평가와 확장"
s5 <- "강의 구성 요약"
s6 <- "실무 체크리스트: 1~4단계"
tab <- data.frame(
  slide = c(rep(s3, 3), rep(s5, 32), rep(s6, 8)),
  quantity = c(
    "notes: correlation r of IC and temp", "notes: r^2", "notes: R^2 of IC ~ temp",
    "ch1 Galton slope, child on mid-parent height",
    "ch3 sample covariance cov(IC, temp)", "ch3 correlation r",
    "ch3 intercept b0", "ch3 slope b1 (temp)", "ch3 R^2", "ch3 R^2 - r^2",
    "ch4 full model R^2", "ch4 full model adjusted R^2",
    "ch5 max Cook's distance (full model)", "ch5 observation with max Cook's distance",
    "ch5 predictors kept by backward elimination (AIC)",
    "ch6 physics WLS linear X^2", "ch6 physics WLS linear df",
    "ch6 physics WLS quadratic X^2", "ch6 physics WLS quadratic df",
    paste("ch6 efficiency WLS X^2, degree", 1:5),
    "ch6 efficiency F for the degree-4 term", "ch6 efficiency p of F (degree 4)",
    "ch6 efficiency F for the degree-5 term", "ch6 efficiency p of F (degree 5)",
    "ch6 efficiency 661.7 keV rel. std. uncertainty (%), WLS",
    "ch6 efficiency 661.7 keV rel. std. uncertainty (%), GLS u_A = 1.0%",
    "ch7 parallel-lines model R^2", "ch7 parallel-lines model adjusted R^2",
    "ch7 number of year dummies", "ch7 interaction partial F(2, 24) p-value",
    "notes: percent of variation explained, IC ~ temp (100 R^2)",
    paste("notes: Anscombe set", 1:4, "intercept"),
    paste("notes: Anscombe set", 1:4, "slope")),
  value = c(
    r, r^2, R2_1,
    b1_galton,
    cov_yx, r, b0, b1, R2_1, R2_1 - r^2,
    R2_full, aR2_full,
    max(D), which.max(D), sel_vars,
    X2_lin, df_lin, X2_quad, df_quad,
    X2K,
    F4, pF4, F5, pF5,
    rse_wls, rse_gls,
    R2_dum, aR2_dum, length(coef(fit_dum)) - 2, F_int$`Pr(>F)`[2],
    100 * R2_1,
    ans[1, ], ans[2, ])
)
write.csv(tab, file.path(out_dir, "tab-ch08-numbers.csv"), row.names = FALSE,
          fileEncoding = "UTF-8")
cat("\nwrote", file.path(out_dir, "tab-ch08-numbers.csv"), "\n")
print(tab[, c("quantity", "value")], row.names = FALSE)
