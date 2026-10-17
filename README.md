# Qwen3.8-Flash-Next on 2x CMP 170HX (vLLM)

Serving configuration, image recipe, launcher, instruments and measurements for **Qwen3.8-Flash-Next on the 2x CMP 170HX box**: two NVIDIA CMP 170HX cards (GA100, `sm_80`), with 64 GB of memory per card after the memory unlock, PCIe Gen2 x4 links and no GPU peer-to-peer access. The engine is [adrienbrault/vllm, branch `adrien/dominik-4dca58f/170hx`][fork], built on [DominikBucko/qwen38-flash-next-2x3090][base] at `4dca58f`. The served revision is **`7a26091`**, tagged `served/flashnext-170hx/2026-10-17` (served state, 2026-10-17 UTC).

The checkpoint is [albucino/Qwen3.8-Flash-Next-W4A16-FP8PLE][model], served as `flashnext` on port `8022`. The policy uses pipeline parallelism across both cards, all experts resident on GPU, three MTP draft tokens, up to 32 sequences, a 131,072-token request window, and 20 GiB of BF16 KV cache per card. The shared logical KV pool holds **1,154,197 tokens** ([2026-10-16 11:31 UTC, `2026-10-16T1131Z-flashnext-vllm-screen`][r1131]). The FP8 PLE table is read from the checkpoint on host NVMe through an offload worker. This repository contains no model weights.

## Numbers

The served decode policy (early PLE, decode fusions, native PLE row reads, balanced pipeline cohorts and the Marlin MoE kernel) was measured on 2026-10-17 UTC in the interleaved screen [`2026-10-17T1048Z-flashnext-vllm-screen`][r1048]. [`bench.sh`](scripts/bench.sh) supplies chat requests at temperature zero with thinking enabled; each boot’s rate is `1000 / mean TPOT`, and the table retains the round note’s means of printed boot figures. The secondary wall-time aggregate is all completion tokens divided by the benchmark duration.

| workload | concurrent requests | output tokens per request | per-stream decode, tok/s | secondary wall-time aggregate, tok/s | source |
| --- | ---: | ---: | ---: | ---: | --- |
| thinking-on prose | 1 | 512 | **140.6** (140.9 / 140.3) | — | [2026-10-17, T1048Z][r1048] |
| thinking-on prose | 4 | 512 | **91.7** (91.3 / 92.0) | — | [2026-10-17, T1048Z][r1048] |
| thinking-on mixed prose/code | 8 | 512 | — | **531.6** (529.6 / 533.6) | [2026-10-17, T1048Z][r1048] |
| thinking-off structured probe | 1 | 400-token limit | **about 213** (212.5 / 212.7) | — | [2026-10-17, T1048Z][r1048] |

The structured probe is [`decode_probe.py`](scripts/decode_probe.py): temperature zero, two prompts, two requests per prompt per boot; each figure is the boot’s median decode rate ([2026-10-17, T0020Z][r0020]).

| prefill workload | random input tokens, before chat template | prompt-processing rate, tok/s | conditions and source |
| --- | ---: | ---: | --- |
| 8k | 8,192 | **5,077** (4,730 / 5,694 / 4,825 / 5,059) | served stack; four boots, 12 prompts each; [2026-10-17 11:13 and 11:34 UTC, `2026-10-17T1134Z-flashnext-vllm-screen`][r1134] |
| 16k | 16,384 | **5,092** (5,215 / 4,968) | cap 4, Humming kernel; two boots, 6 prompts each; [2026-10-16, T2005Z][r2005] |
| 32k | 32,768 | **5,683** (5,508 / 5,858) | cap 4, Humming kernel; two boots, 6 prompts each; [2026-10-16, T2005Z][r2005] |
| 128k shape | 126,976 | **5,718** (5,496 / 6,301 / 5,589 / 5,484) | served stack; four boots, 3 prompts each; [2026-10-17, T1134Z][r1134] |

The 8k and 128k rows were measured on the served image and configuration over four boots ([2026-10-17, T1134Z][r1134]); the same screens measured the previous Humming MoE kernel at 5,291 (8k) and 6,121 (128k) tok/s, so the Marlin kernel costs 4 % to 7 % of prefill rate ([2026-10-17, T0815Z][r0815] has the configuration before Marlin). The 16k and 32k rows come from the chunk-cap runtime with the Humming kernel, before the decode changes, with pipeline parallelism, all experts on GPU, MTP 3, 32 sequences and 20 GiB KV per card ([2026-10-16, T2005Z][r2005]). Prompt-processing rate is actual input tokens, including the chat template, divided by mean time to first token; requests run serially and ask for one output token.

### Conditions

