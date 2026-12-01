# frozen_string_literal: true

class StringTerm < Rule

  # (is_hidden_in_result: Boolean, reduction: ReductionType) -> Rule
  def initialize(is_hidden_in_result, reduction, string, case_insensitive)
    super(is_hidden_in_result, reduction)
    @string = string
    @case_insensitive = case_insensitive
  end

  def create(string, case_insensitive)
    return EpsilonTerm.default if string.empty?
    StringTerm.new Rule::DEFAULT_HIDDEN, Rule::DEFAULT_REDUCTION, string, case_insensitive
  end
  def create_direct(string, case_insensitive)
    StringTerm.new Rule::DEFAULT_HIDDEN, Rule::DEFAULT_REDUCTION, string, case_insensitive
  end

  # "abstract" method
  # (index: Int, runner: Gll) -> Nothing
  def parse(index, runner)
    text = runner.tramp.text
    end_ = [text.size, index+@string.size].min
    head = text[index...end_]
    node_key = ListenerKey.new(index, rule)
    if (@case_insensitive && @string.casecmp?(head)) || (!@case_insensitive && @string == head)
      runner.push_success_message node_key, @string, end_
    else
      runner.fail node_key, index, self, false
    end
  end

  # "abstract" method
  # (index: Int, runner: Gll) -> Nothing
  def full_parse(index, runner)
    text = runner.tramp.text
    end_ = [text.size, index+@string.size].min
    head = text[index...end_]
    node_key = ListenerKey.new(index, rule)
    if text.size == end_ && ((@case_insensitive && @string.casecmp?(head)) || (!@case_insensitive && @string == head))
      runner.push_success_message node_key, @string, end_
    else
      runner.fail node_key, index, self, true
    end
  end

  # "abstract" method
  # (hide: Boolean) -> Rule
  def with_hide_tag(hide)
    return self if @hide == hide
    StringTerm.new hide, @reduction, @string, @case_insensitive
  end

  # "abstract" method
  # (red: ReductionType) -> Rule
  def with_reduction(red)
    return self if @reduction == red
    StringTerm.new @hide, red, @string, @case_insensitive
  end
end
