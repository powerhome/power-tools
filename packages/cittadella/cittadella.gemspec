# frozen_string_literal: true

require_relative "lib/cittadella/version"

Gem::Specification.new do |spec|
  spec.name        = "cittadella"
  spec.version     = Cittadella::VERSION
  spec.authors     = ["Brandon Woodruff", "Kseniia Khodyreva", "Katie Edgar"]
  spec.email       = ["brandon.woodruff@powerhrg.com", "kseniia.khodyreva@powerhrg.com", "katie.edgar@powerhrg.com"]
  spec.homepage    = "https://github.com/powerhome/power-tools"
  spec.summary     = "Cittadella is a Rails engine that provides AuthN/AuthZ for web applications."
  spec.description = "Provides a robust and secure way to manage user identities/permissions in a Rails applications."

  # Prevent pushing this gem to RubyGems.org. To allow pushes either set the "allowed_push_host"
  # to allow pushing to a single host or delete this section to allow pushing to any host.
  spec.metadata["allowed_push_host"] = "https://rubygems.pkg.github.com/powerhome"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/cittadella/docs/CHANGELOG.md"
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{app,config,db,lib}/**/*", "MIT-LICENSE", "Rakefile", "docs/*"]
  end

  spec.required_ruby_version = ">= 3.1"
  spec.add_dependency "activerecord-session_store", "~> 2.0"
  spec.add_dependency "json-jwt", "~> 1.15.0"
  spec.add_dependency "jwt", ">= 2.7", "< 4"
  spec.add_dependency "rails", ">= 7.0"
  spec.add_dependency "warden", "~> 1.2.6"
end
