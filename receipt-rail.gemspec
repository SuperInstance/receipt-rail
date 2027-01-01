# frozen_string_literal: true

require_relative "lib/receipt_rail/version"

Gem::Specification.new do |spec|
  spec.name = "receipt-rail"
  spec.version = ReceiptRail::VERSION
  spec.authors = ["SuperInstance Fleet"]
  spec.email = ["fleet@superinstance.local"]

  spec.summary = "Operator CLI that regenerates SuperInstance fleet trust verdicts, lane ledgers and static verdict pages from quilt-cell/v1 tapes -- Ruby only, offline"
  spec.description = <<~DESC
    Built on the fleet-tape Ruby verifier: receipt-rail verify (multi-file
    fleet verdicts, exit-code discipline 0/1/2, single-file output
    byte-identical to fleet-tape), receipt-rail ledger (lane-lifecycle/v1
    records -> markdown/JSONL rows: seq, lane, status, exit, receipt
    fields), receipt-rail html (static local verdict page, hand-built,
    HTML-escaped, honest operator-artifact labels), and receipt-rail
    manifest (self-receipt: versions + fleet-pinned KAT canaries re-derived
    against the installed fleet-tape on this box, offline). For readers
    with Ruby but no Rust/Python toolchain -- e.g. an Arduino UNO Q
    operator or a marine reviewer's laptop. Reads SuperInstance
    quilt-cell/v1 tapes only; no invention on unknown schemas.
  DESC
  spec.homepage = "https://github.com/SuperInstance/receipt-rail"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/SuperInstance/receipt-rail"
  spec.metadata["changelog_uri"] = "https://github.com/SuperInstance/receipt-rail/blob/main/CHANGELOG.md"
  spec.metadata["bug_tracker_uri"] = "https://github.com/SuperInstance/receipt-rail/issues"

  spec.files = Dir["lib/**/*.rb", "exe/receipt-rail", "README.md", "CHANGELOG.md", "LICENSE.txt", "receipt-rail.gemspec"]
  spec.bindir = "exe"
  spec.executables = ["receipt-rail"]
  spec.require_paths = ["lib"]

  spec.add_dependency "fleet-tape", "~> 0.1"
  spec.add_development_dependency "minitest", "~> 5.0"
  spec.metadata["rubygems_mfa_required"] = "false"
end
