# frozen_string_literal: true

require "fleet_tape"
require "cgi"

module ReceiptRail
  # Static verdict page: hand-built minimal HTML, no frameworks, no JS.
  # A LOCAL OPERATOR ARTIFACT regenerated from the tape itself -- not a
  # clone of any hosted verification page, and it says so on the page.
  module HTMLPage
    module_function

    def render(res, rows)
      esc = ->(s) { CGI.escapeHTML(s.to_s) }
      kinds = Hash.new(0)
      res.lines.each { |l| kinds[cell_kind(l.rec)] += 1 }
      gen = Time.now.utc.strftime("%Y-%m-%dT%H:%M:%SZ")
      <<~HTML
        <!DOCTYPE html>
        <html lang="en">
        <head>
        <meta charset="utf-8">
        <title>fleet tape verdict: #{esc.(res.tape)}</title>
        <style>
        body{font:14px/1.5 ui-monospace,Menlo,Consolas,monospace;margin:2rem auto;max-width:60rem;color:#111;background:#fafafa}
        h1{font-size:1.3rem}h2{font-size:1.05rem;margin-top:1.6rem}
        .yes{color:#0a7a2f;font-weight:700}.no{color:#b00020;font-weight:700}
        table{border-collapse:collapse;width:100%}th,td{border:1px solid #ccc;padding:.3rem .5rem;text-align:left;vertical-align:top}
        th{background:#eee}code{background:#eee;padding:0 .2rem}
        .note{font-size:.85rem;color:#555}
        </style>
        </head>
        <body>
        <h1>Fleet tape verdict</h1>
        <p class="note">Generated locally by <code>receipt-rail #{ReceiptRail::VERSION}</code> from raw tape bytes at
        <code>#{esc.(gen)}</code>. This is an operator artifact re-derived on one box —
        not an authoritative hosted verdict; re-run the tool to check it.</p>
        <table>
        <tr><th>tape</th><td><code>#{esc.(res.tape)}</code></td></tr>
        <tr><th>chain</th><td class="#{res.verified ? 'yes' : 'no'}">#{res.verified ? 'VERIFIED (YES)' : 'BROKEN (NO)'}</td></tr>
        <tr><th>records</th><td>#{res.records}</td></tr>
        <tr><th>head sha256</th><td><code>#{esc.(res.head_hash)}</code></td></tr>
        #{res.first_broken ? "<tr><th>first break</th><td class=\"no\">line #{res.first_broken[:line]}: #{esc.(res.first_broken[:error])} #{esc.(res.first_broken[:detail])}</td></tr>" : ""}
        </table>
        <h2>Cell kinds (declared fields only; no invention)</h2>
        <table><tr><th>kind</th><th>count</th></tr>
        #{kinds.sort.map { |k, n| "<tr><td>#{esc.(k)}</td><td>#{n}</td></tr>" }.join("\n")}
        </table>
        <h2>Lane lifecycle (lane-lifecycle/v1: #{rows.length} of #{res.records} records)</h2>
        <table>
        <tr><th>seq</th><th>lane</th><th>status</th><th>exit</th><th>receipt</th><th>sha</th></tr>
        #{rows.map { |r| "<tr><td>#{esc.(r.seq)}</td><td>#{esc.(r.lane)}</td><td>#{esc.(r.status)}</td><td>#{esc.(r.exit_code)}</td><td>#{esc.(Ledger.receipt_cell(r).tr('\\', ''))}</td><td><code>#{esc.(r.payload_sha[0, 12])}</code></td></tr>" }.join("\n")}
        </table>
        <h2>Errors (#{res.errors.length})</h2>
        #{res.errors.empty? ? "<p class=\"note\">none</p>" : "<table><tr><th>line</th><th>error</th><th>detail</th></tr>" + res.errors.map { |e| "<tr><td>#{e.line}</td><td>#{esc.(e.error)}</td><td>#{esc.(e.detail)}</td></tr>" }.join("\n") + "</table>"}
        <h2>Toolchain</h2>
        <table>
        <tr><th>receipt-rail</th><td>#{ReceiptRail::VERSION}</td></tr>
        <tr><th>fleet-tape</th><td>#{esc.(Manifest.gem_version('fleet-tape'))}</td></tr>
        <tr><th>ruby</th><td>#{RUBY_VERSION} (#{esc.(RUBY_PLATFORM)})</td></tr>
        <tr><th>generator</th><td>Digest::SHA256 (stdlib) over fleet-cell-pinned canonical JSON (fleet-tape writer)</td></tr>
        </table>
        </body>
        </html>
      HTML
    end

    def cell_kind(rec)
      m = rec["measurement"]
      return "(no measurement)" unless m.is_a?(FleetTape::Pairs)

      v = m["cell_kind"] || m["schema"] || m["kind"]
      v.is_a?(String) && !v.empty? ? v : "(untyped)"
    end
  end
end
