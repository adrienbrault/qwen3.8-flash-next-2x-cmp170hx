# Qwen3.8-Flash-Next on two CMP 170HX cards

![Recipe card: two CMP 170HX cards, measured decode and KV budget, 2026-10-18](docs/img/recipe-card-48e2edd9.png)

Serving configuration, vLLM image recipe, launcher, instruments, and measurements for Qwen3.8-Flash-Next on two memory-unlocked NVIDIA CMP 170HX cards.

This recipe preserves the final recorded configuration of a Ryzen 9 5900X host with two CMP 170HX cards retired on 2026-10-19; “served” below refers to its final recorded policy and measurements dated 2026-10-18.

**Goal.** Serve all routed experts on GPU across two PCIe Gen2 x4 CMP 170HX cards without P2P, balancing quality, single-stream decode speed, and multi-session KV capacity.

- **Model** ([Sources and licences](THIRD_PARTY.md))
  - [albucino/Qwen3.8-Flash-Next-W4A16-FP8PLE][model] (no weights in this repository; served as `flashnext` on port `8022`)
    - W4A16 routed experts resident on GPU via Marlin W4A16 MoE, plus load-time per-output-channel INT8 GDN/QSA/output projections and one shared target/draft LM head via Marlin W8A16
    - BF16 indexer, router, gates/control, HC, shared experts, and draft backbone; FP8 PLE table (`~51 GB`) read from host NVMe via an offload worker
  - Paired with the checkpoint’s native MTP drafter (`depth=3`, reusing the packed INT8 LM head)
