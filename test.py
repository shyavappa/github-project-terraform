#!/usr/bin/env python3
import json, sys, os, traceback

FNAME = "state-working-utf8.json"
OUT = "state-modified.json"

def hexdump_prefix(b, n=64):
    return " ".join(f"{x:02x}" for x in b[:n])

if not os.path.exists(FNAME):
    print("ERROR: missing", FNAME); sys.exit(1)

b = open(FNAME, "rb").read()
print("File size:", len(b), "bytes")
if len(b) == 0:
    print("File is empty — nothing to decode/parse.")
    sys.exit(2)

print("First 128 bytes (hex):", hexdump_prefix(b, 128))

encodings_to_try = ["utf-16", "utf-16-le", "utf-8-sig", "utf-8", "latin-1"]
for enc in encodings_to_try:
    try:
        s = b.decode(enc)
    except Exception as e:
        print(f"{enc} decode error: {e}")
        continue
    print(f"\nTrying json.loads() with {enc} (decoded length={len(s)})")
    try:
        j = json.loads(s)
        print("SUCCESS with encoding:", enc)
        with open(OUT, "w", encoding="utf-8") as fo:
            json.dump(j, fo, indent=2)
        print("Wrote recovered JSON to", OUT)
        sys.exit(0)
    except Exception as e:
        print("json.loads failed:", e)

print("\nAll decoding attempts failed (or no valid JSON found).")
sys.exit(3)

