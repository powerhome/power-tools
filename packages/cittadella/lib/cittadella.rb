# frozen_string_literal: true

require "cittadella/authenticator"
require "cittadella/configuration"
require "cittadella/errors"
require "cittadella/railtie"
require "cittadella/registry_builder"
require "cittadella/scope"
require "cittadella/version"

module Cittadella
  class << self
    def config
      @config ||= Configuration.new
    end

    def configure
      yield config
    end
  end
end
