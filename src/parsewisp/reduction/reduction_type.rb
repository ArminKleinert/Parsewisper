# frozen_string_literal: true

class ReductionType
  attr_reader :tag, :type, :is_hidden

  def initialize(tag, type, is_hidden)
    @tag = tag
    @type = type
    @is_hidden = is_hidden
  end

  def self.merging
    ReductionType.new(:"\0\0\0\0", :merging, true)
  end

  def self.initial
    ReductionType.new(:"\0\0\0\0", :initial, true)
  end

  def self.tagged_tree(key)
    ReductionType.new(key, :tagged_tree, false)
  end

  #
  def apply_standard_reduction_to_productions(productions)
    productions.each_pair do |key, value|
      productions[key] = if value.reduction.type == :initial
                           value.with_reduction(ReductionType.tagged_tree(key))
                         else
                           value
                         end
    end
  end
end
