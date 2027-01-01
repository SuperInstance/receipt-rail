# frozen_string_literal: true

require_relative "test_helper"
require "tempfile"

# CLI surface + exit-code discipline (0 verified, 1 broken, 2 io/usage).
class CLITest < Minitest::Test
  include RRFixtures

  def run_cli(*args)
    out = StringIO.new
    err = StringIO.new
    code = ReceiptRail::CLI.run(args, stdout: out, stderr: err)
    [code, out.string, err.string]
  end

  def test_verify_intact_exit0
    code, out, = run_cli("verify", fx("unoq-tape.jsonl"))
    assert_equal 0, code
    assert_includes out, "verified=YES head_hash=7080c020"
  end

  def test_verify_tampered_exit1_pinpoints_line3
    code, out, = run_cli("verify", fx("unoq-tape-tampered.jsonl"))
    assert_equal 1, code
    assert_includes out, "verified=NO"
    assert_includes out, "first_broken=line:3 hash mismatch"
    assert_includes out, "expected a068a411"
  end

  def test_verify_missing_file_exit2
    code, out, = run_cli("verify", "/nonexistent/tape.jsonl")
    assert_equal 2, code
    assert_includes out, "RESULT error=io" # per-file io finding rides in the stdout report; usage errors go to stderr
  end

  def test_multi_file_worst_severity
    code, out, = run_cli("verify", fx("unoq-tape.jsonl"), fx("xhw-tape.jsonl"))
    assert_equal 0, code
    assert_equal 2, out.scan("RESULT tape=").length
    code2, = run_cli("verify", fx("unoq-tape.jsonl"), fx("unoq-tape-tampered.jsonl"))
    assert_equal 1, code2
    code3, = run_cli("verify", fx("unoq-tape.jsonl"), "/nonexistent.jsonl")
    assert_equal 2, code3
  end

  def test_usage_errors_exit2
    assert_equal 2, run_cli("frobnicate")[0]
    assert_equal 2, run_cli("verify")[0]
    assert_equal 2, run_cli[0]
    assert_equal 2, run_cli("html", fx("unoq-tape.jsonl"))[0] # --out required
  end

  def test_json_mode_parses
    code, out, = run_cli("verify", "--json", fx("unoq-tape.jsonl"))
    assert_equal 0, code
    h = JSON.parse(out.lines.first)
    assert_equal true, h["verified"]
    assert_equal 5, h["records"]
  end

  def test_ledger_command
    code, out, = run_cli("ledger", fx("live150-tape.jsonl"))
    assert_equal 0, code
    assert_includes out, "lane-lifecycle/v1 rows: 115"
  end

  def test_html_command_writes_escaped_page
    f = Tempfile.new(["rr-page", ".html"])
    code, out, = run_cli("html", fx("live150-tape.jsonl"), "--out", f.path)
    assert_equal 0, code
    page = File.read(f.path)
    assert_includes out, "RESULT html="
    assert page.start_with?("<!DOCTYPE html>")
    assert_includes page, "76c4994256ef0f74e95dceb167beeea87d4b0732a88aaad84812ad3b61c61745"
    assert_includes page, "VERIFIED (YES)"
    assert_includes page, "operator artifact"
    assert_includes page, "lane-lifecycle/v1"
    refute_includes page, "<script" # hand-built, no JS
    assert_includes page, "receipt-rail" # toolchain footer honest
    # tampered tape -> page still generated, verdict BROKEN, exit 1
    f2 = Tempfile.new(["rr-bad", ".html"])
    code2, out2, = run_cli("html", fx("unoq-tape-tampered.jsonl"), "--out", f2.path)
    assert_equal 1, code2
    assert_includes File.read(f2.path), "BROKEN (NO)"
    assert_includes out2, "verified=NO"
  end

  def test_html_escapes_hostile_cells
    # craft a tape line with a cell name containing HTML metachars via
    # FleetTape's model round-trip (token-preserving write of tampered text)
    require "digest/sha2"
    base = File.readlines(fx("unoq-tape.jsonl"))
    rec = FleetTape.parse(base.first)
    hostile_val = '<script>alert(1)</script>"&x'
    payload = FleetTape::Pairs.new([["lane", "hostile-lane"], ["status", "complete"],
                                    ["receipt", FleetTape::Pairs.new([["evil", hostile_val]])]])
    hostile = FleetTape::Pairs.new([["cell", "lanes.hostile"], ["cell_kind", "artifact"], ["exit", FleetTape::Num.new("0")],
                                    ["kind", "fleet-cell"], ["machine", "thor"], ["payload", payload],
                                    ["payload_schema", "lane-lifecycle/v1"]])
    rec2 = FleetTape::Pairs.new([["measurement", hostile], ["prev_hash", rec["prev_hash"]], ["seq", rec["seq"]], ["ts", rec["ts"]]])
    sha = Digest::SHA256.hexdigest(FleetTape::Canon.canonical(rec2).b)
    rec3 = FleetTape::Pairs.new(rec2.list + [["sha256", sha]])
    line = FleetTape::Canon.canonical(rec3)
    tape = line + "\n"
    res = FleetTape::Tape.verify(StringIO.new(tape), name: "hostile")
    _res, rows = ReceiptRail::Ledger.extract(StringIO.new(tape), name: "hostile")
    page = ReceiptRail::HTMLPage.render(res, rows)
    refute_includes page, "<script>alert"
    assert_includes page, "&lt;script&gt;"
  end
end
