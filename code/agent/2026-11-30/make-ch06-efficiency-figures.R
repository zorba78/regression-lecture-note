# Date        : 2026-11-30
# Description : Figures and every quoted number for the gamma-ray efficiency
#               calibration example of chapter 6 (Weighted Regression) of the
#               KINS lecture. It replaces the simulated attenuation-curve
#               example (code/agent/2026-08-24/make-attenuation-figures.R and
#               its figures fig-a01/fig-a02 are left untouched).
#
#               Data: the 15 calibration points of slide 9 of
#                 Lepy, M.-C. (2018). Fitting in gamma-ray spectrometry.
#                 ICRM Gamma-Ray Spectrometry Working Group course material,
#                 LNE-LNHB. http://www.lnhb.fr/pdf/ICRM_GSWG/2018/Courses/
#                 M.C.Lepy_Fitting-applications.pdf
#               typed by hand from the text layer of that PDF and checked
#               against the rendered page (energy E in keV, full-energy-peak
#               efficiency eff, relative standard uncertainty u in %, and the
#               source's own fitted values: (1) without weighting, (2) with
#               weighting, both a degree-4 polynomial in ln E for ln eff).
#               The document carries no licence statement, so the values are
#               kept inside this script only (not written to docs/data).
#
#               Model: ln eff_i = sum_{k=0}^{K} a_k (ln E_i)^k + e_i.
#               Weight: w_i = 1/u_i^2 with u_i the relative uncertainty as a
#               fraction. Delta method: Var(ln eff) ~ Var(eff)/eff^2 = u^2
#               (slide 21 of the source gives the same log-scale variance).
#               The source does not state the weight it used; w = 1/u^2 is our
#               choice, and the script checks that it reproduces the source's
#               weighted fitted values.
#
#               Writes to output/agent/2026-11-30/:
#                 fig-e06-efficiency-ols-wls.png   (a) log-log data +/- u with
#                                                  the OLS and WLS quartics,
#                                                  (b) deviation from the WLS curve
#                 fig-e06-wresid-quartic.png       weighted residuals, WLS quartic
#                 fig-e06-wresid-compare.png       weighted residuals, cubic vs quartic
#               Run   : Rscript code/agent/2026-11-30/make-ch06-efficiency-figures.R
# File        : make-ch06-efficiency-figures.R

out_dir <- "g:/Projects/regression-lecture-note/output/agent/2026-11-30"
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

## ---- palette (same values as code/agent/2026-11-26/make-ch06-physics-figures.R)
COL_BLUE   <- "#2a78d6"   # OLS
COL_ORANGE <- "#eb6834"   # WLS quartic
INK        <- "#0b0b0b"
INK2       <- "#52514e"   # also used for the cubic
GRID_C     <- "#e1e0d9"

open_png <- function(file, w = 1800, h = 1100, res = 230) {
  png(file.path(out_dir, file), width = w, height = h, res = res)
}

## ---- data: Lepy (2018), slide 9 ------------------------------------------------
E   <- c(121.8, 244.7, 344.3, 411.3, 444, 564.5, 688.6, 778.9, 867.4, 964.1,
         1086.5, 1112.1, 1212.9, 1299.8, 1408)
eff <- c(8.93e-3, 4.64e-3, 2.95e-3, 2.35e-3, 2.15e-3, 1.41e-3, 1.26e-3, 1.10e-3,
         9.80e-4, 8.70e-4, 7.70e-4, 7.50e-4, 6.80e-4, 6.40e-4, 5.90e-4)
u_pct <- c(1.5, 1.8, 1.5, 3.6, 2.7, 12.3, 7.8, 1.5, 2.7, 1.5, 1.8, 1.8, 5.4, 5.1, 1.5)
src_unw <- c(8.92e-3, 4.69e-3, 2.93e-3, 2.30e-3, 2.08e-3, 1.54e-3, 1.23e-3, 1.08e-3,
             9.70e-4, 8.70e-4, 7.70e-4, 7.50e-4, 6.90e-4, 6.40e-4, 5.90e-4)  # column (1)
