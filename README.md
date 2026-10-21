# Qwen3.8-Flash-Next on 2x CMP 170HX (vLLM)

![Recipe card: two CMP 170HX cards, measured decode and KV budget, 2026-10-18](docs/img/recipe-card-48e2edd9.png)

Serving configuration, image recipe, launcher, instruments and measurements for **Qwen3.8-Flash-Next on the 2x CMP 170HX box**: two NVIDIA CMP 170HX cards (GA100, `sm_80`), with 64 GB of memory per card after the memory unlock, PCIe Gen2 x4 links and no GPU peer-to-peer access. The engine is [adrienbrault/vllm, branch `adrien/dominik-4dca58f/170hx`][fork], built on [DominikBucko/qwen38-flash-next-2x3090][base] at `4dca58f`. The served policy since **2026-10-18 01:14 UTC** uses revision **`067236d`**, tagged `served/flashnext-170hx/2026-10-18`, with INT8 target and MTP draft LM heads sharing one packed head.

This recipe preserves the final recorded configuration of a Ryzen 9 5900X host with two CMP 170HX cards. That host was retired on 2026-10-19; “served” below refers to its recorded configuration and measurements, dated 2026-10-18.

The checkpoint is [albucino/Qwen3.8-Flash-Next-W4A16-FP8PLE][model], served as `flashnext` on port `8022`. The policy uses pipeline parallelism across both cards, all experts resident on GPU, three MTP draft tokens, up to 32 sequences, a 131,072-token request window, BF16 recurrent state on both stages, and 21.5 GiB of BF16 KV cache per card. The shared logical KV pool holds **1,373,693 tokens** ([2026-10-18 01:17 UTC, `2026-10-18T0117Z-served-check`][r0117]). The FP8 PLE table is read from the checkpoint on host NVMe through an offload worker. This repository contains no model weights.

## Numbers

The served `067236d` policy was measured through the live API on 2026-10-18 01:17 UTC in [`2026-10-18T0117Z-served-check`][r0117], after the 01:14 UTC promotion. It uses PP2, all experts on GPU, MTP 3, 32 sequence slots, BF16 recurrent state on both stages, 21.5 GiB BF16 KV per card, cap-4 prefill, early/native PLE, decode fusions, balanced pipeline cohorts, Marlin W4A16 MoE, and per-output-channel INT8 GDN/QSA/output projections plus a shared target/draft head through Marlin W8A16. The served-check wrapper uses the `bench.sh` chat shapes and `decode_probe.py`. Chat is temperature zero with thinking enabled; per-stream decode is `1000 / mean TPOT`, a reciprocal of a mean. This is one served boot; the c8 metric is completion tokens divided by benchmark duration, a secondary wall-time aggregate.

| workload | concurrent requests | output tokens per request | metric | served rate, tok/s | source |
| --- | ---: | ---: | --- | ---: | --- |
| thinking-on prose | 1 | 512 | per-stream decode | **159.0** | [2026-10-18, T0117Z][r0117] |
| thinking-on prose | 4 | 512 | per-stream decode | **105.9** | [2026-10-18, T0117Z][r0117] |
| thinking-on mixed prose/code | 8 | 512 | secondary wall-time aggregate | **565.3** | [2026-10-18, T0117Z][r0117] |
| thinking-off code probe | 1 | 400-token limit; median 400 | median per-stream decode | **237.4** | [2026-10-18, T0117Z][r0117] |
| thinking-off structured probe | 1 | 400-token limit; median 400 | median per-stream decode | **240.1** | [2026-10-18, T0117Z][r0117] |
| thinking-off prose probe | 1 | 400-token limit; median 400 | median per-stream decode | **171.5** | [2026-10-18, T0117Z][r0117] |

The thinking-off probes use temperature zero, two prompts and two requests per prompt per text kind, server completion-token usage and client stream-event times. Chat mean time to first token is separate from decode: c1 191 ms, c4 274 ms and c8 282 ms ([2026-10-18, T0117Z][r0117]). The saved records do not contain a simultaneous-stream decode aggregate.

