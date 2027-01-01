# frozen_string_literal: true

require "minitest/autorun"
require "stringio"
require_relative "../lib/receipt_rail"

module RRFixtures
  FIX = File.expand_path("fixtures", __dir__)

  def fx(name) = File.join(FIX, name)
end