src_w   <- c(8.93e-3, 4.62e-3, 2.96e-3, 2.35e-3, 2.13e-3, 1.58e-3, 1.25e-3, 1.09e-3,
             9.70e-4, 8.70e-4, 7.70e-4, 7.50e-4, 6.90e-4, 6.40e-4, 5.90e-4)  # column (2)
n  <- length(E)
u  <- u_pct / 100            # relative standard uncertainty as a fraction
w  <- 1 / u^2                # precision weight on the log scale
y  <- log(eff)
lx <- log(E)
# ln E is centred before taking powers so that the degree-5 design matrix is
# well conditioned; centring changes the coefficients but not the fitted curve
lx0 <- mean(lx)
xc  <- lx - lx0

cat(sprintf("u range %.1f%% to %.1f%%: ratio %.2f; weight ratio %.2f\n",
            min(u_pct), max(u_pct), max(u) / min(u), max(w) / min(w)))

## ---- fits: degree K polynomial in ln E, weighted (w) or unweighted ------------
fit_deg <- function(K, ww) lm(y ~ poly(xc, K, raw = TRUE), weights = ww)
ols4 <- fit_deg(4, rep(1, n))
wls  <- lapply(1:5, fit_deg, ww = w)   # wls[[K]] = WLS polynomial of degree K
wls4 <- wls[[4]]; wls3 <- wls[[3]]

# weighted residual r_i^w = sqrt(w_i) e_i = (ln eff_i - fitted_i) / u_i
rw <- function(m) (y - fitted(m)) / u

## ---- check 1: the source's fitted values are reproduced -------------------------
# The source table records every efficiency to 0.00001 (five decimals), so a
# relative difference of a few tenths of a percent is expected at the small
# efficiencies (0.000005 / 0.00059 = 0.85 % half-interval at 1408 keV).
# The strict test is agreement after rounding to the same five decimals.
f_ols <- exp(fitted(ols4)); f_wls <- exp(fitted(wls4))
match5 <- function(f, src) round(f, 5) == round(src, 5)
cat(sprintf("agreement at five decimals: unweighted %d of %d, weighted %d of %d\n",
            sum(match5(f_ols, src_unw)), n, sum(match5(f_wls, src_w)), n))
cat("weighted points that differ:",
    sprintf("%.1f keV (%.7f vs %.5f)", E, f_wls, src_w)[!match5(f_wls, src_w)], "\n")
cmp <- data.frame(E, eff, u_pct,
                  ols = signif(f_ols, 4), src1 = src_unw,
                  d1_pct = round(100 * (f_ols / src_unw - 1), 2),
                  wls = signif(f_wls, 4), src2 = src_w,
                  d2_pct = round(100 * (f_wls / src_w - 1), 2),
                  wls_vs_ols_pct = round(100 * (f_wls / f_ols - 1), 2),
                  obs_vs_wls_pct = round(100 * (eff / f_wls - 1), 2))
print(cmp, row.names = FALSE)
cat(sprintf("max |recomputed / source - 1|: unweighted %.2f%%, weighted %.2f%%\n",
            max(abs(cmp$d1_pct)), max(abs(cmp$d2_pct))))
cat(sprintf("weight of 564.5 keV point relative to a u = 1.5%% point: 1/%.2f\n",
            (12.3 / 1.5)^2))

## ---- check 2: OLS vs WLS curves between the points --------------------------------
g <- seq(min(xc), max(xc), length.out = 2000)          # calibrated range only
p_ols <- predict(ols4, data.frame(xc = g))
p_wls <- predict(wls4, data.frame(xc = g))
k <- which.max(abs(p_wls - p_ols))
cat(sprintf("max |WLS/OLS - 1| over 121.8-1408 keV: %.2f%% at %.0f keV\n",
            100 * abs(exp(p_wls[k] - p_ols[k]) - 1), exp(g[k] + lx0)))

