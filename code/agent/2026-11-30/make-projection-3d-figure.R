# Date        : 2026-11-30
# Description : Chapter 4 slide "모자행렬: 직교사영" (hat matrix as an orthogonal
#               projection), drawn in three dimensions. Replaces the 2-D sketch
#               fig-p05-projection.png (code/agent/2026-08-13/make-restructure-figures.R),
#               which drew the column space of X as a single horizontal line.
#
#               The picture is computed, not sketched. A toy data set with n = 3
#               observations and a design matrix with two columns (the intercept
#               column 1 and one predictor column x1) puts y in 3-D space and the
#               column space of X on a plane through the origin. H, y-hat and e are
#               computed from these numbers and the script checks X'e = 0 before
#               drawing. Colours and the title follow the fig-p05 block of
#               make-restructure-figures.R (blue y, green y-hat, orange e).
#
#               Toy data (hand-checkable):
#                 1  = (1, 1, 1)',  x1 = (3, 1, 0)',  y = (3, 0, 2)'
#                 X'X = [3 4; 4 10],  X'y = (5, 9)',  det(X'X) = 14,
#                 b = (X'X)^{-1} X'y = [10 -4; -4 3] (5, 9)' / 14 = (1, 0.5)'
#                 y-hat = 1*1 + 0.5*x1 = (2.5, 1.5, 1)'
#                 e = y - y-hat = (0.5, -1.5, 1)',  1'e = 0,  x1'e = 0
#               The observation order puts x1 on the near side of the plane in
#               the chosen view, so its arrow does not cross the y / y-hat / e
#               triangle. View: persp() camera with theta = 0, phi = 40, d = 3.
#
#               Run from the project root:
#                 Rscript code/agent/2026-11-30/make-projection-3d-figure.R
#               Output:
#                 output/agent/2026-11-30/fig-p05-projection-3d.png
# File        : make-projection-3d-figure.R

FIG_DIR <- "output/agent/2026-11-30"
dir.create(FIG_DIR, recursive = TRUE, showWarnings = FALSE)

# Palette copied from make-restructure-figures.R
COL_BLUE   <- "#2a78d6"
COL_ORANGE <- "#eb6834"
COL_AQUA   <- "#1baf7a"
INK2       <- "#52514e"

## ---- toy data, hat matrix, fitted values and residuals ----------------------

X <- cbind(one = c(1, 1, 1), x1 = c(3, 1, 0))     # 3 x 2 design matrix
y <- c(3, 0, 2)                                    # response, a point in 3-D
H <- X %*% solve(t(X) %*% X) %*% t(X)              # 3 x 3 hat matrix
b    <- drop(solve(t(X) %*% X, t(X) %*% y))        # (1, 0.5)
yhat <- drop(H %*% y)                              # (2.5, 1.5, 1) = X b
e    <- y - yhat                                   # (0.5, -1.5, 1) = (I - H) y

# Checks printed to the console: e is orthogonal to both columns of X, hence to
# the whole plane they span, and y-hat equals X b.
cat("b                =", b, "\n")
cat("y-hat = H y      =", yhat, "\n")
cat("e = (I - H) y    =", e, "\n")
cat("X'e              =", drop(t(X) %*% e), "\n")
cat("max |X'e|        =", max(abs(t(X) %*% e)), "\n")
cat("max |H y - X b|  =", max(abs(yhat - X %*% b)), "\n")
stopifnot(max(abs(t(X) %*% e)) < 1e-12)

# Another point of the column space, X b2 with b2 != b, to show that it lies
# farther from y than y-hat does (Pythagoras: |y - X b2|^2 = |e|^2 + |y-hat - X b2|^2).
# It is placed on the near side of the plane: a point on the far side would have
# its dashed line foreshortened on screen and look shorter than e.
b2   <- c(0.5, 1.1)
cand <- drop(X %*% b2)                             # (3.8, 1.6, 0.5)
cat("|e|              =", sqrt(sum(e^2)), "\n")
cat("|y - X b2|       =", sqrt(sum((y - cand)^2)), "\n")

## ---- 3-D to 2-D projection ------------------------------------------------------

# Rotate the world coordinates into an orthonormal frame (q1, q2, nv) in which
# the column space is the floor z = 0: q1 points along y-hat, nv is the unit
# normal on the side of y, and q2 = nv x q1 is the other in-plane direction,
# which makes the frame right-handed. The change of frame is therefore a
# rotation (determinant +1, printed below), so every length and angle is kept
# and the picture is not a mirror image; only the camera moves.
q1 <- yhat / sqrt(sum(yhat^2))
nv <- e / sqrt(sum(e^2))
q2 <- c(nv[2] * q1[3] - nv[3] * q1[2],             # cross product nv x q1
        nv[3] * q1[1] - nv[1] * q1[3],
        nv[1] * q1[2] - nv[2] * q1[1])
