# frozen_string_literal: true

module ReceiptRail
# Self-receipt canary for `receipt-rail manifest`: a small pinned slice of
# fleet's byte-pinned trust artifacts, checked against the INSTALLED
# fleet-tape on the local box (43-vector KAT lives in fleet-tape itself;
# this proves that gem is wired correctly HERE, offline, without a test run).
# Provenance: 10 of fleet-cell's 43 pinned canonical vectors (extracted via
# fleet-tape tools/extract_canonical_vectors.rb from fleet-cell
# tests/canonical_vectors.rs, fixture sha-pinned 2026-12-31) and the
# 3-record xhw-tape fixture (sha256 12ccc0fc...c289, head bff72288...46ae,
# fleet-cell-verified in the fleet-tape 0.1.1 build).
  module Canary
    # [canonical JSON input, fleet-pinned canonical bytes]
    VECTORS = [
    ["40", # case 0: int renders as an int
     "40"],
    ["-0.0", # case 3: negative zero
     "-0.0"],
    ["1e+16", # case 7: the high exponent-form boundary: kk = 17
     "1e+16"],
    ["{\"\":\"B\",\"𐀀\":\"A\"}", # case 12: the astral-plane keys (UTF-8 byte order)
     "{\"\\ue000\":\"B\",\"\\ud800\\udc00\":\"A\"}"],
    ["9007199254740993", # case 18: a big integer stays exact
     "9007199254740993"],
    ["0.00009999999", # case 23: kk=-4 at the top of the band, just under 1e-4
     "9.999999e-05"],
    ["1000000000000000.0", # case 31: kk=16: the last plain-decimal step before the exponent band
     "1000000000000000.0"],
    ["1e+100", # case 36: the high band at kk = 100
     "1e+100"],
    ["[574536394552473.2,-574536394552473.8]", # case 40: an exact tie between two shortest forms takes the even digit
     "[574536394552473.2,-574536394552473.8]"],
    ["{\"delta\":{\"after\":2.5,\"before\":null,\"changed\":true,\"magnitude\":1.0},\"seq\":1,\"ts\":3000}", # case 42: a sealed entry body with no prior: `expected` is absent
     "{\"delta\":{\"after\":2.5,\"before\":null,\"changed\":true,\"magnitude\":1.0},\"seq\":1,\"ts\":3000}"],
    ].freeze

    # xhw-tape.jsonl, byte-verbatim (3 records):
    XHW_TAPE = [
      "{\"measurement\":{\"D_gpu_sha256\":\"5a0fa4040a4f96b4e2db98839f73c28f2b7cfcbc801160b5382fb4aaac0f838f\",\"cublasLt\":131100,\"gemm\":\"cuBLASLt NVFP4 q_proj_L0 M=8 N=512 K=3072\",\"kind\":\"xhw_gpu_dump\",\"machine\":\"thor-gpu\"},\"prev_hash\":\"0000000000000000000000000000000000000000000000000000000000000000\",\"seq\":0,\"sha256\":\"ec19f498c08dca609e9140797cb36dd8040bdaf4e6892d47bb2b945e6a7e6c26\",\"ts\":1798622148.956295}",
      "{\"measurement\":{\"bit_mismatches_vs_gpu\":1,\"kind\":\"xhw_exact_check\",\"machine\":\"thor-cpu\",\"max_ulp_fp16\":1,\"outputs\":4096,\"python\":\"3.12.3\",\"sha256_D_exact\":\"296de0d00a2a55dc05d673c07d312da007ce1756a2b716ff556dfd35dff222a7\",\"wall_s\":1.33},\"prev_hash\":\"ec19f498c08dca609e9140797cb36dd8040bdaf4e6892d47bb2b945e6a7e6c26\",\"seq\":1,\"sha256\":\"82962d76ddd24418842ac68ecd4427901cf63adbce90868793b95fd56ad7eb2e\",\"ts\":1798622148.956477}",
      "{\"measurement\":{\"bit_mismatches_vs_gpu\":1,\"consensus\":{\"cpu_bit_identity\":true,\"gpu_envelope\":\"4095/4096 bit-identical, max 1 FP16 ULP\"},\"host\":\"192.168.0.92\",\"kind\":\"xhw_exact_check\",\"machine\":\"unoq-board-1\",\"max_ulp_fp16\":1,\"outputs\":4096,\"python\":\"3.13.5\",\"sha256_D_exact\":\"296de0d00a2a55dc05d673c07d312da007ce1756a2b716ff556dfd35dff222a7\",\"wall_s\":10.6},\"prev_hash\":\"82962d76ddd24418842ac68ecd4427901cf63adbce90868793b95fd56ad7eb2e\",\"seq\":2,\"sha256\":\"bff72288e0617080fc0f1e0bec32a9270dbf333680475bf1914f16e4f6a946ae\",\"ts\":1798622148.9565694}",
    ].join(10.chr) + "\n"

    XHW_HEAD = %q(bff72288e0617080fc0f1e0bec32a9270dbf333680475bf1914f16e4f6a946ae)
    XHW_TAMPER_FIRST_BREAK = 2 # tampering record 2 (wall_s) must pinpoint line 2
  end
end