## ---- lack of fit of the WLS quartic -------------------------------------------------
X2 <- sum(rw(wls4)^2); df4 <- n - 5
cat(sprintf("\nWLS quartic: X2 = %.4f, df = %d, upper p = %.4f, lower p = P(chi2 <= X2) = %.6f\n",
            X2, df4, pchisq(X2, df4, lower.tail = FALSE), pchisq(X2, df4)))
cat(sprintf("sigma2_hat = X2/df = %.4f, sigma_hat = %.4f; chi2(10) 5%% quantile = %.3f\n",
            X2 / df4, sqrt(X2 / df4), qchisq(0.05, df4)))
cat("weighted residuals (quartic):", sprintf("%.2f", rw(wls4)), "\n")
cat(sprintf("max |r_w| = %.2f at %.1f keV\n", max(abs(rw(wls4))), E[which.max(abs(rw(wls4)))]))

## ---- check 3: is the small X2 an artefact of the table's rounding? -------------------
# eff is recorded to 0.00001 and u to 0.1 percentage point. Draw the unrounded
# values uniformly inside those rounding intervals, refit, and recompute X2.
# The same draws also show whether unrounded inputs can give exactly the
# source's weighted column (check 1 found two points off by one last digit).
set.seed(20261130)
round_mc <- replicate(5000, {
  e2 <- eff + runif(n, -5e-6, 5e-6)
  u2 <- u   + runif(n, -5e-4, 5e-4)
  m  <- lm(log(e2) ~ poly(xc, 4, raw = TRUE), weights = 1 / u2^2)
  c(sum(weighted.residuals(m)^2), sum(match5(exp(fitted(m)), src_w)))
})
X2_round <- round_mc[1, ]
cat(sprintf("rounding Monte Carlo (5000 draws): X2 min %.2f, 2.5%% %.2f, median %.2f, 97.5%% %.2f, max %.2f\n",
            min(X2_round), quantile(X2_round, 0.025), median(X2_round),
            quantile(X2_round, 0.975), max(X2_round)))
cat(sprintf("share of draws whose weighted fit matches all 15 source values: %.3f\n",
            mean(round_mc[2, ] == n)))

## ---- degree comparison --------------------------------------------------------------
# X2_K = weighted residual sum of squares of the degree-K WLS fit, df = n - K - 1.
# Extra-sum-of-squares F for the degree-K term, with the degree-K model as the
# full model (same form as the physics slide): F = (X2_{K-1} - X2_K) / (X2_K / df_K).
deg <- data.frame(K = 1:5,
                  X2 = sapply(wls, function(m) sum(rw(m)^2)),
                  df = n - (1:5) - 1)
deg$p_lof <- pchisq(deg$X2, deg$df, lower.tail = FALSE)
deg$F     <- c(NA, (head(deg$X2, -1) - deg$X2[-1]) / (deg$X2[-1] / deg$df[-1]))
deg$p_F   <- pf(deg$F, 1, deg$df, lower.tail = FALSE)
deg$dX2_p <- c(NA, pchisq(head(deg$X2, -1) - deg$X2[-1], 1, lower.tail = FALSE))  # sigma^2 = 1 version
print(signif(deg, 4), row.names = FALSE)
for (K in 2:5) stopifnot(isTRUE(all.equal(deg$F[K], anova(wls[[K - 1]], wls[[K]])$F[2])))
cat("F statistics agree with anova()\n")
p3 <- predict(wls3, data.frame(xc = g)); p5 <- predict(wls[[5]], data.frame(xc = g))
k3 <- which.max(abs(p3 - p_wls))
cat(sprintf("max |cubic/quartic - 1|: %.2f%% at %.0f keV; max |quintic/quartic - 1|: %.2f%%\n",
            100 * abs(exp(p3[k3] - p_wls[k3]) - 1), exp(g[k3] + lx0),
            100 * max(abs(exp(p5 - p_wls) - 1))))
