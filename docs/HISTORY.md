# Served configuration history

One row records each promotion on the 2x CMP 170HX box. Dates and times are UTC. A screen’s start time is evidence timing, not an inferred promotion time. Some early promotions survive only as references in later round notes; their missing original records and exact times are identified below.

| UTC date or time | promoted state | evidence and timing limits |
| --- | --- | --- |
| 2026-10-16, already served by 11:31 | PP2, all experts on GPU, MTP 3, 16 sequence slots; 8.25 GiB KV per card. | [`2026-10-16T1131Z-flashnext-vllm-screen`](../bench/results/2026-10-16T1131Z-flashnext-vllm-screen/NOTES.md) identifies the served `pp2-s16` baseline and cites `2026-10-16T1007Z-flashnext-vllm-screen`. The original baseline round is not archived here; the promotion time is unavailable. The preceding all-GPU layout is documented in [`2026-10-16T0956Z-flashnext-vllm-screen`](../bench/results/2026-10-16T0956Z-flashnext-vllm-screen/NOTES.md). |
| 2026-10-16, after the 11:31 screen and by 19:29 | Increase KV to 20 GiB per card, pool 1,154,197 tokens; retain MTP 3. | [`2026-10-16T1131Z-flashnext-vllm-screen`](../bench/results/2026-10-16T1131Z-flashnext-vllm-screen/NOTES.md) records the KV screen; [`2026-10-16T1929Z-flashnext-vllm-screen`](../bench/results/2026-10-16T1929Z-flashnext-vllm-screen/NOTES.md) describes this capacity as served. The exact promotion time is unavailable. |
| 2026-10-16, already served by 15:57 | Increase the sequence limit to 32. | [`2026-10-16T1557Z-exl3-stack-screen`](../bench/results/2026-10-16T1557Z-exl3-stack-screen/NOTES.md) identifies the served PP2 state with 32 slots and cites T1531Z. The original `2026-10-16T1531Z-flashnext-vllm-screen` note and exact promotion time are unavailable. |
| 2026-10-16, decision in the 20:05 screen | Set `QWEN38_PREFILL_CHUNKS=4`. | [`2026-10-16T2005Z-flashnext-vllm-screen`](../bench/results/2026-10-16T2005Z-flashnext-vllm-screen/NOTES.md) records the interleaved chunk-cap screen and the decision to serve this setting. The application time is not recorded. |
| 2026-10-16, approximately 23:00 | Enable early PLE submit and the sigmoid/multiply, deferred shared-add and QSA zero-fill fusions. | [`2026-10-16T2142Z-flashnext-vllm-screen`](../bench/results/2026-10-16T2142Z-flashnext-vllm-screen/NOTES.md) records the promotion at approximately 01:00 Paris on the following local date, converted here to UTC. |
| 2026-10-17 07:07 | Enable `QWEN38_PLE_FAST=1` and `QWEN38_PP_BALANCE=1`; retain the fixed MTP depth. | [`2026-10-17T0020Z-flashnext-vllm-screen`](../bench/results/2026-10-17T0020Z-flashnext-vllm-screen/NOTES.md) records promotion at 09:07 Paris, converted here to UTC. |
| 2026-10-17 12:27 | Run the routed experts on vLLM's Marlin W4A16 MoE kernel (`--moe-backend marlin`). | [`2026-10-17T1048Z-flashnext-vllm-screen`](../bench/results/2026-10-17T1048Z-flashnext-vllm-screen/NOTES.md) (decode) and [`2026-10-17T1134Z-flashnext-vllm-screen`](../bench/results/2026-10-17T1134Z-flashnext-vllm-screen/NOTES.md) (prefill). |
| 2026-10-17 20:04 | Revision `05e84f6`, tag `served/flashnext-170hx/2026-10-17-2`: enable `QWEN38_W8_DENSE=int8`, `QWEN38_W8_SCOPE=gdn,qsa,out`, `QWEN38_W8_GROUP_SIZE=-1`; 48 projections per stage on Marlin W8A16. Numerics change accepted by the owner after r2; two other experiments in the revision remain default-off. | [`2026-10-17T1741Z-flashnext-vllm-screen`](../bench/results/2026-10-17T1741Z-flashnext-vllm-screen/NOTES.md) (interleaved x2 decode and 8k prefill), [`2026-10-17T1803Z-flashnext-vllm-screen`](../bench/results/2026-10-17T1803Z-flashnext-vllm-screen/NOTES.md) (r1 FAIL), [`2026-10-17T1849Z-flashnext-vllm-screen`](../bench/results/2026-10-17T1849Z-flashnext-vllm-screen/NOTES.md) (r2 PASS). |
| 2026-10-17 21:54 | Retain revision `05e84f6` and tag `served/flashnext-170hx/2026-10-17-2`; no new engine code. Set `--mamba-ssm-cache-dtype bfloat16` on both stages, `KV_CACHE_MEMORY_BYTES=22548578304` (21 GiB per card, pool 1,342,206 tokens) and `VLLM_PREFIX_CACHE_RETENTION_INTERVAL=832`. Retain W8 channel; the owner accepted the state-precision change after r3 PASS. | [`2026-10-17T2008Z-flashnext-vllm-screen`](../bench/results/2026-10-17T2008Z-flashnext-vllm-screen/NOTES.md) (interleaved x2 W8 kv20 versus BF16 state kv20/kv21), [`2026-10-17T2055Z-flashnext-vllm-screen`](../bench/results/2026-10-17T2055Z-flashnext-vllm-screen/NOTES.md) (r3 PASS). The first served boot failed with retention 1,600; the screened and gated BF16 arms used 832. |

