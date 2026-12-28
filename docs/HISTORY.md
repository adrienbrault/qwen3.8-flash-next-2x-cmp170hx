# Served configuration history

One row records each promotion on the 2x CMP 170HX box. Dates and times are UTC. A screen’s start time is evidence timing, not an inferred promotion time. Some early promotions survive only as references in later round notes; their missing original records and exact times are identified below.

| UTC date or time | promoted state | evidence and timing limits |
| --- | --- | --- |
| 2026-10-16, already served by 11:31 | PP2, all experts on GPU, MTP 3, 16 sequence slots; 8.25 GiB KV per card. | [2026-10-16T1131Z-flashnext-vllm-screen](../bench/results/2026-10-16T1131Z-flashnext-vllm-screen/NOTES.md) identifies the served `pp2-s16` baseline and cites `2026-10-16T1007Z-flashnext-vllm-screen`. The original baseline round is not archived here; the promotion time is unavailable. The preceding all-GPU layout is documented in [2026-10-16T0956Z-flashnext-vllm-screen](../bench/results/2026-10-16T0956Z-flashnext-vllm-screen/NOTES.md). |
| 2026-10-16, after the 11:31 screen and by 19:29 | Increase KV to 20 GiB per card, pool 1,154,197 tokens; retain MTP 3. | [2026-10-16T1131Z-flashnext-vllm-screen](../bench/results/2026-10-16T1131Z-flashnext-vllm-screen/NOTES.md) records the KV screen; [2026-10-16T1929Z-flashnext-vllm-screen](../bench/results/2026-10-16T1929Z-flashnext-vllm-screen/NOTES.md) describes this capacity as served. The exact promotion time is unavailable. |
| 2026-10-16, already served by 15:57 | Increase the sequence limit to 32. | [2026-10-16T1557Z-exl3-stack-screen](../bench/results/2026-10-16T1557Z-exl3-stack-screen/NOTES.md) identifies the served PP2 state with 32 slots and cites T1531Z. The original `2026-10-16T1531Z-flashnext-vllm-screen` note and exact promotion time are unavailable. |
| 2026-10-16, decision in the 20:05 screen | Set `QWEN38_PREFILL_CHUNKS=4`. | [2026-10-16T2005Z-flashnext-vllm-screen](../bench/results/2026-10-16T2005Z-flashnext-vllm-screen/NOTES.md) records the interleaved chunk-cap screen and the decision to serve this setting. The application time is not recorded. |
| 2026-10-16, approximately 23:00 | Enable early PLE submit and the sigmoid/multiply, deferred shared-add and QSA zero-fill fusions. | [2026-10-16T2142Z-flashnext-vllm-screen](../bench/results/2026-10-16T2142Z-flashnext-vllm-screen/NOTES.md) records the promotion at approximately 01:00 Paris on the following local date, converted here to UTC. |
| 2026-10-17 07:07 | Enable `QWEN38_PLE_FAST=1` and `QWEN38_PP_BALANCE=1`; retain the fixed MTP depth. | [2026-10-17T0020Z-flashnext-vllm-screen](../bench/results/2026-10-17T0020Z-flashnext-vllm-screen/NOTES.md) records promotion at 09:07 Paris, converted here to UTC. |
| 2026-10-17 12:27 | Run the routed experts on vLLM's Marlin W4A16 MoE kernel (`--moe-backend marlin`). | [2026-10-17T1048Z-flashnext-vllm-screen](../bench/results/2026-10-17T1048Z-flashnext-vllm-screen/NOTES.md) (decode) and [2026-10-17T1134Z-flashnext-vllm-screen](../bench/results/2026-10-17T1134Z-flashnext-vllm-screen/NOTES.md) (prefill). |
| 2026-10-17 20:04 | Revision `05e84f6`, tag `served/flashnext-170hx/2026-10-17-2`: enable `QWEN38_W8_DENSE=int8`, `QWEN38_W8_SCOPE=gdn,qsa,out`, `QWEN38_W8_GROUP_SIZE=-1`; 48 projections per stage on Marlin W8A16. Numerics change accepted by the owner after r2; two other experiments in the revision remain default-off. | [2026-10-17T1741Z-flashnext-vllm-screen](../bench/results/2026-10-17T1741Z-flashnext-vllm-screen/NOTES.md) (interleaved x2 decode and 8k prefill), [2026-10-17T1803Z-flashnext-vllm-screen](../bench/results/2026-10-17T1803Z-flashnext-vllm-screen/NOTES.md) (r1 FAIL), [2026-10-17T1849Z-flashnext-vllm-screen](../bench/results/2026-10-17T1849Z-flashnext-vllm-screen/NOTES.md) (r2 PASS). |
| 2026-10-17 21:54 | Retain revision `05e84f6` and tag `served/flashnext-170hx/2026-10-17-2`; no new engine code. Set `--mamba-ssm-cache-dtype bfloat16` on both stages, `KV_CACHE_MEMORY_BYTES=22548578304` (21 GiB per card, pool 1,342,206 tokens) and `VLLM_PREFIX_CACHE_RETENTION_INTERVAL=832`. Retain W8 channel; the owner accepted the state-precision change after r3 PASS. | [2026-10-17T2008Z-flashnext-vllm-screen](../bench/results/2026-10-17T2008Z-flashnext-vllm-screen/NOTES.md) (interleaved x2 W8 kv20 versus BF16 state kv20/kv21), [2026-10-17T2055Z-flashnext-vllm-screen](../bench/results/2026-10-17T2055Z-flashnext-vllm-screen/NOTES.md) (r3 PASS). The first served boot failed with retention 1,600; the screened and gated BF16 arms used 832. |
| 2026-10-18 01:14 | Revision `067236d`, tag `served/flashnext-170hx/2026-10-18`: set `QWEN38_W8_SCOPE=gdn,qsa,out,head,draft_head`; target and MTP draft heads share one packed INT8 head, with the draft backbone BF16. Increase `KV_CACHE_MEMORY_BYTES` to `23085449216` (21.5 GiB per card, pool 1,373,693 tokens); retain BF16 recurrent state and retention 832. The owner accepted the numerical change after r4 PASS and the KV headroom check. | [2026-10-17 T2312Z](../bench/results/2026-10-17T2312Z-flashnext-vllm-screen/NOTES.md) (interleaved x2 head screen), [2026-10-18 T0006Z](../bench/results/2026-10-18T0006Z-flashnext-vllm-screen/NOTES.md) (r4 PASS), [T0053Z](../bench/results/2026-10-18T0053Z-flashnext-vllm-screen/NOTES.md) (22/23 GiB headroom), [T0117Z](../bench/results/2026-10-18T0117Z-served-check/NOTES.md) (live served check and promotion record). The 21.5 GiB boot is the served state, not a headroom-screen arm. |

