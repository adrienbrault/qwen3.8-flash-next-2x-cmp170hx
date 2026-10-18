# Quality gate r4, 2026-10-18 00:06 UTC

R4 applied the bars registered for [r2](../2026-10-17T1849Z-flashnext-vllm-screen/NOTES.md) to INT8 target and MTP draft LM heads. Order was REF, candidate, NULL, all on the same candidate image, historical alias `:cand` with source overlay identifier `7abc778b`. The checkpoint was `albucino/Qwen3.8-Flash-Next-W4A16-FP8PLE` on the 2x CMP 170HX box. Common policy was PP2, all experts on GPU, MTP 3, 32 sequence slots, 21 GiB BF16 KV per card, BF16 recurrent state on both stages, cap-4 prefill, early/native PLE, decode fusions, balanced pipeline cohorts, Marlin W4A16 MoE and per-output-channel INT8 GDN/QSA/output projections. REF used BF16 heads; NULL rebooted REF. The candidate added scopes `head,draft_head`, with target and draft sharing one packed INT8 head and the draft backbone remaining BF16. All three successful arm files record retention interval 832.

The quality instruments in `scripts/quality/` used concurrency one and temperature-zero completions. Dense teacher forcing recorded 491,275 positions with top-20 logprobs across a 240-document corpus of code, scripts, wikitext and agent traces; the supplied source notes identify corpus hash prefix `29b28cd5`. Depth recorded 275 positions including 175 in nominal bins >= 64k, against the r2 requests of 300 total and 200 deep. The summaries do not explain the missing 25 positions or retain actual prefix token counts. Greedy generations used a 128-token limit with 60 cold chunks and 30 chunks behind nominal 30k context. Individual generated lengths and the raw corpus/dumps are omitted.

| metric vs stack REF | NULL stack reboot | INT8 target + draft heads | r4 bar, retained from r2 |
| --- | ---: | ---: | --- |
| corpus PPL delta | -0.240 % | -0.356 % | <= max(2 × abs(NULL), 0.5 %) = 0.5 % |
| top-1 agreement, 491,275 positions | 96.08 % | 95.88 % | diagnostic |
| truncated KL mean | 0.0062 | 0.0066 | diagnostic |
| top-1 flips, REF p1 > 0.99 | 44/218,516 = 0.020 % | 58/218,516 = 0.027 % | <= NULL + 0.10 percentage points = 0.1201 % |
| depth >= 64k flips | 7/175 | 5/175; Fisher p = 0.8104 | one-sided Fisher p >= 0.05 vs NULL |
| cold greedy agreement | 20/60 | 21/60 | included in total |
| padded-context greedy agreement | 11/30 | 8/30 | included in total |
| total greedy agreement | 31/90 | 29/90; Fisher p = 0.4372 | one-sided Fisher p >= 0.05 for divergence vs NULL |
| recorded verdict | reference noise | PASS | all four bars |

The table follows `GATE.txt`; `cmp-*.txt/json` retain dense and depth denominators. Corpus PPL uses forced-token logprobs. KL is truncated to REF’s top-20 support and excludes support misses; overall top-1 agreement and KL are diagnostics. Greedy agreement compares the entire generated token sequence including length. Passing these bars does not establish numerical equivalence or an upper bound on unmeasured quality changes; NULL itself agrees with REF on 96.08 % of dense top-1 predictions.

All three boots passed known answers 20/20. The owner accepted the head-precision change after r4 and the [separate KV headroom check](../2026-10-18T0053Z-flashnext-vllm-screen/NOTES.md). Promotion at 2026-10-18 01:14 UTC used revision `067236d`, tag `served/flashnext-170hx/2026-10-18`, and 21.5 GiB KV per card; [the live served check](../2026-10-18T0117Z-served-check/NOTES.md) records that configuration. R4 tested 21 GiB, not 21.5 GiB. The preceding interleaved performance evidence is [T2312Z](../2026-10-17T2312Z-flashnext-vllm-screen/NOTES.md).

This archive retains `GATE.txt`, `cmp-*.txt/json`, `run.log`, `arm-*.env` and `known-*.txt`. Absolute result paths were replaced by basenames. The source note was rewritten to state the reference configuration, sample denominators, diagnostic metrics, bars and actual promotion timing; private host references and the owner’s conversational quotation were omitted. Raw corpus, dense/depth/decode dumps, generated replies, boot logs and telemetry are omitted. The retained summaries alone cannot rerun the full gate; instrument and corpus requirements are in [`scripts/quality/README.md`](../../../scripts/quality/README.md).
