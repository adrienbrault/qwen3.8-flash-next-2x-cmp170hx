# Quality probes

These standard-library Python instruments derive from the owner’s own teacher-forced fidelity scorer, decode probe and per-document comparator. They use the OpenAI-compatible completions API and `VLLM_API_KEY` from the environment when authentication is required. No external Python packages or corpus files are included. Historical quality evidence is in [r1, 2026-10-17 18:03 UTC](../../bench/results/2026-10-17T1803Z-flashnext-vllm-screen/NOTES.md) and [r2, 2026-10-17 18:49 UTC](../../bench/results/2026-10-17T1849Z-flashnext-vllm-screen/NOTES.md).

## Corpus

The recorded corpus contains 240 documents mixing code, scripts, wikitext and agent traces. Its SHA-256 starts with `29b28cd5`; the supplied evidence gives neither the full digest nor a public download URL or the exact document-selection procedure. Obtain the pinned corpus from the owner to reproduce those measurements and verify its complete digest against the owner’s manifest. A prefix match alone does not identify the corpus. Keep it in an ignored local directory such as `.runtime/quality/corpus.jsonl`, outside published results. Use exactly the same corpus bytes, order, tokenizer, checkpoint and runtime configuration across arms.

Each UTF-8 JSONL line has `id` (a unique integer), `text` (a nonempty string), and `domain` (a category). The probes use file order: cold greedy tests take the first 60 documents, padded-context tests the first 30, and depth probes build prefixes from deterministic offsets. Corpus order affects all three measurements. The archived dense run scored 491,275 positions, which is a property of its corpus and tokenizer.

For a new local screen, build a separate corpus from reviewed documents that may be used for this purpose. One reproducible construction is to put 60 UTF-8 text files in each of `.runtime/quality/input/code`, `scripts`, `wikitext` and `agent-traces`, then run the following from the repository root. This construction interleaves categories and truncates each document to 6,000 characters; it does not reconstruct the historical corpus. Inspect the inputs for private material and retain their provenance locally. Register bars before collecting candidate data and report the new corpus digest and actual scored counts.

```bash
python3 - <<'PY'
import hashlib, json
from pathlib import Path
root = Path('.runtime/quality')
domains = ('code', 'scripts', 'wikitext', 'agent-traces')
files = {d: sorted((root / 'input' / d).glob('*.txt')) for d in domains}
assert all(len(paths) == 60 for paths in files.values()), 'Need 60 documents per domain'
rows = []
for index in range(60):
    for domain in domains:
        text = files[domain][index].read_text(encoding='utf-8')[:6000]
        assert text.strip(), 'Empty document'
        rows.append({'id': len(rows), 'text': text, 'domain': domain})
corpus = root / 'corpus.jsonl'
corpus.write_text(''.join(json.dumps(row, ensure_ascii=False) + '\n' for row in rows), encoding='utf-8')
print(len(rows), 'documents; sha256', hashlib.sha256(corpus.read_bytes()).hexdigest())
PY
```

## Running a screen

`quality.sh PORT OUTDIR ARM` probes an already running arm at concurrency one and temperature zero. The endpoint must support echoed prompt logprobs and generated-token logprobs. Outputs belong in ignored `.runtime/` storage: raw logprob dumps, texts and logs need review before publication. Run the known-answer checks on every boot, retain the actual sample counts and failures, and compare candidates against REF plus a rebooted copy of REF named NULL.

| output per arm | instrument and workload |
| --- | --- |
| `dense-ARM.jsonl` | `fidelity_ladder.py`, teacher-forced positions over the corpus, echo path with top-20 logprobs; no generated tokens. |
| `depth-ARM.jsonl` | `fidelity_ladder.py --mode depth2`, one next-token prediction per continuation, nominal 16k/64k/120k prefixes, four bases and 25 continuations each by default. |
| `dec0-ARM.jsonl` | `decode_fidelity.py run`, up to 128 generated tokens with top-2 logprobs, first 60 documents without padding. |
| `dec30k-ARM.jsonl` | Same decode probe, first 30 documents after deterministic padding whose nominal context parameter is 30,000. |

