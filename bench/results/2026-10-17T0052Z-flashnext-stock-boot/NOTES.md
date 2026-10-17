# Stock vLLM rerun with VLLM_PLE_CPU_OFFLOAD=1 (2026-10-17 00:52Z)

Results directory: `2026-10-17T0052Z-flashnext-stock-boot`. This is a sanitized copy of the original round note; historical decisions describe that round.

Does not boot: "VLLM_PLE_CPU_OFFLOAD does not support the requested configuration. Unsupported settings: PP=2". The vendor image's PLE offload is TP-only; PP2 (our layout) needs the overlay's offload. Next: the stock image in TP2.
