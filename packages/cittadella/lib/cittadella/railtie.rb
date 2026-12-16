# frozen_string_literal: true

require "active_support/core_ext/module/delegation"
require "rails/railtie"

module Cittadella
  class Railtie < Rails::Railtie
    initializer "cittadella.boot", after: :load_config_initializers, before: :build_middleware_stack do |app|
      Cittadella.boot!(app)
    end
  end

  class << self
    def boot!(app)
      Cittadella.config.build_registry!
      insert_middleware!(app)
    end

    def insert_middleware!(app)
      assert_unique_middleware!
      registry.each do |registration|
        registration.authenticator_class.middleware_stack.each do |middleware_class, position, args|
          insert_middleware_class!(app, middleware_class, position, registration, **args)
        end
      end
    end

    def assert_unique_middleware!
      duplicates = duplicate_middleware
      return if duplicates.empty?

      listed = duplicates.map { |middleware_class, names| "#{middleware_class}: #{names.join(', ')}" }
      raise ConfigurationError, "duplicate middleware: #{listed.join('; ')}"
    end

    def duplicate_middleware
      seen = {}
      registry.each do |registration|
        registration.authenticator_class.middleware_stack.each do |middleware_class, *|
          (seen[middleware_class] ||= []) << registration.name
        end
      end
      seen.select { |_middleware_class, names| names.size > 1 }
    end

    def insert_middleware_class!(app, middleware_class, position, registration, **args)
      if position[:before].present?
        app.config.middleware.insert_before(position[:before], middleware_class, registration, **args)
      elsif position[:after].present?
        app.config.middleware.insert_after(position[:after], middleware_class, registration, **args)
      else
        app.config.middleware.use(middleware_class, registration, **args)
      end
    end
    private :assert_unique_middleware!, :duplicate_middleware, :insert_middleware_class!

    def registry
      Cittadella.config.registry
    end
    private :registry
  end
end
