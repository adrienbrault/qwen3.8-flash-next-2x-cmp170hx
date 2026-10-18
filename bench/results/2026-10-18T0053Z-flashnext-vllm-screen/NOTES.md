# KV headroom check, 2026-10-18 00:53 UTC

This capacity screen ran one boot each at 22 and 23 GiB BF16 KV per card on the 2x CMP 170HX box, after the [r4 quality gate](../2026-10-18T0006Z-flashnext-vllm-screen/NOTES.md). Both used the same candidate image, checkpoint `albucino/Qwen3.8-Flash-Next-W4A16-FP8PLE`, PP2, all experts on GPU, MTP 3, 32 sequence slots, BF16 recurrent state, cap-4 prefill, early/native PLE, decode fusions, balanced pipeline cohorts, Marlin W4A16 MoE and channel INT8 scopes `gdn,qsa,out,head,draft_head`. The target and draft reused one packed INT8 head; the draft backbone remained BF16. Both arms retried retention validation and ran with interval 832.

Each arm ran 40 temperature-zero thinking-on chat requests at concurrency eight with a 512-token limit, then serial random prefill at concurrency one, temperature zero and one output token: one 128k-shape request with 126,976 tokens before the chat template, and four 8k requests with 8,192 tokens before the template. Actual prompt counts including the template are retained in benchmark JSON. Thinking-off code, structured and prose probes followed at concurrency one, temperature zero and a 400-token limit. This was a headroom check with one boot per size, not an interleaved speed comparison. The source workload fields record fresh invocation/shape seeds, zero configured warm-up requests and disabled EOS suppression. Prefix-cache hit counters and a host page-cache warm-up record are not retained.

| KV per card | card-1 peak sampled VRAM, MiB | approximate card-1 memory free at peak |
| --- | ---: | ---: |
| 22 GiB | 63,666 | 1.87 GB |
| 23 GiB | 64,726 | 0.8 GB |

The peaks came from the screen’s card-1 telemetry during the c8 and prefill workload sequence. `monitor-card1-peaks.csv` retains the original peak sample row and timestamp for each arm. The approximate free-memory figures are from the supplied operating record, in decimal GB; they are not recomputed from a nominal 64 GiB card total. Sampling does not bound unsampled allocation peaks. The retained summaries do not include a repeated stress run.

Both boots passed known answers 20/20. Both c8 runs completed 40/40 requests without failures and returned 20,480 tokens, establishing 512 per request. All prefill requests completed without failures and returned one output token; probe medians were 400 tokens. `run.log` preserves the workload rates and TTFT, and the benchmark JSON preserves totals and timing.

The served choice was 21.5 GiB per card (`KV_CACHE_MEMORY_BYTES=23085449216`), spending the 482 MiB freed in the first [shared-head comparison](../2026-10-17T2312Z-flashnext-vllm-screen/NOTES.md) while retaining the earlier headroom. That 21.5 GiB boot is the served configuration recorded at [2026-10-18 01:17 UTC](../2026-10-18T0117Z-served-check/NOTES.md), not an arm in this screen. The 23 GiB result left about 0.8 GB on card 1 and was not selected.

This archive retains benchmark JSON, `run.log`, `arm-*.env`, `known-*.txt`, selected CLI workload fields and two peak telemetry rows. The full `monitor.csv` and its all-column maximum summary were omitted in favor of the arm-specific card-1 peak rows; the maximum summary did not separate arms. Host model paths were replaced by the checkpoint ID and absolute result references by basenames or `.`. Full CLI logs, generated identity replies and prompts are omitted. This note was prepared from the supplied screen and operating record; no headroom workload was rerun during recipe preparation.
