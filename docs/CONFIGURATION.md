# Served configuration

Full launch policy, runtime components, pipeline-parallel rationale, and GPU profile for the final recorded **Qwen3.8-Flash-Next** configuration on the 2x CMP 170HX box (`2026-10-18 01:14 UTC`). That Ryzen 9 5900X host was retired on `2026-10-19`; “served” below refers to its final recorded state. The [README](../README.md) summarizes the headlines.

## Served state overview

The served state uses [scripts/serving.env](../scripts/serving.env), revision `067236d` (`067236d1958a27018eb9d35651cc1e8a822a2274`) built by [scripts/build.sh](../scripts/build.sh), and tag `served/flashnext-170hx/2026-10-18` on [adrienbrault/vllm][fork] (built on [DominikBucko/qwen38-flash-next-2x3090][base] at `4dca58f`).

Decode and KV pool capacity (`1,373,693` logical tokens) are recorded in [2026-10-18 T0117Z][r0117]; the interleaved INT8-head comparison is [2026-10-17 T2312Z][rhead2312]; quality gate evidence is [r4, 2026-10-18 T0006Z][r0006]. The headroom screen [2026-10-18 T0053Z][r0053] recorded card-1 peaks of `63,666 MiB` at `22 GiB` KV (about `1.87 GB` free) and `64,726 MiB` at `23 GiB` KV (about `0.8 GB` free) during c8 and long-prefill workloads. The chosen `21.5 GiB` budget spends the `482 MiB` freed by the shared INT8 heads while retaining the earlier headroom; its boot is the served configuration, not an arm of that headroom screen. The chunk-cap policy originates in [2026-10-16 T2005Z][r2005]; BF16 recurrent state changes scheduler alignment from `1,600` to `832` tokens. Host paths, image selection, bind address, port, and model alias live in [scripts/host.env.example](../scripts/host.env.example).

## Environment variables

All 36 variables from [scripts/serving.env](../scripts/serving.env):

| variable | value | purpose |
| --- | --- | --- |
| `QWEN38_PP` | `2` | Pipeline layout across the cards. |
| `EXTRA_VLLM_ARGS` | `--mamba-ssm-cache-dtype bfloat16 --moe-backend marlin` | Use BF16 recurrent state on both stages; run the routed experts on vLLM’s Marlin W4A16 MoE kernel. |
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

## Runtime stack and patches

The [public fork][fork] carries the runtime changes on top of the [DominikBucko base][base]. Its Docker recipe builds the runtime overlay and native extensions; [scripts/build.sh](../scripts/build.sh) checks out the served revision directly.

| group | changes in the served runtime | evidence |
| --- | --- | --- |
| Ampere port | Retarget the image and CPU-expert extension to `sm_80`, admit that architecture to skinny decode GEMM, complete hot-expert rankings. | [2026-10-16, T0956Z][r0956] |
| Pipeline parallelism and MTP | Add the two-stage layout, run the MTP drafter on the final stage, backport upstream vLLM `PPHandler` padding and draft-token relay. | [2026-10-16, T0956Z][r0956] |
| PLE offload | Replace the bounded request queue, attach an input-ready event to each request, keep the offload worker independent of the decoder partition, forward the partition setting, and honor the worker thread setting. | [2026-10-16, T0956Z][r0956]; [gotchas](GOTCHAS.md) |
| Prefill chunk cap | Bound each prompt’s uncached work so both pipeline stages can process parts of one prompt. | [2026-10-16, T1929Z][r1929] and [T2005Z][r2005] |
| Decode | Submit PLE after input preparation; fuse sigmoid/multiply and QSA zero-fill, defer the shared add; use native FP8 PLE lookup with nonblocking cached reads and a thread pool for cold rows; spread decode cohorts across pipeline phases. | [2026-10-16, T2142Z][r2142], [T2335Z][r2335]; [2026-10-17, T0020Z][r0020] |
| INT8 projections and heads | Quantize GDN/QSA/output projections and one target/draft shared LM head at load, then run Marlin W8A16; retain the BF16 draft backbone. | [2026-10-17, T1741Z][r1741], [T2312Z][rhead2312]; [2026-10-18, r4 T0006Z][r0006] |

The runtime uses vLLM’s Marlin W8A16 kernels for per-output-channel INT8 GDN/QSA/output projections and the target and MTP draft LM heads. Both callers reuse one packed head; the draft backbone stays BF16. The policy selects BF16 recurrent state through `--mamba-ssm-cache-dtype bfloat16`. Dense W8 and state precision passed the earlier [r2][r1849] and [r3][r2055] gates; the heads passed [r4][r0006] before the `2026-10-18 01:14 UTC` promotion.

