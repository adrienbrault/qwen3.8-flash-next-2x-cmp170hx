# Marlin vs Humming routed-MoE backend, interleaved x2 (2026-10-17 10:48 UTC)

Base: the served configuration before this change (Humming MoE backend). Marlin arm: `--moe-backend marlin` appended to `EXTRA_VLLM_ARGS`, which come last on the `vllm serve` command line and override the launcher's `--moe-backend humming`. vLLM's Marlin W4A16 MoE kernel repacks the int4 group-128 experts at load. Per-stream decode at c1 and c4, c8 total, structured-probe median; boot 1 / boot 2:

| arm | c1 | c4 | c8 total | structured probe |
| --- | ---: | ---: | ---: | ---: |
| Humming | 135.6 / 138.9 | 90.6 / 90.3 | 503.5 / 493.9 | 209.3 / 207.9 |
| Marlin | 140.9 / 140.3 | 91.3 / 92.0 | 529.6 / 533.6 | 212.5 / 212.7 |

Means: c1 +2.4 %, c4 +1.3 %, c8 +6.6 %, probe +1.9 %. The KV pool is 1,154,197 tokens in both arms; model load uses 0.2 GiB more per stage with Marlin, and boot takes 4 to 9 s longer. Known answers pass 20/20 on all four boots. Prefill: [`2026-10-17T1134Z-flashnext-vllm-screen`](../2026-10-17T1134Z-flashnext-vllm-screen/NOTES.md).
