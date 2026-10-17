#!/usr/bin/env python3
"""Single-stream decode: temperature 0, thinking off, max_tokens 400.
Rate = (completion tokens - 1) / (last content event time - first content event time).
Prints the median per kind. Streams may deliver multiple tokens per event.
Usage: decode_probe.py <port> [runs per prompt]; SERVED defaults to flashnext.
VLLM_API_KEY supplies optional bearer authentication.
"""
import json, os, statistics, sys, time, urllib.request

PORT, RUNS = sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 2
if RUNS < 1:
    raise SystemExit("runs per prompt must be positive")
PROMPTS = {
    "code": ["Write a Python implementation of an LRU cache with O(1) get and put, with docstrings.",
             "Write a Go HTTP server with graceful shutdown and a health endpoint."],
    "structured": ["Return a JSON array of 12 objects describing planets and dwarf planets of the solar system, with "
                   "keys name, type, mean_radius_km, moons and discovered_year.",
                   "Write a markdown table of the 20 most common HTTP status codes with columns code, name, meaning."],
    "prose": ["Write a short story about a lighthouse keeper who finds a message in a bottle.",
              "Explain to a curious teenager why the sky is blue and sunsets are red."],
}

def headers():
    result = {"Content-Type": "application/json"}
    if os.environ.get("VLLM_API_KEY"):
        result["Authorization"] = f"Bearer {os.environ['VLLM_API_KEY']}"
    return result


def one(prompt):
    body = json.dumps({"model": os.environ.get("SERVED", "flashnext"), "temperature": 0, "max_tokens": 400,
                       "stream": True, "stream_options": {"include_usage": True},
                       "chat_template_kwargs": {"enable_thinking": False},
                       "messages": [{"role": "user", "content": prompt}]}).encode()
    req = urllib.request.Request(f"http://127.0.0.1:{PORT}/v1/chat/completions", body,
                                 headers())
    first = last = None; n = 0
    with urllib.request.urlopen(req, timeout=600) as r:
        for line in r:
            if not line.startswith(b"data: ") or line.strip() == b"data: [DONE]": continue
            d = json.loads(line[6:])
            if d.get("usage"): n = d["usage"]["completion_tokens"]
            if d.get("choices") and (d["choices"][0]["delta"].get("content") or d["choices"][0]["delta"].get("reasoning")):
                now = time.perf_counter()
                if first is None: first = now
                last = now
    if n <= 1 or first is None or last is None or last <= first:
        raise RuntimeError("Missing token usage or insufficient timed content events")
    return n, (n - 1) / (last - first)

for kind, ps in PROMPTS.items():
    rates, toks = [], []
    for _ in range(RUNS):
        for p in ps:
            n, r = one(p); rates.append(r); toks.append(n)
    print(f"{kind:>10}: median {statistics.median(rates):6.1f} tok/s  (min {min(rates):.1f} max {max(rates):.1f}, "
          f"median {int(statistics.median(toks))} tokens, {len(rates)} requests)", flush=True)
