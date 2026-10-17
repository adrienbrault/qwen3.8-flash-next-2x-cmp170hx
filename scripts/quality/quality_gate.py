#!/usr/bin/env python3
"""Quality gate (2026-10-17): every arm vs REF, with NULL (REF's config booted again) as the noise floor.

Usage: quality_gate.py OUTDIR REF NULL CAND [CAND ...]
Reads OUTDIR/{dense,depth,dec0,dec30k}-ARM.jsonl written by quality.sh, runs fidelity_compare.py (dense, depth) and
decode_fidelity.py compare (greedy), applies the bars pre-registered in README.md and prints one VERDICT line per
candidate. Missing data fails the bar that needs it.
"""
import json, os, subprocess, sys
from math import comb

D = os.path.dirname(os.path.abspath(__file__))


def fid(outdir, kind, ref, arm):
    j = os.path.join(outdir, f"cmp-{kind}-{arm}.json")
    p = subprocess.run([sys.executable, os.path.join(D, "fidelity_compare.py"), "--ref",
                        os.path.join(outdir, f"{kind}-{ref}.jsonl"), "--arm", os.path.join(outdir, f"{kind}-{arm}.jsonl"),
                        "--label", f"{kind} {ref}->{arm}", "--depth-bins", "0,16000,64000,262144", "--json", j],
                       capture_output=True, text=True)
    open(os.path.join(outdir, f"cmp-{kind}-{arm}.txt"), "w").write(p.stdout + p.stderr)
    return json.load(open(j)) if p.returncode == 0 and os.path.exists(j) else None


def dec(outdir, kind, ref, arm):
    p = subprocess.run([sys.executable, os.path.join(D, "decode_fidelity.py"), "compare",
                        os.path.join(outdir, f"{kind}-{ref}.jsonl"), os.path.join(outdir, f"{kind}-{arm}.jsonl")],
                       capture_output=True, text=True)
    try:
        return json.loads(p.stdout.strip().splitlines()[-1])
    except Exception:
        return None


def fisher_worse(a, n1, b, n2):
    """One-sided Fisher exact p that the candidate's event rate (a/n1) exceeds NULL's (b/n2)."""
    K, N = a + b, n1 + n2
    p = lambda x: comb(n1, x) * comb(n2, K - x) / comb(N, K)
    return sum(p(x) for x in range(a, min(K, n1) + 1))


def metrics(outdir, ref, arm):
    m = {}
    d = fid(outdir, "dense", ref, arm)
    if d:
        m["ppl_delta_pct"] = 100.0 * (d["ppl_arm"] - d["ppl_ref"]) / d["ppl_ref"]
        m["top1_agreement_pct"] = 100.0 * d["top1_agreement"]
        m["kl_mean"] = d["kl_trunc_mean"]
        c = d["buckets"].get("certain")
        m["certain_flip_pct"] = 100.0 * c["rate"] if c else None
    z = fid(outdir, "depth", ref, arm)
    if z:
        deep = [v for k, v in z["depth"].items() if int(k) >= 64000]
        n = sum(v["n"] for v in deep)
        m["deep_flip_pct"] = 100.0 * sum(v["flips"] for v in deep) / n if n else None
        m["deep_flips"], m["deep_n"] = sum(v["flips"] for v in deep), n
        m["depth_top1_agreement_pct"] = 100.0 * z["top1_agreement"]
    agree = 0; have = True
    for k in ("dec0", "dec30k"):
        g = dec(outdir, k, ref, arm)
        if not g or g.get("missing_one_side") or not g.get("chunks"):
            have = False
            continue
        m[f"{k}_agree"] = f'{g["fully_agreeing"]}/{g["chunks"]}'
        agree += g["fully_agreeing"]; total = m.get("greedy_n", 0) + g["chunks"]; m["greedy_n"] = total
    m["greedy_agree"] = agree if have else None
    return m


def main():
    if len(sys.argv) < 5:
        print("Usage: quality_gate.py OUTDIR REF NULL CAND [CAND ...]", file=sys.stderr)
        return 2
    failed = False
    outdir, ref, null, cands = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4:]
    nm = metrics(outdir, ref, null)
    print("NULL", null, json.dumps(nm))
    for cand in cands:
        cm = metrics(outdir, ref, cand)
        print("CAND", cand, json.dumps(cm))
        bars = []  # (name, value, limit, margin) with "value <= limit" passing
        if nm.get("ppl_delta_pct") is not None:
            lim = max(2 * abs(nm["ppl_delta_pct"]), 0.5)
            bars.append(("ppl_delta_pct", cm.get("ppl_delta_pct"), lim, lim))
        if nm.get("certain_flip_pct") is not None:
            bars.append(("certain_flip_pct", cm.get("certain_flip_pct"), nm["certain_flip_pct"] + 0.10, 0.10))
        # r2 (2026-10-17, pre-registered before r2 data): the sparse depth and greedy checks are significance tests vs
        # NULL (one-sided Fisher p >= 0.05 passes). R1's +1 pt depth margin was smaller than one flip;
        # its greedy margin allowed three fewer agreeing chunks.
        if nm.get("deep_n") and cm.get("deep_n"):
            p = fisher_worse(cm["deep_flips"], cm["deep_n"], nm["deep_flips"], nm["deep_n"])
            bars.append(("deep_flips_fisher_p_ge_0.05", -p, -0.05, 0.0125))  # BORDERLINE = 0.025 < p < 0.05
        if nm.get("greedy_agree") is not None and cm.get("greedy_agree") is not None:
            p = fisher_worse(cm["greedy_n"] - cm["greedy_agree"], cm["greedy_n"], nm["greedy_n"] - nm["greedy_agree"], nm["greedy_n"])
            bars.append(("greedy_diverged_fisher_p_ge_0.05", -p, -0.05, 0.0125))
        # Require all four checks even when a probe stage or NULL data is absent.
        expected = ("ppl_delta_pct", "certain_flip_pct", "deep_flips_fisher_p_ge_0.05",
                    "greedy_diverged_fisher_p_ge_0.05")
        present = {bar[0] for bar in bars}
        bars.extend((name, None, 0, 0) for name in expected if name not in present)
        missed = []
        for name, v, lim, margin in bars:
            ok = v is not None and v <= lim
            print(f"  BAR {name}: {v if v is None else round(v, 4)} <= {round(lim, 4)} {'ok' if ok else 'MISS'}")
            if not ok:
                missed.append((name, v, lim, margin))
        if not bars:
            verdict = "FAIL (no NULL data)"
        elif not missed:
            verdict = "PASS"
        elif len(missed) == 1 and missed[0][1] is not None and missed[0][1] - missed[0][2] < 2 * missed[0][3]:
            verdict = f"BORDERLINE ({missed[0][0]})"
        else:
            verdict = "FAIL (" + ", ".join(m[0] for m in missed) + ")"
        print(f"VERDICT {cand}: {verdict}")
        failed |= verdict != "PASS"
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