cat("weighted residuals (cubic):", sprintf("%.2f", rw(wls3)), "\n")

## ---- reading the curve at 661.7 keV (137Cs) ------------------------------------------
# Var(ln eff_hat(E0)) = x0' (X'WX)^{-1} x0 when the u_i are taken as known
# (sigma^2 = 1); lm() reports sigma2_hat * x0' (X'WX)^{-1} x0, so divide by sigma_hat.
# The relative standard uncertainty of eff_hat is SE(ln eff_hat) (delta method).
E0 <- 661.7
pr <- predict(wls4, data.frame(xc = log(E0) - lx0), se.fit = TRUE)
sig <- summary(wls4)$sigma
cat(sprintf("\nE0 = %.1f keV: eff_hat = %.4e, relative SE %.3f%% (sigma^2 = 1), %.3f%% (sigma^2 estimated)\n",
            E0, exp(pr$fit), 100 * pr$se.fit / sig, 100 * pr$se.fit))

## ---- check 4: one shared component (speaker notes of the correlation slide) -------
# Lepy (2018), slide 21: Cov(ln eff_i, ln eff_j) = (u_N,i^2 + u_I,i^2) delta_ij + u_A^2,
# i.e. Sigma = D + u_A^2 11' when every point comes from one source of activity A.
# Algebra (Sherman-Morrison, with the intercept column 1 = X e1 in the model):
#   GLS with Sigma gives the same coefficients as WLS with D, and
#   Var_GLS(beta_hat) = (X'D^-1 X)^-1 + u_A^2 e1 e1',
# so every value read off the curve gets the full u_A^2 added to its variance.
# The split of u_i into D and u_A is not given in the source; the values below
# (u_A = 1 %, D = u^2 - u_A^2) are arbitrary and serve only to check the algebra.
Xm <- model.matrix(wls4)
uA <- 0.01
D  <- diag(u^2 - uA^2)
Sg <- D + uA^2                                   # adds uA^2 to every cell
b_gls <- solve(t(Xm) %*% solve(Sg) %*% Xm, t(Xm) %*% solve(Sg) %*% y)
b_wlD <- solve(t(Xm) %*% solve(D) %*% Xm,  t(Xm) %*% solve(D) %*% y)
V_gls <- solve(t(Xm) %*% solve(Sg) %*% Xm)
V_wlD <- solve(t(Xm) %*% solve(D) %*% Xm)
stopifnot(max(abs(b_gls - b_wlD)) < 1e-10,
          max(abs(V_gls - V_wlD - diag(c(uA^2, rep(0, 4))))) < 1e-12)
cat("check 4 passed: GLS = WLS(D) coefficients, Var_GLS = Var_WLS(D) + u_A^2 e1 e1'\n")

## ---- figure 1: OLS vs WLS quartics ----------------------------------------------------
Eg <- exp(g + lx0)
# 800 instead of 1000: in the two-panel figures R drops the 1400 label when
# 1000 sits next to it
x_ticks <- c(120, 200, 300, 500, 800, 1400)
open_png("fig-e06-efficiency-ols-wls.png", w = 2200, h = 980, res = 230)
par(mfrow = c(1, 2), mar = c(4.5, 4.8, 3, 1), col.axis = INK2, col.lab = INK, fg = INK2)

# (a) log-log view: data with +/- u bars and the two fitted curves
plot(E, eff, log = "xy", type = "n", xaxt = "n", yaxt = "n",
     ylim = range(eff * (1 - u), eff * (1 + u)),
     main = "(a) Log-log view (bars = +/- u)",
     xlab = "Energy (keV)", ylab = expression("Full-energy-peak efficiency" ~ (10^{-3})))