The head effect was measured separately in the interleaved x2 screen [2026-10-17 23:12 UTC, `2026-10-17T2312Z-flashnext-vllm-screen`][rhead2312]. Both control and candidate used the same candidate image, BF16 recurrent state and 21 GiB KV per card; the control retained BF16 heads. With the same temperature-zero workloads and output limits above, adding both INT8 heads changed c1 per-stream decode by -0.1 %, c4 by +2.9 %, c8 secondary wall-time aggregate by -0.8 % and the structured probe by +4.3 %. The 8k prefill rate fell 3.2 % with four serial prompts per boot. Both boot figures and spread are retained in the round notes; the live served check is not the control for these percentages.

| prefill workload | random input tokens, before chat template | prompt-processing rate, tok/s | measured configuration and source |
| --- | ---: | ---: | --- |
| 8k, stack before INT8 heads | 8,192 | **4,523** (4,175 / 4,871) | W8 GDN/QSA/output + BF16 state, BF16 heads, 21 GiB KV; two boots, 12 prompts each; same-session Marlin-only 4,728 (4,550 / 4,906); [2026-10-17 22:02 UTC, `2026-10-17T2202Z-flashnext-vllm-screen`][r2202] |
| 128k shape, stack before INT8 heads | 126,976 | **5,455** (5,153 / 5,757) | same stack; two boots, 3 prompts each; same-session Marlin-only 5,479 (5,419 / 5,539); [2026-10-17 22:02 UTC, `2026-10-17T2202Z-flashnext-vllm-screen`][r2202] |
| 16k, earlier configuration | 16,384 | **5,092** (5,215 / 4,968) | cap 4, Humming MoE, W8 disabled, FP32 recurrent state, 20 GiB KV, before the decode changes; two boots, 6 prompts each; [2026-10-16, T2005Z][r2005] |
| 32k, earlier configuration | 32,768 | **5,683** (5,508 / 5,858) | same earlier Humming configuration; two boots, 6 prompts each; [2026-10-16, T2005Z][r2005] |

Prefill is serial at concurrency one, temperature zero, with one output token. The rate divides actual input tokens including the chat template by mean time to first token; table means average the printed boot rates. In T2202Z the Marlin-only arm used FP32 recurrent state, no dense W8 and 20 GiB KV; the stack used BF16 recurrent state, W8 GDN/QSA/output and 21 GiB KV. Both used the same `05e84f6` image, PP2, all experts on GPU, MTP 3, 32 slots, cap-4 prefill and the decode changes. Stack rates were 4.3 % lower at 8k and 0.4 % lower at 128k, with boot ranges of 4,175–4,871 and 5,153–5,757 tok/s respectively ([2026-10-17, T2202Z][r2202]). These rows do not measure the later INT8-head, 21.5 GiB served policy. The 16k and 32k shapes have not been remeasured on the current stack.

### Conditions

