# frozen_string_literal: true

require "spec_helper"

RSpec.describe Cittadella::Registry do
  subject(:registry) { described_class.new(scopes:, authenticators:) }

  let(:scope) { Cittadella::Scope.new(name: :session, dump: ->(value) { value }, load: ->(value) { value }) }
  let(:scopes) { { session: scope } }
  let(:registration) do
    described_class::Registration.new(:password, Class.new, scopes: [scope], issuer: "app")
  end
  let(:authenticators) { { password: registration } }

  describe "#scope" do
    it "finds a scope by string or symbol" do
      expect(registry.scope("session")).to be(scope)
      expect(registry.scope(:session)).to be(scope)
    end

    it "raises when the scope is missing" do
      expect { registry.scope(:missing) }.to raise_error(KeyError)
    end
  end

  describe "#authenticator" do
    it "finds a registration by string or symbol" do
      expect(registry.authenticator("password")).to be(registration)
      expect(registry.authenticator(:password)).to be(registration)
    end

    it "raises when the authenticator is missing" do
      expect { registry.authenticator(:missing) }.to raise_error(KeyError)
    end
  end

  describe "#each" do
    it "yields each registration" do
      expect(registry.to_a).to eq([registration])
    end
  end

  describe "freezing" do
    it "freezes the registry and each registration" do
      expect(registry).to be_frozen
      expect(registration.scopes).to be_frozen
      expect(registration.options).to eq(issuer: "app")
      expect(registration.options).to be_frozen
    end
  end
end
