input = ARGV[0].chars

SEQ = %w[r o y g b v]
REV = %w[r v b g y o]
input.sort_by! { |l| REV.index(l) }

def forward_distance(array, from, to)
  (array.index(to) - array.index(from) - 1) % array.size + 1
end

distance = 0
for i in 0..input.size-1
  distance += forward_distance(SEQ, i>0?input[i-1]:"r", input[i])
end
distance