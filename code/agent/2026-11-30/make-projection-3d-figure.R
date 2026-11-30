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
#
#               Revision (same day): the first version looked flat. Its camera
#               looked straight across y-hat, so y-hat ran along the screen
#               horizontal and e stood at a screen right angle to it, like a 2-D
#               sketch. Now y-hat is turned on the floor towards the viewer
#               (ALPHA), the camera looks down at the floor at a low angle (PHI)
#               with a stronger perspective (DIST 2.2, was 3), the floor carries a grid whose
#               lines converge, arrowheads are 3-D triangles (flat on the floor
#               for 1, x1 and y-hat, upright for y and e), and the foot of the
#               perpendicular is marked. The new view is also taller, so the
#               figure fills more of its slide column.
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
# Its on-screen distance to y is printed and checked at the end: it must exceed
# that of e, so that perspective does not make the longer distance look shorter.
b2   <- c(0.5, 1.1)
cand <- drop(X %*% b2)                             # (3.8, 1.6, 0.5)
cat("|e|              =", sqrt(sum(e^2)), "\n")
cat("|y - X b2|       =", sqrt(sum((y - cand)^2)), "\n")

## ---- 3-D to 2-D projection ------------------------------------------------------

# Rotate the world coordinates into an orthonormal frame (f1, f2, nv) in which
# the column space is the floor z = 0 and nv, the unit normal on the side of y,
# points up. q1 is the unit vector along y-hat and q2 = nv x q1 the other floor
# direction; the floor axes f1, f2 are q1, q2 turned by ALPHA about nv, which
# sets where y-hat points on the floor as the camera sees it. The change of
# frame is a rotation (determinant +1, printed below), so every length and angle
# is kept and the picture is not a mirror image; only the camera moves.
cross <- function(a, b) c(a[2] * b[3] - a[3] * b[2],
                          a[3] * b[1] - a[1] * b[3],
                          a[1] * b[2] - a[2] * b[1])
q1 <- yhat / sqrt(sum(yhat^2))
nv <- e / sqrt(sum(e^2))
q2 <- cross(nv, q1)

# View, chosen by comparing a grid of candidates. ALPHA = 34 degrees turns y-hat
# towards the viewer, so the foot of the perpendicular and e are on the near
# side, large, and the drawing is tall enough to fill its slide column. The
# camera looks down at PHI = 32 degrees (low enough for the plane to read as a
# floor) with perspective distance DIST = 2.2 (the grid lines visibly converge).
ALPHA <- 34 * pi / 180; PHI <- 32; DIST <- 2.2
f1 <-  cos(ALPHA) * q1 + sin(ALPHA) * q2
f2 <- -sin(ALPHA) * q1 + cos(ALPHA) * q2
cat("det(f1, f2, nv)  =", det(cbind(f1, f2, nv)), "\n")
to_frame <- function(v) c(sum(v * f1), sum(v * f2), sum(v * nv))
fl <- function(u, v) u * f1 + v * f2               # floor point (u, v), world coordinates

# Floor patch: a rectangle of the column space around the origin, the columns of
# X, y-hat and the other point, with room for their labels; f2 points away from
# the camera, so the rectangle is seen as a trapezoid.
o  <- c(0, 0, 0)
fp <- t(sapply(list(o, X[, 1], X[, 2], yhat, cand), to_frame))
u_rng <- range(fp[, 1]) + c(-0.35, 0.4)
v_rng <- range(fp[, 2]) + c(-0.55, 0.4)
patch <- cbind(u_rng[c(1, 2, 2, 1)], v_rng[c(1, 1, 2, 2)], 0)
lims  <- apply(rbind(patch, to_frame(y)), 2, range)

fig_path <- file.path(FIG_DIR, "fig-p05-projection-3d.png")
png(fig_path, width = 1500, height = 1180, res = 230)   # res sized for a ~630 px slide column
par(mar = c(0.2, 0.2, 2.2, 0.2))

# One fixed perspective camera for every element: persp() with an empty surface
# sets up the viewing matrix, trans3d() maps any 3-D frame point through it.
pm <- persp(x = lims[, 1], y = lims[, 2], z = matrix(0, 2, 2), zlim = lims[, 3],
            theta = 0, phi = PHI, d = DIST, scale = FALSE,
            border = NA, col = NA, box = FALSE,
            main = "Fitted Values Are an Orthogonal Projection of y")
p2 <- function(v) { f <- to_frame(v); trans3d(f[1], f[2], f[3], pm) }

