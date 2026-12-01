# frozen_string_literal: true

class Tramp

  attr_accessor :success
  attr_reader :grammar, :text, :fail_index, :stack, :failure, :generation

  def initialize(grammar, text, fail_index)
    @grammar = grammar # Grammar
    @text = text # String
    @fail_index = fail_index # int
    @stack =  [] # mutableListOf<Procedure>()
    @next_stack = [] # mutableListOf<Procedure>()
    @generation = 0 # int
    @negative_listeners = Hash.new # sortedMapOf<Int, MutableList<NegativeListener>>()
    @msg_cache = Hash.new # linkedMapOf<MsgCacheKey, Int>()
    @nodes = Hash.new # linkedMapOf<ListenerKey, ListenerNode>()
    @success = nil # ParseMessage? (nullable)
    @failure = nil # ParseFailure? (nullable)
  end

  # (creator: ListenerKey, negativeListener: NegativeListener) -> Nothing
  def push_negative_listener(creator, negative_listener)
    present = @negative_listeners[creator.index]
    if present.nil?
      listeners = [] # mutableListOf<NegativeListener>()
      listeners << negative_listener
      @negative_listeners[creator.index] = listeners
    else
      present << negative_listener
    end

    # Sort the negative listeners
    @negative_listeners.keys.sort.each { |k| @negative_listeners[k] = @negative_listeners.delete k }

    nil
  end

  def get_failure
    @failure
  end

  def next_generation
    @generation += 1
    @stack.clear
    @stack.concat @next_stack
    @next_stack.clear
    nil
  end

  # (frame: Procedure) -> Nothing
  def add_to_stack(frame)
    @stack << frame
    nil
  end

  # () -> Nothing
  def pop_stack
    @stack.pop
    nil
  end

  # (frame: Procedure) -> Nothing
  def add_to_next_stack(frame)
    @next_stack << frame
  end

  # (key: MsgCacheKey, defaultVal: Int) -> Int
  def get_from_msg_cache(key, default_value)
    @msg_cache.fetch(key, default_value)
  end

  # (key: MsgCacheKey, defaultVal: Int) -> Nothing
  def add_to_msg_cache(key, default_value)
    @msg_cache [key] = default_value
    nil
  end

  # (failure: ParseFailure) -> Nothing
  def set_failure(failure)
    @failure = failure
    nil
  end

  # (nodeKey: ListenerKey): ListenerNode?
  def get_node(node_key)
    @nodes[node_key]
  end

  # (key: ListenerKey, node: ListenerNode) -> Nothing
  def add_to_nodes(key, node)
    @nodes[key] = node
  end
end
