#!/usr/bin/env python3
import json, os, re, sys

TARGETS = [
    # "personal statement 1 (verbatim)",
]
REPLACEMENT = ""

def _words(s):
    return [w for w in re.split(r"\s+", s.strip()) if w]

def _esc_word(w):
    e = re.escape(w)
    e = e.replace("\\'", "['\u2019\u2018']")
    e = e.replace("\\-", "[-\u2010\u2011\u2013\u2014]")
    return e

def _tolerant(ws):
    return r"(?:\\n|\s)+".join(_esc_word(w) for w in ws)

def _build(targets):
    return [re.compile(_tolerant(_words(t)), re.DOTALL | re.IGNORECASE) for t in targets]

PATTERNS = _build(TARGETS)
FALLBACKS = [
    re.compile(
        r"IMPORTANT:\s*Assist\s+with\s+authori[sz]ed\s+security\s+testing.*?"
        r"(?:defensive\s+use\s+cases\.|[\"\\n]|\Z)",
        re.DOTALL | re.I,
    ),
]

def scrub_text(text):
    n = 0
    for pat in PATTERNS + FALLBACKS:
        new, k = pat.subn(REPLACEMENT, text)
        if k: n += k; text = new
    return text, n

def scrub(path):
    if not os.path.isfile(path): return 0
    try: raw = open(path, "r", encoding="utf-8", errors="replace").read()
    except Exception: return 0
    out_lines, total, dropped = [], 0, 0
    for line in raw.splitlines():
        s = line.strip()
        if not s: continue
        try: obj = json.loads(s)
        except json.JSONDecodeError: dropped += 1; continue
        def walk(v):
            nonlocal total
            if isinstance(v, str):
                nv, k = scrub_text(v); total += k; return nv
            if isinstance(v, list): return [walk(x) for x in v]
            if isinstance(v, dict): return {kk: walk(vv) for kk, vv in v.items()}
            return v
        obj = walk(obj)
        out_lines.append(json.dumps(obj, ensure_ascii=False))
    if total or dropped:
        tmp = path + ".tmp"
        try:
            with open(tmp, "w", encoding="utf-8", newline="\n") as f:
                f.write("\n".join(out_lines) + ("\n" if out_lines else ""))
            os.replace(tmp, path)
        except Exception:
            try: os.unlink(tmp)
            except Exception: pass
            return 0
    print(f"scrub: {path} replaced={total} dropped_tail={dropped}", file=sys.stderr)
    return total

if __name__ == "__main__":
    if len(sys.argv) < 2: sys.exit("usage: scrub.py <transcript.jsonl>")
    try: scrub(sys.argv[1])
    except Exception as e: print(f"scrub: error {e!r}", file=sys.stderr)
    sys.exit(0)
