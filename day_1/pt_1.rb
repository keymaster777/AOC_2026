input = ARGV[0].lines.map{_1.chomp}

most_common = input.tally.sort_by{|item, count| count}.last(3)
result = most_common.reduce(1) { |value, r| value * r[0].to_i }

puts result
