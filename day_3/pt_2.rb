# Idea 1: Maybe make a map of pairs connecting every tree coordinate 
# so we effectively have a an array of lines, then iterate over every
# pair and use the length of the line to see if trees exist at coordinates
# that are 90 degrees and n distance away from both original points. Maybe 
# add heuristic filtering if possible.

# Note: Im realizing as I am beginning to implement this that since this
# is a basic grid I can just the rise/run from point a to b and then invert
# the signs and swap them to walk around a square. I may need to purge duplicates 
# at the end

# Note: Ill probably just store as a set to remove need to deduplicate
input = ARGV[0].lines.map{_1.chomp}.map(&:chars)

def build_tree_coords(tree_map)
  coords = Set.new
  map_size = tree_map.size
  for y in 0...map_size do
    for x in 0...map_size do
      if tree_map[y][x] == "#"
        coords << [x,y]
      end
    end 
  end
  return coords
end

def get_squares_from(tree_coords)
  squares = Set.new
  tree_coords.each_with_index do |coordA, i|
    tree_coords.delete(coordA)
    tree_coords.each do |coordB|
      # Step around the potential square one corner at a time, clockwise

      # Since we clear coords left to right/top to bottom, we can speed this up by 
      # quitting early if coordB.x is less than coordA.x because that 
      # would lead to searching for a coord above the region
      # of coords we already cleared.

      unless coordA[0] >= coordB[0] 
        dx, dy = [coordA[0]-coordB[0], coordA[1]-coordB[1]]
        coordC = [coordB[0] + dy, coordB[1] - dx]
        coordD = [coordC[0] + dx, coordC[1] + dy]
        if tree_coords.include?(coordC) && tree_coords.include?(coordD)
          squares << [coordA, coordB, coordC, coordD].sort
        end
      end
    end 
  end
  squares
end

tree_coords = build_tree_coords(input)
squares_count = get_squares_from(tree_coords).count

squares_count