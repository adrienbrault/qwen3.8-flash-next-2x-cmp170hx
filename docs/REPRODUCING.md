# Reproducing and measuring

Build, service setup, benchmark execution, interleaved screening, and measurement methodology for **Qwen3.8-Flash-Next** on two CMP 170HX cards. The recorded host was retired on `2026-10-19`; build and GPU execution were not re-run during repository preparation.

## Prerequisites

Use a Linux host with both GPUs available, the required 64 GB memory unlock already applied, a working NVIDIA driver, Docker, and the NVIDIA Container Toolkit. The recorded host used a Ryzen 9 5900X and 64 GB RAM. Prepare [albucino/Qwen3.8-Flash-Next-W4A16-FP8PLE][model] in a host directory, including its runtime MTP files; checkpoint assembly and GPU firmware or clock setup are outside these scripts. Hardware utilities (`cmpunlocker`, `170tune`) are credited in [THIRD_PARTY.md](../THIRD_PARTY.md).

## Build and launch

Build on the target Linux host, then configure paths and launch:

```bash
bash scripts/build.sh
cp scripts/host.env.example scripts/host.env
# Edit MODEL_DIR and any other host settings in scripts/host.env.
bash scripts/serve.sh
```

[scripts/build.sh](../scripts/build.sh) clones the public runtime branch (`adrien/dominik-4dca58f/170hx`) into `.runtime/vllm`, checks out `067236d1958a27018eb9d35651cc1e8a822a2274`, and builds its `docker/Dockerfile` as `qwen38-flash-next-170hx:067236d`. `SOURCE_DIR` and `IMAGE` can override the output locations. Existing runtime checkouts must be clean. The runtime recipe may resolve external base images and dependencies; the revision pin alone is not a byte-for-byte image guarantee.

[scripts/serve.sh](../scripts/serve.sh) loads `host.env`, then [scripts/serving.env](../scripts/serving.env), then an optional override file. `HOST_ENV` and `SERVING_ENV` can select other files. The sample host file ([scripts/host.env.example](../scripts/host.env.example)) leaves binding at the runtime’s loopback default; set `PUBLISH_ADDR` and provide `VLLM_API_KEY` through a private environment when exposing the API. All benchmark and probe scripts accept `VLLM_API_KEY`.

## Systemd service

Replace `@REPO_DIR@` and `@USER@` in [scripts/flashnext.service.example](../scripts/flashnext.service.example), install the edited unit as `/etc/systemd/system/flashnext.service`, and create `/etc/flashnext/flashnext.env` with mode `0600` containing `VLLM_API_KEY`. If a separate GPU-profile unit is required, add its ordering dependency before enabling this service. Then run:

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now flashnext.service
```

## Benchmarks and interleaved screens

Install the vLLM CLI and its benchmark dependencies in the host environment; the source instruments used vLLM `0.31.0`. Set `VLLM_BIN` if its executable is outside `PATH`. Example commands with a local tokenizer directory:

```bash
TOK=/path/to/Qwen3.8-Flash-Next-W4A16-FP8PLE \
  bash scripts/bench.sh 8022 .runtime/manual-results served
python3 scripts/decode_probe.py 8022 2
python3 scripts/known_answers.py 8022 2

# Build a candidate image with IMAGE=qwen38-flash-next-170hx:cand, then compare.
SHAPES="c1 c4 c8 prefill" bash scripts/screen.sh \
  "pp2-s32-kv20-pc4-pleearly-fuse-plefast-ppbal-marlin-cand pp2-s32-kv20-pc4-pleearly-fuse-plefast-ppbal-marlin-w8-cand pp2-s32-kv20-pc4-pleearly-fuse-plefast-ppbal-marlin-cand pp2-s32-kv20-pc4-pleearly-fuse-plefast-ppbal-marlin-w8-cand"
