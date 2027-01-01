# Fixture provenance

All four `.jsonl` fixtures are **byte-identical copies** of fleet-tape
0.1.1's committed `test/fixtures/` (repo main @ c136c80, which itself
carries fleet-cell-verified copies with its own PROVENANCE.md). Verified
against fleet-cell 0.2.1/0.3.0 and verify_tape.py there; sha256 pins
confirmed on 2026-12-31 in this repo:

- unoq-tape.jsonl `415669d62545adc3cab2aa732707a016fdd0e6c0acdbed5342d02b6ea3a393a0` (5 records, head `7080c020…60a6`)
- unoq-tape-tampered.jsonl `f240aa2db0bba640492fa26d11dc50b263a2facc86c892f9c70faf43a5738686` (first break line 3, hash mismatch `a068a411…5729` -> `9f8a548c…3384`)
- xhw-tape.jsonl `12ccc0fc1a310fd760d9585374b53e1ae8a93c66ccc28e8dc18160b88234c289` (3 records, head `bff72288…46ae`)
- live150-tape.jsonl `ed9e51a8959b4d9aded78b7e09cf9e5586ff86ae60973097782e374ec5bc6532` (150-record excerpt of the live fleet-state tape; head `76c49942…1745`)

`lib/receipt_rail/canary.rb` embeds 10 of fleet-cell's 43 pinned canonical
vectors (cases 0,3,7,12,18,23,31,36,40,42 — including case 40, the
exact-midpoint even-tie vector) plus the xhw tape bytes + head, so
`receipt-rail manifest` can re-prove the installed fleet-tape against
fleet-pinned bytes with no fixture files and no network.