The pre-W8 served runtime revision for 2026-10-17 was `7a26091`, tag `served/flashnext-170hx/2026-10-17`. The revision identifies the corrected-author build of the branch; the archived screens retain their original historical patch identifiers. The batch-size draft schedule was measured but not promoted ([2026-10-17, T0020Z](../bench/results/2026-10-17T0020Z-flashnext-vllm-screen/NOTES.md)).

## Marlin before W8

Revision `7a26091`, tag `served/flashnext-170hx/2026-10-17`, used Marlin W4A16 routed experts with dense W8 disabled, PP2, all experts on GPU, MTP 3, 32 sequences, 20 GiB BF16 KV per card, early/native PLE, decode fusions and PP balance. The following table preserves the preceding README decode figures from [2026-10-17 10:48 UTC, T1048Z](../bench/results/2026-10-17T1048Z-flashnext-vllm-screen/NOTES.md), measured by `bench.sh` and `decode_probe.py` in an interleaved x2 comparison against Humming MoE. Each chat boot uses `1000 / mean TPOT`; displayed means average printed boot figures. The c8 figure is completion tokens divided by benchmark wall time.

| workload, temperature zero | concurrency | output tokens per request | per-stream decode, tok/s | secondary wall-time aggregate, tok/s |
| --- | ---: | ---: | ---: | ---: |
| thinking-on prose | 1 | 512 | 140.6 (140.9 / 140.3) | — |
| thinking-on prose | 4 | 512 | 91.7 (91.3 / 92.0) | — |
| thinking-on mixed prose/code | 8 | 512 | — | 531.6 (529.6 / 533.6) |
| thinking-off structured probe | 1 | 400-token limit | about 213 (212.5 / 212.7) | — |

The structured figures are boot median rates, two prompts with two requests each. Chat used 6 / 16 / 40 requests at concurrency 1 / 4 / 8 and known-answer checks passed 20/20 on each boot ([2026-10-17, T1048Z](../bench/results/2026-10-17T1048Z-flashnext-vllm-screen/NOTES.md)).

Prefill on this configuration used random input tokens before the chat template, concurrency one, temperature zero and one output token. Rates divide actual input tokens including the template by mean time to first token. Four Marlin boots from [2026-10-17 11:13 and 11:34 UTC, T1134Z](../bench/results/2026-10-17T1134Z-flashnext-vllm-screen/NOTES.md) gave the following means of boot rates; known-answer checks passed 20/20 per boot and no prefix-cache hits were recorded.

