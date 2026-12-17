# frozen_string_literal: true

require "cittadella/registry"

module Cittadella
  class RegistryBuilder
    def initialize
      @scopes = {}
      @authenticators = {}
    end

    def scope(name, dump:, load:)
      name = name.to_sym
      raise ArgumentError, "scope #{name} is already registered" if @scopes.key?(name)

      @scopes[name] = { dump:, load: }
    end

    def add(name, authenticator_class, scopes: [], **options)
      name = name.to_sym
      raise ArgumentError, "authenticator #{name} is already registered" if @authenticators.key?(name)

      @authenticators[name] = {
        authenticator_class:,
        scopes: Array(scopes).map(&:to_sym),
        options:,
      }
    end

    def build!
      scopes = build_scopes
      authenticators, unknown_scopes, unknown_options = build_authenticators(scopes)
      raise ConfigurationError, "unknown scopes: #{unknown_scopes.join(', ')}" if unknown_scopes.any?
      raise ConfigurationError, "unknown options: #{unknown_options.join(', ')}" if unknown_options.any?

      Registry.new(scopes:, authenticators:)
    end

  private

    def build_scopes
      @scopes.to_h { |name, attributes| [name, Scope.new(name:, **attributes)] }
    end

    def build_authenticators(scopes)
      unknown_scopes = []
      unknown_options = []
      authenticators = @authenticators.to_h do |name, attributes|
        unknown_scopes.concat(missing_scopes(name, attributes, scopes))
        unknown_options.concat(missing_options(name, attributes))
        [name, registration_for(name, attributes, scopes)]
      end
      [authenticators, unknown_scopes, unknown_options]
    end

    def missing_scopes(name, attributes, scopes)
      (attributes[:scopes] - scopes.keys).map { |scope_name| "#{name}: #{scope_name}" }
    end

    def missing_options(name, attributes)
      declared = attributes[:authenticator_class].option_defaults.keys
      (attributes[:options].keys - declared).map { |option_name| "#{name}: #{option_name}" }
    end

    def registration_for(name, attributes, scopes)
      linked = attributes[:scopes].filter_map { |scope_name| scopes[scope_name] }
      Registry::Registration.new(
        name,
        attributes[:authenticator_class],
        scopes: linked,
        **attributes[:options]
      )
    end
  end
end
