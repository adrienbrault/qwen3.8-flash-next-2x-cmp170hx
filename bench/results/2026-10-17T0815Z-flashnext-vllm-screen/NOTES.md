# Prefill on the served decode stack vs the chunk-cap-only config, interleaved x2 (2026-10-17 08:15Z, served image)

Arms: served = pc4 + PLE_EARLY + 3 fusions + PLE_FAST + PP_BALANCE; base = pc4 only. SHAPES="prefill prefill128k",
PREFILL_REPS=3 (bench.sh's "prefill" shape ran 8k only here: 12 prompts; 128k: 3 prompts). Prompt processing, tok/s:

| arm | 8k r1 / r2 | 128k r1 / r2 |
|---|---|---|
| served stack | 5,589 / 5,468 | 6,142 / 6,639 |
| chunk cap only | 5,529 / 5,220 | 6,618 / 6,117 |

Means: 8k 5,529 vs 5,375 (+2.9 %), 128k 6,391 vs 6,368 (+0.4 %): within boot-to-boot spread (128k +-4 %). The decode
stack leaves prefill unchanged. Known answers 20/20 on all 4 boots.
