# frozen_string_literal: true

class Gll
  attr_reader :tramp, :iterative_deepening, :grammar_printer, :stop_early_on_empty_repetition

  def initialize(tramp, iterative_deepening, grammar_printer, stop_early_on_empty_repetition)
    @tramp = tramp
    @iterative_deepening = iterative_deepening
    @grammar_printer = grammar_printer
    @stop_early_on_empty_repetition = stop_early_on_empty_repetition
  end

  def push_negative_listener(creator, negative_listener)
    @tramp.push_negative_listener(creator, negative_listener)
  end

  # @param [ListenerKey] node_key
  def get_or_create_listener_node(node_key)
    node = tramp.get_node(node_key)
    return node unless node.nil?

    node = ListenerNode.new
    tramp.add_to_nodes node_key, node
    node
  end

  # @param [ListenerKey] node_key
  # @param [Listener] listener
  def push_listener(node_key, listener)
    listener_already_exists = listener_exists? node_key
    node = get_or_create_listener_node(node_key)

    node.listeners << listener

    node.results.each {|result| push_message(listener, result)}
    node.full_results.each {|full_result| push_message(listener, full_result)}

    unless listener_already_exists
      push_stack(proc{ node_key.rule.parse(node_key.index, self) })
    end
  end

  # @param [ListenerKey] node_key
  # @param [Listener] listener
  def push_full_listener(node_key, listener)
    listener_already_exists = full_listener_exists? node_key
    node = get_or_create_listener_node(node_key)

    node.full_listeners << listener

    node.full_results.each {|full_result| push_message(listener, full_result)}

    unless listener_already_exists
      push_stack(proc{ node_key.rule.parse(node_key.index, self) })
    end
  end

  # @param [ListenerKey] node_key
  # @param [ParseFailureNode] result
  # @param [int] end_
  def push_error_message(node_key, result, end_)
    push_result_helper node_key, ParseMessage.create(end_, result)
  end
  # @param [ListenerKey] node_key
  # @param [String] result
  # @param [int] end_
  def push_success_message(node_key, result, end_)
    ps = ParseMessage.create end_, result
    push_result_helper node_key, ps
  end
  # @param [ListenerKey] node_key
  # @param [int] end_
  def push_success_message_without_value(node_key, end_)
    ps = ParseMessage.create end_
    push_result_helper node_key, ps
  end
  # @param [ListenerKey] node_key
  # @param [FlatResultSeq] result
  # @param [int] end_
  def push_success_message(node_key, result, end_)
    ps = ParseMessage.create end_, result
    push_result_helper node_key, ps
  end
  # @param [ListenerKey] node_key
  # @param [ParseMessage] message
  def push_success_again_with_new_key(node_key, message)
    push_result_helper node_key, message
  end
  # @param [ListenerKey] node_key
  # @param [int] index
  # @param [Rule] rule
  # @param [bool] until_end
  def fail(node_key, index, rule, until_end)
    @tramp.set_failure(FailureUtil.modify_failure_by_index(
      @tramp.failure,
      ParseFailureReason.createFailReason(rule, until_end, @grammar_printer),
      index
    ))

    if index == @tramp.fail_index
      sub_seq = @tramp.text[index..]
      text_size = @tramp.text.size
      push_error_message(node_key, build_failure_node(:failure, sub_seq, index, @tramp.text.size), text_size)
    end
  end

  # @param [Symbol] key
  # @param [String] text
  # @param [int] start
  # @param [int] end_
  def build_failure_node(key, text, start, end_)
    ParseFailureNode.new(text,key,start,end_)
  end
  # @param [ListenerKey] node_key
  def node_listener(node_key)
    proc { |result| push_result_helper node_key, result }
  end

  private

  # @param [ListenerKey] node_key
  def listener_exists?(node_key)
    node = tramp.get_node(node_key)
    return false if node.nil?
    !node.listeners.empty?
  end
