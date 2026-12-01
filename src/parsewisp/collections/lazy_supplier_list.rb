# frozen_string_literal: true

class LazySupplierList
    include Enumerable

    def initialize(next_fn, max_results)
        @next_fn = next_fn
        @max_results = max_results
        @is_fully_evaluated = false
        @evaluated_part = []
    end

    def evaluate_part(i)
        return @evaluated_part[i] if i < @evaluated_part.size

        if @evaluated_part.size >= @max_results
            @is_fully_evaluated = true
            @next_fn = nil
        end

        return nil if @is_fully_evaluated

        raise if @next_fn.nil?

        # noinspection RubyNilAnalysis
        next_res = @next_fn.call(@evaluated_part.size)

        if next_res == nil
            @is_fully_evaluated = true
            @next_fn = nil
            return nil
        end

        @evaluated_part << next_res
        next_res
    end

    def evaluate
        begin
            temp = evaluate_part(@evaluated_part.size)
        end until temp == nil
        nil
    end

    def each(&block)
        cursor = 0
        loop do
            e = evaluate_part cursor
            break if e == nil
            block.call(e)
            cursor += 1
        end
        self
    end
end