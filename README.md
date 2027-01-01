# receipt-rail

**Regenerate fleet trust verdicts from raw `quilt-cell/v1` tapes — with
nothing but Ruby.** A small operator CLI on top of the
[fleet-tape](https://rubygems.org/gems/fleet-tape) verifier: multi-tape
verdicts with the fleet's exit-code discipline, lane-ledger markdown
re-derived from `lane-lifecycle/v1` records, static local HTML verdict
pages, and a self-receipt `manifest` that re-proves fleet-pinned bytes on
your box. Zero Rust, zero Python, zero network — after `gem install`.

```
gem install receipt-rail   # pulls fleet-tape ~> 0.1
```

## Who reads this output (the kill-criterion answer)

The brief set the bar: *"if nobody can name a concrete non-fleet reader of
the output, kill — an explorer with no audience is a demo."* Two named
readers, and both are real hardware this fleet already runs:

**Reader 1 — the UNO Q operator.** The Arduino UNO Q's Linux MPU side ships
with Ruby in the distro package set but *not* with our fleet toolchain:
`fleet-cell` is a Rust binary we build on Thor, `verify_tape.py` needs the
Python witness checkout. An operator standing in front of an UNO Q that
just ran a `qroom` session with a taped witness feed gets a raw
`state.tape.jsonl` off the box. They verify it and produce a reviewable
page without touching a single fleet build machine:

```bash
gem install receipt-rail
receipt-rail verify /media/unoq/fleet-state/state.tape.jsonl
# RESULT records=190 verified=YES head_hash=3c80c9f3…001b6   (exit 0/1/2)
receipt-rail html /media/unoq/fleet-state/state.tape.jsonl --out verdict.html
```

The verdict is only meaningful because the *canonical-JSON writer* inside
fleet-tape reproduces fleet-cell's bytes exactly (the 43-vector KAT; and
`verify_tape.py` agrees with both on intact tapes) — `receipt-rail verify`
was measured byte-identical to the published `fleet-tape` CLI on all four
committed fixtures, same exit codes, and agrees with `fleet-cell verify`
head-for-head on the live fleet tape.

**Reader 2 — the marine reviewer's laptop.** A domain reviewer (no dev
toolchain, no fleet GitHub access, sometimes no internet at sea) is sent
a tape bundle + this page. `receipt-rail ledger tape.jsonl` regenerates the
machine-readable half of our negatives/trust page — every lane, status,
exit, and receipt field, straight from the hash-verified bytes — so the
reviewer checks *our* claims against the tape instead of against our
Markdown. `receipt-rail manifest` on their box prints whether *their*
copy of the fleet-tape writer reproduces fleet-pinned vectors and the
xhw tape head — if a future fleet-tape regressed on their platform, the
manifest fails instead of silently printing wrong verdicts.

Real session, tonight's box (this is what we ran during the build):

```bash
$ receipt-rail verify /home/caseydigennaro/fleet-handoff/fleet-state/state.tape.jsonl
RESULT tape=/home/caseydigennaro/fleet-handoff/fleet-state/state.tape.jsonl
RESULT records=190 verified=YES head_hash=3c80c9f328adb6f112a8d3a37debb34e076762b68469f8545cccddbc519001b6
$ receipt-rail ledger /media/.../state.tape.jsonl | head
# Lane lifecycle ledger
- chain: **VERIFIED** (190 records) head `3c80c9f3…`
- lane-lifecycle/v1 rows: 155
| seq | lane | status | exit | receipt | payload sha |
| 186 | fleet-tape-build | PUBLISHED | 0 | artifact=RubyGems fleet-tape 0.1.1 (0.1.0 YANKED: … | … |
| 188 | ns-lean-fix-round1 | PR-OPEN-NOT-MERGED | 0 | assignment=Fix round for ns-lean-bridge … | … |
```

## Commands

```
receipt-rail verify TAPE [TAPE...] [--json]   fleet-tape verdicts; multi-file
receipt-rail ledger TAPE [--jsonl]            lane-lifecycle/v1 → markdown (or JSONL)
receipt-rail html TAPE --out FILE             static verdict page, local artifact
receipt-rail manifest                         versions + fleet-tape KAT canary on this box
Exit codes: 0 ok/verified · 1 chain broken (first break named) · 2 io/usage
```

