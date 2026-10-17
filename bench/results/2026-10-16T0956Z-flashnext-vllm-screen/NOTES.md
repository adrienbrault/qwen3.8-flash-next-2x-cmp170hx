# Flash-Next fork PP=2, every expert on the GPUs, 8 sequences — working (2026-10-16 09:56Z)

Results directory: `2026-10-16T0956Z-flashnext-vllm-screen`. This is a sanitized copy of the original round note; historical decisions describe that round.

historical patch b289f4ad (PLE requests carry their own input-ready event, unbounded queue; deadlock in ../2026-10-16T0947Z-flashnext-pp2-s8-stacks). Arm pp2-s8 = QWEN38_PP=2, QWEN38_HOT_ONLY=0, CPU_OFFLOAD_GB=0, MAX_NUM_SEQS=8, PLE mmapped from NVMe, float32 GDN state, KV 4.43 GB per card (pool 237,965 tokens). Profile +150 / 175 W. VRAM 40.1 / 44.2 GiB.

| arm | c1 per-stream | c4 sum (per stream) | c8 sum (per stream) | prefill 8k | probe code / structured / prose | known |
|---|---|---|---|---|---|---|
| **pp2-s8 (MTP3)** | **122.2** | **274.9** (72.1) | **413.4** (54.8) | 3,693 | 179.5 / 184.3 / 126.1 | 20/20 |
| pp2-s8-mtp4 | 111.5 | – | 391.9 (52.3) | – | 191.0 / 197.9 / 121.2 | 20/20 |
| hot-only pp2 MTP3 (T0849Z) | 94.1 | one sequence | one sequence | 3,497 | 128.9 / 130.4 / 101.1 | 20/20 |
| tp2-s8 MTP3 (T0900Z) | 74.3 | 164.7 | 236.5 | 1,366 | 114.0 / 115.6 / 82.6 | 20/20 |
| Morrowmake recipe (T0833Z) | 71.0 | 155.2 | 210.3 | 1,212 | 111.5 / 114.0 / 76.6 | 20/20 |
| Morrowmake published (x16 + P2P, their prompts) | – | – | 489.9-674.7 | 2,651 | 152.6 / 152.8 / 118.3 | – |

- pp2-s8 is the measured Flash-Next layout on the 2x CMP 170HX box at every shape: c1 +30 % over hot-only, c8 1.75× tp2-s8 and 1.97× the recipe; prefill unchanged. Two batches running keep both stages busy at c4+.
- MTP4: thinking-on prose c1 −9 %, c8 −5 %, probe prose −4 %; code +6 %, structured +7 %. Position-4 acceptance on thinking prose 0.12-0.19 (serve-pp2-s8-mtp4.log). MTP3 stays.
- 0 Xid. Max 57 / 58 °C. Mean power while utilisation ≥ 50 %: 137 / 154 W; single 2 s samples to 231 / 221 W (instantaneous; the 175 W limit is enforced on an average).
