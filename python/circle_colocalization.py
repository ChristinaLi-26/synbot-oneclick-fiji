"""Circle-approximation colocalization used by Syn_Bot (illustration of the geometry, Project 2).

Each thresholded punctum of area A is replaced by a circle of radius r = sqrt(A / pi) at its centroid.
A red (post-synaptic) and a green (pre-synaptic) punctum colocalize when d_ij < r_i + r_j.
Run:  python circle_colocalization.py     (simulates puncta, checks the lens-area formula by Monte Carlo)
"""
import numpy as np


def radius(area):
    return np.sqrt(np.asarray(area) / np.pi)


def colocalized_pairs(red_xy, red_area, green_xy, green_area):
    """Indices (i, j) of red/green puncta whose circles overlap."""
    rr, rg = radius(red_area), radius(green_area)
    d = np.linalg.norm(red_xy[:, None, :] - green_xy[None, :, :], axis=2)
    i, j = np.nonzero(d < rr[:, None] + rg[None, :])
    return list(zip(i, j))


def overlap_area(ri, rj, d):
    """Intersection ('lens') area of two circles."""
    if d >= ri + rj:
        return 0.0
    if d <= abs(ri - rj):
        return np.pi * min(ri, rj) ** 2
    a = ri**2 * np.arccos((d**2 + ri**2 - rj**2) / (2 * d * ri))
    b = rj**2 * np.arccos((d**2 + rj**2 - ri**2) / (2 * d * rj))
    c = .5 * np.sqrt((-d + ri + rj) * (d + ri - rj) * (d - ri + rj) * (d + ri + rj))
    return a + b - c


if __name__ == "__main__":
    rng = np.random.default_rng(0)
    red_xy, green_xy = rng.uniform(0, 512, (300, 2)), rng.uniform(0, 512, (400, 2))
    red_a, green_a = rng.uniform(4, 40, 300), rng.uniform(4, 40, 400)   # min puncta size 4 px
    pairs = colocalized_pairs(red_xy, red_a, green_xy, green_a)
    print("synapses (colocalized pairs):", len(pairs))
    # Monte-Carlo check of the lens formula
    ri, rj, d = 4.0, 3.0, 5.0
    pts = rng.uniform(-8, 12, (400000, 2))
    mc = np.mean((np.hypot(*pts.T) < ri) & (np.hypot(pts[:, 0] - d, pts[:, 1]) < rj)) * 20 * 20
    print("lens area formula %.2f  vs  Monte Carlo %.2f" % (overlap_area(ri, rj, d), mc))
