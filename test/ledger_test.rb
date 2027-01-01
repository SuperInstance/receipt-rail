# frozen_string_literal: true

require_relative "test_helper"
require "json"

# Ledger KAT against the committed fixtures (shas in PROVENANCE.md).
class LedgerTest < Minitest::Test
  include RRFixtures

  LIVE150_HEAD = "76c4994256ef0f74e95dceb167beeea87d4b0732a88aaad84812ad3b61c61745"

  def test_live150_rows_count_and_head
    res, rows = ReceiptRail::Ledger.extract(fx("live150-tape.jsonl"))
    assert res.verified, "live150 must verify"
    assert_equal LIVE150_HEAD, res.head_hash
    assert_equal 115, rows.length
  end

  def test_first_rows_pin_lane_lifecycle_records
    _res, rows = ReceiptRail::Ledger.extract(fx("live150-tape.jsonl"))
    r = rows.first
    assert_equal "16", r.seq
    assert_equal "exp13b", r.lane
    assert_equal "running", r.status
    assert_equal "0", r.exit_code
    assert_equal "fa8eabe7d6f1d07d38f74d16fa2eda107bdc2440728c5d2297847760bed1dbbf", r.payload_sha
  end

  def test_receipt_fields_extracted_from_known_cell
    _res, rows = ReceiptRail::Ledger.extract(fx("live150-tape.jsonl"))
    persp = rows.find { |x| x.lane == "perspect-runtime" && x.status == "complete" }
    refute_nil persp
    keys = persp.receipt.list.map(&:first)
    assert_includes keys, "version"
    assert_includes keys, "tests"
  end

  def test_non_lifecycle_tapes_yield_zero_rows_without_crash
    res1, rows1 = ReceiptRail::Ledger.extract(fx("unoq-tape.jsonl"))
    assert res1.verified
    assert_empty rows1
    res2, rows2 = ReceiptRail::Ledger.extract(fx("xhw-tape.jsonl"))
    assert res2.verified
    assert_empty rows2
  end

  def test_markdown_shape
    res, rows = ReceiptRail::Ledger.extract(fx("live150-tape.jsonl"))
    md = ReceiptRail::Ledger.to_markdown(res, rows)
    assert md.start_with?("# Lane lifecycle ledger")
    assert_includes md, "chain: **VERIFIED** (150 records)"
    assert_includes md, LIVE150_HEAD
    assert_equal rows.length, md.lines.count { |l| l.start_with?("| ") && !l.start_with?("| seq", "|---") }
  end

  def test_jsonl_roundtrips
    _res, rows = ReceiptRail::Ledger.extract(fx("live150-tape.jsonl"))
    js = ReceiptRail::Ledger.to_jsonl(rows)
    parsed = js.lines.map { |l| JSON.parse(l) }
    assert_equal 115, parsed.length
    assert_equal "exp13b", parsed.first["lane"]
    assert parsed.all? { |h| h["seq"] && h["lane"] && h.key?("receipt") }
  end

  def test_broken_chain_reported_not_hidden
    res, rows = ReceiptRail::Ledger.extract(fx("unoq-tape-tampered.jsonl"))
    refute res.verified
    md = ReceiptRail::Ledger.to_markdown(res, rows)
    assert_includes md, "chain: **BROKEN**"
    assert_includes md, "first break: line 3"
  end
end
