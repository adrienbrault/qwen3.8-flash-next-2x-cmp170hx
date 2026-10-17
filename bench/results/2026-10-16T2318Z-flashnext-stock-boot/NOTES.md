# Stock vLLM on the served layout (2026-10-16 23:18Z, debug/stock-boot.sh)

Results directory: `2026-10-16T2318Z-flashnext-stock-boot`. This is a sanitized copy of the original round note; historical decisions describe that round.

Image `vllm/vllm-openai:qwen38-flash-next`, the vendor base image, without the runtime overlay or Ampere patch; PP2, MTP 3, 32 sequences, 20 GiB KV, checkpoint `albucino/Qwen3.8-Flash-Next-W4A16-FP8PLE`.

Result: does not boot -- launch configuration error, not a stock limitation (correction 2026-10-16 23:45 UTC): the vendor image has its own PLE CPU offload behind VLLM_PLE_CPU_OFFLOAD=1, which this run did not set. Rerun with it queued. Original reading, kept for the record: Stage 0: "CUDA out of memory. Tried to allocate 95.37 GiB" on a 63.4 GiB card (stock vLLM puts the n-gram PLE table on the GPU; the overlay keeps the 51 GB FP8 table mmapped on the host and serves it from a CPU worker). Stage 1 then fails on a torch.storage shape error. (Withdrawn: "only runs with the overlay's PLE offload".)
