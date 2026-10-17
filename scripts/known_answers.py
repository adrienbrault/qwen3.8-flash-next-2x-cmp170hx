#!/usr/bin/env python3
"""Known-answer and malformed-output checks for a local chat endpoint.
Temperature-zero drift is reported separately and does not fail the check.
Usage: known_answers.py <port> [rounds]; SERVED defaults to flashnext.
VLLM_API_KEY supplies optional bearer authentication.
"""
import json, os, re, sys, urllib.request

PORT, ROUNDS = int(sys.argv[1]), int(sys.argv[2]) if len(sys.argv) > 2 else 3
if ROUNDS < 1:
    raise SystemExit("rounds must be positive")
CASES = [
    ("What is 17 * 23? Reply with the number only.", r"\b391\b"),
    ("What is 1234 + 8766? Reply with the number only.", r"\b10000\b|\b10,000\b"),
    ("What is the capital of Australia? Reply with one word.", r"Canberra"),
    ("What is the opposite of 'hot'? Reply with one word.", r"[Cc]old"),
    ("How many sides does a hexagon have? Reply with the number only.", r"\b6\b"),
    ("Write a Python expression that reverses the list xs. Reply with only the expression.", r"xs\[::-1\]|reversed\(xs\)"),
    ("What is the chemical symbol for gold? Reply with the symbol only.", r"\bAu\b"),
    ("List the first five prime numbers separated by commas, nothing else.", r"2,\s*3,\s*5,\s*7,\s*11"),
    ("Translate 'thank you' into French. Reply with the translation only.", r"[Mm]erci"),
    ("What is 2 to the power of 16? Reply with the number only.", r"\b65536\b|\b65,536\b"),
]
BAD = re.compile(r"[�\x00-\x08\x0b\x0c\x0e-\x1f]")


def headers():
    result = {"Content-Type": "application/json"}
    if os.environ.get("VLLM_API_KEY"):
        result["Authorization"] = f"Bearer {os.environ['VLLM_API_KEY']}"
    return result


def ask(prompt):
    body = json.dumps({"model": os.environ.get("SERVED", "flashnext"), "temperature": 0, "max_tokens": 1024,
                       "messages": [{"role": "user", "content": prompt}],
                       "chat_template_kwargs": {"enable_thinking": False}}).encode()
    req = urllib.request.Request(f"http://127.0.0.1:{PORT}/v1/chat/completions", body,
                                 headers())
    with urllib.request.urlopen(req, timeout=300) as r:
        return json.load(r)["choices"][0]["message"]["content"] or ""


fails, drift, first = 0, 0, {}
for rnd in range(ROUNDS):
    for prompt, pat in CASES:
        out = ask(prompt)
        nonascii = sum(ord(c) > 127 for c in out) / max(len(out), 1)
        ok = bool(re.search(pat, out)) and not BAD.search(out) and nonascii < 0.2
        stable = first.setdefault(prompt, out) == out
        if not ok:
            fails += 1
            print(f"FAIL round {rnd}: {prompt!r} -> {out[:200]!r}")
        elif not stable:   # temperature 0 can still drift (batching, spec decode): reported, not failed
            drift += 1
            print(f"drift round {rnd}: {prompt!r} -> {out[:120]!r}")
print(f"known-answers: {ROUNDS * len(CASES) - fails}/{ROUNDS * len(CASES)} passed (pattern + no gibberish); "
      f"{drift} replies differed from round 0")
sys.exit(1 if fails else 0)
