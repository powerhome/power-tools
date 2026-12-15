module Cittadella
  class Authenticator
    class << self
      def option(name, default = nil)
        option_defaults[name.to_sym] = default
      end

      def option_defaults
        @option_defaults ||= {}
      end

      def middleware(klass, before: nil, after: nil)
        if before.present? && after.present?
          raise ArgumentError, "#{klass} cannot declare both before: and after:"
        end
        middleware_stack << [klass, { before:, after: }.compact]
      end

      def middleware_stack
        @middleware_stack ||= []
      end

      def inherited(subclass)
        super
        subclass.instance_variable_set(:@option_defaults, option_defaults.dup)
        subclass.instance_variable_set(:@middleware_stack, middleware_stack.dup)
      end
    end

    attr_reader :options

    def initialize(options = {})
      @options = self.class.option_defaults.merge(options)
    end
  end
end