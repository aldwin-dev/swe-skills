#!/usr/bin/env python3
"""Search for the likeliest failure of a simulated system (Adaptive Stress Testing).

Needs: pip install cma numpy
Self-test on a toy tank:  ast_search.py --selftest
Real use:                 ast_search.py adapter.py --out results/

The adapter is a Python file that defines:
    N_DIST, N_SEG       disturbances, and time segments per disturbance
    run(z, workdir)     run the sim once and return the smallest normalized margin
                        to the limit being searched; <= 0 means the system failed.
                        z[i, k] is disturbance i in segment k, in standard deviations
                        from nominal. Raise an exception if the sim itself crashes.
"""
import argparse
import importlib.util
import json
import math
import sys
import tempfile
from multiprocessing.pool import ThreadPool
from pathlib import Path

import cma
import numpy as np

NO_FAILURE = 1e4  # ranks every non-failing run below every failing one
CRASHED = 1e6     # a sim crash is not a system failure; never steer toward it


def evaluate(adapter, z, workdir):
    workdir.mkdir(parents=True)
    rec = {"run": workdir.name, "z": z.tolist(), "margin": None, "error": None}
    try:
        margin = float(adapter.run(z, workdir))
        if not math.isfinite(margin):
            raise ValueError(f"margin is {margin}")
        rec["margin"] = margin
        # Failed: prefer likelier (assumes independent, normal disturbances).
        rec["cost"] = 0.5 * float(np.sum(z**2)) if margin <= 0 else NO_FAILURE + margin
    except Exception as e:
        rec["error"], rec["cost"] = repr(e), CRASHED
    return rec


def search(adapter, out, method, runs, popsize, jobs, seed, bound):
    shape = (adapter.N_DIST, adapter.N_SEG)
    n = shape[0] * shape[1]
    rng = np.random.default_rng(seed)
    es = None
    if method == "cma":
        es = cma.CMAEvolutionStrategy(np.zeros(n), 1.0, {
            "popsize": popsize, "bounds": [-bound, bound], "seed": seed, "verbose": -9})
    recs = []
    log_path = out / f"{method}-seed{seed}.jsonl"
    with ThreadPool(jobs) as pool, log_path.open("x") as log:
        while len(recs) < runs and not (es and es.stop()):
            zs = es.ask() if es else list(np.clip(rng.standard_normal((popsize, n)), -bound, bound))
            tasks = [(adapter, np.reshape(z, shape), out / f"{method}-seed{seed}-{len(recs) + i:05d}")
                     for i, z in enumerate(zs)]
            batch = pool.starmap(evaluate, tasks)
            if es:
                es.tell(zs, [r["cost"] for r in batch])
            for r in batch:
                log.write(json.dumps(r) + "\n")
            log.flush()
            recs += batch
    return recs


def summarize(method, recs):
    failed = [r for r in recs if r["margin"] is not None and r["margin"] <= 0]
    crashed = [r for r in recs if r["error"]]
    best = min(recs, key=lambda r: r["cost"])
    print(f"{method}: {len(recs)} runs, {len(failed)} failures, {len(crashed)} sim crashes")
    if crashed:
        print(f"  first crash: {crashed[0]['run']}: {crashed[0]['error']}")
    if failed:
        print(f"  likeliest failure: {best['run']} (0.5*|z|^2 = {best['cost']:.2f}, lower is likelier)")
    elif best["margin"] is not None:
        print(f"  no failure found (not proof of safety); closest: {best['run']}, margin {best['margin']:.3f}")
    return best


class ToyTank:
    """Self-test only. Not a physical model: pressure integrates heat leak and valve error."""
    N_DIST, N_SEG = 2, 10

    @staticmethod
    def run(z, workdir):
        p, worst = 0.0, 1.0
        for heat, valve in z.T:
            p = 0.9 * p + 0.1 * heat + 0.05 * valve
            worst = min(worst, 1.0 - p)
        return worst


def selftest():
    with tempfile.TemporaryDirectory() as d:
        out = Path(d)
        best = {}
        for method in ("random", "cma"):
            recs = search(ToyTank, out, method, 1600, 16, 4, 1, 4.0)
            best[method] = summarize(method, recs)
        # The toy is linear, so the likeliest failure is known exactly: 1 / (2 |a|^2).
        a2 = sum((0.1**2 + 0.05**2) * 0.9 ** (2 * k) for k in range(10))
        exact = 1 / (2 * a2)
        print(f"exact optimum: {exact:.2f}")
        assert best["cma"]["margin"] <= 0, "CMA-ES found no failure"
        assert best["cma"]["cost"] < 1.1 * exact, "CMA-ES is not near the known optimum"
        assert best["cma"]["cost"] < best["random"]["cost"], "CMA-ES did not beat random"

        class Broken(ToyTank):
            @staticmethod
            def run(z, workdir):
                return float("nan")
        recs = search(Broken, out, "random", 16, 16, 4, 2, 4.0)
        assert all(r["error"] and r["cost"] == CRASHED for r in recs), "NaN was not logged as a crash"
    print("selftest passed")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("adapter", nargs="?", type=Path)
    ap.add_argument("--out", type=Path, default=Path("ast-results"))
    ap.add_argument("--method", choices=["cma", "random"], default="cma")
    ap.add_argument("--runs", type=int, default=1600)
    ap.add_argument("--popsize", type=int, default=16)
    ap.add_argument("--jobs", type=int, default=8)
    ap.add_argument("--seed", type=int, default=1, help="1 or more")
    ap.add_argument("--bound", type=float, default=4.0, help="largest allowed |z|")
    ap.add_argument("--selftest", action="store_true")
    a = ap.parse_args()
    if a.selftest:
        return selftest()
    if not a.adapter:
        ap.error("give an adapter file, or --selftest")
    if a.seed < 1:
        ap.error("--seed must be 1 or more (cma treats 0 as 'use the clock')")
    spec = importlib.util.spec_from_file_location("adapter", a.adapter)
    adapter = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(adapter)
    a.out.mkdir(parents=True, exist_ok=True)
    recs = search(adapter, a.out.resolve(), a.method, a.runs, a.popsize, a.jobs, a.seed, a.bound)
    summarize(a.method, recs)


if __name__ == "__main__":
    sys.exit(main())
