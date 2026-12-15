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
        options:
      }
    end

    def build
      scopes = @scopes.to_h { |name, attributes| [name, Scope.new(name:, **attributes)] }
      unknown = []
      authenticators = @authenticators.to_h do |name, attributes|
        missing = attributes[:scopes] - scopes.keys
        unknown.concat(missing.map { |scope| "#{name}: #{scope}" })
        linked = attributes[:scopes].filter_map { |scope_name| scopes[scope_name] }
        [
          name,
          Registry::Registration.new(
            name,
            attributes[:authenticator_class],
            scopes: linked,
            **attributes[:options]
          )
        ]
      end
      raise ConfigurationError, "unknown scopes: #{unknown.join(', ')}" if unknown.any?

      Registry.new(scopes:, authenticators:)
    end
  end
end