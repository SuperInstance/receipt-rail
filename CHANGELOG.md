# Changelog

All notable changes to this project are documented here.
This project adheres to semantic versioning.

## 0.1.0 - 2026-12-31

Initial release: the operator-facing consumer of the fleet-tape Ruby verifier.

- `verify` — fleet-tape verdicts, multi-file, worst-severity exit codes
  (0 verified / 1 broken / 2 io-usage); single-file stdout byte-identical
  to the published fleet-tape CLI on all four committed fixtures.
- `ledger` — lane-lifecycle/v1 records of a chain-verified tape rendered
  as markdown rows (seq, lane, status, exit, receipt fields, payload sha)
  or `--jsonl`; broken chains are reported above the table, never hidden.
- `html --out` — hand-built static verdict page (verdict, heads, record
  counts, lifecycle table, toolchain footer, generation timestamp);
  HTML-escaped, no JS, labeled a local operator artifact.
- `manifest` — self-receipt: versions plus canaries (10 pinned fleet-cell
  canonical vectors, xhw tape head bff72288…46ae, tamper pinpoint) run
  against the installed fleet-tape offline; status=FAIL means distrust
  local verdicts.
- KAT: 20 runs / 96 assertions / 0F / 0E against fleet-tape 0.1.1 from
  RubyGems; live fleet tape agrees with fleet-cell back-to-back (190
  records, head 3c80c9f3…001b6); three ledger spot-cells pinned.
