# c8 decode profile (2026-10-16 21:11Z, served config: PP2, MTP3, 32 slots, 20 GiB KV, chunk cap 4)

Results directory: `2026-10-16T2109Z-flashnext-profile-decode`. This is a sanitized copy of the original round note; historical decisions describe that round.

profile-decode.sh with CONC=8 (8 concurrent requests, 256 tokens, thinking off; 66.7-74.0 tok/s per stream under the profiler). Traces stay on the 2x CMP 170HX box (<local-results-path>, 46 MB). Analysis used the locally retained traces.

- Both cards idle 11.7 % of the window (3.6 % in steady decode); stage 1 useful-busy 62.6 % (69.7 % steady).
- The 8 requests ran as two micro-batch cohorts of 7 and 1 (execute_context annotations: generation_7(28) x95, generation_1(4) x99). The scheduler's next_decode_eligible_step = step + pp_size keeps whatever split admission made; nothing rebalances it.
- The 7-request cohort's draft-to-draft cycle is 36.7 ms; 5.7 ms of it is stage 0 waiting for the PLE CPU worker (2.5 ms for the 1-request cohort, as at c1). 86 % of stage 1's steady idle is waiting for stage 0's large cohort.
- Levers (model, unmeasured): PLE stall -3 to -4 ms = +9-12 % c8; 4/4 cohort balance 0-13 % (depends on PLE cost at 4 requests), +31 % combined with no exposed PLE; early PLE submit +1.4-2.5 %; layer split only after those two.
- Next: QWEN38_PLE_FAST (ready for its CPU test), QWEN38_PP_BALANCE (in progress).