end
=begin
class Gll

    private fun listenerExistsQ(
        nodeKey: ListenerKey
    ): Boolean {
        val node = tramp.getNode(nodeKey) ?: return false
        return node.listeners.isNotEmpty()
    }

    private fun fullListenerExistsQ(
        nodeKey: ListenerKey
    ): Boolean {
        val node = tramp.getNode(nodeKey) ?: return false
        return node.listeners.isNotEmpty() || node.fullListeners.isNotEmpty()
    }

    private fun pushMessage(
        listener: Listener,
        result: ParseMessage
    ) {
        val i = result.index()
        val k = MsgCacheKey(i, listener)
        val c = tramp.getFromMsgCache(k, 0)
        val f = { listener(result) }
        if (c > tramp.generation) {
            tramp.addToNextStack(f)
        } else {
            tramp.addToStack(f)
        }
        tramp.addToMsgCache(k, c + 1)
    }

    private fun pushStack(item: Procedure) {
        tramp.addToStack(item)
    }

    private fun step() {
        val top = tramp.stack[tramp.stack.size - 1]
        tramp.popStack()
        top()
    }

    private fun run(
        maxResults: Int
    ): LazyResultList {
        val foundResult = BooleanArray(1) { false }
        return LazyResultList({ run(foundResult) }, maxResults)
    }

    private fun run(
        foundResult: BooleanArray
    ): ParseTree? {
        while (true) {
            if (tramp.success != null) {
                val successResult: ParseMessage = tramp.success!!
                val resultTree = successResult.result
                check(resultTree is ParseTree) { successResult.toString() + " in instance " + this.instanceIdForDebug }
                tramp.success = null
                foundResult[0] = true
                return resultTree
            }
            val stack = tramp.stack
            if (stack.isNotEmpty()) {
                step()
                continue  // Take it to the top.
            }

            val negativeListeners = tramp.negativeListeners
            if (negativeListeners.isNotEmpty()) {
                val latestIndexAndNegListenerKey = negativeListeners.lastKey()
                val latestNegListeners = negativeListeners[latestIndexAndNegListenerKey]
                val latestListener = latestNegListeners!!.removeAt(latestNegListeners.size - 1)

                latestListener()

                if (latestNegListeners.isEmpty()) {
                    tramp.negativeListeners.remove(latestIndexAndNegListenerKey)
                }

                continue  // Take it to the top.
            }

            if (foundResult[0]) {
                tramp.nextGeneration()
                foundResult[0] = false
                continue  // Take it to the top.
            }
            return null // Fail
        }
    }
    private fun pushResultHelper(
        nodeKey: ListenerKey,
        result: ParseMessage
    ) {
        var result = result
        val node = getOrCreateListenerNode(nodeKey)
        val rule = nodeKey.rule
        if (rule.isHiddenInResult) {
            result = result.reset()
        }
        if (rule.reduction.type != Reduction.RedType.INITIAL) {
            val tree = ParseTree.create(
                rule.reduction.key, result.result,
                nodeKey.index, result.index()
            )
            result = ParseMessage.create(result.index(), tree)
        }

        val reachedEndOfInput = tramp.text.length == result.index()
        val resultExisted: Boolean = if (reachedEndOfInput) {
            node.fullResults.add(result)
        } else {
            node.results.add(result)
        }
        if (!resultExisted) {
            return
        }

        for (listener in node.listeners) {
            pushMessage(listener, result)
        }

        if (!reachedEndOfInput) {
            return
        }

        for (fullListener in node.fullListeners) {
            pushMessage(fullListener, result)
        }
    }

    private fun startParser(
        tramp: Tramp,
        rule: Rule,
        partial: Boolean
    ) {
        if (partial) {
            pushListener(ListenerKey(0, rule), { success: ParseMessage -> tramp.success = success })
        } else {
            pushFullListener(ListenerKey(0, rule), { success: ParseMessage -> tramp.success = success })
        }
    }

    companion object {
        private fun parsesEmbedFailureAfterFail(
            grammar: Grammar,
            start: Sym,
            text: String,
            partial: Boolean,
            iterativeDeepening: Boolean,
            printer: GrammarPrinter,
            stopRepetitionsIfInfiniteRepetitionHappens: Boolean,
            resultLimit: Int
        ): ParsesResult {
            val tramp = Tramp(grammar, text, 0)
            val parser: NonTerminal = NonTerminal.create(start)
            val gll = Gll(tramp, iterativeDeepening, printer, stopRepetitionsIfInfiniteRepetitionHappens)
            gll.startParser(tramp, parser, partial)
            val allParses = gll.run(resultLimit)
            return ParsesResult.make(allParses)
        }

        /**
         * This method should not be called directly. Use [de.kleinert.parsewisp.parser.Parser.parses] or [de.kleinert.parsewisp.parser.Parser.parses] instead.
         *
         * @param grammar                    The grammar.
         * @param start                      The name of the start production.
         * @param text                       The text.
         * @param partial                    Whether to include partial results.
         * @param iterativeDeepening         Iteratively deepens the evaluation of [RegexTerm.parse].
         * @param errorIfEmpty               If true, return an error if the parsing failed. By default, an empty list would be returned.
         * @param printer                    The printer used for the parser. In the current version, it's used to format failure info if parsing fails.
         * @param stopEarlyOnEmptyRepetition Whether to end resolution of [VariableRepetitionRule] parses early when the rule first successfully parses an empty string.
         * @param resultLimit                Maximum number of results. See [ParsingOptions.resultLimit].
         * @return The parse forest.
         * @see de.kleinert.parsewisp.parser.Parser.parses
         * @see de.kleinert.parsewisp.parser.Parser.parses
         */
        fun parses(
            grammar: Grammar,
            start: Sym,
            text: String,
            partial: Boolean,
            iterativeDeepening: Boolean,
            errorIfEmpty: Boolean,
            printer: GrammarPrinter,
            stopEarlyOnEmptyRepetition: Boolean,
            resultLimit: Int
        ): ParsesResult {
            val tramp = Tramp(grammar, text)
            val parser: NonTerminal = NonTerminal.create(start)
            val gll = Gll(tramp, iterativeDeepening, printer, stopEarlyOnEmptyRepetition)
            gll.startParser(tramp, parser, partial)
            val allParses = gll.run(resultLimit)
            if (errorIfEmpty && allParses.isEmpty()) {
                checkNotNull(tramp.failure) { "Parsing failed. Perhaps the grammar was non-productive?" }
                val apf = FailureUtil.augmentFailure(tramp.failure!!, text)
                return ParsesResult.make(apf)
            }
            return ParsesResult.make(allParses)
        }

        /**
         * This method should not be called directly. Use [de.kleinert.parsewisp.parser.Parser.parse] or [de.kleinert.parsewisp.parser.Parser.parse] instead.
         *
         * @param grammar            The grammar.
         * @param start              The name of the start production.
         * @param text               The text.
         * @param partial            Whether to include partial results.
         * @param iterativeDeepening Iteratively deepens the evaluation of [RegexTerm.parse].
         * @param printer            The printer used for the parser. In the current version, it's used to format failure info if parsing fails.
         * @return The parse tree or failure.
         * @see de.kleinert.parsewisp.parser.Parser.parse
         * @see de.kleinert.parsewisp.parser.Parser.parse
         */
        fun parse(
            grammar: Grammar,
            start: Sym,
            text: String,
            partial: Boolean,
            iterativeDeepening: Boolean,
            printer: GrammarPrinter
        ): ParseResult {
            val tramp = Tramp(grammar, text)
            val gll = Gll(
                tramp, iterativeDeepening, printer,
                ParsingOptions.DEFAULT_STOP_EARLY_ON_EMPTY_REPETITION
            )
            val parser: NonTerminal = NonTerminal.create(start)
            gll.startParser(tramp, parser, partial)
            val allParses = gll.run(1)
            if (allParses.isEmpty()) {
                checkNotNull(tramp.failure) { "Parsing failed. Perhaps the grammar was non-productive?" }
                return ParseResult.make(FailureUtil.augmentFailure(tramp.failure!!, text))
            }
            return ParseResult.make(allParses.first())
        }

        /**
         * This method should not be called directly. Use [de.kleinert.parsewisp.parser.Parser.parses] with [ParsingOptions.embedFailureInParseTree] set to true instead.
         *
         * @param grammar                    The grammar.
         * @param start                      The name of the start production.
         * @param text                       The text.
         * @param partial                    Whether to include partial results.
         * @param iterativeDeepening         Iteratively deepens the evaluation of [RegexTerm.parse].
         * @param printer                    The printer used for the parser. In the current version, it's used to format failure info if parsing fails.
         * @param stopEarlyOnEmptyRepetition Whether to end resolution of [VariableRepetitionRule] parses early when the rule first successfully parses an empty string.
         * @param resultLimit                Maximum number of results. See [ParsingOptions.resultLimit].
         * @return The parse forest.
         * @see de.kleinert.parsewisp.parser.Parser.parses
         * @see ParsingOptions.embedFailureInParseTree
         */
        fun parsesEmbedFailure(
            grammar: Grammar,
            start: Sym,
            text: String,
            partial: Boolean,
            iterativeDeepening: Boolean,
            printer: GrammarPrinter,
            stopEarlyOnEmptyRepetition: Boolean,
            resultLimit: Int
        ): ParsesResult {
            val allParses: ParsesResult = parses(
                grammar, start, text, partial, iterativeDeepening, false, printer,
                stopEarlyOnEmptyRepetition, resultLimit
            )
            if (!allParses.castToParsesSuccess().isEmpty()) return ParsesResult.make(allParses)
            return parsesEmbedFailureAfterFail(
                grammar, start, text, partial, iterativeDeepening, printer,
                stopEarlyOnEmptyRepetition, resultLimit
            )
        }

        private fun parseEmbedFailureAfterFail(
            grammar: Grammar,
            start: Sym,
            text: String,
            failIndex: Int,
            partial: Boolean,
            iterativeDeepening: Boolean,
            printer: GrammarPrinter
        ): ParseResult {
            val tramp = Tramp(grammar, text, failIndex)
            val parser: NonTerminal = NonTerminal.create(start)
            val gll =
                Gll(tramp, iterativeDeepening, printer, ParsingOptions.DEFAULT_STOP_EARLY_ON_EMPTY_REPETITION)
            gll.startParser(tramp, parser, partial)
            val allParses = gll.run(1)
            if (!allParses.isEmpty()) return ParseResult.make(allParses.first())
            return gll.buildFailureNode(start, text, 0, text.length)
        }

        /**
         * This method should not be called directly. Use [de.kleinert.parsewisp.parser.Parser.parse] with [ParsingOptions.embedFailureInParseTree] set to true instead.
         *
         * @param grammar            The grammar.
         * @param start              The name of the start production.
         * @param text               The text.
         * @param partial            Whether to include partial results.
         * @param iterativeDeepening Iteratively deepens the evaluation of [RegexTerm.parse].
         * @param printer            The printer used for the parser. In the current version, it's used to format failure info if parsing fails.
         * @return The parse tree or failure.
         * @see de.kleinert.parsewisp.parser.Parser.parse
         * @see ParsingOptions.embedFailureInParseTree
         */
        fun parseEmbedFailure(
            grammar: Grammar,
            start: Sym,
            text: String,
            partial: Boolean,
            iterativeDeepening: Boolean,
            printer: GrammarPrinter
        ): ParseResult {
            val result: ParseResult = parse(grammar, start, text, partial, iterativeDeepening, printer)
            if (result !is ParseFailure) return result
            return parseEmbedFailureAfterFail(grammar, start, text, result.index, partial, iterativeDeepening, printer)
        }
    }
}

=end