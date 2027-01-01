# frozen_string_literal: true

require "fleet_tape"
require "json"
require_relative "version"
require_relative "ledger"
require_relative "html_page"
require_relative "manifest"

module ReceiptRail
  # CLI. Exit-code discipline mirrors fleet-tape / fleet-cell:
  #   0 all verified / ok
  #   1 chain broken (first break named)
  #   2 io / usage
  # Multi-file `verify` aggregates worst-severity across files.
  module CLI
    USAGE = <<~TXT
      Usage:
        receipt-rail verify TAPE [TAPE...] [--json]  fleet-tape verdicts, multi-file
        receipt-rail ledger TAPE [--jsonl]           lane-lifecycle/v1 -> markdown rows (or JSONL)
        receipt-rail html TAPE --out FILE            static verdict page (local operator artifact)
        receipt-rail manifest                        self-receipt: versions + fleet-tape KAT canary on this box
      Exit codes: 0 ok/verified, 1 chain broken, 2 io/usage.
    TXT

    def self.run(argv, stdout: $stdout, stderr: $stderr)
      cmd = argv[0]
      return usage_exit(stderr, "missing command") if cmd.nil?

      case cmd
      when "verify" then v_verify(argv[1..], stdout, stderr)
      when "ledger" then v_ledger(argv[1..], stdout, stderr)
      when "html" then v_html(argv[1..], stdout, stderr)
      when "manifest" then v_manifest(stdout, stderr, argv[1..])
      when "--help", "-h", "help" then stdout.puts(USAGE); 0
      else usage_exit(stderr, "unknown command #{cmd.inspect}")
      end
    end

    def self.usage_exit(stderr, msg)
      stderr.puts "RESULT error=usage detail=#{msg}"
      stderr.puts USAGE
      2
    end

    # ---- verify -------------------------------------------------------

    def self.v_verify(rest, stdout, stderr)
      json = !rest.delete("--json").nil?
      files = rest.dup
      return usage_exit(stderr, "verify needs at least one TAPE") if files.empty?

      worst = 0
      results = files.map do |f|
        begin
          res = FleetTape::Tape.verify(f)
          [f, res, nil]
        rescue FleetTape::Parser::ParseError, FleetTape::IoError => e
          [f, nil, e.message]
        rescue SystemCallError => e
          [f, nil, "#{f}: #{e.message}"]
        end
      end
      results.each do |f, res, err|
        if err
          worst = 2
          if json
            stdout.puts JSON.generate("tape" => f, "error" => err)
          else
            stdout.puts "RESULT tape=#{f}"
            stdout.puts "RESULT error=io detail=#{err}"
          end
          next
        end
        worst = res.verified ? worst : [worst, 1].max
        if json
          stdout.puts JSON.generate(res.to_h.transform_keys(&:to_s))
          next
        end
        stdout.puts "RESULT tape=#{res.tape}"
        stdout.puts "RESULT records=#{res.records} verified=#{res.verified ? 'YES' : 'NO'} head_hash=#{res.head_hash}"
        if (fb = res.first_broken)
          stdout.puts "RESULT first_broken=line:#{fb[:line]} #{fb[:error]} #{fb[:detail]}"
        end
        res.errors.each { |e| stdout.puts "ERROR line=#{e.line} #{e.error} #{e.detail}" }
      end
      worst
    end

    # ---- ledger --------------------------------------------------------

    def self.v_ledger(rest, stdout, stderr)
      jsonl = !rest.delete("--jsonl").nil?
      file = rest.shift
      return usage_exit(stderr, "ledger needs FILE") if file.nil? || !rest.empty?

      begin
        res, rows = Ledger.extract(file)
      rescue FleetTape::Parser::ParseError, FleetTape::IoError, SystemCallError => e
        stderr.puts "RESULT error=io detail=#{e.message}"
        return 2
      end
      stdout.puts(jsonl ? Ledger.to_jsonl(rows) : Ledger.to_markdown(res, rows))
      res.verified ? 0 : 1
    end

    # ---- html -----------------------------------------------------------

    def self.v_html(rest, stdout, stderr)
      i = rest.index("--out")
      return usage_exit(stderr, "html needs --out FILE") if i.nil?

      out = rest[i + 1]
      rest = rest.dup
      rest.slice!(i, 2)
      file = rest.shift
      return usage_exit(stderr, "html needs TAPE and --out FILE") if file.nil? || !rest.empty? || out.nil?

      begin
        res, rows = Ledger.extract(file)
      rescue FleetTape::Parser::ParseError, FleetTape::IoError, SystemCallError => e
        stderr.puts "RESULT error=io detail=#{e.message}"
        return 2
      end
      page = HTMLPage.render(res, rows)
      File.write(out, page)
      stdout.puts "RESULT html=#{out} bytes=#{page.bytesize} verified=#{res.verified ? 'YES' : 'NO'} records=#{res.records} head_hash=#{res.head_hash}"
      res.verified ? 0 : 1
    end

    # ---- manifest --------------------------------------------------------

    def self.v_manifest(stdout, stderr, rest)
      return usage_exit(stderr, "manifest takes no arguments") unless rest.empty?

      lines = Manifest.report
      lines.each { |l| stdout.puts l }
      lines.last.include?("status=PASS") ? 0 : 1
    end
  end
end
