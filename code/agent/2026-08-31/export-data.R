# -----------------------------------------------------------------------------
# Created : 2026-08-31
# File    : code/agent/2026-08-31/export-data.R
# Purpose : Write every dataset used in the lecture to plain CSV for the
#           download page. The audience does not use R, so pointing them at
#           data(trees) or faraway::gala is not an option -- each set has to be
#           a text file they can open in Excel.
#
#           gala is not on CRAN here and faraway is not installed; the copy is
#           read from a session scratchpad that will not survive, so writing it
#           into the repository is also what preserves it.
# -----------------------------------------------------------------------------

root <- "G:/Projects/regression-lecture-note"
out  <- file.path(root, "docs", "data")
dir.create(out, showWarnings = FALSE, recursive = TRUE)

w <- function(df, name) {
  path <- file.path(out, name)
  write.csv(df, path, row.names = FALSE, fileEncoding = "UTF-8")
  cat(sprintf("%-26s %4d x %2d  %6d B\n", name, nrow(df), ncol(df),
              file.info(path)$size))
}

## ---- ice cream: the running example --------------------------------------
ice <- read.csv(file.path(root, "references/cnu-regression-lecture-note",
                          "강의노트/R 예제/7장/ice.csv.csv"))
w(ice, "ice.csv")

## ---- Galton family heights: convert the tab-delimited original -----------
galton <- read.delim(file.path(root, "data/derived-data/galton-stata11.tab"),
                     stringsAsFactors = FALSE)
w(galton, "galton.csv")

## ---- black cherry trees (ch 01, curvature in the residuals) --------------
w(datasets::trees, "trees.csv")

## ---- Galapagos species (ch 05, Box-Cox) ---------------------------------
gala_rda <- file.path("C:/Users/user/AppData/Local/Temp/claude",
                      "g--Projects-regression-lecture-note",
                      "193236f0-e008-4bc6-b4a3-4409708d888c/scratchpad",
                      "alsm/faraway/data/gala.rda")
if (file.exists(gala_rda)) {
  load(gala_rda)
  gala <- data.frame(island = rownames(gala), gala, row.names = NULL)
  w(gala, "gala.csv")
} else {
  cat("gala.rda missing - gala.csv not written\n")
}

## ---- physical measurement example (ch 06, known measurement standard deviation) ---
# Values of alr4::physics (Weisberg 2014), checked against the CRAN alr4 1.0.7
# data file on 2026-11-26: the 4th x is 0.225 (0.255 was a typo inherited from
# make-lecture-figures.R), and the third column is the standard deviation of y.
phys <- data.frame(
  x = c(0.345, 0.287, 0.251, 0.225, 0.207, 0.186, 0.161, 0.132, 0.084, 0.060),
  y = c(367, 311, 295, 268, 253, 239, 220, 213, 193, 192),
  SD = c(17, 9, 9, 7, 7, 6, 6, 6, 5, 5)
)
w(phys, "physical-measurement.csv")

## ---- gamma-ray efficiency calibration (ch 06, relative uncertainty, WLS and GLS) ---
# Added 2026-12-01. Source: M.-C. Lepy (2018), "Fitting in gamma-ray
# spectrometry", ICRM Gamma-Ray Spectrometry Working Group course material,
# LNE-LNHB, slide 9; transcribed. 15 points of one 152Eu source: energy E in keV,
# full-energy-peak efficiency as a plain fraction (not x 10^-3), and its relative
# standard uncertainty in percent. Same values as the vectors E, eff and u_pct in
# code/agent/2026-11-30/make-ch06-efficiency-figures.R.
effcal <- data.frame(
  E_keV = c(121.8, 244.7, 344.3, 411.3, 444, 564.5, 688.6, 778.9, 867.4, 964.1,
            1086.5, 1112.1, 1212.9, 1299.8, 1408),
  efficiency = c(8.93e-3, 4.64e-3, 2.95e-3, 2.35e-3, 2.15e-3, 1.41e-3, 1.26e-3,
                 1.10e-3, 9.80e-4, 8.70e-4, 7.70e-4, 7.50e-4, 6.80e-4, 6.40e-4,
                 5.90e-4),
  u_percent = c(1.5, 1.8, 1.5, 3.6, 2.7, 12.3, 7.8, 1.5, 2.7, 1.5, 1.8, 1.8,
                5.4, 5.1, 1.5)
)
w(effcal, "efficiency-calibration.csv")
