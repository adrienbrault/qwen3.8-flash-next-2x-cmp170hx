# Stacking the fixes, interleaved x2 (2026-10-17 00:20Z, same candidate image)

Results directory: `2026-10-17T0020Z-flashnext-vllm-screen`. This is a sanitized copy of the original round note; historical decisions describe that round.

Per stream c1 / c4, c8 total, probe structured; s1 / s2 (mean):

| arm | c1 | c4 | c8 total | structured |
|---|---|---|---|---|
| base (served: early PLE + fusions) | 126.4 / 120.9 (123.7) | 74.0 / 75.1 (74.6) | 417.5 / 420.3 (418.9) | 189.9 / 192.6 |
| + PLE fast + balance | 134.2 / 135.7 (135.0) | 89.4 / 92.5 (91.0) | 491.9 / 504.6 (498.3) | 209.5 / 208.8 |
| + PLE fast + balance + sched2/dmtp | 135.0 / 138.2 (136.6) | 91.8 / 90.9 (91.4) | 506.4 / 499.4 (502.9) | 210.7 / 209.7 |

- PLE fast + balance: c1 +9 %, c4 +22 %, c8 +19 %, structured +9 %; the two add up at c4/c8 (balance +6-8 % alone, fast +7-12 % alone). The draft schedule adds ~+1 % (noise).
- [PLE_FAST] log, c4/c8 phase: 96 of 100 calls had cold rows, mean cold-call wall 615 us, consumed-flag wait < 1 us. Cold rows are still the PLE cost; the table (51 GB) does not fit the page cache.
- Known answers 20/20 on all 6 boots. Promoted fast + balance 2026-10-17 07:07 UTC (serving.env b0e0f122, image = this candidate, rollback tag :sm80-pre-stack).

## Measurement labels checked against the records

The small JSON records retain the original metric fields; only `tokenizer_id` was replaced with `<MODEL_DIR>`. The retained `run.log` contains benchmark summaries and no generated replies. Each c1 request returned 512 tokens (3,072 over 6 requests), each c4 request returned 512 (8,192 over 16), and each c8 request returned 512 (20,480 over 40). These records do not support a 1,024-token label.

The c1/c4 rates are `1000 / mean_tpot_ms`. The c8 total is `output_throughput`, completion tokens divided by benchmark wall time, including first-token latency and request turnover. It is not a sum of simultaneous streams’ decode rates. Means in the original table use the printed boot figures. Averaging unrounded JSON fields instead rounds to 134.9 at c1 and 498.2 at c8; the published table’s corresponding means are 135.0 and 498.3.

The structured probe used thinking off, temperature zero, a 400-token limit, two prompts and two repetitions per prompt. Its two boot medians were 209.5 and 208.8 tok/s. No batch-size draft schedule was promoted.
