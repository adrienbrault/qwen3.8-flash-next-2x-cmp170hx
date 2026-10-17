# Early PLE submit + bit-identical fusions, interleaved x2 (2026-10-16 21:42Z, candidate image from historical patch 61541115)

Results directory: `2026-10-16T2142Z-flashnext-vllm-screen`. This is a sanitized copy of the original round note; historical decisions describe that round.

Arms (all PP2, 32 seqs, 20 GiB KV, chunk cap 4), order control, early, fuse, both, then again. Per stream c1 / c4 / c8 (thinking on, prose; c8 mixed) and probe code / structured / prose (thinking off, 400 tokens), mean of r1 and r2:

| arm | c1 | c4 | c8 total | code | structured | prose |
|---|---|---|---|---|---|---|
| control | 115.4 | 73.1 | 412.0 | 177.2 | 183.4 | 125.6 |
| QWEN38_PLE_EARLY=1 | 118.4 (+2.6 %) | 73.2 | 424.1 (+2.9 %) | 185.1 (+4.5 %) | 190.2 (+3.7 %) | 131.0 (+4.3 %) |
| fusions (SIGMOID_MUL, DEFER_SHARED_ADD, QSA_ZEROFILL) | 120.8 (+4.6 %) | 74.9 (+2.5 %) | 417.4 (+1.3 %) | 183.9 (+3.8 %) | 188.3 (+2.7 %) | 130.8 (+4.1 %) |
| both | 121.6 (+5.3 %) | 74.7 (+2.3 %) | 417.0 (+1.2 %) | 184.2 (+4.0 %) | 189.8 (+3.5 %) | 127.5 (+1.5 %) |

- Every treated arm is above control on every shape in the mean; single arms move +-3 % run to run, so the two changes are not shown to add up (both ~ either). Known answers 20/20 on all 8 boots.
- Greedy identity (greedy_ident.py, 8 prompts, c1, 256 tokens) is NOT a usable gate: control r2 vs control r1 matched 2/8. Outputs differ between boots of the same image and config; candidates matched 2-4/8, the same rate. Suspects: boot-time autotune picking different kernels, QSA top-k tie order (Morrowmake's fork has a canonical-order switch). Bit-identity of the fusions rests on the kernel tests (out of serving): test_fusions.py ALL PASS, 2026-10-16 21:40Z.
- Promoted both (serving.env, image = this candidate, rollback tag :sm80-pre-fuse), 2026-10-16 ~23:00 UTC.