The shell defaults match the requested r2 workload. `DEPTH_BASES`, `DEPTH_CONTS`, `DEC0_CHUNKS` and `DEC30_CHUNKS` override counts; r1 used 2, 20, 20 and 10. Depth labels are nominal character-sized estimates, not guaranteed token lengths. `actual_tokens` records the server’s prompt token count, while the historical comparator bins by nominal `pos`. R2 requested 300 total depth probes and 200 in bins >= 64k, recording 275 and 175 respectively. The supplied small records do not identify the cause of the missing probes. Shared-prefix continuations reuse prefix-cache work and are related observations; Fisher p-values describe this probe design and are not a broad quality-equivalence claim. Decode has a token limit and may stop at EOS; inspect per-chunk actual lengths in the raw dumps.

The recipe driver accepts `QUALITY=1` to run these probes after known-answer checks instead of throughput. It resets W8 for control arms and recognizes `-marlin`, `-w8`, `-w8g128` and `-ssmbf16`. The latter changes GDN state precision and retries with the scheduler’s required retention interval if needed. Run after draining clients; `screen.sh` takes exclusive GPU use and stops and restores the configured service. For example, after building the candidate image and configuring `host.env`:

```bash
base=pp2-s32-kv20-pc4-pleearly-fuse-plefast-ppbal-marlin
R="$PWD/.runtime/quality-screen" CORPUS="$PWD/.runtime/quality/corpus.jsonl" \
  QUALITY=1 bash scripts/screen.sh "$base-cand $base-w8-cand $base-cand"

python3 scripts/quality/quality_gate.py .runtime/quality-screen \
  "01-$base-cand" "03-$base-cand" "02-$base-w8-cand" \
  > .runtime/quality-screen/GATE.txt
```

`quality_gate.py OUTDIR REF NULL CAND...` writes `cmp-dense-*.txt/json` and `cmp-depth-*.txt/json`, and prints metrics, bars and verdicts. It returns zero only when every candidate passes; FAIL, BORDERLINE or missing probe stages return nonzero. Keep the dense, depth, cold-decode and padded-decode dumps for every arm until review is complete. The small published comparison artifacts reference raw dumps that are not distributed, so the full historical gate cannot be rerun from the archive alone. `ladder_doc_compare.py` is an optional per-document PPL diagnostic and is not a gate bar.

## Metrics and decision bars

`fidelity_compare.py` joins positions on `(doc, pos)` and rejects different forced tokens. PPL comes from forced-token logprobs without truncation. Top-1 flips are reported by REF confidence bucket: certain `p1 > 0.99`, confident `0.90 < p1 <= 0.99`, moderate `0.50 < p1 <= 0.90`, and near-tie `p1 <= 0.50`. The KL summary sums over REF’s top-20 support only at positions where all those tokens appear in the candidate’s saved top-20 set; it omits support misses and is not full-vocabulary KL. Comparisons use overlapping scored positions, so inspect recorded counts and partial-probe warnings before accepting a screen. Greedy comparison counts chunks whose entire generated token sequence agrees, including its length, and reports missing chunks.

R1 registered fixed margins before candidate data: corpus PPL delta <= max(2 × abs(NULL delta), 0.5 %), certain-bucket flip rate <= NULL + 0.10 percentage points, nominal depth >= 64k flip rate <= NULL + 1 percentage point, and fully agreeing greedy chunks >= NULL minus three. W8 failed the last two bars. At 60 deep probes, a single flip was 1.67 points, larger than the one-point depth margin. The greedy margin was three chunks; the supplied commentary that both margins were smaller than one event does not match the recorded greedy bar.

R2 registered its revised bars at 2026-10-17 18:50 UTC before r2 data. It kept the PPL and certain-bucket bars and replaced depth and greedy margins with one-sided Fisher tests against NULL: p >= 0.05 passes for increased depth flips and increased greedy divergence. Sample requests increased to four bases × 25 continuations and 60 + 30 greedy chunks. All four bars must pass. One missed bar is BORDERLINE when its excess is less than twice its margin; for Fisher bars the borderline range is `0.025 < p < 0.05` in the supplied implementation. Overall top-1 agreement and KL are diagnostics. These bars supported the owner’s W8 decision; they do not establish bit identity or general quality equivalence.

The ported instruments retain the comparison formulas and recorded r2 bars. Recipe adaptations remove private paths and host names, use the `flashnext` model default and `VLLM_API_KEY`, require an explicit `CORPUS`, select the requested r2 counts by default, stop the wrapper on a failed probe command, and fail the gate when an entire required stage is missing. R1’s verdict remains in its archived `GATE.txt`; the current gate implements r2.
