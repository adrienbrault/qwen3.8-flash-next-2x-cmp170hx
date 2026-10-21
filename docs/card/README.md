# Recipe card

The README card is a 1600×900 PNG rendered with the lowpoly theme and classic layout from [adrienbrault/recipe-cards at `63adcb8`](https://github.com/adrienbrault/recipe-cards/tree/63adcb8efb62e3b58c162b0a57e8ed112947d485). [`recipe.json`](recipe.json) contains the card data, hardware and per-field evidence paths; [`box.json`](box.json) contains the same hardware for explicit `--box` use. The PNG SHA-256 is `48e2edd9daf7a079ad89dc0f45c22951910f0c60ccd695bf931d7946748670f2`.

Run these commands from a checkout of that renderer, with this recipe checked out in a sibling directory:

```bash
git checkout 63adcb8efb62e3b58c162b0a57e8ed112947d485
bun install --frozen-lockfile
bun run cards check \
  -r ../qwen3.8-flash-next-2x-cmp170hx/docs/card/recipe.json \
  -t lowpoly -l classic --scale 1 -o out
```

The expected output is `out/lowpoly--qwen3.8-flash-next-170hx.png`. Inspect it after the layout check; fonts and Chrome versions can affect the raster output. Update the image filename with the first eight SHA-256 digits and the README link together.

Decode and TTFT come from the [2026-10-18 served check](../../bench/results/2026-10-18T0117Z-served-check/NOTES.md). Single-agent prompt-kind rates are thinking-off stream-timing medians with a 400-token limit; TTFT and the concurrency chart are thinking-on chat at temperature zero and 512 output tokens per request. The concurrency chart shows completion tokens divided by benchmark wall time; 75.7 tok/s at c8 is the reciprocal of mean TPOT. It is not obtained by dividing that wall-time aggregate by eight.

The prefill panel names the [2026-10-17 configuration with BF16 heads and 21 GiB KV per card](../../bench/results/2026-10-17T2202Z-flashnext-vllm-screen/NOTES.md). It is earlier than the INT8-head, 21.5 GiB configuration. The [head quality gate](../../bench/results/2026-10-18T0006Z-flashnext-vllm-screen/NOTES.md) also tested 21 GiB per card. The card shows configured GPU power caps and KV allocation; utilization, decode power and energy are not inferred from those budgets. GPU and NVMe pictures are shared template illustrations.
