# Marlin vs Humming prefill, four interleaved pairs (2026-10-17 11:13 UTC pairs 1-2, 11:34 UTC pairs 3-4)

Same arms as [`2026-10-17T1048Z-flashnext-vllm-screen`](../2026-10-17T1048Z-flashnext-vllm-screen/NOTES.md). Shapes: 8k (12 prompts per boot) and 128k (3 prompts per boot). Prompt processing, tok/s:

| pair | Humming 8k | Marlin 8k | Humming 128k | Marlin 128k | 128k ratio |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1 | 5,166 | 4,730 | 6,243 | 5,496 | 0.88 |
| 2 | 5,093 | 5,694 | 6,116 | 6,301 | 1.03 |
| 3 | 6,121 | 4,825 | 6,515 | 5,589 | 0.86 |
| 4 | 4,782 | 5,059 | 5,609 | 5,484 | 0.98 |
| mean | 5,291 | 5,077 (0.96) | 6,121 | 5,718 (0.93) | |

Boot-to-boot spread is large (Humming 128k 5,609 to 6,515); three of four 128k pairs favour Humming. Known answers pass 20/20 on all eight boots. Marlin was served from 2026-10-17 for its decode gain; prefill is 4 % (8k) to 7 % (128k) lower.
