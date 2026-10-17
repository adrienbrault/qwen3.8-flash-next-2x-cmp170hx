# Quality gate r1, 2026-10-17 18:03 UTC

REF is the pre-W8 Marlin configuration on the candidate image that became served revision `05e84f6`: PP2, all experts on GPU, MTP 3, 32 sequences, 20 GiB BF16 KV per card, early/native PLE, fusions and PP balance. NULL repeats REF on another boot. The W8 arm uses per-output-channel INT8 on GDN/QSA/output projections; the other candidate changes GDN state from FP32 to BF16. The `arm-*.env` records retain the exact overrides, including the BF16-state retention-interval adjustment.

The instruments now in `scripts/quality/` used concurrency one and temperature-zero completion requests. Dense teacher forcing scored 491,275 positions over 240 documents of code, scripts, wikitext and agent traces with top-20 logprobs. Depth probes requested nominal 16k/64k/120k prefixes, two bases and 20 continuations each, recording 100 positions per arm and 60 in bins >= 64k. Greedy tests used 20 cold and 10 nominal 30k-context chunks with a 128-token output limit. The corpus is not distributed; its recorded SHA-256 prefix is `29b28cd5`.

| metric vs REF | NULL reboot | W8 channel | BF16 GDN state |
| --- | ---: | ---: | ---: |
| corpus PPL delta | +0.155 % | +0.277 % | +0.224 % |
| top-1 agreement | 96.10 % | 94.82 % | 95.60 % |
| truncated KL mean | 0.0059 | 0.0096 | 0.0073 |
| flips, REF p1 > 0.99; 219,121 positions | 0.024 % | 0.074 % | 0.035 % |
| flips, 0.90 < REF p1 <= 0.99; 75,196 positions | 0.258 % | 0.632 % | 0.343 % |
| flips, 0.50 < REF p1 <= 0.90; 106,188 positions | 3.47 % | 5.09 % | 4.15 % |
| depth >= 64k flips | 2/60 | 5/60 | 5/60 |
| fully agreeing greedy chunks | 12/30 | 8/30 | 10/30 |
| recorded verdict | reference noise | FAIL: depth and greedy | FAIL: depth |

The pre-registered bars were corpus PPL delta <= max(2 × abs(NULL), 0.5 %), certain-bucket flips <= NULL + 0.10 percentage points, depth flips <= NULL + 1 percentage point and greedy agreement >= NULL minus three chunks. W8 passed both dense bars and missed depth and greedy. The depth margin was smaller than a single flip (1/60 = 1.67 percentage points); the greedy margin was three chunks, not less than one event. The original notes report post-hoc Fisher p = 0.44 for 5/60 vs 2/60 depth flips and p = 0.41 for 8/30 vs 12/30 greedy agreement. These do not change the recorded FAIL. [R2](../2026-10-17T1849Z-flashnext-vllm-screen/NOTES.md) registered larger samples and Fisher bars before collecting its data.

Known answers passed 20/20 on every boot. NULL’s own top-1 disagreement was 3.90 %, demonstrating cross-boot nondeterminism. W8 changed the distribution relative to that floor; the gate is a sample-specific decision rule, not proof of numerical equivalence.

This archive retains `GATE.txt`, `cmp-*.txt/json`, `run.log` and `arm-*.env`. Absolute host result paths in comparator records were replaced by basenames; referenced dense/depth dumps are not included. Raw logprob dumps, the corpus, generated replies and boot logs are omitted. The rewritten notes preserve the failed verdict and correct the source commentary’s claim that both sparse margins were smaller than one event. Comparison algorithms and the r2 bar definitions are documented in `scripts/quality/README.md`.
