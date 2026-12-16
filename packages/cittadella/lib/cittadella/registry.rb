# frozen_string_literal: true

module Cittadella
  class Registry
    include Enumerable

    def initialize(scopes:, authenticators:)
      @scopes = scopes.freeze
      @authenticators = authenticators.freeze
      freeze
    end

    def scope(name)
      @scopes.fetch(name.to_sym)
    end

    def authenticator(name)
      @authenticators.fetch(name.to_sym)
    end

    def each(&)
      @authenticators.each_value(&)
    end

    class Registration
      attr_reader :name, :authenticator_class, :scopes, :options

      def initialize(name, authenticator_class, scopes:, **options)
        @name = name
        @authenticator_class = authenticator_class
        @scopes = scopes.freeze
        @options = options.freeze
        freeze
      end
    end
  end
end
