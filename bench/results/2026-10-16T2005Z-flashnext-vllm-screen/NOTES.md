# Per-prompt prefill chunk cap, interleaved (2026-10-16 20:05Z)

Results directory: `2026-10-16T2005Z-flashnext-vllm-screen`. This is a sanitized copy of the original round note; historical decisions describe that round.

Served config on the chunk-cap image (historical patch ce3b9349). Arms in order: control (max_num_batched_tokens 8192, 8000-token chunks), QWEN38_PREFILL_CHUNKS 4, 8, control, 4, 8. PREFILL_REPS=3: 12 x 8k, 6 x 16k, 6 x 32k random-token prompts per arm, one seed per shape; prefix-cache hit rate 0.0 % everywhere; known answers 20/20 everywhere. Prompt processing tok/s:

| arm | 8k | 16k | 32k |
|---|---|---|---|
| control 1 / 2 | 4,132 / 4,029 | 4,780 / 4,829 | 6,593 / 5,588 |
| K=4, 1 / 2 | 5,860 / 5,066 | 5,215 / 4,968 | 5,508 / 5,858 |
| K=8, 1 / 2 | 5,239 / 5,045 | 5,003 / 5,174 | 6,003 / 6,082 |
| mean: control / K=4 / K=8 | 4,080 / **5,463** / 5,142 | 4,805 / 5,092 / 5,089 | 6,091 / 5,683 / 6,043 |

- K=4: 8k +34 %, 16k +6 %. At 32k K=4 schedules the control's chunks (32,820 / 4 rounds up past 8192), so its -7 % is noise (the two controls differ by 18 %). 128k unchanged in T1929Z (5,698 vs 5,654-5,681).
- K=8: 8k +26 %, 16k +6 %, 32k flat. Decision: serve QWEN38_PREFILL_CHUNKS=4 (serving.env).

The retained JSON records replace only `tokenizer_id` with `<MODEL_DIR>`. Input-token counts include chat-template overhead. Prefill rate is total input tokens / completed requests / mean time to first token; it includes the first decode step.