| prefill shape | random input tokens | prompts per boot | Marlin rate, tok/s | same-session Humming rate, tok/s |
| --- | ---: | ---: | ---: | ---: |
| 8k | 8,192 | 12 | 5,077 (4,730 / 5,694 / 4,825 / 5,059) | 5,291 |
| 128k | 126,976 | 3 | 5,718 (5,496 / 6,301 / 5,589 / 5,484) | 6,121 |

Those prefill screens measured Marlin rates 4 % to 7 % below Humming ([2026-10-17, T1134Z](../bench/results/2026-10-17T1134Z-flashnext-vllm-screen/NOTES.md)). They do not measure W8. The 2026-10-17 T1741Z screen compares W8 and base within its own session; its 8k workload uses four prompts per boot.

## Head screen and prefill comparison (2026-10-17)

The shared INT8 head effect was measured in the interleaved x2 screen [2026-10-17 23:12 UTC, T2312Z](../bench/results/2026-10-17T2312Z-flashnext-vllm-screen/NOTES.md). Both control and candidate used the same candidate image, BF16 recurrent state, and 21 GiB KV per card; the control retained BF16 heads. With temperature-zero chat (512 output tokens) and structured probes (400-token limit), adding shared target/draft INT8 heads changed c1 per-stream decode by -0.1 %, c4 by +2.9 %, c8 secondary wall-time aggregate by -0.8 %, and the structured probe by +4.3 %. The 8k prefill rate fell 3.2 % with four serial prompts per boot. Shared heads freed 482 MiB (r1) and 480 MiB (r2) of ready-state VRAM on card 1 relative to control; the live served check is not the control for these percentages.

Long prefill was measured before INT8 heads in [2026-10-17 22:02 UTC, T2202Z](../bench/results/2026-10-17T2202Z-flashnext-vllm-screen/NOTES.md) on image `05e84f6`. Both arms used PP2, all experts on GPU, MTP 3, 32 slots, cap-4 prefill, and the decode changes. The Marlin-only arm used FP32 recurrent state, no dense W8, and 20 GiB KV; the stack arm used BF16 recurrent state, W8 GDN/QSA/output, BF16 heads, and 21 GiB KV. Stack rates were 4.3 % lower at 8k (`4,523` vs `4,728` tok/s, boot range `4,175–4,871` vs `4,550–4,906` across two boots of 12 prompts) and 0.4 % lower at 128k (`5,455` vs `5,479` tok/s, boot range `5,153–5,757` vs `5,419–5,539` across two boots of 3 prompts). Earlier 16k (`5,092`, boots `5,215 / 4,968`) and 32k (`5,683`, boots `5,508 / 5,858`) measurements come from [2026-10-16 T2005Z](../bench/results/2026-10-16T2005Z-flashnext-vllm-screen/NOTES.md) on cap 4, Humming MoE, W8 disabled, FP32 state, and 20 GiB KV before the decode changes (two boots, 6 prompts each) and were not remeasured on the later stack.

## Quality gates

W8 dense quantization, BF16 recurrent state, and shared INT8 heads change numerics and are not bit-identical. [scripts/quality/](../scripts/quality/README.md) scores 240 documents of code, scripts, wikitext, and agent traces at concurrency one with temperature-zero completions: 491,275 teacher-forced positions with top-20 logprobs, sparse next-token depth probes (275 total, including 175 recorded against 200 requested in nominal bins >= 64k, with actual token counts retained by the probe), and 90 greedy generations up to 128 tokens (60 cold and 30 padded-context chunks). Because the served stack has cross-boot nondeterminism, each gate compares candidates against a same-configuration reboot (NULL) alongside the reference (REF). Recorded sample counts and passing bars do not establish numerical equivalence; truncated KL omits top-20 support misses, and greedy agreement includes each chunk’s actual generated length.

### Gate r1 and Gate r2: dense W8 projections (2026-10-17)

Gate r1 ([2026-10-17 18:03 UTC, T1803Z](../bench/results/2026-10-17T1803Z-flashnext-vllm-screen/NOTES.md)) recorded W8 FAIL on depth (5/60 vs NULL 2/60) and greedy (8/30 vs 12/30). Its fixed depth margin of 1 percentage point was smaller than one flip (1.67 points); its greedy margin was 3 chunks. Gate r2 ([2026-10-17 18:49 UTC, T1849Z](../bench/results/2026-10-17T1849Z-flashnext-vllm-screen/NOTES.md); [GATE.txt](../bench/results/2026-10-17T1849Z-flashnext-vllm-screen/GATE.txt)) registered Fisher tests at 18:50 UTC before r2 data and increased sample sizes; the r1 verdict remains recorded. REF is the pre-W8 Marlin configuration; NULL is that same configuration rebooted (`96.04 %` top-1 agreement with REF). Only W8 channel was promoted at `20:04 UTC`.

