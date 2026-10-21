# Working agreement — Qwen3.8-Flash-Next on two CMP 170HX cards

Read this agreement before changing the repository. `AGENTS.md` is a symlink to this file; maintain one source of truth.

## Scope

This repository contains the serving policy, image build wrapper, launcher, benchmark instruments and measurements for Qwen3.8-Flash-Next on the 2x CMP 170HX box. The runtime lives in the public [vLLM fork](https://github.com/adrienbrault/vllm/tree/adrien/dominik-4dca58f/170hx). The served revision is pinned in `scripts/build.sh`; the policy is `scripts/serving.env`. The README describes that state.

## Visibility

The owner authorized public publication on 2026-10-21 at `https://github.com/adrienbrault/qwen3.8-flash-next-2x-cmp170hx`. Treat every file and commit as public. Commit and push authorized changes on the existing `main` branch. Use `Adrien Brault <adrien.brault@gmail.com>`; do not substitute a noreply address. The measured host was retired on 2026-10-19; preserve its Ryzen 9 5900X + two CMP 170HX measurements without implying a live deployment.

- Run `bash scripts/check-public-hygiene.sh` before every future commit and `bash scripts/check-public-hygiene.sh --tree` before publication. The tree mode scans tracked files only; inspect untracked files with the same patterns before staging them.
- Stage explicit paths only. Never use `git add .` or `git add -A`. Preserve other sessions’ work; do not revert, stage or overwrite it.
- Keep host paths, private infrastructure references, nonpublic addresses, credentials, machine identifiers, session links and assistant attribution out of published files and commit messages. Refer to the host as “the 2x CMP 170HX box”.
- `scripts/host.env` is local and ignored. Keep keys in the process environment or a private service environment file. Never publish boot logs or generated benchmark text without reviewing and removing private data.
- Preserve the existing `LICENSE` and the attribution in `THIRD_PARTY.md`. It licenses original work under MIT and identifies Apache-2.0 third-party runtime code. The checkpoint has its own terms.

## README

The opening sections describe the served state: introduction, `## Numbers`, `## Served configuration`, and `## What the stack is`. Update them in place when the served state changes. Promotion history belongs in `docs/HISTORY.md`, measurement analysis in the round’s `bench/results/<dir>/NOTES.md`, and instrument traps in `docs/GOTCHAS.md`.

Use tables until plot data and a plotting instrument are available. The Numbers section states the runtime, configuration, UTC date, results directory and instrument, then decode rates, prefill rates, conditions and passing checks. Older prefill measurements must name their actual configuration; they must not be presented as a fresh measurement of a later image.

Per-stream decode rate and a directly measured decode aggregate are the preferred decode metrics. A decode aggregate is the sum of the decode rates of streams running together; never construct it by multiplying a per-stream statistic by concurrency. When the instrument supplies only output divided by benchmark wall time, label it as a secondary wall-time aggregate. Report time to first token separately. Explain the exact estimator, including whether it is a mean of reciprocals or a reciprocal of a mean.

## Prose

- Run `bash scripts/check-prose.sh <file>` on every Markdown file written, including archived notes. Keep both repository checks working.
- Use declarative, factual sentences. Omit promotional and evaluative language, rhetorical devices, exclamation marks, jokes and questions in running text.
- Every performance number carries its UTC date and results directory, workload kind, concurrency, output length, sampler and relevant configuration. Every prefill rate carries prompt length and token-count convention.
- A paragraph occupies one source line. A necessary quoted error or proper name that the prose check rejects needs a `prose-ok: <reason>` marker on that line.
- Compare configurations in one interleaved session. State differences in checkpoint, precision, prompts or hardware when comparisons cross recipes. Do not turn a different-checkpoint recipe comparison into a claim about engine speed alone.

## Measurements

1. Record actual output lengths and failed requests. A requested maximum alone does not prove that a response reached that length. Use EOS suppression for throughput requests and verify the recorded counts.
2. State thinking mode and text kind. Speculative acceptance depends on the text. Keep the thinking-off probe separate from thinking-on chat throughput.
3. Distinguish tokens from streamed events. The probe uses server token usage and client event times; an event can contain several tokens.
4. Use fresh seeds between invocations and separate seeds between prefill shapes. Check prefix-cache hits before accepting a prefill result.
5. Compare controls and candidates on alternating boots in the same session, repeated twice. Report spread alongside means; record warm-up and page-cache conditions.
6. Run known-answer checks on each boot. Greedy-output comparisons are diagnostic because the same configuration can produce different text across boots. Numerical equivalence of a kernel change needs the kernel checks as well.
7. Preserve the small underlying records. Document any sanitization. Do not invent missing measurements, promotion times, full commit hashes, license terms or evidence links.

## Operating and layout rules

Build from the pinned public runtime checkout; do not introduce an untracked patch step. Keep `serving.env` as the default served policy and put experiment changes in override files. Changes to the served policy require evidence, a history row and an in-place README update. Run shell syntax checks on shell changes. A local static check does not establish that an image builds or a GPU workload runs.

The A/B driver takes exclusive use of the cards, stops an active configured service, and restores it on exit. Stop or drain clients before a measurement. Do not run two GPU screens at once. Local build caches and screen outputs belong under ignored runtime directories; only reviewed, sanitized measurements go in `bench/results/`.

| path | purpose |
| --- | --- |
| `scripts/build.sh` | pinned runtime checkout and Docker build |
| `scripts/serve.sh`, `scripts/serving.env` | launcher and served policy |
| `scripts/host.env.example` | editable host settings without credentials |
| `scripts/bench.sh`, `scripts/*_probe.py`, `scripts/known_answers.py`, `scripts/greedy_ident.py` | measurement and output checks |
| `scripts/screen.sh` | interleaved experiment driver |
| `scripts/flashnext.service.example` | editable service unit |
| `bench/results/<dir>/` | sanitized round notes and small records |
| `docs/HISTORY.md`, `docs/GOTCHAS.md` | promotions and observed traps |
