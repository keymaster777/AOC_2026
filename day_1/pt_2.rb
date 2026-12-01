input = ARGV[0].lines.map{_1.chomp}

least_common = input.tally.sort_by{|item, count| count}.first(3)
result = least_common.reduce(1) { |value, r| value * r[0].to_i }

puts result