Decode used short natural prompts, the chat template and the configuration above; request counts were 6 / 16 / 40 at concurrency 1 / 4 / 8. Prefill used random tokens, a separate seed per shape and no recorded prefix-cache hits. The measurement profile was SM offset +150, HBM NDIV 70 and a 175 W cap per card, as recorded in the [2026-10-16 recipe screen][r0833] and the [all-GPU screen][r0956]. The two-boot spread is shown directly in the tables; method details are [below](#how-the-numbers-are-measured).

Also passing: known-answer checks, 20/20 on every boot of [2026-10-17, T1048Z][r1048] and [T1134Z][r1134].

## Served configuration

The served state dated 2026-10-17 UTC uses [`scripts/serving.env`](scripts/serving.env), the `7a26091` image built by [`scripts/build.sh`](scripts/build.sh), and the tag `served/flashnext-170hx/2026-10-17`. The policy’s decode evidence is [T0020Z][r0020]; KV capacity is [2026-10-16, T1131Z][r1131]; the chunk policy is [2026-10-16, T2005Z][r2005]. Host paths, image selection, bind address, port and model alias are variables in [`host.env.example`](scripts/host.env.example).

| variable | value | purpose |
| --- | --- | --- |
| `QWEN38_PP` | `2` | Pipeline layout across the cards. |
| `EXTRA_VLLM_ARGS` | `--mamba-ssm-cache-dtype float32 --moe-backend marlin` | Keep the recurrent-state dtype equal on both stages; run the routed experts on vLLM's Marlin W4A16 MoE kernel. |
| `QWEN38_HOT_ONLY` | `0` | Use the ordinary GPU MoE path. |
| `CPU_OFFLOAD_GB` | `0` | No CPU expert execution. |
| `MEMORY_LIMIT` | `auto` | Runtime host-memory policy. |
| `HOST_RESERVE_GIB` | `8` | Reserve host memory outside the runtime budget. |
| `MAX_MODEL_LEN` | `131072` | Maximum request window. |
| `MAX_NUM_SEQS` | `32` | Scheduler sequence limit. |
| `KV_CACHE_MEMORY_BYTES` | `21474836480` | Explicit KV budget per card. |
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

The runtime also includes CUDA-graph support for a batch-size draft schedule. The served policy keeps a fixed MTP depth; the schedule was screened but not promoted ([2026-10-17, T0020Z][r0020]). Attribution is in [`THIRD_PARTY.md`](THIRD_PARTY.md).

## Why pipeline parallel on these cards

The links are PCIe Gen2 x4 and do not provide P2P, so tensor-parallel collectives pass through host memory. Pipeline parallelism partitions decoder layers between the cards and transfers activations at stage boundaries. The following measurements are specific to this hardware and the stated recipes.

| runtime and checkpoint | c1 per-stream decode, tok/s | c8 wall-time output, tok/s | conditions and source |
| --- | ---: | ---: | --- |
| Morrowmake recipe, TP2, EXL3 5.05 bpw | 71.0 | 210.3 | thinking-on chat, temperature zero, 512 output tokens; [2026-10-16 08:33 UTC, `2026-10-16T0833Z-morrow-recipe-screen`][r0833] |
| DominikBucko-derived runtime, PP2, W4A16/FP8PLE | 122.2 | 413.4 | all experts on GPU, 8 sequence slots, MTP 3; same benchmark shapes; [2026-10-16 09:56 UTC, `2026-10-16T0956Z-flashnext-vllm-screen`][r0956] |

These rows use different checkpoint formats and runtime recipes; they do not isolate the cost of parallelism alone. The current served policy is measured separately in [Numbers](#numbers). The Morrowmake recipe’s PP2 attempt rejected its n-gram PLE configuration ([2026-10-16 23:12 UTC, `2026-10-16T2312Z-morrow-recipe-screen`][r2312]). The stock vendor image with `VLLM_PLE_CPU_OFFLOAD=1` also refused `PP=2` ([2026-10-17 00:52 UTC, `2026-10-17T0052Z-flashnext-stock-boot`][r0052]); there is no stock PP2 throughput result.

## How the numbers are measured

[`bench.sh`](scripts/bench.sh) uses `vllm bench serve` against the chat endpoint. The decode shapes are `c1`, `c4`, `c8`, `c16`, `c24` and `c32`, with 6, 16, 40, 40, 72 and 96 requests respectively. `OUT` defaults to 512 tokens, temperature is zero and thinking uses the checkpoint’s default chat template. Earlier shapes use natural prose prompts; the larger shapes include code. The archived [2026-10-17 T0020Z records][r0020] returned 512 tokens per request. The current wrapper sets `--ignore-eos` explicitly; the archived records, rather than that wrapper change, establish the measured lengths.

The per-stream estimator is the reciprocal of mean time per output token, `1000 / mean_tpot_ms`; it is not a mean of per-request decode rates. The c8 total is the benchmark’s `output_throughput`, which includes first-token latency, request turnover and draining. The saved records do not contain the simultaneous-stream decode aggregate, so it is not reconstructed by multiplication. First-token latency stays in the raw JSON ([2026-10-17, T0020Z][r0020]).

Prefill shapes ask for random input lengths 8,192, 16,384, 32,768 and 126,976 with one output token and concurrency one. Their default counts are 4, 2, 2 and 1; `PREFILL_REPS` multiplies those counts. Each invocation chooses a fresh seed; each prefill shape uses its own offset. The larger T2005Z run used `PREFILL_REPS=3`; the 2026-10-17 T0815Z run used `PREFILL_REPS=3` on the served image for 8k and 128k ([2026-10-16, T1929Z][r1929], [T2005Z][r2005], [2026-10-17, T0815Z][r0815]).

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

The build wrapper clones the public runtime branch into `.runtime/vllm`, checks out `7a26091` and builds its `docker/Dockerfile` as `qwen38-flash-next-170hx:7a26091`. `SOURCE_DIR` and `IMAGE` can override the output locations. Existing runtime checkouts must be clean. The runtime recipe may resolve external base images and dependencies; the revision pin alone is not a byte-for-byte image guarantee. Build and GPU execution were not run during repository preparation.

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
SHAPES="c1 c4 c8" bash scripts/screen.sh \
  "pp2-s32-kv20-pc4-pleearly-fuse-cand pp2-s32-kv20-pc4-pleearly-fuse-plefast-ppbal-cand pp2-s32-kv20-pc4-pleearly-fuse-cand pp2-s32-kv20-pc4-pleearly-fuse-plefast-ppbal-cand"
```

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
