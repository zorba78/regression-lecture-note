# Date        : 2026-12-01
# Description : Numerical check of the Box-Cox profile log-likelihood written on
#               the chapter 5 slide "보정 1: Box-Cox 변환":
#
#                 ell(lambda) = -(n/2) ln{ (1/n) sum_i (y_i^(lambda) - yhat_i^(lambda))^2 }
#                               + (lambda - 1) sum_i ln y_i
#
#               where yhat_i^(lambda) is the least-squares fit of the transformed
#               response on the same regressors. The constant -(n/2)ln(2*pi) - n/2
#               is left out on the slide.
#               Checks, on the Galapagos example of the next slide
#               (code/agent/2026-08-29/boxcox-gala-transformation.R):
#                 1. the grid maximiser and the 95% interval reproduce
#                    lambda-hat = 0.315 and [0.120, 0.505];
#                 2. the same quantities without a grid (optimize / uniroot);
#                 3. ell(lambda) minus MASS::boxcox() is a constant in lambda,
#                    equal to (n/2) ln n - sum ln y_i;
#                 4. ell(lambda) - (n/2)(ln(2*pi) + 1) equals the full Gaussian
#                    log-likelihood of the transformed fit plus the Jacobian term,
#                    i.e. the omitted constant is exactly -(n/2)ln(2*pi) - n/2;
#                 5. the "mean instead of fitted value" form printed in the CNU
#                    lecture note (ch. 5, p. 21) does NOT give the deck's numbers.
#               Data: docs/data/gala.csv (faraway::gala, n = 30), the same file
#               used by code/agent/2026-11-26/reproduce-ch05-diagnosis-variable-selection.R.
#               Prints only; writes no file.
# File        : check-boxcox-profile-loglik.R

suppressMessages(library(MASS))

gala <- read.csv("g:/Projects/regression-lecture-note/docs/data/gala.csv")
form <- Species ~ Area + Elevation + Nearest + Scruz + Adjacent

y <- gala$Species
X <- model.matrix(form, data = gala)          # intercept + 5 regressors
n <- length(y)
sum_log_y <- sum(log(y))
qrX <- qr(X)

## Box-Cox transform. expm1(lambda * ln y) / lambda equals (y^lambda - 1)/lambda
## but stays accurate when lambda is tiny (the grid value near 0 may be 1e-17
## rather than exactly 0 because of floating point).
bc_y <- function(lam) if (lam == 0) log(y) else expm1(lam * log(y)) / lam

## Slide formula. qr.resid() gives y^(lambda) - yhat^(lambda), the residuals of
## the least-squares fit of the transformed response on the same X.
ell <- function(lam) {
  rss <- sum(qr.resid(qrX, bc_y(lam))^2)
  -(n / 2) * log(rss / n) + (lam - 1) * sum_log_y
}

## CNU lecture-note form: the mean of y^(lambda) in place of the fitted value
ell_bar <- function(lam) {
  yt <- bc_y(lam)
  -(n / 2) * log(mean((yt - mean(yt))^2)) + (lam - 1) * sum_log_y
}

chi_half <- qchisq(0.95, 1) / 2               # 3.841459 / 2 = 1.920729

## ---------------------------------------------------------------------------
## 1. Grid search, same grid as the figure script
## ---------------------------------------------------------------------------
grid <- seq(-0.25, 1.0, by = 0.005)
ell_grid <- sapply(grid, ell)
lam_hat_grid <- grid[which.max(ell_grid)]
ci_grid <- range(grid[ell_grid > max(ell_grid) - chi_half])
cat("=== 1. slide formula on the grid ===\n")
cat("n =", n, " p =", ncol(X), " sum ln y =", format(sum_log_y, digits = 8), "\n")
cat("lambda-hat =", lam_hat_grid, "  ell(lambda-hat) =", format(max(ell_grid), digits = 8), "\n")
cat("cut-off ell(lambda-hat) - chi2/2 =", format(max(ell_grid) - chi_half, digits = 8),
    " (chi2/2 =", format(chi_half, digits = 7), ")\n")
cat("95% CI     = [", ci_grid[1], ",", ci_grid[2], "]\n\n")

