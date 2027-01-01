# frozen_string_literal: true

require_relative "test_helper"

class ManifestTest < Minitest::Test
  include RRFixtures

  def test_canary_vectors_pass_installed_fleet_tape
    bad = ReceiptRail::Canary::VECTORS.count { |inp, got| FleetTape::Canon.canonical(FleetTape.parse(inp)) != got }
    assert_equal 0, bad, "fleet-tape on this box diverges from fleet-pinned canonical bytes"
  end

  def test_canary_xhw_head_matches_fleet_pinned
    res = FleetTape::Tape.verify(StringIO.new(ReceiptRail::Canary::XHW_TAPE), name: "canary")
    assert res.verified
    assert_equal ReceiptRail::Canary::XHW_HEAD, res.head_hash
  end

  def test_canary_tamper_pinpoints
    alt = ReceiptRail::Canary::XHW_TAPE.lines.map.with_index { |l, i| i == 1 ? l.sub('"wall_s":1.33', '"wall_s":1.83') : l }.join
    res = FleetTape::Tape.verify(StringIO.new(alt), name: "canary")
    fb = res.first_broken
    refute res.verified
    assert_equal ReceiptRail::Canary::XHW_TAMPER_FIRST_BREAK, fb[:line]
    assert_equal "hash mismatch", fb[:error]
  end

  def test_manifest_reports_pass_exit0
    out = StringIO.new
    code = ReceiptRail::CLI.run(["manifest"], stdout: out, stderr: StringIO.new)
    assert_equal 0, code
    assert_includes out.string, "status=PASS"
    assert_includes out.string, "fleet-tape 0.1.1"
  end
end
