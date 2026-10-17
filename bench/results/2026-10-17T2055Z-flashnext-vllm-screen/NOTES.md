# Quality gate r3, 2026-10-17 20:55 UTC

R3 applied the bars registered for [r2](../2026-10-17T1849Z-flashnext-vllm-screen/NOTES.md) to the W8 + BF16 recurrent-state + 21 GiB KV stack. REF was the served W8 configuration; NULL was that same W8 configuration rebooted. The execution order was REF, candidate, NULL. All three boots used the already served `05e84f6` image, tag `served/flashnext-170hx/2026-10-17-2`, with checkpoint `albucino/Qwen3.8-Flash-Next-W4A16-FP8PLE` on the 2x CMP 170HX box. Common policy was PP2, all experts on GPU, MTP 3, 32 sequence slots, cap-4 prefill, early/native PLE, decode fusions, balanced pipeline cohorts, Marlin W4A16 MoE and W8 channel INT8 GDN/QSA/output projections with group size `-1`.

REF and NULL used FP32 recurrent state and 20 GiB BF16 KV per card. The candidate used `--mamba-ssm-cache-dtype bfloat16` on both stages and 21 GiB BF16 KV per card. It retried retention validation with `VLLM_PREFIX_CACHE_RETENTION_INTERVAL=832`, matching its scheduler block. The source arm file records that successful setting. No engine-code change was involved.

The standard-library probes in `scripts/quality/` use concurrency one and temperature-zero completions. Dense teacher forcing recorded 491,275 positions with top-20 logprobs; the r2 workload is a 240-document mix of code, scripts, wikitext and agent traces. Depth2 recorded 275 positions, including 175 in nominal bins >= 64k, against the r2 requests of 300 total and 200 deep positions. The small records do not explain the missing 25 positions. Depth labels are nominal prefix estimates, not verified actual token counts in this archive. Greedy tests used a 128-token output limit, 60 cold chunks and 30 padded-context chunks with nominal 30k context. Individual output lengths and the raw corpus/dumps are omitted.

| metric vs W8 REF | NULL W8 reboot | W8 + BF16 state + kv21 | r3 bar, retained from r2 |
| --- | ---: | ---: | --- |
| corpus PPL delta | -0.285 % | +0.013 % | <= max(2 × abs(NULL), 0.5 %) = 0.5703 % |
| top-1 agreement, 491,275 positions | 96.13 % | 95.66 % | diagnostic |
| truncated KL mean | 0.0060 | 0.0072 | diagnostic |
| top-1 flips, REF p1 > 0.99 | 48/218,608 = 0.022 % | 77/218,608 = 0.035 % | <= NULL + 0.10 percentage points = 0.1220 % |
| depth >= 64k flips | 15/175 | 19/175; Fisher p = 0.2944 | one-sided Fisher p >= 0.05 vs NULL |
| cold greedy agreement | 24/60 | 21/60 | included in total |
| padded-context greedy agreement | 9/30 | 5/30 | included in total |
| total greedy agreement | 33/90 | 26/90; Fisher p = 0.1704 | one-sided Fisher p >= 0.05 for divergence vs NULL |
| recorded verdict | reference noise | PASS | all four bars |

The table follows `GATE.txt`, with dense and depth counts retained in `cmp-*.txt/json`. Corpus PPL uses forced-token logprobs. KL is truncated to REF’s top-20 support and excludes positions with support misses: 427,151 for NULL and 439,241 for the candidate. Overall top-1 agreement and KL are diagnostics. Greedy agreement compares the entire generated token sequence, including length. The passing bars describe these samples and do not establish numerical equivalence or an upper bound on unmeasured quality changes; NULL itself agrees with REF on 96.13 % of dense top-1 predictions.

Known answers passed 20/20 on all three boots. The owner accepted the numerical change and served W8 + BF16 state + kv21 at 2026-10-17 21:54 UTC, retaining revision `05e84f6` and its tag. The related throughput and capacity evidence is [the 20:08 UTC stack screen](../2026-10-17T2008Z-flashnext-vllm-screen/NOTES.md). The original source note’s proposed promotion is recorded here with the supplied actual promotion time.

This archive retains `GATE.txt`, `cmp-*.txt/json`, `run.log`, `arm-*.env` and `known-*.txt`. Absolute result paths were replaced by basenames. Source notes were rewritten to state the reference configuration, sample denominators, diagnostic metrics, bars and promotion timing. The corpus, raw dense/depth/decode dumps, generated replies, boot logs and telemetry are omitted. The archived summaries alone cannot rerun the full gate; instrument and corpus requirements are in [`scripts/quality/README.md`](../../../scripts/quality/README.md).
