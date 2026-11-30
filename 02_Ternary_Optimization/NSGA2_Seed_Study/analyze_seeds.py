"""Convergence metrics for NSGA-II populations (original run + extra seeds).

Same definitions as Appendix E of the manuscript:
  best error      = smallest max(relative error in E', relative error in tan d) in the population
  n within 5 %    = designs (of 100) with both relative errors <= 5 %
  hypervolume     = area dominated by the first front in the (tan d error, E' error) plane,
                    reference point (0.30, 0.30), divided by 0.09
Usage:  python analyze_seeds.py out.csv  label1=folder1  label2=folder2 ...
        (each folder holds NSGA2_Population_<k>.mat, k = 1..10; NSGA2_Population_0.mat = initial population if present)
"""
import sys, glob, os, re, csv
import numpy as np, scipy.io as sio

def hv2d(pts, ref=(0.30, 0.30)):
    """Area dominated by a set of 2-D points (minimisation) up to the reference point."""
    pts = np.array([p for p in pts if p[0] < ref[0] and p[1] < ref[1]])
    if len(pts) == 0: return 0.0
    pts = pts[np.argsort(pts[:, 0])]
    nd = []
    for x, y in pts:
        if not nd or y < nd[-1][1]: nd.append((x, y))
    area = 0.0
    for i, (x, y) in enumerate(nd):
        nx = nd[i + 1][0] if i + 1 < len(nd) else ref[0]
        area += (nx - x) * (ref[1] - y)
    return area

def metrics(path):
    m = sio.loadmat(path, squeeze_me=True, struct_as_record=False)
    pop = m['pop']
    C = np.array([p.Cost for p in pop], float)          # [tan d error, E' error]
    P = np.array([p.Position for p in pop], int)
    front = C[[i for i in range(len(C)) if not any((C[j] <= C[i]).all() and (C[j] < C[i]).any() for j in range(len(C)))]]
    return dict(best=100 * C.max(1).min(), n5=int((C.max(1) <= 0.05).sum()), hv=hv2d(front) / 0.09,
                nfront=len(front), P=P, C=C)

def mean_pixel_diff(P, C, tol=0.05):
    idx = np.where(C.max(1) <= tol)[0]
    U = np.unique(P[idx], axis=0)
    if len(U) < 2: return len(U), float('nan')
    d = [(U[i] != U[j]).sum() for i in range(len(U)) for j in range(i + 1, len(U))]
    return len(U), float(np.mean(d))

if __name__ == '__main__':
    out = sys.argv[1]
    runs = dict(a.split('=', 1) for a in sys.argv[2:])
    rows = []
    for lab, folder in runs.items():
        files = sorted(glob.glob(os.path.join(folder, 'NSGA2_Population_*.mat')),
                       key=lambda f: int(re.findall(r'_(\d+)\.mat', f)[0]))
        for f in files:
            k = int(re.findall(r'_(\d+)\.mat', f)[0]); r = metrics(f)
            nd, md = mean_pixel_diff(r['P'], r['C'])
            rows.append([lab, k, round(r['best'], 2), r['n5'], round(r['hv'], 3), r['nfront'], nd, round(md, 1) if md == md else ''])
    with open(out, 'w', newline='') as fh:
        w = csv.writer(fh); w.writerow(['run', 'generation', 'best_max_error_%', 'n_within_5%', 'hypervolume_norm', 'front_size', 'distinct_within_5%', 'mean_pixel_diff'])
        w.writerows(rows)
    for r in rows: print(*r)
