# Quality gate r2, 2026-10-17 18:49 UTC

The r2 bars were pre-registered at 2026-10-17 18:50 UTC, after [r1](../2026-10-17T1803Z-flashnext-vllm-screen/NOTES.md) and before r2 data. REF is the pre-W8 Marlin configuration on the same candidate image that became revision `05e84f6`: PP2, all experts on GPU, MTP 3, 32 sequences, 20 GiB BF16 KV per card, early/native PLE, fusions and PP balance. NULL is REF rebooted. W8 channel uses `QWEN38_W8_DENSE=int8`, scope `gdn,qsa,out`, group size `-1`; W8 g128 changes the group size to 128. The BF16 GDN-state arm leaves W8 disabled and changes recurrent-state precision.

The standard-library probes now in `scripts/quality/` used concurrency one and temperature-zero completions. Dense teacher forcing scored 491,275 positions from 240 documents of code, scripts, wikitext and agent traces, with top-20 logprobs. Depth2 requested nominal 16k/64k/120k prefixes, four bases and 25 continuations per base: 300 positions requested, 275 recorded, including 175 of 200 requested positions in nominal bins >= 64k. Actual prefix token counts are retained in raw dumps; the archived comparator bins by nominal position. Greedy tests requested up to 128 output tokens on 60 cold and 30 nominal 30k padded-context chunks. The supplied records do not identify why 25 depth probes are absent. The corpus is omitted; its recorded SHA-256 prefix is `29b28cd5`.

| metric vs REF | NULL reboot | W8 channel | W8 g128 | BF16 GDN state |
| --- | ---: | ---: | ---: | ---: |
| corpus PPL delta | -0.308 % | -0.040 % | +0.015 % | -0.035 % |
| top-1 agreement | 96.04 % | 94.89 % | 95.33 % | 95.61 % |
| truncated KL mean | 0.0061 | 0.0095 | 0.0078 | 0.0071 |
| flips, REF p1 > 0.99 | 0.031 % | 0.054 % | 0.042 % | 0.033 % |
| depth >= 64k flips | 9/175 | 16/175; Fisher p = 0.106 | 18/175; p = 0.054 | 10/175; p = 0.500 |
| cold greedy agreement | 25/60 | 26/60 | 20/60 | 22/60 |
| padded-context greedy agreement | 10/30 | 7/30 | 7/30 | 11/30 |
| total greedy agreement | 35/90 | 33/90; Fisher p = 0.439 | 27/90; p = 0.136 | 33/90; p = 0.439 |
| recorded verdict | reference noise | PASS | PASS | PASS |

All candidates passed four bars: corpus PPL delta <= max(2 × abs(NULL), 0.5 %) = 0.6152 %; certain-bucket flips <= NULL + 0.10 percentage points = 0.1306 %; one-sided Fisher p >= 0.05 for depth flips versus NULL; and one-sided Fisher p >= 0.05 for greedy divergence versus NULL. KL and overall top-1 agreement are diagnostics. The Fisher tests replaced r1’s fixed +1-point depth margin and three-chunk greedy margin. The dense bars were retained. The gate tests the observed samples and does not establish numerical equivalence or an upper bound on unmeasured quality changes.

Known answers passed 20/20 on every boot. NULL itself agreed with REF on only 96.04 % of top-1 predictions. W8 channel increased confident-bucket flips and KL relative to that floor; its corpus PPL delta was -0.040 % against NULL’s -0.308 %. W8 channel recorded 16 deep flips against NULL’s nine; its one-sided p = 0.106 passed the registered bar. Only W8 channel was promoted, at 2026-10-17 20:04 UTC, after the owner accepted the numerical change. W8 g128 and BF16 GDN state remain unserved experiments.

The table follows `GATE.txt`. The supplied source notes said 31/90 greedy matches for g128; `GATE.txt` records 20/60 + 7/30 = 27/90 and p = 0.136. This archive corrects the note to match the gate artifact. PPL uses forced-token logprobs; the truncated KL statistic excludes positions where the candidate’s top-20 set omits a reference top-20 token. Its support and missing-position counts are in `cmp-*.json`.

This archive retains `GATE.txt`, `cmp-*.txt/json`, `run.log` and `arm-*.env`. Absolute host result paths were replaced by basenames. The referenced raw dense/depth dumps, corpus, boot logs and generated replies are not included. Source notes were rewritten to distinguish requested and observed sample counts, nominal depth labels, diagnostic metrics and decision bars. See `scripts/quality/README.md` for the instrument and corpus requirements.
