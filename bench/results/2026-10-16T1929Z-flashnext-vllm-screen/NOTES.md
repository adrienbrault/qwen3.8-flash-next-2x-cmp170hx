# Prefill chunk size, clean (2026-10-16 19:29Z)

Results directory: `2026-10-16T1929Z-flashnext-vllm-screen`. This is a sanitized copy of the original round note; historical decisions describe that round.

Served config (PP2, all experts on GPU, MTP 3, 32 sequences, 20 GiB KV) on the image with historical patch's per-prompt chunk cap (ce3b9349). Arms: max_num_batched_tokens 8192 (control, first and last; chunks of 8000 after the 1600-token alignment), 1600, 3200, 4800; QWEN38_PREFILL_CHUNKS 4 and 8 (cap = uncached prompt / K rounded up to 1600, at most 8000). bench.sh with one seed per prefill shape: prefix-cache hit rate 0.0 % in every arm. Known answers 20/20 everywhere. Prompt processing tok/s (8k: 4 prompts, 16k / 32k: 2, 128k: 1; random tokens):

| arm | 8k | 16k | 32k | 128k |
|---|---|---|---|---|
| 8192 (first) | 4,315 | 6,083 | 6,000 | 5,681 |
| 1600 | 4,506 | 4,677 | 6,068 | 4,760 |
| 3200 | 5,324 | 4,770 | 6,064 | 5,135 |
| 4800 | 5,142 | 5,775 | 5,717 | 5,428 |
| chunks K=4 | 5,332 | 5,078 | 5,988 | 5,698 |
| chunks K=8 | 5,498 | 4,834 | 6,884 | 5,637 |
| 8192 (last) | 4,476 | 4,920 | 6,038 | 5,654 |

- The two identical controls differ by 24 % at 16k (2 prompts each): random-token prompts read cold rows of the 51 GB PLE table from NVMe, so these shapes carry page-cache noise. 8k (4 prompts) and 128k are steadier.
- 128k: fixed small chunks lose (1600 -16 %, 3200 -9 %, 4800 -4 %); the K caps leave it alone (8000-token chunks) and match the controls.
- 8k: 3200-token chunks +21 % over the control mean (4,396), K=4 (3200 for 8k) +21 %, K=8 (1600) +25 %; but fixed 1600 only +3 %, which K=8 should equal for an 8k prompt. Too noisy to rank; the contaminated screens' "+32 % at 1600" is gone. Decision: no promotion yet. Next: interleaved control / K=4 / K=8, twice each, with PREFILL_REPS=3 (12 / 6 / 6 prompts).

The retained JSON records replace only `tokenizer_id` with `<MODEL_DIR>`. Input-token counts include chat-template overhead. Prefill rate is total input tokens / completed requests / mean time to first token; it includes the first decode step.
