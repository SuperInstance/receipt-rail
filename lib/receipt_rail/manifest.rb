# frozen_string_literal: true

require "fleet_tape"
require "stringio"

module ReceiptRail
  # receipt-rail manifest: the self-receipt. Reports tool versions and
  # re-derives fleet-pinned bytes with the INSTALLED fleet-tape on THIS box
  # (canary in lib/receipt_rail/canary.rb): 10 of fleet-cell's 43 pinned
  # canonical vectors + the 3-record xhw tape head. This does not re-run
  # fleet-tape's full suite -- it proves the exact chain that produced
  # fleet's published goldens is reproducible here, offline. status=FAIL
  # means this box's fleet-tape diverges from fleet-pinned bytes: do not
  # trust any verdict this tool prints.
  module Manifest
    module_function

    def report
      vec_bad = Canary::VECTORS.count { |inp, got| FleetTape::Canon.canonical(FleetTape.parse(inp)) != got }
      vec_pass = Canary::VECTORS.size - vec_bad
      tape = begin
        res = FleetTape::Tape.verify(StringIO.new(Canary::XHW_TAPE), name: "canary-xhw")
        res.verified && res.head_hash == Canary::XHW_HEAD
      rescue StandardError
        false
      end
      tamper = begin
        # flip one numeric field in record 2; the walk must pinpoint line 3
        # (prev_hash chain) or line 2 (hash) -- fleet-cell pins: FIRST break line 3
        lines = Canary::XHW_TAPE.lines
        alt = lines.map.with_index do |l, i|
          i == 1 ? l.sub(/"wall_s":1\.33/, '"wall_s":1.83') : l
        end
        res = FleetTape::Tape.verify(StringIO.new(alt.join), name: "canary-tampered")
        fb = res.first_broken
        !res.verified && fb && fb[:line] == 2 && fb[:error] == "hash mismatch"
      rescue StandardError
        false
      end
      status = vec_pass == Canary::VECTORS.size && tape && tamper ? "PASS" : "FAIL"
      [
        "receipt-rail #{ReceiptRail::VERSION}",
        "fleet-tape #{gem_version('fleet-tape')} (#{gem_path('fleet-tape')})",
        "ruby #{RUBY_VERSION} (#{RUBY_PLATFORM}) gem #{Gem.ruby_version}",
        "kat vectors(canary 10/43 pinned): #{vec_pass}/#{Canary::VECTORS.size} byte-exact",
        "kat canary-xhw head == #{Canary::XHW_HEAD[0, 12]}...: #{tape ? 'OK' : 'DIVERGED'}",
        "kat tamper pinpoint: #{tamper ? 'OK' : 'FAILED'}",
        "status=#{status}"
      ]
    end

    def gem_version(name)
      spec = Gem.loaded_specs[name] || Gem::Specification.find_all_by_name(name).max_by(&:version)
      spec ? spec.version.to_s : "(not installed)"
    end

    def gem_path(name)
      spec = Gem.loaded_specs[name] || Gem::Specification.find_all_by_name(name).max_by(&:version)
      spec ? spec.gem_dir : "-"
    end
  end
end
