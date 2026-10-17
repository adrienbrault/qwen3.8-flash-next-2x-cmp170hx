# W8 + BF16 recurrent-state screen, 2026-10-17 20:08 UTC

This interleaved x2 screen ran W8 kv20, W8 + BF16 state kv20, W8 + BF16 state kv21, then the same order again. All arms used the already served `05e84f6` image, tag `served/flashnext-170hx/2026-10-17-2`, identified in the source notes by historical image alias `:sm80`; there was no new engine code. The checkpoint was `albucino/Qwen3.8-Flash-Next-W4A16-FP8PLE` on the 2x CMP 170HX box. Common policy was PP2, all experts on GPU, MTP 3, 32 sequence slots, BF16 KV, cap-4 prefill, early/native PLE, decode fusions, balanced pipeline cohorts and Marlin W4A16 MoE. All arms enabled W8 channel: INT8 GDN/QSA/output projections through Marlin W8A16, scope `gdn,qsa,out`, group size `-1`.

The baseline used FP32 recurrent state on both stages and 20 GiB KV per card. BF16-state arms set `--mamba-ssm-cache-dtype bfloat16` on both stages and used 20 or 21 GiB KV. BF16 state changes the scheduler block from 1,600 to 832 tokens; each candidate first failed retention-interval validation, then retried with `VLLM_PREFIX_CACHE_RETENTION_INTERVAL=832`. The retained arm files contain the successful settings. The logical pools reported in the source notes were 1,154,197 tokens for W8 kv20, 1,277,768 for BF16 state kv20 and 1,342,206 for BF16 state kv21. Full boot logs containing the capacity messages are omitted.

The instruments were `scripts/bench.sh` and `scripts/decode_probe.py`. Chat used temperature zero, thinking on, a 512-token output limit, and 6 / 16 / 40 requests at concurrency 1 / 4 / 8. C1 and c4 used prose; c8 mixed prose and code. Per-stream decode is `1000 / mean TPOT`, a reciprocal of a mean rather than a mean of reciprocals. C8 is a secondary wall-time aggregate: completion tokens divided by benchmark duration, including first-token latency, request turnover and draining. It is not a directly measured simultaneous-stream decode aggregate. The structured probe used thinking off, temperature zero, concurrency one, two prompts and two requests per prompt per boot, with a 400-token limit; its figures are boot median rates, and median recorded length was 400 on every boot.

| arm and boot, in execution order | c1 per-stream, tok/s | c4 per-stream, tok/s | c8 secondary wall-time aggregate, tok/s | structured probe, tok/s | 8k prefill, tok/s |
| --- | ---: | ---: | ---: | ---: | ---: |
| W8 kv20 r1 | 152.6 | 100.2 | 549.6 | 231.0 | 4,252 |
| W8 + BF16 state kv20 r1 | 165.1 | 99.5 | 565.6 | 234.2 | 4,185 |
| W8 + BF16 state kv21 r1 | 154.5 | 104.0 | 568.5 | 233.5 | 4,181 |
| W8 kv20 r2 | 155.1 | 98.6 | 541.2 | 230.6 | 4,303 |
| W8 + BF16 state kv20 r2 | 157.9 | 100.2 | 570.5 | 233.3 | 4,245 |
| W8 + BF16 state kv21 r2 | 156.4 | 99.7 | 548.9 | 234.3 | 4,235 |

| mean of printed boot figures | c1 per-stream, tok/s | c4 per-stream, tok/s | c8 secondary wall-time aggregate, tok/s | structured probe, tok/s | 8k prefill, tok/s |
| --- | ---: | ---: | ---: | ---: | ---: |
| W8 kv20, two boots | 153.9 | 99.4 | 545.4 | 230.8 | 4,278 |
| W8 + BF16 state kv20, two boots | 161.5 | 99.9 | 568.1 | 233.8 | 4,215 |
| served W8 + BF16 state kv21, two boots | 155.5 | 101.9 | 558.7 | 233.9 | 4,208 |
| pooled BF16 state kv20/kv21, four boots | 158.5 | 100.9 | 563.4 | 233.8 | 4,212 |
| pooled BF16 state change vs W8 kv20 | +3.0 % | +1.5 % | +3.3 % | +1.3 % | -1.5 % |

The kv20 and kv21 BF16-state arms have the same numerics; KV size cannot change decode. Their split should be treated as boot variation, not a KV-capacity decode effect. Across all four BF16-state boots, c1 spans 154.5–165.1 tok/s, with sample standard deviation 4.63 tok/s, 2.9 % of the mean. The served kv21 mean alone is +1.0 % at c1, +2.5 % at c4, +2.4 % at c8, +1.3 % on the structured probe and -1.6 % at 8k prefill against same-session W8 kv20, calculated from printed boot figures. The KV pool increases by 16.3 % from the baseline to the served arm.

Prefill used four random 8,192-token inputs before the chat template per boot, concurrency one, temperature zero and one output token. Actual input was 32,976–32,978 tokens per boot, about 8,244 per prompt including the template. Prompt-processing rate is actual mean input tokens divided by mean time to first token. Distinct invocation seeds are retained in `workload-config.txt`, extracted from the original benchmark logs. Those logs show `num_warmups=0` and an initial single-prompt test; no explicit host page-cache warm-up record or prefix-cache hit counter is available. The 16k, 32k and 128k shapes were not measured in this round.

| arm and boot | mean time to first token, c1 ms | c4 ms | c8 ms |
| --- | ---: | ---: | ---: |
| W8 kv20 r1 | 192 | 257 | 284 |
| W8 + BF16 state kv20 r1 | 194 | 279 | 279 |
| W8 + BF16 state kv21 r1 | 188 | 260 | 281 |
| W8 kv20 r2 | 191 | 251 | 282 |
| W8 + BF16 state kv20 r2 | 190 | 253 | 293 |
| W8 + BF16 state kv21 r2 | 185 | 263 | 285 |

All boots completed 6/6, 16/16 and 40/40 chat requests with zero failures, and all four prefill requests completed. C1 recorded 3,072 output tokens and c8 20,480 on every boot. C4 recorded 8,192 on every boot except W8 kv20 r2, which recorded 8,186, six short of the requested total; individual request lengths are absent from the saved summaries. The historical commands had `ignore_eos=False`; the current wrapper’s EOS suppression does not establish those historical lengths. The short baseline run is retained, not relabelled as 512 tokens per request. Known answers passed 20/20 on all six boots. Greedy identity varied across unchanged boots and remains diagnostic.

The owner promoted W8 + BF16 state + kv21 at 2026-10-17 21:54 UTC after [quality gate r3](../2026-10-17T2055Z-flashnext-vllm-screen/NOTES.md) passed. The first served boot also failed with the default retention interval 1,600; the served policy was set to 832, matching the successful screened and gated arms. The engine revision and tag were retained.

This archive retains `run.log`, `arm-*.env`, `known-*.txt`, the 24 benchmark summary JSON files and the extracted `workload-config.txt`. Absolute tokenizer paths in JSON were replaced by the checkpoint directory basename; any absolute result paths were reduced to basenames. Source notes were rewritten to state estimators, observed output counts, pooling, spread and promotion timing. Full benchmark logs, boot logs, generated replies, prompts and telemetry are omitted. The small records do not establish a new hardware-profile measurement; earlier recipe conditions are documented in the README.
