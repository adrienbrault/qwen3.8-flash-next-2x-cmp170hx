# Morrowmake fork in PP2 (2026-10-16 23:12Z, setup-pp2.sh copy of the recipe at 0b6f7eb, same image and checkpoint)

Results directory: `2026-10-16T2312Z-morrow-recipe-screen`. This is a sanitized copy of the original round note; historical decisions describe that round.

The earlier TP2 recipe ran c1 71 / c8 210 tok/s here on x4 links without P2P (T0833Z), against the PP2 runtime’s 121 / 422. This round attempted the same recipe engine and checkpoint in PP2.

Result: does not start. vllm/model_executor/models/config.py rejects it at config time: "Qwen4Exp N-gram PLE embedding requires pipeline_parallel_size=1 because non-first pipeline ranks do not receive the raw input_ids it needs." Running their engine in PP2 means porting PP support for the n-gram PLE path (our fork's PLE sits on stage 0 and its offload worker takes input_ids from stage 0's prepare_inputs). 0 Xid.

Decision: the DominikBucko-based fork stays the base; Morrowmake's fork is a source of techniques (thin GEMM, PLE host-function reader, QSA canonical top-k, PP spreading), not a drop-in replacement.
