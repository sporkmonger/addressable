# frozen_string_literal: true

require 'bundler/setup'
require 'rspec/its'

begin
  require 'coveralls'
  Coveralls.wear! do
    add_filter "spec/"
    add_filter "vendor/"
  end
rescue LoadError
  warn "warning: coveralls gem not found; skipping Coveralls"
  require 'simplecov'
  SimpleCov.start do
    add_filter "spec/"
    add_filter "vendor/"
  end
end if Gem.loaded_specs.key?("simplecov")

class TestHelper
  def self.is_jruby?
    Object.const_defined? :JRUBY_VERSION
  end

  def self.is_mri?
    RUBY_ENGINE == "ruby"
  end

  def self.is_windows?
    RUBY_DESCRIPTION =~ /mswin|ming|cygwin/
  end

  def self.native_supported?
    is_mri? && !is_windows?
  end
end

# Warnings raised by Addressable's own code, or by its specs, fail the run.
# Warnings from other gems are still printed but are otherwise ignored.
module StrictWarnings
  PROJECT_PATHS = %r{\A#{Regexp.escape(File.expand_path("..", __dir__))}/(?:lib|spec)/}

  def self.warnings
    @warnings ||= []
  end

  def warn(message, *args, **options)
    # Before 3.4, Kernel#warn calls this even for a category that's turned
    # off, and leaves it to the original Warning.warn to drop the warning.
    category = options[:category]
    if message =~ PROJECT_PATHS && (category.nil? || Warning[category])
      StrictWarnings.warnings << message
    end
    # Rubies before 3.0 don't pass a category, and their Warning.warn
    # takes no keywords.
    options.empty? ? super(message, *args) : super
  end
end

if defined?(Warning) && Warning.respond_to?(:warn)
  if Warning.respond_to?(:[]=)
    categories = Warning.respond_to?(:categories) ?
      Warning.categories : [:deprecated, :experimental, :performance]
    # TruffleRuby's performance warnings flag every regexp built at runtime,
    # which templates can't avoid.
    categories -= [:performance] if RUBY_ENGINE == "truffleruby"
    categories.each do |category|
      begin
        Warning[category] = true
      rescue ArgumentError
        # This Ruby doesn't have this category.
      end
    end
  end
  Warning.extend(StrictWarnings)
end

# Uses an IDNA backend for each example of a group, and restores the
# previous one after it, so the other specs run with the default backend.
module IDNABackendHelper
  def use_idna_backend(backend)
    around do |example|
      previous = Addressable::IDNA.backend
      begin
        Addressable::IDNA.backend = backend
        example.run
      ensure
        Addressable::IDNA.backend = previous
      end
    end
  end
end

RSpec.configure do |config|
  config.warnings = true
  config.filter_run_when_matching :focus
  config.extend IDNABackendHelper
  # TruffleRuby, and JRuby on Windows, take minutes longer than other Rubies
  # to build and match the long templates in these specs. Their results are
  # still checked by every other template spec, and JRuby runs these too on
  # other platforms. SKIP_REGEXP_TIMING=true leaves them out anywhere, as
  # CI does on its slowest runner.
  if RUBY_ENGINE == "truffleruby" ||
      (RUBY_ENGINE == "jruby" && Gem.win_platform?) ||
      ENV["SKIP_REGEXP_TIMING"] == "true"
    config.filter_run_excluding regexp_timing: true
  end

  config.after(:suite) do
    unless StrictWarnings.warnings.empty?
      raise "Warnings from lib/ or spec/:\n" + StrictWarnings.warnings.uniq.join
    end
  end
end
