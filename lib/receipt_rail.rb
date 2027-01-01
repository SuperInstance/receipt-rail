# frozen_string_literal: true

require_relative "receipt_rail/version"
require_relative "receipt_rail/canary"
require_relative "receipt_rail/ledger"
require_relative "receipt_rail/manifest"
require_relative "receipt_rail/html_page"
require_relative "receipt_rail/cli"

# ReceiptRail is the operator-facing consumer of the fleet-tape Ruby
# verifier: verdicts (multi-tape, fleet exit-code discipline), lane
# ledgers regenerated from raw tape bytes, static local HTML verdict
# pages, and a self-receipt manifest. It verifies quilt-cell/v1 tapes
# with NOTHING but Ruby installed -- no Rust, no Python, no network.
module ReceiptRail
end