The pre-W8 served runtime revision for 2026-10-17 was `7a26091`, tag `served/flashnext-170hx/2026-10-17`. The revision identifies the corrected-author build of the branch; the archived screens retain their original historical patch identifiers. The batch-size draft schedule was measured but not promoted ([2026-10-17, T0020Z](../bench/results/2026-10-17T0020Z-flashnext-vllm-screen/NOTES.md)).

## Marlin before W8

Revision `7a26091`, tag `served/flashnext-170hx/2026-10-17`, used Marlin W4A16 routed experts with dense W8 disabled, PP2, all experts on GPU, MTP 3, 32 sequences, 20 GiB BF16 KV per card, early/native PLE, decode fusions and PP balance. The following table preserves the preceding README decode figures from [2026-10-17 10:48 UTC, `2026-10-17T1048Z-flashnext-vllm-screen`](../bench/results/2026-10-17T1048Z-flashnext-vllm-screen/NOTES.md), measured by `bench.sh` and `decode_probe.py` in an interleaved x2 comparison against Humming MoE. Each chat boot uses `1000 / mean TPOT`; displayed means average printed boot figures. The c8 figure is completion tokens divided by benchmark wall time.

| workload, temperature zero | concurrency | output tokens per request | per-stream decode, tok/s | secondary wall-time aggregate, tok/s |
| --- | ---: | ---: | ---: | ---: |
| thinking-on prose | 1 | 512 | 140.6 (140.9 / 140.3) | — |
| thinking-on prose | 4 | 512 | 91.7 (91.3 / 92.0) | — |
| thinking-on mixed prose/code | 8 | 512 | — | 531.6 (529.6 / 533.6) |
| thinking-off structured probe | 1 | 400-token limit | about 213 (212.5 / 212.7) | — |

The structured figures are boot median rates, two prompts with two requests each. Chat used 6 / 16 / 40 requests at concurrency 1 / 4 / 8 and known-answer checks passed 20/20 on each boot ([2026-10-17, T1048Z](../bench/results/2026-10-17T1048Z-flashnext-vllm-screen/NOTES.md)).

Prefill on this configuration used random input tokens before the chat template, concurrency one, temperature zero and one output token. Rates divide actual input tokens including the template by mean time to first token. Four Marlin boots from [2026-10-17 11:13 and 11:34 UTC, `2026-10-17T1134Z-flashnext-vllm-screen`](../bench/results/2026-10-17T1134Z-flashnext-vllm-screen/NOTES.md) gave the following means of boot rates; known-answer checks passed 20/20 per boot and no prefix-cache hits were recorded.

| prefill shape | random input tokens | prompts per boot | Marlin rate, tok/s | same-session Humming rate, tok/s |
| --- | ---: | ---: | ---: | ---: |
| 8k | 8,192 | 12 | 5,077 (4,730 / 5,694 / 4,825 / 5,059) | 5,291 |
| 128k | 126,976 | 3 | 5,718 (5,496 / 6,301 / 5,589 / 5,484) | 6,121 |

Those prefill screens measured Marlin rates 4 % to 7 % below Humming ([2026-10-17, T1134Z](../bench/results/2026-10-17T1134Z-flashnext-vllm-screen/NOTES.md)). They do not measure W8. The 2026-10-17 T1741Z screen compares W8 and base within its own session; its 8k workload uses four prompts per boot.
