require 'test/unit'
require "Hunspell"

class HunspellTest < Test::Unit::TestCase
  def setup
    @sp = Hunspell.new("test/dict/hu_HU.aff", "test/dict/hu_HU.dic")
  end

  def test_spellcheck
    assert @sp.spellcheck('ablak')
  end

  def test_false_spellcheck
    assert !@sp.spellcheck("paprica")
  end

  def test_suggestions
    assert !@sp.spellcheck('paprica')

    suggestions = @sp.suggest("paprica")
    assert !suggestions.include?('paprica')
    assert suggestions.include?('paprika')
  end

  def test_analyze
    assert @sp.analyze('paprika') == [" st:paprika po:noun ts:NOM"]
  end

  def test_frees_unused_dictionaries
    omit_unless(RUBY_PLATFORM.include?('linux'), 'Linux only')
    assert_memory_stays_flat(20) { Hunspell.new("test/dict/hu_HU.aff", "test/dict/hu_HU.dic") }
  end

  def test_frees_analyses
    omit_unless(RUBY_PLATFORM.include?('linux'), 'Linux only')
    assert_memory_stays_flat(200_000) { @sp.analyze('paprika') }
  end

  private

  # Reads memory use from /proc, so only callable on Linux.
  # Warms up first, so that memory the process keeps for reuse isn't counted
  def assert_memory_stays_flat(times, &block)
    run_and_collect(times, &block)
    before = resident_megabytes
    run_and_collect(times, &block)
    growth = resident_megabytes - before

    assert growth < 5, "memory grew by #{growth.round} MB"
  end

  def run_and_collect(times)
    times.times do |i|
      yield
      GC.start if (i % 1000).zero?
    end
    GC.start
  end

  def resident_megabytes
    File.read('/proc/self/status')[/VmRSS:\s+(\d+)/, 1].to_i / 1024.0
  end
end