- **Engine** ([Public fork][fork] · [Stack details](docs/CONFIGURATION.md#runtime-stack-and-patches) · [Build script](scripts/build.sh))
  - [adrienbrault/vllm][fork] (`PP=2`, tag `served/flashnext-170hx/2026-10-18`) built on [DominikBucko/qwen38-flash-next-2x3090][base]:
    - Ampere `sm_80` port, two-stage pipeline parallelism with final-stage MTP relay, cap-4 prefill chunking, and balanced decode cohorts across pipeline phases
    - Early native FP8 PLE lookup with nonblocking cached reads and cold-row I/O workers, decode fusions (sigmoid/multiply, deferred shared add, QSA zero-fill), and Marlin W4A16/W8A16 kernels
  - [Launcher](scripts/serve.sh) with [serving policy](scripts/serving.env) and [host template](scripts/host.env.example)
- **Window and KV pool** ([Served check][r0117] · [Headroom check][r0053])
  - **131,072** tokens per request
  - **32** concurrent sequence slots
  - **1,373,693** shared logical BF16 KV tokens (`21.5 GiB` per card) with BF16 recurrent state on both pipeline stages (`retention=832`)
- **Enabled features** ([All switches](docs/CONFIGURATION.md) · [Observed traps](docs/GOTCHAS.md))
  - Fixed MTP speculative decoding (depth 3; batch-size dynamic MTP graphs disabled)
  - Host-NVMe `mmap` FP8 PLE offload with native nonblocking reads and a cold-row worker pool
  - Cap-4 prefill chunking, asynchronous scheduling, and Ampere skinny decode GEMM

## Numbers

Measured through the live API on 2026-10-18 01:17 UTC after the 01:14 UTC promotion of revision `067236d` (configured `175 W`/card cap, `SM +150`, `HBM NDIV 70`, `T=0`, single served boot). [Served check][r0117] · [Head screen][rhead2312] · [Prefill screen][r2202] · [Headroom check][r0053]

Measurements separate **thinking-on chat** (`bench.sh`, `c1/c4/c8`, 512 output tokens) from **thinking-off single-stream probes** (`decode_probe.py`, code, structured text, and prose, 400-token limit) because speculative acceptance varies by text kind.

| workload (T=0, 2026-10-18 01:17 UTC) | concurrent requests | output tokens per request | metric | served rate (tok/s) | source |
| --- | ---: | ---: | --- | ---: | --- |
| thinking-on prose | 1 | 512 | per-stream decode (`1000 / mean TPOT`) | **159.0** | [T0117Z][r0117] |
| thinking-on prose | 4 | 512 | per-stream decode (`1000 / mean TPOT`) | **105.9** | [T0117Z][r0117] |
| thinking-on mixed prose/code | 8 | 512 | secondary wall-time aggregate | **565.3** | [T0117Z][r0117] |
| thinking-off code probe | 1 | 400-token limit (median 400) | median per-stream decode | **237.4** | [T0117Z][r0117] |
| thinking-off structured probe | 1 | 400-token limit (median 400) | median per-stream decode | **240.1** | [T0117Z][r0117] |
| thinking-off prose probe | 1 | 400-token limit (median 400) | median per-stream decode | **171.5** | [T0117Z][r0117] |

Chat mean TTFT is separate from decode: `191 ms` at c1, `274 ms` at c4, and `282 ms` at c8 ([T0117Z][r0117]). Saved records contain no simultaneous-stream decode aggregate; c8 is total completion tokens divided by benchmark wall time.

In the separate interleaved x2 head screen ([T2312Z][rhead2312], 21 GiB KV/card vs BF16-head control on the same image), adding shared INT8 target/draft heads changed c1 per-stream by `-0.1 %`, c4 by `+2.9 %`, c8 wall-time aggregate by `-0.8 %`, structured probe by `+4.3 %`, and 8k prefill (4 prompts/boot) by `-3.2 %`, while freeing `482 MiB` on card 1 ([full breakdown](docs/HISTORY.md#head-screen-and-prefill-comparison-2026-10-17)).

Prefill rates below were measured on earlier configurations (serial c1, `T=0`, 1 output token; actual tokens including chat template divided by mean TTFT; means of two boots) and do not remeasure the later shared-INT8-head, `21.5 GiB` policy:

| prefill workload | random input tokens (pre-template) | prompt rate (tok/s) | measured configuration and source |
| --- | ---: | ---: | --- |
| 8k, stack before INT8 heads | 8,192 | **4,523** (4,175 / 4,871) | `05e84f6`, W8 dense + BF16 state, BF16 heads, 21 GiB KV, 12 prompts/boot; same-session Marlin-only `4,728` (`-4.3 %`); [T2202Z][r2202] |
| 128k shape, stack before INT8 heads | 126,976 | **5,455** (5,153 / 5,757) | same stack, 3 prompts/boot; same-session Marlin-only `5,479` (`-0.4 %`); [T2202Z][r2202] |
| 16k, earlier Humming config | 16,384 | **5,092** (5,215 / 4,968) | cap 4, Humming MoE, W8 off, FP32 state, 20 GiB KV, before decode fusions, 6 prompts/boot; [T2005Z][r2005] |
| 32k, earlier Humming config | 32,768 | **5,683** (5,508 / 5,858) | same earlier Humming config, 6 prompts/boot (16k/32k not remeasured on current stack); [T2005Z][r2005] |

### Quality gates

Dense W8 quantization, BF16 recurrent state, and shared INT8 heads change numerics and are not bit-identical. Each precision step was gated with [scripts/quality](scripts/quality/README.md) across 240 documents (`491,275` top-20 teacher-forced positions, `175` deep probes >= 64k, `90` greedy 128-token chunks at c1, `T=0`) against a same-configuration reboot (NULL) to account for cross-boot nondeterminism (`96.04 %`–`96.13 %` NULL top-1 agreement).

| gate (UTC) | change vs gate REF | truncated KL (cand vs NULL) | corpus PPL delta | top-1 (cand vs NULL) | flips p1 > 0.99 (cand vs NULL) | deep >= 64k / greedy Fisher p | verdict |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| **r4** (10-18) | **Shared INT8 target + draft heads** (21 GiB KV) | **0.0066** vs 0.0062 | **-0.356 %** | **95.88 %** vs 96.08 % | **0.027 %** vs 0.020 % | `p=0.810` / `p=0.437` | **PASS** ([GATE][gate-r4]) |
| r3 (10-17) | BF16 recurrent state + 21 GiB KV | 0.0072 vs 0.0060 | +0.013 % | 95.66 % vs 96.13 % | 0.035 % vs 0.022 % | `p=0.294` / `p=0.170` | PASS ([GATE][gate-r3]) |
| r2 (10-17) | Per-channel INT8 GDN/QSA/output | 0.0095 vs 0.0061 | -0.040 % | 94.89 % vs 96.04 % | 0.054 % vs 0.031 % | `p=0.106` / `p=0.439` | PASS ([GATE][gate-r2]) |

- **Served head gate (r4, [T0006Z][r0006]):** passed all four pre-registered bars (`5/175` deep flips vs `7/175` NULL; `29/90` greedy matches vs `31/90` NULL) with `20/20` known answers on all three boots; r4 tested `21 GiB` KV/card while the promoted boot serves `21.5 GiB`.
- **Earlier gates and limits:** [r1][r1803] recorded W8 FAIL on tight fixed sparse margins (`5/60` deep, `8/30` greedy) before [r2][r1849] introduced Fisher tests and larger samples; passing bars do not establish numerical equivalence, and full per-gate tables (including `W8 g128` and `BF16 GDN state` arms) are preserved in [docs/HISTORY.md](docs/HISTORY.md#quality-gates).

### Serving checks and probes

- **Known answers and completions** ([T0117Z][r0117] · [T2312Z][rhead2312] · [T0006Z][r0006] · [T0053Z][r0053]): **20/20** PASS on every boot of the head screen, r4, headroom screen, and promoted boot; live chat completed `6 / 16 / 40` requests without failures (`3,072 / 8,192 / 20,480` output tokens, `512` each) and probes hit median `400` tokens.
- **KV headroom** ([T0053Z][r0053]): card-1 peaks reached `63,666 MiB` at `22 GiB` KV (`~1.87 GB` free) and `64,726 MiB` at `23 GiB` (`~0.8 GB` free) during c8 and long prefill; the served `21.5 GiB` policy spends the `482 MiB` freed by the shared INT8 heads while retaining margin.
- **Why pipeline parallel on PCIe Gen2 x4** ([Comparison](docs/CONFIGURATION.md#why-pipeline-parallel-on-these-cards)): without GPU P2P, early PP2 W4A16/FP8PLE reached `122.2` c1 / `413.4` c8 ([T0956Z][r0956]) vs `71.0` / `210.3` on a different TP2 EXL3 5.05 bpw recipe ([T0833Z][r0833]); both stock vendor PP2 and Morrowmake PP2 refused to boot.

## Quick start

Requires Linux x86-64, two memory-unlocked 64 GB CMP 170HX cards, an NVIDIA driver, Docker with the NVIDIA Container Toolkit, 64 GB host RAM, and [albucino/Qwen3.8-Flash-Next-W4A16-FP8PLE][model] with its runtime MTP files on local NVMe.

```bash
bash scripts/build.sh
cp scripts/host.env.example scripts/host.env
# Edit MODEL_DIR and any other host settings in scripts/host.env.
bash scripts/serve.sh
```

For `systemd` unit installation, `PUBLISH_ADDR` / `VLLM_API_KEY` setup, benchmark commands, interleaved screening, and all 36 `serving.env` switches, see [docs/REPRODUCING.md](docs/REPRODUCING.md) and [docs/CONFIGURATION.md](docs/CONFIGURATION.md).

**Keep `VLLM_PREFIX_CACHE_RETENTION_INTERVAL=832` whenever BF16 recurrent state is enabled (the default 1,600 fails validation), and set `VLLM_API_KEY` before binding beyond loopback.**

## Changes, configs, and patches applied

Promoted milestones, newest first ([serving policy](scripts/serving.env) · [stack details](docs/CONFIGURATION.md) · [full history](docs/HISTORY.md)):

- **Shared INT8 target/draft heads & 21.5 GiB KV (`067236d`, 2026-10-18 01:14 UTC)** ([Served check][r0117] · [Head screen][rhead2312] · [r4][r0006])
  - Extended `QWEN38_W8_SCOPE` to `gdn,qsa,out,head,draft_head` so target and MTP drafter reuse one packed Marlin W8A16 head (draft backbone stays BF16), freeing `482 MiB` on card 1 and raising KV to `21.5 GiB`/card
  - **1,373,693** logical KV tokens, `20/20` known answers, **r4 PASS**, c1 **159.0**, c4 **105.9**, c8 wall-time **565.3**, code/structured probes **237.4 / 240.1** tok/s
- **BF16 recurrent state & 21 GiB KV (`05e84f6`, 2026-10-17 21:54 UTC)** ([Screen][r2008] · [r3][r2055]): enabled `--mamba-ssm-cache-dtype bfloat16` on both stages with `VLLM_PREFIX_CACHE_RETENTION_INTERVAL=832`, growing the KV pool `+16.3 %` to `1,342,206` tokens after **r3 PASS**
- **Per-channel INT8 dense projections & Marlin W4A16 MoE (`05e84f6` / `7a26091`, 2026-10-17)** ([W8 screen][r1741] · [r2][r1849] · [Marlin][r1048]): switched routed experts to `--moe-backend marlin` (`12:27 UTC`), then quantized 48 GDN/QSA/output projections per stage via Marlin W8A16 (`20:04 UTC`) after **r2 PASS**
- **Ampere PP2 port, PLE offload, cap-4 prefill & decode fusions (2026-10-16 – 2026-10-17 07:07 UTC):** initial `sm_80` PP2 + MTP 3 bring-up, 20 GiB KV / 32 slots, `QWEN38_PREFILL_CHUNKS=4`, early/native FP8 PLE offload, decode fusions, and `QWEN38_PP_BALANCE=1` archived in [docs/HISTORY.md](docs/HISTORY.md) and [bench/results](bench/results/)

## Progression across served configurations

Recorded promotions across the 2026-10-16 to 2026-10-18 optimization sequence (thinking-on chat `T=0`, 512 output tokens; different sessions and boot counts — see [docs/HISTORY.md](docs/HISTORY.md) for per-boot figures and exact promotion times):

| Release (UTC) | c1 per-stream (tok/s) | c4 per-stream (tok/s) | c8 wall-time (tok/s) | Structured probe (tok/s) | KV pool | Source | Description |
| --- | ---: | ---: | ---: | ---: | ---: | --- | --- |
| **067236d**<br>`26-10-18` | **159.0** | **105.9** | **565.3** | **240.1** | **1.37M** | [T0117Z][r0117] | Shared INT8 target/draft heads, BF16 state, `21.5 GiB` KV/card (1 live boot) |
| **05e84f6 (BF16)**<br>`26-10-17` | 155.5 | 101.9 | 558.7 | 233.9 | 1.34M | [T2008Z][r2008] | BF16 recurrent state + retention `832` + `21 GiB` KV/card (2-boot mean) |
| **05e84f6 (W8)**<br>`26-10-17` | 153.9 | 99.4 | 545.4 | 230.8 | 1.15M | [T2008Z][r2008] | Per-channel INT8 GDN/QSA/output via Marlin W8A16, `20 GiB` KV (2-boot mean; [T1741Z][r1741]) |
| **7a26091**<br>`26-10-17` | 140.6 | 91.7 | 531.6 | 212.6 | 1.15M | [T1048Z][r1048] | Marlin W4A16 MoE before dense W8, early/native PLE, PP balance (2-boot mean) |
| **Initial PP2**<br>`26-10-16` | 122.2 | — | 413.4 | — | — | [T0956Z][r0956] | First all-GPU PP2 bring-up (Humming MoE, 8 slots, MTP 3) |

## Hardware

| Part | Details |
| --- | --- |
| GPUs | <ul><li>Two NVIDIA CMP 170HX (GA100, `sm_80`), memory-unlocked (`2 × 64 GB` = `128 GB` HBM2e total)</li><li>PCIe Gen2 x4 per card, <strong>no PCIe P2P</strong>, configured `175 W` power cap per card (`SM +150`, `HBM NDIV 70`; draw not measured)</li></ul> |
| Host and memory | <ul><li>AMD Ryzen 9 5900X (12 cores / 24 threads), `64 GB` RAM (host retired `2026-10-19`)</li><li>Host NVMe storing checkpoint and `~51 GB` FP8 PLE table read via `mmap` and cold-row I/O workers (<a href="docs/CONFIGURATION.md#host-and-gpu-profile">host profile</a>)</li></ul> |

## Method, caveats and repository map

- **Estimators and scope:** chat per-stream decode is `1000 / mean TPOT` (reciprocal of a mean); c8 is completion tokens divided by wall time (secondary aggregate, never reconstructed by multiplication); TTFT is reported separately; prefill rows reflect earlier stacks ([T2202Z][r2202], [T2005Z][r2005])
- **Workload conditions:** live chat ran `6 / 16 / 40` requests (`512` tokens each, EOS suppression off, no warm-up); probes ran `T=0`, thinking off, `400`-token limit; prefill used fresh invocation/shape seeds without retained prefix-cache or page-cache warm-up records ([Instruments](docs/REPRODUCING.md#measurement-instruments-and-method) · [Traps](docs/GOTCHAS.md))
- **Nondeterminism and precision:** unchanged boots vary across restarts (NULL top-1 agreement `96.04 %` in r2), so greedy identity is diagnostic only; W8 projections, BF16 state, and shared INT8 heads passed gates r2–r4 but are not bit-identical
- **Retired host:** the recorded Ryzen 9 5900X + two CMP 170HX box was retired on `2026-10-19`; build and GPU execution were not run during repository preparation
- **Repository map**
  - **Config and scripts:** [Serving policy](scripts/serving.env) · [Launcher](scripts/serve.sh) · [Build wrapper](scripts/build.sh) · [Benchmarks](scripts/bench.sh) · [Screen driver](scripts/screen.sh)
  - **Docs and evidence:** [Configuration](docs/CONFIGURATION.md) · [Reproducing](docs/REPRODUCING.md) · [History & quality gates](docs/HISTORY.md) · [Gotchas](docs/GOTCHAS.md) · [Benchmark archive](bench/results/) · [Third-party licences](THIRD_PARTY.md)

Original repository material is under [MIT](LICENSE). Runtime dependencies and checkpoint weights retain their own licences in [THIRD_PARTY.md](THIRD_PARTY.md) (including Apache-2.0 runtime code and `qwen-community-1.0` checkpoint terms).

[fork]: https://github.com/adrienbrault/vllm/tree/adrien/dominik-4dca58f/170hx
[base]: https://github.com/DominikBucko/qwen38-flash-next-2x3090/tree/4dca58f7243f3910ba072a97e7f29fcf6f5636f3
[model]: https://huggingface.co/albucino/Qwen3.8-Flash-Next-W4A16-FP8PLE
[r0833]: bench/results/2026-10-16T0833Z-morrow-recipe-screen/NOTES.md
[r0956]: bench/results/2026-10-16T0956Z-flashnext-vllm-screen/NOTES.md
[r2005]: bench/results/2026-10-16T2005Z-flashnext-vllm-screen/NOTES.md
[r1048]: bench/results/2026-10-17T1048Z-flashnext-vllm-screen/NOTES.md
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
[gate-r2]: bench/results/2026-10-17T1849Z-flashnext-vllm-screen/GATE.txt
[gate-r3]: bench/results/2026-10-17T2055Z-flashnext-vllm-screen/GATE.txt
[gate-r4]: bench/results/2026-10-18T0006Z-flashnext-vllm-screen/GATE.txt
