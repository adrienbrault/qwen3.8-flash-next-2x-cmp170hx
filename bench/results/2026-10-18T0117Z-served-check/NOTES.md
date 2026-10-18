# Live served check, 2026-10-18 01:17 UTC

The supplied promotion record states that revision `067236d1958a27018eb9d35651cc1e8a822a2274`, branch `adrien/dominik-4dca58f/170hx`, tag `served/flashnext-170hx/2026-10-18`, has served since 2026-10-18 01:14 UTC. The live image identifier was `15a52a379c75`. The promoted boot passed known answers 20/20, enrolled 48 projections plus one head on stage 1, and reported a shared logical KV pool of 1,373,693 tokens. These boot facts and promotion timing come from the supplied operating record; the full promotion and boot logs are not archived here.

The served-check wrapper measured the live authenticated API on port 8022 with the `bench.sh` chat shapes and `decode_probe.py`. The configuration was checkpoint `albucino/Qwen3.8-Flash-Next-W4A16-FP8PLE` on the 2x CMP 170HX box, PP2, all experts on GPU, MTP 3, 32 sequence slots, a 131,072-token window, BF16 recurrent state on both stages and 21.5 GiB BF16 KV per card (`23085449216` bytes). It retained cap-4 prefill, early/native PLE, decode fusions, balanced pipeline cohorts and Marlin W4A16 MoE. W8 scope `gdn,qsa,out,head,draft_head` with group size `-1` quantized the projections and shared target/draft head through Marlin W8A16; the draft backbone remained BF16. The 21.5 GiB boot is the served configuration, not an arm of the [22/23 GiB headroom screen](../2026-10-18T0053Z-flashnext-vllm-screen/NOTES.md).

| workload, temperature zero | concurrency | requests | output tokens per request | per-stream decode, tok/s | secondary wall-time aggregate, tok/s | mean TTFT, ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| thinking-on prose | 1 | 6 | 512 | 159.0 | 150.3 | 191 |
| thinking-on prose | 4 | 16 | 512 | 105.9 | 385.0 | 274 |
| thinking-on mixed prose/code | 8 | 40 | 512 | 75.7 | 565.3 | 282 |

Per-stream decode is `1000 / mean TPOT`, a reciprocal of a mean. The secondary aggregate is completion tokens divided by benchmark duration, including first-token latency, turnover and draining. A simultaneous-stream decode aggregate was not measured and is not reconstructed by multiplying a stream statistic by concurrency. This is a check on one served boot; no repeated-boot spread is available for the 21.5 GiB configuration.

| thinking-off probe, temperature zero, concurrency one | median per-stream decode, tok/s | min / max, tok/s | output limit / median, tokens | requests |
| --- | ---: | ---: | ---: | ---: |
| code | 237.4 | 233.1 / 240.6 | 400 / 400 | 4 |
| structured | 240.1 | 222.6 / 256.4 | 400 / 400 | 4 |
| prose | 171.5 | 162.0 / 180.2 | 400 / 400 | 4 |

Each probe used two prompts and two requests per prompt. Rates use server completion-token usage divided by client time from the first to last content or reasoning event; streamed events can contain multiple tokens. Individual output lengths are not retained. Chat completed all 6 / 16 / 40 requests without failures and returned 3,072 / 8,192 / 20,480 output tokens: every chat request reached 512. The source CLI logs record disabled EOS suppression, zero configured warm-up requests and seed 38215 for the three chat shapes; source logs also include an initial single-prompt test. No prefill measurement or host page-cache warm-up record is part of this live check.

Head performance comparisons belong to the [same-session interleaved x2 screen, 2026-10-17 23:12 UTC](../2026-10-17T2312Z-flashnext-vllm-screen/NOTES.md), where KV was fixed at 21 GiB on both arms. The [r4 quality gate](../2026-10-18T0006Z-flashnext-vllm-screen/NOTES.md) passed at 21 GiB before promotion. The [12-prompt 8k and three-prompt 128k prefill remeasurement](../2026-10-17T2202Z-flashnext-vllm-screen/NOTES.md) measured the previous stack with BF16 heads, not this live configuration.

This archive retains `served-c1.json`, `served-c4.json`, `served-c8.json`, `run.log` and selected CLI workload fields. Host model paths were replaced by the checkpoint ID; host result paths, request identifiers and full CLI logs were omitted. The source note was rewritten to state estimators, workloads, actual counts and evidence limits. No build or GPU workload was run during recipe preparation.
