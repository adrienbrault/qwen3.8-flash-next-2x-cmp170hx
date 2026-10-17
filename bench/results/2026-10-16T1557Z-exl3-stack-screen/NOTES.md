# the reference box’s Flash-Next ExLlamaV3 stack on sm_80 (tabbyapi:r828-sm80), round 1 (2026-10-16 15:57Z)

Results directory: `2026-10-16T1557Z-exl3-stack-screen`. This is a sanitized copy of the original round note; historical decisions describe that round.

Image built from the public reference stack at `4f6a107c` (architecture list 12.0 changed to 8.0), 4.05bpw h6/ng6 pack, split 58/62 GiB, cache 1,048,576, 8 slots, MTP draft policy `[[4,3],[8,2]]`, `REASONING=false`. There were 0 Xid and known answers passed 20/20 on both arms. Boot took 120 s (s8, cold Triton/autotune) / 63 s. VRAM was 58.8 / 27.0 GiB (s8).

| arm | c1 per-stream | c4 sum | c8 sum | probe code / struct / prose | prefill 8k |
|---|---|---|---|---|---|
| s8 (the reference box’s 47 stack selectors) | 85.9 | 164.0 | 167.9 | 125.7 / 125.8 / 89.2 | ~2,100 (see below) |
| s8-nostack (selectors off) | 83.6 | 155.2 | 76.6 | 126.3 / 128.5 / 88.2 | ~2,100 |
| stock ExLlamaV3 v1.6.2 TabbyAPI, 4.05bpw MTP 3 (2026-10-15) | 72.5 | – | 56 | – | 1,546 |
| vLLM fork, served (PP2, 32 seqs, T1531Z) | 119.0 | ~280 | 422.2 | 179.6 / 184.7 / 128.4 | 4,487 |

- Prefill: bench's prefill8k (random tokens, 1 output token) got no content chunk from TabbyAPI ("Never received a valid chunk"), so the shape has no number; the 4 requests took 3.8-4.1 s each (progress bar), i.e. ~2,000-2,150 tok/s including one decode step.
- The stack's ungated parts (HC mixer, dense V2, GDN state, scheduler, prompt lookup) add little at c1-c4 and keep c8 from collapsing (168 vs 77). The main decode kernels (cooperative MoE V2/V3/r2/rows32, E3 prefill) are gated to compute capability 12.0 and ran upstream paths here.
- Against the fork: 0.72x at c1, 0.40x at c8, ~0.5x prefill. Round 2 (admit sm_80 at the run-time gates) would have to more than double c8 at 8 slots to match the fork's c8, and the fork also serves 32 slots (c32 863 tok/s). Decision: the fork stays the serving stack; round 2 not started without the user.
