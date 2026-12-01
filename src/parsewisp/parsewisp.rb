# frozen_string_literal: true
require_relative "./collections/lazy_supplier_list.rb"

lsl = LazySupplierList.new(lambda {|i| i}, 0x7FFFFFFF)

i = 0
lsl.each do |e|
  puts e
  i+=1
  break if i > 10
end
arr = lsl.take(1000)
puts arr.to_s