# persp() sizes the window for its whole bounding box; zoom onto the drawing
# instead, keeping a 1:1 aspect ratio so projected angles are not stretched.
pp <- trans3d(patch[, 1], patch[, 2], patch[, 3], pm)
py <- p2(y)
plot.window(xlim = range(pp$x, py$x), ylim = range(pp$y, py$y), asp = 1)
seg <- function(a, b, ...) { pa <- p2(a); pb <- p2(b); segments(pa$x, pa$y, pb$x, pb$y, ...) }
lab <- function(v, ...) { pv <- p2(v); text(pv$x, pv$y, ...) }

# Arrow from a to b (world coordinates) whose head is a 3-D triangle lying in
# the plane with unit normal n: flat on the floor (n = nv) for arrows in the
# column space, upright in the sheet of y-hat and e (n = q2) for y and e.
arrow3 <- function(a, b, n, col, lwd, len = 0.28, half = 0.11) {
  u  <- (b - a) / sqrt(sum((b - a)^2))
  w  <- cross(n, u)                                # in the plane, orthogonal to u
  bs <- b - len * u                                # base of the head
  seg(a, bs + 0.3 * len * u, col = col, lwd = lwd)
  hd <- rbind(unlist(p2(b)), unlist(p2(bs + half * w)), unlist(p2(bs - half * w)))
  polygon(hd[, 1], hd[, 2], col = col, border = col, lwd = 1)
}

# column space of X: shaded floor, a grid one unit apart, a darker border
polygon(pp$x, pp$y, col = "#e7e5dd", border = NA)
for (u in ceiling(u_rng[1]):floor(u_rng[2])) seg(fl(u, v_rng[1]), fl(u, v_rng[2]), col = "#c4c1b6", lwd = 1.2)
for (v in ceiling(v_rng[1]):floor(v_rng[2])) seg(fl(u_rng[1], v), fl(u_rng[2], v), col = "#c4c1b6", lwd = 1.2)
polygon(pp$x, pp$y, border = INK2, lwd = 2)
text(pp$x[1], pp$y[1], "column space of X", col = INK2, cex = 1.05, adj = c(-0.12, -1))

# the two columns of X that span the plane: thin arrows lying on the floor
arrow3(o, X[, 1], nv, col = INK2, lwd = 2, len = 0.2, half = 0.07)
arrow3(o, X[, 2], nv, col = INK2, lwd = 2, len = 0.2, half = 0.07)
lab(X[, 1], expression(bold(1)), col = INK2, cex = 1.35, adj = c(-0.5, 0.4))
lab(X[, 2], expression(bold(x)[1]), col = INK2, cex = 1.35, adj = c(-0.3, 0.6))

# y-hat on the floor
arrow3(o, yhat, nv, col = COL_AQUA, lwd = 4)

# another point of the plane and its (longer) distance to y
seg(cand, y, col = INK2, lwd = 2, lty = 2)
pc <- p2(cand)
points(pc$x, pc$y, pch = 21, bg = "white", col = INK2, cex = 1.3, lwd = 2)
text(pc$x, pc$y, "another point", col = INK2, cex = 1.05, adj = c(0.5, 1.9))

# y and the residual e rise out of the floor: thicker
arrow3(yhat, y, q2, col = COL_ORANGE, lwd = 5, len = 0.22, half = 0.085)
arrow3(o, y,    q2, col = COL_BLUE,   lwd = 5, len = 0.22, half = 0.085)

# right-angle marker at the foot y-hat, upright in the sheet of y-hat and e
s  <- 0.36
c1 <- yhat - s * q1; c2 <- c1 + s * nv; c3 <- yhat + s * nv
seg(c1, c2, col = INK2, lwd = 2); seg(c2, c3, col = INK2, lwd = 2)

# foot of the perpendicular from y
pfoot <- p2(yhat)
points(pfoot$x, pfoot$y, pch = 21, bg = INK2, col = "white", cex = 1.4, lwd = 1.5)

lab(y * 0.55, "y", col = COL_BLUE, cex = 1.6, font = 2, adj = c(0.5, -0.5))
lab(yhat * 0.6, expression(hat(y) == H * y), col = COL_AQUA, cex = 1.4, adj = c(0.2, 1.9))
lab(yhat + 0.78 * e, expression(e == (I - H) * y), col = COL_ORANGE, cex = 1.4,
    adj = c(1.08, 0.5))

# on-screen lengths of e and of the dashed line (same user units)
scr_len <- function(a, b) { pa <- p2(a); pb <- p2(b); sqrt((pa$x - pb$x)^2 + (pa$y - pb$y)^2) }
cat("screen |e|       =", scr_len(yhat, y), "\n")
cat("screen |y - Xb2| =", scr_len(cand, y), "\n")
stopifnot(scr_len(cand, y) > scr_len(yhat, y))

invisible(dev.off())
cat("figure written to", fig_path, "\n")
