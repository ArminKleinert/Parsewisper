# frozen_string_literal: true

class FlatResultSeq
  include Enumerable

  def initialize(inner)
    @inner = inner
  end

  def each(&block)
    @inner.each(&block)
    self
  end

  def to_list
    to_a
  end

  def append_or_concat(input)
    if input.nil?
      this
    elsif input.is_a?(FlatResultSeq)
      FlatResultSeq.new(@inner + input.to_a)
    else
      FlatResultSeq.new(@inner + [input])
    end
  end
end