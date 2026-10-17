#!/usr/bin/env python3
"""Capture eight temperature-zero replies for inspection, thinking off, 256 tokens.
Compare with greedy_ident.py --compare a.json b.json; a mismatch exits 1.
Same-config boots can differ: this comparison is diagnostic, not a correctness gate.
Usage: greedy_ident.py <port> <out.json>; SERVED defaults to flashnext.
VLLM_API_KEY supplies optional bearer authentication.
"""
import json, os, sys, urllib.request

PROMPTS = [
    "Write a Python function that merges overlapping intervals, with a docstring and three doctests.",
    "Explain how a write-ahead log makes a database crash-safe.",
    "Write a Rust struct for a ring buffer with push, pop and iter, plus unit tests.",
    "Summarise the causes of the 1929 stock market crash in five bullet points.",
    "Produce a JSON object describing a library with 3 books (title, author, year, isbn).",
    "Write a bash script that finds the 10 largest files under a directory and prints them human-readable.",
    "Describe the water cycle to a ten-year-old.",
    "Write a SQL query that returns each customer's three most recent orders, with an explanation.",
]

if sys.argv[1] == "--compare":
    a, b = (json.load(open(p)) for p in sys.argv[2:4])
    keys = sorted(a.keys() | b.keys())
    diff = [k for k in keys if k not in a or k not in b or a[k] != b[k]]
    print(f"greedy identity: {len(keys) - len(diff)}/{len(keys)} identical" + (f", differ: {diff}" if diff else ""))
    sys.exit(1 if diff else 0)

port, out = sys.argv[1], sys.argv[2]
hdr = {"Content-Type": "application/json"}
if os.environ.get("VLLM_API_KEY"):
    hdr["Authorization"] = f"Bearer {os.environ['VLLM_API_KEY']}"
res = {}
for i, p in enumerate(PROMPTS):
    body = json.dumps({"model": os.environ.get("SERVED", "flashnext"), "temperature": 0, "max_tokens": 256,
                       "chat_template_kwargs": {"enable_thinking": False},
                       "messages": [{"role": "user", "content": p}]}).encode()
    r = json.load(urllib.request.urlopen(urllib.request.Request(f"http://127.0.0.1:{port}/v1/chat/completions", body, hdr),
                                         timeout=600))
    res[str(i)] = r["choices"][0]["message"]["content"]
json.dump(res, open(out, "w"), indent=1)
print(f"greedy identity: wrote {len(res)} replies to {out}")
