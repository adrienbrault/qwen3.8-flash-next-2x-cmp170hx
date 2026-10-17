# W8 dense serving screen, 2026-10-17 17:41 UTC

This interleaved x2 screen ran base, W8, base, W8 on the same `:cand` image, identified in the source record as historical patch `7a04261a`; the image became served revision `05e84f6`, tag `served/flashnext-170hx/2026-10-17-2`. Base used Marlin W4A16 MoE, PP2, all experts on GPU, MTP 3, 32 sequence slots, 20 GiB BF16 KV per card, cap-4 prefill, early/native PLE, decode fusions and PP balance. W8 added `QWEN38_W8_DENSE=int8`, scope `gdn,qsa,out`, group size `-1`: per-output-channel INT8 weights on Marlin W8A16, 48 enrolled projections per stage. Indexer, router, gates/control, HC, shared experts, PLE, heads and the MTP drafter remained BF16. The original enrollment messages confirmed 48 projections on each stage and warned that target numerics change.

The instruments were `scripts/bench.sh` and `scripts/decode_probe.py`. Chat used temperature zero, thinking on, 512 output tokens, 6 / 16 / 40 requests at concurrency 1 / 4 / 8. The structured probe used thinking off, temperature zero, concurrency one, a 400-token limit, two prompts and two requests per prompt per boot; median completion length was 400 tokens on every boot. Chat per-stream rate is `1000 / mean TPOT`, the reciprocal of mean time per output token, not a mean of reciprocals. Probe rates are boot medians. The c8 aggregate is the secondary wall-time estimator, total output tokens divided by benchmark duration; it is not a simultaneous-stream decode aggregate.

| arm and boot | c1 per-stream, tok/s | c4 per-stream, tok/s | c8 secondary wall-time aggregate, tok/s | 8k prefill, tok/s | structured probe, tok/s |
| --- | ---: | ---: | ---: | ---: | ---: |
| base r1 | 140.4 | 96.6 | 534.2 | 4,429 | 217.9 |
| W8 r1 | 148.4 | 98.7 | 551.8 | 4,472 | 229.8 |
| base r2 | 135.3 | 92.7 | 527.6 | 4,451 | 211.5 |
| W8 r2 | 150.4 | 99.8 | 548.1 | 4,830 | 230.5 |

Means of printed boot figures give W8 changes of +8.4 % at c1, +4.9 % at c4, +3.6 % at c8 and +7.2 % on the structured probe. Prefill used random 8,192-token inputs before the chat template, about 8,244 actual tokens per prompt, concurrency one, temperature zero and one output token; its estimator is actual mean input tokens divided by mean time to first token. Each boot ran four prompts, fewer than the 12 per boot in the T1134Z Marlin screen. Mean W8 prefill was 4,651 tok/s against base 4,440 tok/s. The 16k, 32k and 128k shapes were not measured here.

| arm | mean time to first token, c1 ms | c4 ms | c8 ms |
| --- | ---: | ---: | ---: |
| base r1 | 187 | 249 | 271 |
| W8 r1 | 190 | 256 | 293 |
| base r2 | 187 | 267 | 281 |
| W8 r2 | 188 | 280 | 284 |

Every boot completed 6/6, 16/16 and 40/40 chat requests without failures, recording 3,072, 8,192 and 20,480 output tokens respectively; these counts establish the 512-token request length. All four prefill requests completed on every boot. Known answers passed 20/20 per boot. The fixed KV budget retained the 1,154,197-token pool. The published small records do not include a prefix-cache hit counter or explicit warm-up/page-cache conditions; the broader recipe measurement profile is documented in the README.

Greedy identity against base r1 was 2/8 for each W8 boot, while base r2 itself matched only 3/8. This diagnostic cannot establish quality equivalence on a stack with cross-boot nondeterminism. Quality gate [r1](../2026-10-17T1803Z-flashnext-vllm-screen/NOTES.md) recorded FAIL; the later [r2](../2026-10-17T1849Z-flashnext-vllm-screen/NOTES.md) recorded PASS under revised, pre-registered bars. The owner accepted the numerical change and served W8 channel at 2026-10-17 20:04 UTC.

The archive retains `run.log` and `arm-*.env`; source notes were rewritten to state estimators and promotion evidence. Container image names and the `/model` container mount are historical arm settings. Boot logs, generated replies, benchmark JSON, telemetry and enrollment logs are omitted; the original enrollment count is transcribed above. No corpus is included.