The runtime also includes CUDA-graph support for a batch-size draft schedule (`QWEN38_DYNAMIC_MTP_GRAPHS`). The served policy keeps a fixed MTP depth (`3`); the schedule was screened but not promoted ([2026-10-17, T0020Z][r0020]). Full upstream and third-party attribution is in [THIRD_PARTY.md](../THIRD_PARTY.md).

## Why pipeline parallel on these cards

The links on the recorded host are PCIe Gen2 x4 and do not provide GPU peer-to-peer access, so tensor-parallel collectives pass through host memory. Pipeline parallelism partitions decoder layers between the two cards and transfers activations only at stage boundaries. The following measurements are specific to this hardware and the stated recipes.

| runtime and checkpoint | c1 per-stream decode, tok/s | c8 wall-time output, tok/s | conditions and source |
| --- | ---: | ---: | --- |
| Morrowmake recipe, TP2, EXL3 5.05 bpw | 71.0 | 210.3 | thinking-on chat, temperature zero, 512 output tokens; [2026-10-16 08:33 UTC, T0833Z][r0833] |
| DominikBucko-derived runtime, PP2, W4A16/FP8PLE | 122.2 | 413.4 | all experts on GPU, 8 sequence slots, MTP 3; same benchmark shapes; [2026-10-16 09:56 UTC, T0956Z][r0956] |

These rows use different checkpoint formats and runtime recipes; they do not isolate the cost of parallelism alone. The final served policy is measured separately in [README.md](../README.md#numbers). The Morrowmake recipe’s PP2 attempt rejected its n-gram PLE configuration ([2026-10-16 23:12 UTC, T2312Z][r2312]). The stock vendor image with `VLLM_PLE_CPU_OFFLOAD=1` also refused `PP=2` ([2026-10-17 00:52 UTC, T0052Z][r0052]); there is no stock PP2 throughput result.

## Host and GPU profile

- **GPUs:** two NVIDIA CMP 170HX cards (GA100, `sm_80`), memory-unlocked to `64 GB` HBM2e per card (`128 GB` total), connected over PCIe Gen2 x4 with no GPU P2P access.
- **Configured measurement profile:** SM clock offset `+150`, HBM `NDIV 70`, and a `175 W` power cap per card (`350 W` combined cap; actual decode power draw was not measured), as recorded in [T0833Z][r0833] and [T0956Z][r0956].
- **Host:** AMD Ryzen 9 5900X (12 cores / 24 threads), `64 GB` RAM, and host NVMe storing the checkpoint including the `~51 GB` FP8 PLE table read via `mmap` and a cold-row I/O pool. This host was retired on `2026-10-19`.

[fork]: https://github.com/adrienbrault/vllm/tree/adrien/dominik-4dca58f/170hx
[base]: https://github.com/DominikBucko/qwen38-flash-next-2x3090/tree/4dca58f7243f3910ba072a97e7f29fcf6f5636f3
[r0833]: ../bench/results/2026-10-16T0833Z-morrow-recipe-screen/NOTES.md
[r0956]: ../bench/results/2026-10-16T0956Z-flashnext-vllm-screen/NOTES.md
[r1929]: ../bench/results/2026-10-16T1929Z-flashnext-vllm-screen/NOTES.md
[r2005]: ../bench/results/2026-10-16T2005Z-flashnext-vllm-screen/NOTES.md
[r2142]: ../bench/results/2026-10-16T2142Z-flashnext-vllm-screen/NOTES.md
[r2312]: ../bench/results/2026-10-16T2312Z-morrow-recipe-screen/NOTES.md
[r2335]: ../bench/results/2026-10-16T2335Z-flashnext-vllm-screen/NOTES.md
[r0020]: ../bench/results/2026-10-17T0020Z-flashnext-vllm-screen/NOTES.md
[r0052]: ../bench/results/2026-10-17T0052Z-flashnext-stock-boot/NOTES.md
[r1741]: ../bench/results/2026-10-17T1741Z-flashnext-vllm-screen/NOTES.md
[r1849]: ../bench/results/2026-10-17T1849Z-flashnext-vllm-screen/NOTES.md
[r2055]: ../bench/results/2026-10-17T2055Z-flashnext-vllm-screen/NOTES.md
[rhead2312]: ../bench/results/2026-10-17T2312Z-flashnext-vllm-screen/NOTES.md
[r0006]: ../bench/results/2026-10-18T0006Z-flashnext-vllm-screen/NOTES.md
[r0053]: ../bench/results/2026-10-18T0053Z-flashnext-vllm-screen/NOTES.md
[r0117]: ../bench/results/2026-10-18T0117Z-served-check/NOTES.md
