# Three runtime changes as separate arms, interleaved x2 (2026-10-16 23:35Z, candidate image from historical patch 6ee1fcd4)

Results directory: `2026-10-16T2335Z-flashnext-vllm-screen`. This is a sanitized copy of the original round note; historical decisions describe that round.

Base = served config (PP2, 32 seqs, 20 GiB KV, chunk cap 4, early PLE + fusions). Per stream c1 / c4, c8 total, probe structured; r1 / r2:

| arm | c1 | c4 | c8 total | structured |
|---|---|---|---|---|
| base | 118.5 / 124.0 | 74.9 / 75.3 | 424.4 / 426.2 | 190.7 / 193.8 |
| + QWEN38_PP_BALANCE | 123.7 / 122.6 | 80.7 / 79.9 | 433.7 / 428.6 | 190.5 / 192.1 |
| + sched2 + QWEN38_DYNAMIC_MTP_GRAPHS | 126.1 / 121.8 | 78.2 / 75.0 | 429.7 / 439.6 | 192.0 / 190.5 |
| + QWEN38_PLE_FAST (round 2) | 137.3 / 138.4 | 86.0 / 82.6 | 453.0 / 457.7 | 209.2 / 209.1 |

- PLE fast path round 2 (nonblocking page-cache reads + I/O pool for cold rows): c1 +14 %, c4 +12 %, c8 +7 %, structured +9 %. Round 1's regression (T2242Z) was the synchronous cold-row faults.
- Balancing: c4 +6-8 %, c8 +1-2 %, c1 flat (as designed). Draft schedule with graphs on both stages: no longer 1/3 speed (T1408Z), now within noise of MTP3.
- CPU tests in the serving image before the screen: test_ple_fast.py PASS (real table + 592 cases), test_pp_balance.py 14/14 OK, Gluon API check PASS. tests/test_dynamic_mtp_graphs.py did not run (operator invocation error).
- Known answers 20/20 on all 8 boots.
