# frozen_string_literal: true

class Rule

  DEFAULT_HIDDEN = false
  DEFAULT_REDUCTION = ReductionType.initial

  attr_reader :hide, :reduction

  # (is_hidden_in_result: Boolean, reduction: ReductionType) -> Rule
  def initialize(is_hidden_in_result, reduction)
    @hide = is_hidden_in_result
    @reduction = reduction
  end

  # "abstract" method
  # (index: Int, runner: Gll) -> Nothing
  def parse(index, runner)
    raise NoMethodError.new
  end

  # "abstract" method
  # (index: Int, runner: Gll) -> Nothing
  def full_parse(index, runner)
    raise NoMethodError.new
  end

  # "abstract" method
  # (hide: Boolean) -> Rule
  def with_hide_tag(hide)
    raise NoMethodError.new
  end

  # "abstract" method
  # (red: ReductionType) -> Rule
  def with_reduction(red)
    raise NoMethodError.new
  end

  def hide_in_result
    with_hide_tag true
  end

  def include_in_result
    with_hide_tag false
  end

  def merge_to_top
    with_reduction ReductionType.merging
  end

  def to_s
    GrammarPrinter.default.ruleToString(self)
  end
end

__END__

abstract class Rule
protected constructor(
    protected fun makeKey(index: Int, rule: Rule): ListenerKey {
        return ListenerKey(index, rule)
    }

    companion object {
        /**
         * Default value for [isHiddenInResult1].
         */
        protected const val defaultHidden: Boolean = false

        fun hash(vararg any: Any): Int = any.contentHashCode()
    }
}

/**
 * Default value for [Rule.getReduction1].
 */
internal val defaultReductionType: ReductionType = ReductionType.initial()