cat("det(q1, q2, nv)  =", det(cbind(q1, q2, nv)), "\n")
to_frame <- function(v) c(sum(v * q1), sum(v * q2), sum(v * nv))

# One fixed perspective camera for every element: persp() with an empty surface
# sets up the viewing matrix, trans3d() maps any 3-D frame point through it.
fig_path <- file.path(FIG_DIR, "fig-p05-projection-3d.png")
png(fig_path, width = 1500, height = 920, res = 230)   # res sized for a ~650 px slide column
par(mar = c(0.5, 0.5, 3.2, 0.5))

# Plane patch: a rectangle of the column space in frame coordinates (z = 0)
patch <- cbind(c(-0.5, 4.5, 4.5, -0.5), c(-1.7, -1.7, 1.5, 1.5), 0)
lims  <- apply(rbind(patch, to_frame(y)), 2, range)

pm <- persp(x = lims[, 1], y = lims[, 2], z = matrix(0, 2, 2), zlim = lims[, 3],
            theta = 0, phi = 40, d = 3, scale = FALSE,
            border = NA, col = NA, box = FALSE,
            main = "Fitted Values Are an Orthogonal Projection of y")
p2 <- function(v) { f <- to_frame(v); trans3d(f[1], f[2], f[3], pm) }

# persp() sizes the window for its whole bounding box; zoom onto the drawing
# instead, keeping a 1:1 aspect ratio so projected angles are not stretched.
pp <- trans3d(patch[, 1], patch[, 2], patch[, 3], pm)
py <- p2(y)
plot.window(xlim = range(pp$x, py$x), ylim = range(pp$y, py$y), asp = 1)
seg <- function(a, b, ...) { pa <- p2(a); pb <- p2(b); segments(pa$x, pa$y, pb$x, pb$y, ...) }
arr <- function(a, b, ...) { pa <- p2(a); pb <- p2(b); arrows(pa$x, pa$y, pb$x, pb$y, ...) }
lab <- function(v, ...) { pv <- p2(v); text(pv$x, pv$y, ...) }

# column space of X: shaded plane
polygon(pp$x, pp$y, col = "#eeede8", border = INK2, lwd = 1.5)
text(pp$x[1], pp$y[1], "column space of X", col = INK2, cex = 1.05, adj = c(-0.08, -0.9))

# the two columns of X that span the plane: thin arrows
o <- c(0, 0, 0)
arr(o, X[, 1], col = INK2, lwd = 2, length = 0.10)
arr(o, X[, 2], col = INK2, lwd = 2, length = 0.10)
lab(X[, 1], expression(bold(1)), col = INK2, cex = 1.25, adj = c(-0.4, 0.9))
lab(X[, 2], expression(bold(x)[1]), col = INK2, cex = 1.25, adj = c(-0.3, 0.2))

# another point of the plane and its (longer) distance to y
seg(cand, y, col = INK2, lwd = 2, lty = 2)
pc <- p2(cand)
points(pc$x, pc$y, pch = 21, bg = "white", col = INK2, cex = 1.3, lwd = 2)
text(pc$x, pc$y, "another point", col = INK2, cex = 1.05, adj = c(0.5, 1.9))

# y, its projection y-hat and the residual e
arr(o, yhat, col = COL_AQUA,   lwd = 4, length = 0.14)
arr(yhat, y, col = COL_ORANGE, lwd = 4, length = 0.14)
arr(o, y,    col = COL_BLUE,   lwd = 4, length = 0.14)

# right-angle marker at the foot y-hat, between the green and orange arrows
s  <- 0.25
c1 <- yhat - s * q1; c2 <- c1 + s * nv; c3 <- yhat + s * nv
seg(c1, c2, col = INK2, lwd = 2); seg(c2, c3, col = INK2, lwd = 2)

lab(y * 0.8, "y", col = COL_BLUE, cex = 1.6, font = 2, adj = c(0.5, -0.6))
lab(yhat * 0.72, expression(hat(y) == H * y), col = COL_AQUA, cex = 1.4, adj = c(0.5, 1.4))
lab(yhat + 0.5 * e, expression(e == (I - H) * y), col = COL_ORANGE, cex = 1.4,
    adj = c(1.08, 0.5))

invisible(dev.off())
cat("figure written to", fig_path, "\n")