axis(1, at = x_ticks, labels = x_ticks)
# tick labels in units of 10^-3 keep them short enough to sit beside the axis title
y_ticks <- c(5e-4, 1e-3, 2e-3, 5e-3, 1e-2)
axis(2, at = y_ticks, labels = y_ticks * 1000, las = 1)
abline(v = x_ticks, h = y_ticks, col = GRID_C)
arrows(E, eff * (1 - u), E, eff * (1 + u), angle = 90, code = 3, length = 0.03,
       col = INK2, lwd = 1.5)
lines(Eg, exp(p_ols), col = COL_BLUE, lwd = 3)
lines(Eg, exp(p_wls), col = COL_ORANGE, lwd = 3, lty = 2)
points(E, eff, pch = 16, col = INK, cex = 1.0)
legend("topright", bty = "n", lwd = 3, lty = c(1, 2), col = c(COL_BLUE, COL_ORANGE),
       legend = c("OLS (equal weights)", expression(WLS ~ (w == 1/u^2))), text.col = INK)

# (b) everything relative to the WLS curve, so a few-percent gap becomes visible
dev_pt <- 100 * (eff / f_wls - 1)
lo <- 100 * (eff * (1 - u) / f_wls - 1); hi <- 100 * (eff * (1 + u) / f_wls - 1)
plot(E, dev_pt, log = "x", type = "n", xaxt = "n", ylim = range(lo, hi, 4),
     main = "(b) Deviation from the WLS curve",
     xlab = "Energy (keV)", ylab = "Deviation from WLS curve (%)")
axis(1, at = x_ticks, labels = x_ticks)
abline(v = x_ticks, h = seq(-20, 10, 5), col = GRID_C)
abline(h = 0, col = COL_ORANGE, lwd = 3, lty = 2)
lines(Eg, 100 * (exp(p_ols - p_wls) - 1), col = COL_BLUE, lwd = 3)
arrows(E, lo, E, hi, angle = 90, code = 3, length = 0.03, col = INK2, lwd = 1.5)
points(E, dev_pt, pch = 16, col = INK, cex = 1.0)
i6 <- which(E == 564.5)
# label to the left of the point, where the panel is empty
text(E[i6] / 1.04, dev_pt[i6], "564.5 keV, u = 12.3%", pos = 2, cex = 0.8, col = INK)
dev.off()

## ---- weighted-residual panel ------------------------------------------------------------
resid_panel <- function(r, main, col, pcex = 1.4) {
  par(mar = c(4.5, 4.8, 3, 1), col.axis = INK2, col.lab = INK, fg = INK2)
  plot(E, r, log = "x", type = "n", xaxt = "n", ylim = c(-3, 3), main = main,
       xlab = "Energy (keV)", ylab = "Weighted residual")
  axis(1, at = x_ticks, labels = x_ticks)
  abline(v = x_ticks, h = -3:3, col = GRID_C)
  abline(h = 0, col = INK2, lwd = 1.5)
  abline(h = c(-2, 2), col = INK2, lwd = 1, lty = 3)
  lines(E, r, col = col, lwd = 1.5, lty = 2)            # joins points left to right
  points(E, r, pch = 16, col = col, cex = pcex)
}

## ---- figure 2: weighted residuals of the WLS quartic ------------------------------------
open_png("fig-e06-wresid-quartic.png")
resid_panel(rw(wls4), "Weighted residuals of the WLS quartic", COL_ORANGE)
dev.off()

## ---- figure 3: cubic vs quartic ---------------------------------------------------------
# same canvas and res as the physics comparison figure (fig-p06-physics-wresid-compare.png)
open_png("fig-e06-wresid-compare.png", w = 2200, h = 1000, res = 270)
par(mfrow = c(1, 2))
resid_panel(rw(wls3), "(a) Cubic", INK2, pcex = 1.2)
resid_panel(rw(wls4), "(b) Quartic", COL_ORANGE, pcex = 1.2)
dev.off()

cat("\nfigures written to", out_dir, "\n")