```

For quality screens, set `QUALITY=1` and `CORPUS` as described in [scripts/quality/README.md](../scripts/quality/README.md); the driver runs the quality probes after known-answer checks.

[scripts/screen.sh](../scripts/screen.sh) requires `flock`, `curl`, Python, the vLLM benchmark CLI, Docker access, and `nvidia-smi`. It stops an active `flashnext` service and restores it on exit; `SERVICE` selects another service and an empty value disables service management. Run it after draining clients. Its local outputs include boot logs and generated replies, which need review and sanitization before publication. Published round notes live under [bench/results](../bench/results/); promotions are in [docs/HISTORY.md](HISTORY.md).

## Measurement instruments and method

[scripts/bench.sh](../scripts/bench.sh) uses `vllm bench serve` against the chat endpoint. The decode shapes are `c1`, `c4`, `c8`, `c16`, `c24`, and `c32`, with `6`, `16`, `40`, `40`, `72`, and `96` requests respectively. `OUT` defaults to `512` tokens, temperature is zero, and thinking uses the checkpoint’s default chat template. Earlier shapes use natural prose prompts; the larger shapes include code. The live served check [2026-10-18 T0117Z][r0117] completed `6 / 16 / 40` requests without failures, returning `3,072 / 8,192 / 20,480` output tokens (512 each), with EOS suppression disabled and no configured warm-up requests. The [2026-10-17 T1741Z run log][r1741] and archived [T0020Z records][r0020] likewise returned 512 tokens per chat request without failures. The current wrapper sets `--ignore-eos` explicitly; the archived records, rather than that wrapper change, establish the measured historical lengths.

The per-stream estimator is the reciprocal of mean time per output token, `1000 / mean_tpot_ms`; it is not a mean of per-request decode rates. The c8 total is the benchmark’s `output_throughput`, which includes first-token latency, request turnover, and draining. The saved records do not contain a simultaneous-stream decode aggregate, so it is not reconstructed by multiplication. First-token latency is reported separately in [README.md](../README.md#numbers) and the [2026-10-18 T0117Z run log][r0117].

Prefill shapes ask for random input lengths `8,192`, `16,384`, `32,768`, and `126,976` with one output token and concurrency one. Their default counts are `4`, `2`, `2`, and `1`; `PREFILL_REPS` multiplies those counts. Each invocation chooses a fresh seed; each prefill shape uses its own offset. The larger [T2005Z][r2005] run used `PREFILL_REPS=3`; the [2026-10-17 T0815Z][r0815] run used `PREFILL_REPS=3` on the pre-Marlin image for 8k and 128k ([2026-10-16, T1929Z][r1929], [T2005Z][r2005], [2026-10-17, T0815Z][r0815]).

[scripts/decode_probe.py](../scripts/decode_probe.py) uses thinking off, temperature zero, and a 400-token limit. It measures code, structured text, and prose separately, using server completion-token usage and the interval between the first and last content or reasoning events. Stream events can hold multiple tokens. [scripts/known_answers.py](../scripts/known_answers.py) checks answer patterns and malformed text; [scripts/greedy_ident.py](../scripts/greedy_ident.py) captures fixed greedy replies for inspection. Greedy equality is not a promotion gate because identical configurations also differ between boots ([2026-10-16, T2142Z][r2142]).

[scripts/screen.sh](../scripts/screen.sh) accepts a quoted, ordered arm list, runs the known-answer check on each boot, and preserves one result set per boot. Interleaved x2 means control, candidate, control, candidate; repeat the entire list when more candidate arms are involved. The [T2142Z][r2142] and [T0020Z][r0020] screens used that method. Use the same warm-up and workload on all arms and retain both boot figures; cold PLE rows and the host page cache affect timing ([2026-10-16, T2242Z][r2242]; [2026-10-17, T0020Z][r0020]). Additional measurement traps are documented in [docs/GOTCHAS.md](GOTCHAS.md).

[model]: https://huggingface.co/albucino/Qwen3.8-Flash-Next-W4A16-FP8PLE
[r1929]: ../bench/results/2026-10-16T1929Z-flashnext-vllm-screen/NOTES.md
[r2005]: ../bench/results/2026-10-16T2005Z-flashnext-vllm-screen/NOTES.md
[r2142]: ../bench/results/2026-10-16T2142Z-flashnext-vllm-screen/NOTES.md
[r2242]: ../bench/results/2026-10-16T2242Z-flashnext-vllm-screen/NOTES.md
[r0020]: ../bench/results/2026-10-17T0020Z-flashnext-vllm-screen/NOTES.md
[r0815]: ../bench/results/2026-10-17T0815Z-flashnext-vllm-screen/NOTES.md
[r1741]: ../bench/results/2026-10-17T1741Z-flashnext-vllm-screen/NOTES.md
[r0117]: ../bench/results/2026-10-18T0117Z-served-check/NOTES.md