- `verify` on one file is **byte-identical to the published `fleet-tape`
  CLI** (stdout and exit code, all four fixtures) so existing golden
  pipelines can swap either tool in; multi-file aggregates worst-severity
  (any io → 2, else any break → 1).
- `ledger` walks the **chain-verified** view: it runs the full fleet-tape
  walk first, prints the verdict line above the table, and still lists
  readable rows for a broken tape (verdict reported, never hidden — a
  broken chain exits 1).
- `ledger --jsonl` emits one JSON object per lifecycle record —
  seq/lane/status/exit/machine/receipt — for other pages to consume
  without parsing markdown.
- `html` output is a hand-built static page: verdict, head, record and
  per-cell-kind counts, the lifecycle table, any chain errors, and a
  toolchain footer (receipt-rail / fleet-tape / ruby versions +
  generation timestamp). It is explicitly labeled a *local operator
  artifact re-derived on one box*, not an authoritative hosted verdict —
  it is not a superinstance.ai/verify clone and does not pretend to be.
- `manifest` runs canaries from `lib/receipt_rail/canary.rb`: 10 of
  fleet-cell's 43 pinned canonical vectors, the byte-verbatim 3-record xhw
  tape re-walked to its fleet-pinned head `bff72288…46ae`, and a tamper
  probe that must pinpoint line 2 — all against the **installed**
  fleet-tape, offline. `status=PASS` means this box's fleet-tape
  reproduces fleet bytes exactly; `status=FAIL` means distrust every
  verdict line this tool prints.

## Scope honesty

- Reads **SuperInstance `quilt-cell/v1`** tapes with
  **`lane-lifecycle/v1`** payloads (seq/ts/measurement/prev_hash/sha256
  records; the fleet dialect pinned by fleet-tape's 43 vectors and 12
  fleet-cell goldens). A second payload schema is a stated non-goal for
  0.1.0 — `ledger` reports zero rows rather than guessing.
- It is a *consumer*, not a fourth writer: canonical bytes, chain walk and
  tamper semantics all live in fleet-tape (fleet-cell-port). `receipt-rail`
  adds verdicts ×files, ledger extraction, page rendering, and the
  manifest canary. Trust chain: fleet-cell (Rust) ⇄ fleet-tape (Ruby,
  12/12 goldens byte-identical) ⇄ receipt-rail (this, CLI-identical to
  fleet-tape).
- Live tapes race: a `verify` whose final line is mid-append reports
  `error=io` exit 2 (fleet-tape/Rust semantics) — that is a **race
  report, not a chain break**; re-run.
- Malformed lifecycle records are skipped, never guessed into rows; absent
  fields render empty ("(none)" in tallies). No invented values.
- The `html` page embeds whatever the tape contains — tapes are trusted
  fleet data, and hostile cells are HTML-escaped (test-pinned), but a
  tape is not a security boundary.

## KAT gate (all [real], 2026-12-31)

| gate | result |
|------|--------|
| committed fixture suite (unoq/xhw/live150/tampered, shas in test/fixtures/PROVENANCE.md) | 20 runs / 96 assertions / 0F / 0E, against fleet-tape 0.1.1 installed from RubyGems |
| CLI identity vs published `fleet-tape` | stdout byte-identical + exits match, all 4 fixtures |
| live fleet tape | receipt-rail == fleet-cell back-to-back: 190 records YES `3c80c9f3…001b6` (no append race observed; protocol documented above) |
| ledger spot-check | seq 175 `quilt-trio-published`, 186 `fleet-tape-build PUBLISHED`, 188 `ns-lean-fix-round1 PR-OPEN-NOT-MERGED` — rows match tape bytes |
| manifest canary | 10/10 vectors, xhw head `bff72288…46ae` OK, tamper pinpoint OK, status=PASS |

## Layout

`lib/receipt_rail/{ledger,html_page,manifest,canary,cli}.rb` — one module
per command surface. Runtime dependency: `fleet-tape ~> 0.1` (the fleet
verifier this consumes — see fleet-tape README for its own KAT chain).

## License

MIT — see `LICENSE.txt`. Copyright (c) 2026 SuperInstance.