| metric vs REF, 2026-10-17 T1849Z | NULL reboot | W8 channel | W8 g128 | BF16 GDN state | r2 bar |
| --- | ---: | ---: | ---: | ---: | --- |
| truncated KL mean | 0.0061 | 0.0095 | 0.0078 | 0.0071 | diagnostic |
| corpus PPL delta | -0.308 % | -0.040 % | +0.015 % | -0.035 % | <= max(2 × abs(NULL), 0.5 %) = 0.6152 % |
| top-1 agreement | 96.04 % | 94.89 % | 95.33 % | 95.61 % | diagnostic |
| top-1 flips, REF p1 > 0.99 | 0.031 % | 0.054 % | 0.042 % | 0.033 % | <= NULL + 0.10 percentage points = 0.1306 % |
| depth >= 64k flips | 9/175 | 16/175; p = 0.106 | 18/175; p = 0.054 | 10/175; p = 0.500 | one-sided Fisher p >= 0.05 vs NULL |
| fully agreeing greedy chunks | 35/90 | 33/90; p = 0.439 | 27/90; p = 0.136 | 33/90; p = 0.439 | one-sided Fisher p >= 0.05 for divergence vs NULL |
| verdict | reference noise | PASS | PASS | PASS | all four bars |

### Gate r3: BF16 recurrent state and 21 GiB KV (2026-10-17)

Gate r3 ([2026-10-17 20:55 UTC, T2055Z](../bench/results/2026-10-17T2055Z-flashnext-vllm-screen/NOTES.md); [GATE.txt](../bench/results/2026-10-17T2055Z-flashnext-vllm-screen/GATE.txt)) applied the r2 bars to W8 + BF16 recurrent state + 21 GiB KV. REF is W8 with FP32 recurrent state and 20 GiB KV; NULL is that W8 configuration rebooted. Known answers passed 20/20 on all three boots; the stack was promoted at `21:54 UTC` on the same engine revision (`05e84f6`).

| metric vs W8 REF, 2026-10-17 T2055Z | NULL W8 reboot | prior W8 + BF16 state kv21 | r3 bar, retained from r2 |
| --- | ---: | ---: | --- |
| truncated KL mean | 0.0060 | 0.0072 | diagnostic |
| corpus PPL delta | -0.285 % | +0.013 % | <= max(2 × abs(NULL), 0.5 %) = 0.5703 % |
| top-1 agreement | 96.13 % | 95.66 % | diagnostic |
| top-1 flips, REF p1 > 0.99 | 0.022 % | 0.035 % | <= NULL + 0.10 percentage points = 0.1220 % |
| depth >= 64k flips | 15/175 | 19/175; p = 0.2944 | one-sided Fisher p >= 0.05 vs NULL |
| fully agreeing greedy chunks | 33/90 (24/60 cold + 9/30 padded) | 26/90 (21/60 + 5/30); p = 0.1704 | one-sided Fisher p >= 0.05 for divergence vs NULL |
| verdict | reference noise | PASS | all four bars |

### Gate r4: shared INT8 target and draft heads (2026-10-18)

Gate r4 ([2026-10-18 00:06 UTC, T0006Z](../bench/results/2026-10-18T0006Z-flashnext-vllm-screen/NOTES.md); [GATE.txt](../bench/results/2026-10-18T0006Z-flashnext-vllm-screen/GATE.txt)) retained the r2 bars and compared shared INT8 target/draft heads against the W8 + BF16-state stack with BF16 heads on the candidate image. All arms used 21 GiB KV per card, concurrency one, and temperature zero; known answers passed 20/20 on all three boots. The head-precision change was promoted at `2026-10-18 01:14 UTC` alongside the `21.5 GiB` KV budget (after the separate [22/23 GiB headroom screen, T0053Z](../bench/results/2026-10-18T0053Z-flashnext-vllm-screen/NOTES.md)).

| metric vs stack REF, 2026-10-18 T0006Z | NULL stack reboot | INT8 target + draft heads | r4 bar, retained from r2 |
| --- | ---: | ---: | --- |
| truncated KL mean | 0.0062 | 0.0066 | diagnostic |
| corpus PPL delta | -0.240 % | -0.356 % | <= max(2 × abs(NULL), 0.5 %) = 0.5 % |
| top-1 agreement | 96.08 % | 95.88 % | diagnostic |
| top-1 flips, REF p1 > 0.99 | 0.020 % | 0.027 % | <= NULL + 0.10 percentage points = 0.1201 % |
| depth >= 64k flips | 7/175 | 5/175; p = 0.8104 | one-sided Fisher p >= 0.05 vs NULL |
| fully agreeing greedy chunks | 31/90 (20/60 cold + 11/30 padded) | 29/90 (21/60 + 8/30); p = 0.4372 | one-sided Fisher p >= 0.05 for divergence vs NULL |
| verdict | reference noise | PASS | all four bars |
