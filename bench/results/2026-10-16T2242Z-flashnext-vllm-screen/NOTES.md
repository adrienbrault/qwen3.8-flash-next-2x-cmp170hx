# QWEN38_PLE_FAST in serving, interleaved x2 (2026-10-16 22:42Z, candidate image from historical patch ceba4921)

Results directory: `2026-10-16T2242Z-flashnext-vllm-screen`. This is a sanitized copy of the original round note; historical decisions describe that round.

Both arms = the promoted config (early PLE + fusions); only QWEN38_PLE_FAST differs. Per stream c1 / c4, c8 total, probe (thinking off, 400 tokens), r1 / r2:

| arm | c1 | c4 | c8 total | code | structured | prose |
|---|---|---|---|---|---|---|
| fast off | 124.2 / 122.1 | 73.3 / 76.0 | 433.1 / 419.5 | 187.0 / 188.8 | 191.8 / 190.0 | 131.4 / 129.2 |
| fast on | 114.1 / 111.8 | 65.7 / 69.3 | 343.3 / 341.1 | 191.0 / 187.6 | 202.8 / 201.5 | 119.5 / 125.0 |

- Fast path: c1 -8 %, c4 -10 %, c8 -20 %, probe structured +6 %, prose -6 %. MTP mean acceptance length unchanged (~3.5), known answers 20/20: a timing regression, not a numerics one. The worker-side lookup itself is 400x faster (CPU test, 3.9 ms -> 9.5 us at 32 tokens, byte-identical on the real table).
- Working hypothesis: the native call dropped the eager path's madvise prefetch and faults cold mmap rows synchronously; the 51 GB table does not fit the page cache, diverse prose hits cold rows, repetitive structured output stays cached. Next: add instrumentation + a preadv2(RWF_NOWAIT)/threaded-miss reader (Morrowmake db8c7072 as reference). Not served.
- The fast-off arm is the promoted config: c1 123.2, c4 74.7, c8 426.3 mean, vs the pre-promotion control of T2142Z (115.4 / 73.1 / 412.0).
