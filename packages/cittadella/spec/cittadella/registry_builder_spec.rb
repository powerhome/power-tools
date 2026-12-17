# frozen_string_literal: true

require "spec_helper"

RSpec.describe Cittadella::RegistryBuilder do
  subject(:builder) { described_class.new }

  let(:dump) { ->(value) { value } }
  let(:load) { ->(value) { value } }
  let(:authenticator_class) do
    Class.new(Cittadella::Authenticator) do
      option :issuer
    end
  end

  describe "#scope" do
    it "registers a scope by symbol name" do
      builder.scope("session", dump:, load:)

      registry = builder.build!

      expect(registry.scope(:session).dump).to be(dump)
      expect(registry.scope(:session).load).to be(load)
    end

    it "raises when the scope is already registered" do
      builder.scope(:session, dump:, load:)

      expect { builder.scope("session", dump:, load:) }
        .to raise_error(ArgumentError, "scope session is already registered")
    end
  end

  describe "#add" do
    it "links an authenticator to the scopes it names" do
      builder.scope(:session, dump:, load:)
      builder.add("password", authenticator_class, scopes: ["session"], issuer: "app")

      registration = builder.build!.authenticator(:password)

      expect(registration.authenticator_class).to eq(authenticator_class)
      expect(registration.scopes.map(&:name)).to eq([:session])
      expect(registration.options).to eq(issuer: "app")
    end

    it "raises when the authenticator is already registered" do
      builder.add(:password, authenticator_class)

      expect { builder.add("password", authenticator_class) }
        .to raise_error(ArgumentError, "authenticator password is already registered")
    end

    it "raises when an authenticator is given an option it did not declare" do
      builder.add(:password, authenticator_class, isuer: "app")
      builder.add(:otp, authenticator_class, extra: true)

      expect { builder.build! }
        .to raise_error(Cittadella::ConfigurationError, "unknown options: password: isuer, otp: extra")
    end

    it "raises when an authenticator names a scope that was not registered" do
      builder.scope(:session, dump:, load:)
      builder.add(:password, authenticator_class, scopes: %i[session missing])
      builder.add(:otp, authenticator_class, scopes: [:other])

      expect { builder.build! }
        .to raise_error(Cittadella::ConfigurationError, "unknown scopes: password: missing, otp: other")
    end
  end

  describe "#build!" do
    it "returns a frozen registry" do
      builder.scope(:session, dump:, load:)

      expect(builder.build!).to be_frozen
    end
  end
end
