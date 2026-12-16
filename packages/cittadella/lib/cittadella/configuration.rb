# frozen_string_literal: true

module Cittadella
  class Configuration
    def initialize
      @builder = RegistryBuilder.new
    end

    def add(name, authenticator_class, scopes: [], **options)
      @builder.add(name, authenticator_class, scopes: scopes, **options)
    end

    def scope(name, dump:, load:)
      @builder.scope(name, dump: dump, load: load)
    end

    def build_registry!
      @registry ||= @builder.build! # rubocop:disable Naming/MemoizedInstanceVariableName
    end

    def registry
      @registry or raise ConfigurationError, "registry has not been built."
    end
  end
end
