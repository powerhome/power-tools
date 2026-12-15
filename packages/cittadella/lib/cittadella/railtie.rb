# frozen_string_literal: true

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
      registry.each do |registration|
        registration.authenticator_class.middleware_stack.each do |middleware_class, position|
          if position[:before].present?
            app.config.middleware.insert_before(position[:before], middleware_class)
          elsif position[:after].present?
            app.config.middleware.insert_after(position[:after], middleware_class)
          else
            app.config.middleware.use(middleware_class)
          end
        end
      end
    end

    def registry
      Cittadella.config.registry
    end
    private :registry
  end
end