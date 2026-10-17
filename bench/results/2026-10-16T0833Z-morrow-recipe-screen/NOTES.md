# Morrowmake CMP 170HX recipe on the 2x CMP 170HX box (2026-10-16 08:33Z)

Results directory: `2026-10-16T0833Z-morrow-recipe-screen`. This is a sanitized copy of the original round note; historical decisions describe that round.

Recipe at 0b6f7eb (release 1.0.0), image `ghcr.io/morrowmake/vllm-cmp170hx@sha256:5b45c4d6…`, EXL3 5.05 bpw (turboderp/Qwen3.8-Flash-Next-exl3 @ 7cef615), TP2 + whole-expert EP, MTP 3, 8 sequences, 262k context, BF16 KV. The recipe setup and screen drivers were retained locally. Cards on the serving profile (+150 SM, NDIV 70, 175 W). Their published numbers: PCIe Gen2 x16 + P2P, 180 W.

The recipe's own preflight: link width 4,4 ("measured on x16, continuing anyway"); P2P check: "not advertised for every ordered GPU pair" → P2P and the custom all-reduce off, NCCL through host memory. Boot 518 s cold (kernel compiles), KV pool 1,040,074 tokens (theirs 1,044,325); startup check: 575/582 drafts accepted.

| | recipe default (5.05 bpw, TP2, x4, no P2P) | fork PP2 + MTP (same hour, `../2026-10-16T0849Z-flashnext-vllm-screen`) | recipe published (x16 + P2P) |
|---|---|---|---|
| c1, bench.sh (thinking on, prose, 512 tok) | 71.0 | 94.1 | – |
| c4 sum | 155.2 (41.0 per stream) | – (one sequence at a time) | – |
| c8 sum | 210.3 (27.4 per stream) | – | 489.9–674.7 |
| prefill 8k, tok/s | 1,212 | 3,497 | 2,651 (cold, their prompts) |
| decode_probe code (thinking off, 400 tok) | 111.5 | 128.9 | 152.6 |
| decode_probe structured | 114.0 | 130.4 | 152.8 |
| decode_probe prose | 76.6 | 101.1 | 118.3 |
| known answers | 20/20 | 20/20 | – |
| max temp / max 2 s power sample | 59 / 60 °C, 210 / 194 W | 49 / 53 °C, 180 / 162 W | – |

0 Xid. The probe prompts are ours, not MiaAI-Lab's, so the published column is a different prompt set.

Reading:
- On x4 without P2P the recipe's TP2 runs 25–35 % under its published numbers (the per-layer all-reduce crosses the host). The fork's PP2 sends one activation per step across the link and has a higher measured rate at c1 on every prompt kind (+13–32 %) and on 8k prefill (2.9×).
- The recipe is the only Flash-Next stack here that serves concurrent requests: 210 tok/s at c8 (ExLlamaV3/TabbyAPI MTP3: 56). The fork runs one sequence at a time (hot-only expert residency).
- Our bench.sh c1 (~95 tok/s on the fork) is thinking-on prose; in the shape recipes quote the fork does 129–130 on code/structured.
- serve.sh refuses any layout but tp2 (EXL3 path), so PP2 cannot be tried on the recipe without patching its engine.

q405 arm (MODEL = turboderp 4.05bpw_h6_ng6 branch, already on disk): START FAILED, "Missing required EXL3 auxiliary file: mtp_hyper_connection_mixer_patch.safetensors". On Hugging Face only the 5.05 branch carries that file, and the 4.05 branch predates exl3 1.4.4 (no `version` in its config); grafting the 5-bit MTP patch onto 4-bit MTP weights was not tried. The recipe runs 5.05 only.
