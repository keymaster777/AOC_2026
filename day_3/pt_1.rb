input = ARGV[0].lines.map{_1.chomp}.map(&:chars)
map_size = input.size

squares_count = 0

def count_squares_from(tree_map, x, y)
  # largest offset i where y+i and x+i are still inside the grid
  max_square_size = [tree_map.size - 1 - y, tree_map[0].size - 1 - x].min
  count = 0
  for i in 1..max_square_size # empty range when max_square_size is 0
     is_square =[
        tree_map[y+i][x], # bottom left
        tree_map[y][x+i], # top right
        tree_map[y+i][x+i], # bottom right
     ].all?("#")
     if is_square
      count +=1
     end
  end
  count
end

for y in 0...map_size do
  for x in 0...input[y].size do
    if input[y][x] == "#"
      squares_count += count_squares_from(input, x, y)
    end
  end 
end

squares_count