## ---------------------------------------------------------------------------
## 2. Without a grid
## ---------------------------------------------------------------------------
opt <- optimize(ell, c(-0.25, 1), maximum = TRUE, tol = 1e-10)
f_cut <- function(lam) ell(lam) - (opt$objective - chi_half)
lo <- uniroot(f_cut, c(-0.25, opt$maximum), tol = 1e-10)$root
hi <- uniroot(f_cut, c(opt$maximum, 1), tol = 1e-10)$root
cat("=== 2. continuous maximiser and interval ===\n")
cat("lambda-hat =", format(opt$maximum, digits = 6),
    "  95% CI = [", format(lo, digits = 6), ",", format(hi, digits = 6), "]\n")
for (l0 in c(1, 0.5, 0)) {
  cat(sprintf("lambda0 = %.1f : ell = %.4f   2{ell(hat) - ell(lambda0)} = %.4f   inside CI: %s\n",
              l0, ell(l0), 2 * (opt$objective - ell(l0)), lo <= l0 && l0 <= hi))
}
cat("\n")

## ---------------------------------------------------------------------------
## 3. Against MASS::boxcox (no spline: plotit = FALSE gives interp = FALSE)
## ---------------------------------------------------------------------------
fit0 <- lm(form, data = gala)
bc <- boxcox(fit0, lambda = grid, plotit = FALSE)
d <- ell_grid - bc$y
const_theory <- (n / 2) * log(n) - sum_log_y
near0 <- abs(grid) <= 1 / 50                   # MASS uses a series for |lambda| <= eps
cat("=== 3. slide formula minus MASS::boxcox ===\n")
cat("MASS lambda-hat =", bc$x[which.max(bc$y)], "  max MASS value =", format(max(bc$y), digits = 8), "\n")
cat("difference range      : [", format(min(d), digits = 12), ",", format(max(d), digits = 12), "]\n")
cat("theory (n/2)ln n - sum ln y =", format(const_theory, digits = 12), "\n")
cat("max |d - theory|, |lambda| >  0.02 :", format(max(abs(d[!near0] - const_theory)), digits = 3), "\n")
cat("max |d - theory|, |lambda| <= 0.02 :", format(max(abs(d[near0] - const_theory)), digits = 3), "\n\n")

## ---------------------------------------------------------------------------
## 4. The omitted constant
## ---------------------------------------------------------------------------
cat("=== 4. full log-likelihood = ell - (n/2)(ln 2pi + 1) ? ===\n")
const_omit <- -(n / 2) * (log(2 * pi) + 1)
chk <- sapply(c(1, 0.5, 0.315, 0), function(lam) {
  full <- as.numeric(logLik(lm(bc_y(lam) ~ X - 1))) + (lam - 1) * sum_log_y
  full - (ell(lam) + const_omit)
})
cat("omitted constant -(n/2)(ln 2pi + 1) =", format(const_omit, digits = 8), "\n")
cat("max |full - (ell + constant)| over lambda = 1, 0.5, 0.315, 0 :", format(max(abs(chk)), digits = 3), "\n\n")

## ---------------------------------------------------------------------------
## 5. CNU form with the mean instead of the fitted value
## ---------------------------------------------------------------------------
ellb_grid <- sapply(grid, ell_bar)
cat("=== 5. CNU form (mean of y^(lambda) in place of yhat) ===\n")
cat("lambda-hat =", grid[which.max(ellb_grid)],
    "  95% CI = [", paste(range(grid[ellb_grid > max(ellb_grid) - chi_half]), collapse = ", "), "]\n\n")

## ---------------------------------------------------------------------------
## 6. Role of the Jacobian term: first term alone on a wide grid
##    (the raw RSS of y^(lambda) scales like gm^(2(lambda - 1)), gm = geometric
##    mean of y, so without (lambda - 1) sum ln y a smaller lambda always wins
##    when gm > 1)
## ---------------------------------------------------------------------------
wide <- seq(-2, 2, by = 0.01)
first_term <- sapply(wide, function(lam) -(n / 2) * log(sum(qr.resid(qrX, bc_y(lam))^2) / n))
cat("=== 6. first term only (no Jacobian) ===\n")
cat("geometric mean of y =", format(exp(sum_log_y / n), digits = 6), "\n")
cat("argmax over [-2, 2] =", wide[which.max(first_term)], "\n")
