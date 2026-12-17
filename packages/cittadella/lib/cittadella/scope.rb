# frozen_string_literal: true

module Cittadella
  class Scope
    attr_reader :name, :dump, :load

    def initialize(name:, dump:, load:)
      @name = name
      @dump = dump
      @load = load
    end
  end
end
