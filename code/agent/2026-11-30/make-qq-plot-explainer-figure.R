# Date        : 2026-11-30
# Description : Conceptual normal Q-Q panel for chapter 5 (Diagnosis) of the
#               KINS lecture, slide "정규 Q-Q 그림: 만드는 법과 읽는 법", placed
#               right after "진단 그림 4종 읽는 법". The previous slide shows the
#               Q-Q panel of the ice cream full model with one bullet of text;
#               this figure names the shapes a Q-Q plot can take.
#
#               What each panel plots is exactly what the Q-Q panel of the
#               four-plot diagnostic shows (stats:::plot.lm, which = 2):
#                 - y axis: studentized residuals r_i = e_i / (sigma-hat sqrt(1 - h_ii)),
#                   sorted from smallest to largest;
#                 - x axis: standard normal quantiles qnorm(ppoints(n)), where
#                   ppoints(n) = (i - a) / (n + 1 - 2a), a = 3/8 if n <= 10 and
#                   a = 1/2 otherwise (R help page ?ppoints). For n = 30 and
#                   n = 160 this is (i - 0.5) / n;
#                 - reference line: qqline(), the straight line through the
#                   first and third quartiles of the residuals and of the
#                   standard normal (R help page ?qqnorm).
#               To get genuine studentized residuals, every panel fits a
#               straight line y = 2 + 0.5 x + error to x = 1..10 (equally spaced)
#               and takes rstandard() of that fit; only the error distribution
#               changes from panel to panel:
#                 (a) normal errors, N(0, 1), n = 30 (the size of the ice cream
#                     data). Grey band = pointwise 2.5% and 97.5% quantiles of
#                     the sorted studentized residuals over 2000 further data
#                     sets with N(0, 1) errors and the same x (a simulated
#                     envelope). It shows how far the points wander from the
#                     line by chance alone when the errors ARE normal.
#                 (b) heavy tails: Student t with 3 degrees of freedom, n = 160
#                 (c) right-skewed: exponential with rate 1, shifted by -1 so
#                     its mean is 0, n = 160
#                 (d) one outlier: N(0, 1) errors, n = 160, with one error
#                     (the middle observation in x) set to +6
#               Panels (b)-(d) use n = 160, the n of the six-shape residual
#               figure on the same deck (residual-pattern-figure.R), so that
#               each shape is unambiguous. At n = 30 a t(3) sample often looks
#               close to normal (checked while drafting: one draw gave a
#               Shapiro-Wilk p of 0.074), which is the point panel (a) makes.
#               WHICH draw is shown: a single random draw can be atypical (the
#               first draft's normal n = 30 sample had Shapiro-Wilk p = 0.043
#               and looked skewed). Instead of trying seeds until a picture
#               looks right, every panel draws 2000 error vectors from its
#               distribution and shows the one whose Shapiro-Wilk W is the
#               median of the 2000, i.e. a typical draw. The seed is fixed once
#               below and was not tuned.
#               Palette, fonts and the two-line panel title (bold name, red
#               verdict) follow code/agent/2026-11-26/residual-pattern-figure.R.
#               Writes output/agent/2026-11-30/fig-m05-qq-patterns.png
#               Run: Rscript code/agent/2026-11-30/make-qq-plot-explainer-figure.R
# File        : make-qq-plot-explainer-figure.R

set.seed(20261130)

out_dir <- "g:/Projects/regression-lecture-note/output/agent/2026-11-30"
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

## Studentized residuals of a straight-line fit whose errors are `err`
stud_resid <- function(err) {
  x <- seq(1, 10, length.out = length(err))
  y <- 2 + 0.5 * x + err
  rstandard(lm(y ~ x))
}

## A typical error vector: of `reps` draws of size n from gen(), the one whose
## studentized residuals have the median Shapiro-Wilk W
typical_err <- function(gen, n, reps = 2000) {
  errs <- replicate(reps, gen(n))                       # n x reps matrix
  w <- apply(errs, 2, function(e) shapiro.test(stud_resid(e))$statistic)
  errs[, order(w)[reps / 2]]
}

## The four error series
n_small <- 30
n_big   <- 160
err_out <- typical_err(rnorm, n_big)
err_out[n_big / 2] <- 6                     # one error 6 SD above zero
err <- list(normal  = typical_err(rnorm, n_small),
            heavy   = typical_err(function(n) rt(n, df = 3), n_big),
            skew    = typical_err(function(n) rexp(n, rate = 1) - 1, n_big),
            outlier = err_out)

## Envelope for panel (a): 2000 data sets with N(0, 1) errors, n = 30
sims <- replicate(2000, sort(stud_resid(rnorm(n_small))))
band_lo <- apply(sims, 1, quantile, 0.025)
band_hi <- apply(sims, 1, quantile, 0.975)

