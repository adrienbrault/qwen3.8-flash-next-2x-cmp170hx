# KV pool size and MTP2 on the served layout (2026-10-16 11:31Z)

Results directory: `2026-10-16T1131Z-flashnext-vllm-screen`. This is a sanitized copy of the original round note; historical decisions describe that round.

Base = pp2-s16 (serving.env: PP2, every expert on the GPUs, MTP 3, 16 sequences). Profile +150 / 175 W. 0 Xid. Known answers 20/20 on every arm.

| arm | KV / card | pool tokens | VRAM GiB | c1 | c4 sum | c8 sum | c16 sum | prefill 8k | prefill 128k | probe code / struct / prose |
|---|---|---|---|---|---|---|---|---|---|---|
| pp2-s16 (T1007Z, served) | 8.25 GiB | 475,931 | 43.0 / 47.5 | 123.6 | (274.9 at s8) | 418.7 | 574.3 | (3,693 at s8) | – | 182.1 / 186.1 / 133.3 |
| pp2-s16-kv16 | 16 GiB | 923,866 | 49.6 / 55.3 | 120.9 | 276.5 | 418.0 | 578.3 | 4,490 | 5,672 | 179.9 / 184.1 / 129.0 |
| pp2-s16-kv20 | 20 GiB | 1,154,197 | 53.0 / 59.3 | 117.0 | 280.5 | 419.4 | 588.5 | 4,321 | 5,697 | 180.8 / 186.2 / 129.5 |
| pp2-s16-mtp2 | 8.25 GiB | 495,160 | 43.0 / 47.4 | 116.4 | 289.2 | 420.2 | 600.4 | – | – | 154.1 / 159.3 / 126.2 |

- 20 GiB of KV per card fits: pool 1.15M tokens (2.4×), a 127k-token prefill runs at 5,697 tok/s, ~4.8 GiB stays free on card 1. c4-c16 and the probe unchanged; c1 117.0 vs 123.6 (kv16 120.9): a 5 % drop or c1 noise (one 6-request round per arm). The re-qualify on the new setting decides.
- MTP2: +5 % at c4 and c16, flat at c8, −6 % at c1 and −14/−15 % on thinking-off code/structured. MTP3 stays; a batch-size draft schedule (3 drafts at low batch, 2 at high) would take both, next to try.