The live chat check completed 6 / 16 / 40 requests at concurrency 1 / 4 / 8 without failures, returning 3,072 / 8,192 / 20,480 output tokens: every request reached 512 tokens. Its source CLI logs record EOS suppression disabled and no configured warm-up requests. Probe output medians were 400 tokens for each text kind; individual lengths were not retained. The prefill screens used fresh invocation seeds and separate shape seeds, recorded in the archived workload fields; the retained records provide neither prefix-cache hit counters nor a host page-cache warm-up record ([2026-10-18, T0117Z][r0117]; [2026-10-17, T2202Z][r2202], [T2312Z][rhead2312]). The broader recipe measurement profile was SM offset +150, HBM NDIV 70 and a 175 W cap per card, as recorded in the [2026-10-16 recipe screen][r0833] and the [all-GPU screen][r0956]. Method details are [below](#how-the-numbers-are-measured).

Known-answer checks passed 20/20 on each boot of the [head screen, T2312Z][rhead2312], [r4, T0006Z][r0006] and [headroom screen, T0053Z][r0053], and on the promoted boot recorded by the [served check, T0117Z][r0117]. The earlier stack and quality records remain in [T2008Z][r2008], [r2, T1849Z][r1849] and [r3, T2055Z][r2055].

### Quality

W8 changes numerics and is not bit-identical. The owner accepted the change after quality gate r2 ([2026-10-17 18:49 UTC, `2026-10-17T1849Z-flashnext-vllm-screen`][r1849]); its bars were registered at 18:50 UTC before r2 data. [`scripts/quality/`](scripts/quality/README.md) scores 240 documents of code, scripts, wikitext and agent traces at concurrency one, with temperature-zero completions: 491,275 teacher-forced positions with top-20 logprobs, sparse next-token depth probes, and greedy generations up to 128 tokens. REF is the pre-W8 Marlin configuration; NULL is that same configuration rebooted. The served stack has cross-boot nondeterminism: NULL itself agrees with REF on only 96.04 % of top-1 predictions.

| metric vs REF, 2026-10-17 T1849Z | NULL reboot | W8 channel | W8 g128 | BF16 GDN state | r2 bar |
| --- | ---: | ---: | ---: | ---: | --- |
| truncated KL mean | 0.0061 | 0.0095 | 0.0078 | 0.0071 | diagnostic |
| corpus PPL delta | -0.308 % | -0.040 % | +0.015 % | -0.035 % | <= max(2 × abs(NULL), 0.5 %) = 0.6152 % |
| top-1 agreement | 96.04 % | 94.89 % | 95.33 % | 95.61 % | diagnostic |
| top-1 flips, REF p1 > 0.99 | 0.031 % | 0.054 % | 0.042 % | 0.033 % | <= NULL + 0.10 percentage points = 0.1306 % |
| depth >= 64k flips | 9/175 | 16/175; p = 0.106 | 18/175; p = 0.054 | 10/175; p = 0.500 | one-sided Fisher p >= 0.05 vs NULL |
| fully agreeing greedy chunks | 35/90 | 33/90; p = 0.439 | 27/90; p = 0.136 | 33/90; p = 0.439 | one-sided Fisher p >= 0.05 for divergence vs NULL |
| verdict | reference noise | PASS | PASS | PASS | all four bars |

The table follows [`GATE.txt`](bench/results/2026-10-17T1849Z-flashnext-vllm-screen/GATE.txt); only W8 channel was promoted at 20:04 UTC. Depth bins use nominal prefix lengths, with actual token counts retained by the probe; 175 deep probes were recorded against 200 requested, and greedy totals comprise 60 cold and 30 padded-context chunks. These samples and passing tests do not establish numerical equivalence. Gate r1 ([2026-10-17 18:03 UTC, `2026-10-17T1803Z-flashnext-vllm-screen`][r1803]) recorded W8 FAIL on depth (5/60 vs NULL 2/60) and greedy (8/30 vs 12/30). Its fixed depth margin of 1 percentage point was smaller than one flip (1.67 points); its greedy margin was 3 chunks. R2 replaced both sparse-sample bars with Fisher tests and increased the sample sizes; the r1 verdict remains recorded.

Quality gate r3 ([2026-10-17 20:55 UTC, `2026-10-17T2055Z-flashnext-vllm-screen`][r2055]) applied the r2 bars to W8 + BF16 recurrent state + 21 GiB KV. REF is W8 with FP32 recurrent state and 20 GiB KV; NULL is that W8 configuration rebooted. The same quality instruments at concurrency one and temperature zero recorded 491,275 dense positions, 275 depth positions including 175 in nominal bins >= 64k, and 90 greedy chunks with a 128-token limit. Known answers passed 20/20 on all three boots. The owner accepted the numerical change and served the stack at 21:54 UTC on the same engine revision.

| metric vs W8 REF, 2026-10-17 T2055Z | NULL W8 reboot | prior W8 + BF16 state kv21 | r3 bar, retained from r2 |
| --- | ---: | ---: | --- |
| truncated KL mean | 0.0060 | 0.0072 | diagnostic |
| corpus PPL delta | -0.285 % | +0.013 % | <= max(2 × abs(NULL), 0.5 %) = 0.5703 % |
| top-1 agreement | 96.13 % | 95.66 % | diagnostic |
| top-1 flips, REF p1 > 0.99 | 0.022 % | 0.035 % | <= NULL + 0.10 percentage points = 0.1220 % |
| depth >= 64k flips | 15/175 | 19/175; p = 0.2944 | one-sided Fisher p >= 0.05 vs NULL |
| fully agreeing greedy chunks | 33/90 (24/60 cold + 9/30 padded) | 26/90 (21/60 + 5/30); p = 0.1704 | one-sided Fisher p >= 0.05 for divergence vs NULL |
| verdict | reference noise | PASS | all four bars |

The r3 table follows [`GATE.txt`](bench/results/2026-10-17T2055Z-flashnext-vllm-screen/GATE.txt). The recorded sample counts and passing bars do not establish numerical equivalence; KL omits top-20 support misses, and greedy agreement includes each chunk’s actual generated length.

Quality gate r4 ([2026-10-18 00:06 UTC, `2026-10-18T0006Z-flashnext-vllm-screen`][r0006]) retained the r2 bars and compared INT8 target/draft heads against the W8 + BF16-state stack with BF16 heads. REF and NULL used that prior stack on the candidate image; NULL rebooted REF. All arms used 21 GiB KV per card, concurrency one and temperature zero. Dense teacher forcing recorded 491,275 positions across 240 documents with top-20 logprobs; depth recorded 275 positions including 175 in nominal bins >= 64k; greedy generations used a 128-token limit over 60 cold and 30 padded-context chunks. Known answers passed 20/20 on all three boots.

| metric vs stack REF, 2026-10-18 T0006Z | NULL stack reboot | INT8 target + draft heads | r4 bar, retained from r2 |
| --- | ---: | ---: | --- |
| truncated KL mean | 0.0062 | 0.0066 | diagnostic |
| corpus PPL delta | -0.240 % | -0.356 % | <= max(2 × abs(NULL), 0.5 %) = 0.5 % |
| top-1 agreement | 96.08 % | 95.88 % | diagnostic |
| top-1 flips, REF p1 > 0.99 | 0.020 % | 0.027 % | <= NULL + 0.10 percentage points = 0.1201 % |
| depth >= 64k flips | 7/175 | 5/175; p = 0.8104 | one-sided Fisher p >= 0.05 vs NULL |
| fully agreeing greedy chunks | 31/90 (20/60 cold + 11/30 padded) | 29/90 (21/60 + 8/30); p = 0.4372 | one-sided Fisher p >= 0.05 for divergence vs NULL |
| verdict | reference noise | PASS | all four bars |

The r4 table follows [`GATE.txt`](bench/results/2026-10-18T0006Z-flashnext-vllm-screen/GATE.txt). These samples and passing bars do not establish numerical equivalence; KL omits top-20 support misses, and greedy agreement includes generated length. The owner accepted the head-precision change after r4 and the separate KV headroom screen. The 21.5 GiB boot is the served configuration, while r4 tested 21 GiB and the headroom screen tested 22 and 23 GiB.

## Served configuration

The served state since 2026-10-18 01:14 UTC uses [`scripts/serving.env`](scripts/serving.env), revision `067236d` built by [`scripts/build.sh`](scripts/build.sh), and tag `served/flashnext-170hx/2026-10-18`. Decode and pool capacity are recorded in [T0117Z][r0117]; the head comparison is [T2312Z][rhead2312] and quality evidence is [r4, T0006Z][r0006]. The headroom screen [T0053Z][r0053] recorded card-1 peaks of 63,666 MiB at 22 GiB KV (about 1.87 GB free) and 64,726 MiB at 23 GiB (about 0.8 GB free) during c8 and long-prefill workloads. The chosen 21.5 GiB spends the 482 MiB freed by the shared INT8 heads while retaining the earlier headroom; its boot is the served configuration, not an arm of that headroom screen. The chunk-cap policy originates in [2026-10-16, T2005Z][r2005]; BF16 recurrent state changes scheduler alignment from 1,600 to 832 tokens. Host paths, image selection, bind address, port and model alias are variables in [`host.env.example`](scripts/host.env.example).

| variable | value | purpose |
| --- | --- | --- |
| `QWEN38_PP` | `2` | Pipeline layout across the cards. |
| `EXTRA_VLLM_ARGS` | `--mamba-ssm-cache-dtype bfloat16 --moe-backend marlin` | Use BF16 recurrent state on both stages; run the routed experts on vLLM's Marlin W4A16 MoE kernel. |
| `VLLM_PREFIX_CACHE_RETENTION_INTERVAL` | `832` | Match the BF16-state scheduler block; the default 1,600 fails validation. |
| `QWEN38_HOT_ONLY` | `0` | Use the ordinary GPU MoE path. |
| `CPU_OFFLOAD_GB` | `0` | No CPU expert execution. |
| `MEMORY_LIMIT` | `auto` | Runtime host-memory policy. |
| `HOST_RESERVE_GIB` | `8` | Reserve host memory outside the runtime budget. |
| `MAX_MODEL_LEN` | `131072` | Maximum request window. |
| `MAX_NUM_SEQS` | `32` | Scheduler sequence limit. |
| `KV_CACHE_MEMORY_BYTES` | `23085449216` | Explicit KV budget of 21.5 GiB per card; shared logical pool 1,373,693 tokens ([2026-10-18, T0117Z][r0117]). |
| `MAX_NUM_BATCHED_TOKENS` | `8192` | Scheduler token budget; alignment determines actual chunks. |
| `MTP_DEPTH` | `3` | Fixed draft depth. |
| `QWEN38_PLE_MMAP` | `1` | Read PLE rows from the host-backed checkpoint. |
| `QWEN38_PLE_MMAP_DIR` | `/model` | Checkpoint mount inside the container. |
| `QWEN38_PLE_PREFAULT` | `0` | Do not prefault the full PLE table. |
| `QWEN38_PREFILL_CHUNKS` | `4` | Per-prompt prefill chunk cap. |
| `QWEN38_PLE_EARLY` | `1` | Submit the PLE request after preparing input IDs. |
| `QWEN38_FUSE_SIGMOID_MUL` | `1` | Fuse the sigmoid and multiply. |
| `QWEN38_DEFER_SHARED_ADD` | `1` | Defer the shared-expert add. |
| `QWEN38_FUSE_QSA_ZEROFILL` | `1` | Fuse QSA zero-fill work. |
| `QWEN38_PLE_FAST` | `1` | Native FP8 lookup with nonblocking reads and cold-row I/O workers. |
| `QWEN38_PP_BALANCE` | `1` | Balance decode cohorts between pipeline phases. |
| `QWEN38_W8_DENSE` | `int8` | Quantize 48 dense projections per stage and the shared target/draft head at load; run through Marlin W8A16; changes numerics. |
| `QWEN38_W8_SCOPE` | `gdn,qsa,out,head,draft_head` | Quantize GDN/QSA/output projections and target/draft LM heads, sharing one packed head; indexer, router, gates/control, HC, shared experts, PLE and draft backbone stay BF16. |
| `QWEN38_W8_GROUP_SIZE` | `-1` | Per-output-channel INT8 scales. |
| `QWEN38_DYNAMIC_MTP_GRAPHS` | `0` | Batch-size draft scheduling is disabled in the served policy. |
| `QWEN38_STREAM_GROUP` | `80` | Retained runtime expert-stream grouping. |
| `QWEN38_CPU_PREFILL_MAX` | `384` | Retained CPU-prefill threshold; CPU experts are disabled. |
| `QWEN38_GPU_SHARE_FRAC` | `0.3` | Retained runtime GPU-share setting. |
| `QWEN38_CPU_EXPERTS_CPUS` | `auto` | Retained CPU affinity policy; CPU experts are disabled. |
| `QWEN38_MAIN_CPUS` | `auto` | Runtime main-process CPU selection. |
| `QWEN38_ASYNC_SCHEDULING` | `1` | Enable asynchronous scheduling. |
| `QWEN38_TRITON_SKINNY` | `1` | Enable the Ampere skinny decode GEMM path. |
| `VLLM_MTP_DRAFT_VOCAB_RANGES` | `[[0,65536],[248044,248320]]` | Draft-vocabulary ranges retained from the runtime environment. |
| `DISABLE_CUSTOM_ALL_REDUCE` | `1` | Disable the custom all-reduce path. |
| `PYTORCH_CUDA_ALLOC_CONF` | `expandable_segments:True` | Retained allocator setting. |

## What the stack is

The [public fork][fork] carries the runtime changes on top of the [DominikBucko base][base]. Its Docker recipe builds the runtime overlay and native extensions; the build wrapper checks out the served revision directly. The changes fall into these groups:

| group | changes in the served runtime | evidence |
| --- | --- | --- |
| Ampere port | Retarget the image and CPU-expert extension to `sm_80`, admit that architecture to skinny decode GEMM, complete hot-expert rankings. | [2026-10-16, T0956Z][r0956] |
| Pipeline parallelism and MTP | Add the two-stage layout, run the MTP drafter on the final stage, backport upstream vLLM `PPHandler` padding and draft-token relay. | [2026-10-16, T0956Z][r0956] |
| PLE offload | Replace the bounded request queue, attach an input-ready event to each request, keep the offload worker independent of the decoder partition, forward the partition setting, and honor the worker thread setting. | [2026-10-16, T0956Z][r0956]; [gotchas](docs/GOTCHAS.md) |
| Prefill chunk cap | Bound each prompt’s uncached work so both pipeline stages can process parts of one prompt. | [2026-10-16, T1929Z][r1929] and [T2005Z][r2005] |
| Decode | Submit PLE after input preparation; fuse sigmoid/multiply and QSA zero-fill, defer the shared add; use native FP8 PLE lookup with nonblocking cached reads and a thread pool for cold rows; spread decode cohorts across pipeline phases. | [2026-10-16, T2142Z][r2142], [T2335Z][r2335]; [2026-10-17, T0020Z][r0020] |
| INT8 projections and heads | Quantize GDN/QSA/output projections and one target/draft shared LM head at load, then run Marlin W8A16; retain the BF16 draft backbone. | [2026-10-17, T1741Z][r1741], [T2312Z][rhead2312]; [2026-10-18, r4 T0006Z][r0006] |

The runtime uses vLLM’s Marlin W8A16 kernels for per-output-channel INT8 GDN/QSA/output projections and the target and MTP draft LM heads. Both callers reuse one packed head; the draft backbone stays BF16. The policy selects BF16 recurrent state through `--mamba-ssm-cache-dtype bfloat16`. Dense W8 and state precision passed the earlier [r2][r1849] and [r3][r2055] gates; the heads passed [r4][r0006] before the 2026-10-18 01:14 UTC promotion.

The runtime also includes CUDA-graph support for a batch-size draft schedule. The served policy keeps a fixed MTP depth; the schedule was screened but not promoted ([2026-10-17, T0020Z][r0020]). Attribution is in [`THIRD_PARTY.md`](THIRD_PARTY.md).

## Why pipeline parallel on these cards

The links are PCIe Gen2 x4 and do not provide P2P, so tensor-parallel collectives pass through host memory. Pipeline parallelism partitions decoder layers between the cards and transfers activations at stage boundaries. The following measurements are specific to this hardware and the stated recipes.

| runtime and checkpoint | c1 per-stream decode, tok/s | c8 wall-time output, tok/s | conditions and source |
| --- | ---: | ---: | --- |
| Morrowmake recipe, TP2, EXL3 5.05 bpw | 71.0 | 210.3 | thinking-on chat, temperature zero, 512 output tokens; [2026-10-16 08:33 UTC, `2026-10-16T0833Z-morrow-recipe-screen`][r0833] |
| DominikBucko-derived runtime, PP2, W4A16/FP8PLE | 122.2 | 413.4 | all experts on GPU, 8 sequence slots, MTP 3; same benchmark shapes; [2026-10-16 09:56 UTC, `2026-10-16T0956Z-flashnext-vllm-screen`][r0956] |

These rows use different checkpoint formats and runtime recipes; they do not isolate the cost of parallelism alone. The current served policy is measured separately in [Numbers](#numbers). The Morrowmake recipe’s PP2 attempt rejected its n-gram PLE configuration ([2026-10-16 23:12 UTC, `2026-10-16T2312Z-morrow-recipe-screen`][r2312]). The stock vendor image with `VLLM_PLE_CPU_OFFLOAD=1` also refused `PP=2` ([2026-10-17 00:52 UTC, `2026-10-17T0052Z-flashnext-stock-boot`][r0052]); there is no stock PP2 throughput result.

## How the numbers are measured

[`bench.sh`](scripts/bench.sh) uses `vllm bench serve` against the chat endpoint. The decode shapes are `c1`, `c4`, `c8`, `c16`, `c24` and `c32`, with 6, 16, 40, 40, 72 and 96 requests respectively. `OUT` defaults to 512 tokens, temperature is zero and thinking uses the checkpoint’s default chat template. Earlier shapes use natural prose prompts; the larger shapes include code. The [2026-10-17 T1741Z run log][r1741] records the requested 512 output tokens per chat request without failures; the archived [T0020Z records][r0020] also returned 512 tokens per request. The current wrapper sets `--ignore-eos` explicitly; the archived records, rather than that wrapper change, establish the measured lengths.

The per-stream estimator is the reciprocal of mean time per output token, `1000 / mean_tpot_ms`; it is not a mean of per-request decode rates. The c8 total is the benchmark’s `output_throughput`, which includes first-token latency, request turnover and draining. The saved records do not contain the simultaneous-stream decode aggregate, so it is not reconstructed by multiplication. First-token latency is reported separately in [Numbers](#numbers) and the [2026-10-18 T0117Z run log][r0117].

Prefill shapes ask for random input lengths 8,192, 16,384, 32,768 and 126,976 with one output token and concurrency one. Their default counts are 4, 2, 2 and 1; `PREFILL_REPS` multiplies those counts. Each invocation chooses a fresh seed; each prefill shape uses its own offset. The larger T2005Z run used `PREFILL_REPS=3`; the 2026-10-17 T0815Z run used `PREFILL_REPS=3` on the pre-Marlin image for 8k and 128k ([2026-10-16, T1929Z][r1929], [T2005Z][r2005], [2026-10-17, T0815Z][r0815]).

[`decode_probe.py`](scripts/decode_probe.py) uses thinking off, temperature zero and a 400-token limit. It measures code, structured text and prose separately, using server completion-token usage and the interval between the first and last content or reasoning events. Stream events can hold multiple tokens. [`known_answers.py`](scripts/known_answers.py) checks answer patterns and malformed text; [`greedy_ident.py`](scripts/greedy_ident.py) captures fixed greedy replies for inspection. Greedy equality is not a promotion gate because identical configurations also differ between boots ([2026-10-16, T2142Z][r2142]).

[`screen.sh`](scripts/screen.sh) accepts a quoted, ordered arm list, runs the known-answer check on each boot and preserves one result set per boot. Interleaved x2 means control, candidate, control, candidate; repeat the entire list when more candidate arms are involved. The T2142Z and T0020Z screens used that method. Use the same warm-up and workload on all arms and retain both boot figures; cold PLE rows and the host page cache affect timing ([2026-10-16, T2242Z][r2242]; [2026-10-17, T0020Z][r0020]). More traps are in [`docs/GOTCHAS.md`](docs/GOTCHAS.md).

## Reproducing

Use a Linux host with both GPUs available, the required memory unlock already applied, a working NVIDIA driver, Docker and NVIDIA Container Toolkit. The recorded host used a Ryzen 9 5900X and 64 GB RAM. Prepare the checkpoint in a host directory, including its runtime MTP files; checkpoint assembly and GPU firmware or clock setup are outside these scripts. The hardware utilities are credited in [`THIRD_PARTY.md`](THIRD_PARTY.md).

Build on that host, then configure paths and serve:

```bash
bash scripts/build.sh
cp scripts/host.env.example scripts/host.env
# Edit MODEL_DIR and any other host settings in scripts/host.env.
bash scripts/serve.sh
```

The build wrapper clones the public runtime branch into `.runtime/vllm`, checks out `067236d1958a27018eb9d35651cc1e8a822a2274` and builds its `docker/Dockerfile` as `qwen38-flash-next-170hx:067236d`. `SOURCE_DIR` and `IMAGE` can override the output locations. Existing runtime checkouts must be clean. The runtime recipe may resolve external base images and dependencies; the revision pin alone is not a byte-for-byte image guarantee. Build and GPU execution were not run during repository preparation.

The launcher loads `host.env`, then `serving.env`, then an optional override file. `HOST_ENV` and `SERVING_ENV` can select other files. The sample host file leaves binding at the runtime’s loopback default; set `PUBLISH_ADDR` and provide `VLLM_API_KEY` through a private environment when exposing the API. All instruments accept `VLLM_API_KEY`.

For a service, replace `@REPO_DIR@` and `@USER@` in [`flashnext.service.example`](scripts/flashnext.service.example), install the edited unit as `/etc/systemd/system/flashnext.service`, and create `/etc/flashnext/flashnext.env` with mode `0600`, containing the API key. If a separate GPU-profile unit is required, add its ordering dependency before enabling this service. Then run:

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now flashnext.service
```

Install the vLLM CLI and its benchmark dependencies in the host environment; the source instruments used vLLM 0.31.0. Set `VLLM_BIN` if its executable is outside `PATH`. Example commands, with a local tokenizer directory:

```bash
TOK=/path/to/Qwen3.8-Flash-Next-W4A16-FP8PLE \
  bash scripts/bench.sh 8022 .runtime/manual-results served
python3 scripts/decode_probe.py 8022 2
python3 scripts/known_answers.py 8022 2

# Build a candidate image with IMAGE=qwen38-flash-next-170hx:cand, then compare.
SHAPES="c1 c4 c8 prefill" bash scripts/screen.sh \
  "pp2-s32-kv20-pc4-pleearly-fuse-plefast-ppbal-marlin-cand pp2-s32-kv20-pc4-pleearly-fuse-plefast-ppbal-marlin-w8-cand pp2-s32-kv20-pc4-pleearly-fuse-plefast-ppbal-marlin-cand pp2-s32-kv20-pc4-pleearly-fuse-plefast-ppbal-marlin-w8-cand"
```

For quality screens, set `QUALITY=1` and `CORPUS` as described in [`scripts/quality/README.md`](scripts/quality/README.md); the driver runs the quality probes after known-answer checks.

The screen requires `flock`, `curl`, Python, the vLLM benchmark CLI, Docker access and `nvidia-smi`. It stops an active `flashnext` service and restores it on exit; `SERVICE` selects another service and an empty value disables service management. Run it after draining clients. Its local outputs include boot logs and generated replies, which need review before publication. Published round notes live under [`bench/results/`](bench/results/); promotions are in [`docs/HISTORY.md`](docs/HISTORY.md).

Original repository material is under [MIT](LICENSE). Runtime dependencies and weights retain their own licenses; see [`THIRD_PARTY.md`](THIRD_PARTY.md).

[fork]: https://github.com/adrienbrault/vllm/tree/adrien/dominik-4dca58f/170hx
[base]: https://github.com/DominikBucko/qwen38-flash-next-2x3090/tree/4dca58f7243f3910ba072a97e7f29fcf6f5636f3
[model]: https://huggingface.co/albucino/Qwen3.8-Flash-Next-W4A16-FP8PLE
[r0833]: bench/results/2026-10-16T0833Z-morrow-recipe-screen/NOTES.md
[r0956]: bench/results/2026-10-16T0956Z-flashnext-vllm-screen/NOTES.md
[r1131]: bench/results/2026-10-16T1131Z-flashnext-vllm-screen/NOTES.md
[r1929]: bench/results/2026-10-16T1929Z-flashnext-vllm-screen/NOTES.md
[r2005]: bench/results/2026-10-16T2005Z-flashnext-vllm-screen/NOTES.md
[r0815]: bench/results/2026-10-17T0815Z-flashnext-vllm-screen/NOTES.md
[r1048]: bench/results/2026-10-17T1048Z-flashnext-vllm-screen/NOTES.md
[r1134]: bench/results/2026-10-17T1134Z-flashnext-vllm-screen/NOTES.md
[r2142]: bench/results/2026-10-16T2142Z-flashnext-vllm-screen/NOTES.md
[r2242]: bench/results/2026-10-16T2242Z-flashnext-vllm-screen/NOTES.md
[r2312]: bench/results/2026-10-16T2312Z-morrow-recipe-screen/NOTES.md
[r2335]: bench/results/2026-10-16T2335Z-flashnext-vllm-screen/NOTES.md
[r0020]: bench/results/2026-10-17T0020Z-flashnext-vllm-screen/NOTES.md
[r0052]: bench/results/2026-10-17T0052Z-flashnext-stock-boot/NOTES.md

[r1741]: bench/results/2026-10-17T1741Z-flashnext-vllm-screen/NOTES.md
[r1803]: bench/results/2026-10-17T1803Z-flashnext-vllm-screen/NOTES.md
[r1849]: bench/results/2026-10-17T1849Z-flashnext-vllm-screen/NOTES.md
[r2008]: bench/results/2026-10-17T2008Z-flashnext-vllm-screen/NOTES.md
[r2055]: bench/results/2026-10-17T2055Z-flashnext-vllm-screen/NOTES.md
[r2202]: bench/results/2026-10-17T2202Z-flashnext-vllm-screen/NOTES.md
[rhead2312]: bench/results/2026-10-17T2312Z-flashnext-vllm-screen/NOTES.md
[r0006]: bench/results/2026-10-18T0006Z-flashnext-vllm-screen/NOTES.md
[r0053]: bench/results/2026-10-18T0053Z-flashnext-vllm-screen/NOTES.md
[r0117]: bench/results/2026-10-18T0117Z-served-check/NOTES.md
