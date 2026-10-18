# Prefill remeasurement, 2026-10-17 22:02 UTC

This interleaved x2 screen compares the then-served W8 + BF16 recurrent-state + kv21 stack with the Marlin-only policy promoted at 2026-10-17 12:27 UTC. Both arms used the already served `05e84f6` image, historical alias `:sm80` (`91fc611473c9`), on the 2x CMP 170HX box with checkpoint `albucino/Qwen3.8-Flash-Next-W4A16-FP8PLE`. Order was Marlin-only, stack, Marlin-only, stack. Common settings were PP2, all experts on GPU, MTP 3, 32 sequence slots, BF16 KV, cap-4 prefill, early/native PLE, decode fusions and balanced pipeline cohorts. Marlin-only used FP32 recurrent state, no dense W8 and 20 GiB KV per card. The stack used BF16 recurrent state, per-output-channel INT8 GDN/QSA/output projections and 21 GiB KV; both target and draft heads remained BF16.

`bench.sh` used `PREFILL_REPS=3`: 12 serial requests at the 8k shape and three at the 128k shape per boot, concurrency one, temperature zero and one output token. Random input lengths before the chat template were 8,192 and 126,976 tokens; actual input counts including the template are retained in the benchmark JSON. Prompt-processing rate is mean actual input tokens divided by mean time to first token. Means below average the printed boot rates.

| arm | 8k r1 / r2, tok/s | 8k mean, tok/s | 128k r1 / r2, tok/s | 128k mean, tok/s |
| --- | ---: | ---: | ---: | ---: |
| Marlin-only, FP32 state, kv20 | 4,550 / 4,906 | 4,728 | 5,419 / 5,539 | 5,479 |
| W8 + BF16 state, kv21, BF16 heads | 4,175 / 4,871 | 4,523 | 5,153 / 5,757 | 5,455 |

The stack’s mean was 4.3 % lower at 8k and 0.4 % lower at 128k. Its boot rates span 4,175–4,871 and 5,153–5,757 tok/s respectively. Two pairs do not resolve a small prefill difference amid this spread. This is a measurement of the stack before INT8 heads, not the later `067236d` image or the 21.5 GiB served policy. The separate [head screen](../2026-10-17T2312Z-flashnext-vllm-screen/NOTES.md) measured the incremental head effect with four 8k prompts per boot.

All four boots passed known answers 20/20. Every prefill request completed without failures and returned one output token. Invocation seeds differ between boots and prefill shapes; `workload-config.txt` retains the active dataset fields, including zero configured warm-up requests and disabled EOS suppression. Source logs include an initial single-prompt test. Prefix-cache hit counters and a host page-cache warm-up record are not retained.

The archive keeps benchmark JSON, `run.log`, `arm-*.env`, `known-*.txt` and selected CLI workload fields. Host model paths were replaced by the checkpoint ID and absolute result references by basenames or `.`. Full CLI logs, generated identity replies and telemetry are omitted. Measurements above are from this directory on 2026-10-17 22:02 UTC; no workload was rerun during recipe preparation.