titles  <- c(normal  = "(a) Normal errors",
             heavy   = "(b) Heavy tails",
             skew    = "(c) Right-skewed",
             outlier = "(d) One outlier")
verdict <- c(normal  = "ends wander inside the band",
             heavy   = "both ends bend away: S shape",
             skew    = "both ends above: bowl shape",
             outlier = "one point far above the line")
## Error distribution and n, printed inside each panel (top left)
source_lab <- c(normal  = "normal, n = 30",
                heavy   = "t with 3 df, n = 160",
                skew    = "exponential, n = 160",
                outlier = "normal + 1 outlier, n = 160")

png(file.path(out_dir, "fig-m05-qq-patterns.png"),
    width = 2000, height = 700, res = 150)
## cex = 1 must come after mfrow: a 1 x 4 layout otherwise shrinks every axis
## label and tick number to 0.66, which is unreadable at slide width (checked
## on the rendered slide, 2026-11-30)
op <- par(mfrow = c(1, 4), cex = 1, mar = c(3.9, 3.9, 4.6, 0.8),
          mgp = c(2.4, 0.7, 0))

for (k in names(err)) {
  r  <- stud_resid(err[[k]])
  rs <- sort(r)
  z  <- qnorm(ppoints(length(r)))           # theoretical quantiles
  ylim <- range(rs, if (k == "normal") c(band_lo, band_hi))
  ylim <- ylim + c(-0.15, 0.12) * diff(ylim) # room for the legend in (a)
  plot(z, rs, type = "n", ylim = ylim, xlab = "Theoretical quantile",
       ylab = "Standardized residual")
  if (k == "normal") {
    polygon(c(z, rev(z)), c(band_lo, rev(band_hi)), col = "grey87", border = NA)
    legend("bottomright", bty = "n", cex = 1.0, fill = "grey87",
           border = NA, legend = "95% range, normal errors")
  }
  qqline(r, col = "#C44E52", lwd = 2.4)
  points(z, rs, pch = 16, col = "#4C72B0", cex = if (k == "normal") 1.3 else 0.85)
  box()
  mtext(source_lab[[k]], side = 3, line = -1.6, adj = 0.06, cex = 0.92,
        col = "grey30")
  mtext(titles[[k]], side = 3, line = 2.4, cex = 1.3, font = 2)
  mtext(verdict[[k]], side = 3, line = 0.7, cex = 1.05, col = "#C44E52")
}
par(op)
invisible(dev.off())

cat("figure written:", file.path(out_dir, "fig-m05-qq-patterns.png"), "\n")

## Printed so the shape descriptions on the slide are not merely asserted.
## dev = sorted residual minus the quartile reference line at the same z.
## Heavy tails: dev < 0 at the low end and > 0 at the high end (S shape).
## Right skew : dev > 0 at both ends and < 0 near the middle (bowl shape).
## Outlier    : dev large at the high end only.
cat("\n=== deviation from the quartile line (smallest, median, largest point) ===\n")
for (k in names(err)) {
  r  <- stud_resid(err[[k]])
  rs <- sort(r)
  z  <- qnorm(ppoints(length(r)))
  q  <- quantile(r, c(0.25, 0.75))
  slope <- diff(q) / diff(qnorm(c(0.25, 0.75)))
  dev <- rs - (q[[1]] - slope * qnorm(0.25) + slope * z)
  m <- ceiling(length(r) / 2)
  cat(sprintf("%-8s n = %3d  dev(low) = %+.2f  dev(mid) = %+.2f  dev(high) = %+.2f  Shapiro-Wilk p = %.3g\n",
              k, length(r), dev[1], dev[m], dev[length(r)], shapiro.test(r)$p.value))
}

cat("\n=== panel (a): ppoints(30) and the grey band at both ends ===\n")
cat(sprintf("ppoints(30) == (i - 0.5)/30 : %s\n",
            isTRUE(all.equal(ppoints(30), ((1:30) - 0.5) / 30))))
cat(sprintf("p_1 = 1/60 = %.4f   z_1 = qnorm(1/60) = %.3f   z_30 = %.3f\n",
            ppoints(30)[1], qnorm(ppoints(30))[1], qnorm(ppoints(30))[30]))
cat(sprintf("band at the smallest point: [%.2f, %.2f]\n", band_lo[1], band_hi[1]))
cat(sprintf("band at the largest point : [%.2f, %.2f]\n", band_lo[30], band_hi[30]))
cat(sprintf("band at the median point  : [%.2f, %.2f]\n", band_lo[15], band_hi[15]))
