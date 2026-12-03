require "io/console"
require "set"

# AI DISCLOSURE: Claude wrote this based on my pt2 approach

# Terminal visualization of pt_2.rb. Same approach: take tree A, remove it,
# pair it with every remaining tree B, turn the A-B rise/run 90° to step
# clockwise to C and D, and count the square if C and D are trees.
#
#   ./aoc day3 pt2_viz
#   DELAY=0.02 ./aoc day3 pt2_viz    # slower; DELAY=0 for as fast as possible
#   BOXES=12 ./aoc day3 pt2_viz      # candidate squares drawn per tree A
#
# A is pink. Each candidate square is drawn with its A-B side (the rise/run)
# in blue and the other three sides, stepped clockwise, in cyan. C and D are
# white if a remaining tree is there, red if not. Squares found flash yellow
# and their corners stay amber. Trees already used as A are removed from the
# set, so they turn dark.
#
# There are ~1.4 million A-B pairs, so only BOXES evenly spaced pairs per A
# are drawn, plus every pair that makes a square.
#
# Each grid cell is half a character tall (drawn with "▀"), so two map rows
# share one terminal line. If the map doesn't fit, the view follows A.

class Viz
  EMPTY   = 236 # ground
  TREE    = 28  # tree still in the set
  REMOVED = 234 # tree already used as A, deleted from the set
  CORNER  = 136 # corner of a square found earlier
  RISE    = 33  # A-B side: the rise/run being turned
  SIDE    = 51  # B-C, C-D, D-A sides of the candidate square
  MISS    = 196 # C or D with no tree
  CURSOR  = 201 # tree A
  EDGE    = 226 # square found
  HIT     = 231 # C or D with a tree

  def initialize(tree_map, delay, boxes)
    @map = tree_map
    @h = tree_map.size
    @w = tree_map[0].size
    @delay = delay
    @boxes = boxes
    @trees_total = tree_map.sum { |row| row.count("#") }
    @trees_done = 0
    @found = Set.new
    @hits = 0
    @base = tree_map.map { |row| row.map { _1 == "#" ? TREE : EMPTY } }
    @layer = {} # the candidate or found square being shown
    @dirty = {}
    @drawn = []
    print "\e[?25l\e[2J" # hide cursor, clear screen
  end

  # After tree A is deleted from the set, before pairing it with every B
  def start_tree(coord_a, remaining)
    @trees_done += 1 if @cur
    @cur = coord_a
    persist(coord_a, REMOVED) unless @base[coord_a[1]][coord_a[0]] == CORNER
    @hits = 0
    @n = 0
    @stride = [remaining / @boxes, 1].max
    @layer = {}
    frame(1)
  end

  # For every B: draws an evenly spaced sample of the candidate squares
  def check(a, b, c, d, tree_coords)
    @n += 1
    return unless @n % @stride == 0

    draw_square(a, b, c, d, SIDE)
    [c, d].each { |p| put(p, tree_coords.include?(p) ? HIT : MISS) }
    frame(1)
  end

  # When C and D are both trees
  def found(a, b, c, d)
    @hits += 1 if @found.add?([a, b, c, d].sort)
    draw_square(a, b, c, d, EDGE)
    [a, b, c, d].each do |p|
      put(p, HIT)
      persist(p, CORNER)
    end
    frame(5)
  end

  def finish
    @trees_done += 1 if @cur
    @cur = nil
    @layer = {}
    render
  ensure
    print "\e[0m\e[?25h\n" # reset colors, show cursor
  end

  private

  def frame(pause)
    render
    sleep(@delay * pause) if @delay > 0
  end

  def draw_square(a, b, c, d, color)
    @layer = {}
    [[b, c], [c, d], [d, a]].each { |p, q| line(p, q).each { put(_1, color) } }
    line(a, b).each { put(_1, RISE) }
  end

  def put(cell, color)
    x, y = cell
    @layer[cell] = color if x.between?(0, @w - 1) && y.between?(0, @h - 1)
  end

  # Grid cells on the straight line from p to q (Bresenham)
  def line(p, q)
    x, y = p
    x1, y1 = q
    dx, dy = (x1 - x).abs, -(y1 - y).abs
    sx, sy = x < x1 ? 1 : -1, y < y1 ? 1 : -1
    err = dx + dy
    cells = []
    loop do
      cells << [x, y]
      break if x == x1 && y == y1
      e2 = 2 * err
      if e2 >= dy
        err += dy
        x += sx
      end
      if e2 <= dx
        err += dx
        y += sy
      end
    end
    cells
  end

  def persist(cell, color)
    @base[cell[1]][cell[0]] = color
    @dirty[cell] = true
  end

  def color_at(x, y)
    return nil if y >= @h
    return CURSOR if [x, y] == @cur
    @layer[[x, y]] || @base[y][x]
  end

  # Redraws only the terminal cells whose colors may have changed
  def render
    cols, lines = terminal_size
    view_w = [@w, cols].min
    view_h = [@h, (lines - 2) * 2].min
    x0 = scroll(@x0, @cur&.first, view_w, @w)
    y0 = scroll(@y0, @cur&.last, view_h, @h)
    y0 -= y0 % 2 # keep row pairs aligned
    rows = (view_h + 1) / 2

    view = [cols, lines, x0, y0]
    out = +""
    if view != @view
      @view, @x0, @y0 = view, x0, y0
      out << "\e[2J"
      cells = (0...rows).flat_map { |r| (0...view_w).map { |c| [r, c] } }
    else
      layer = @layer.keys + [@cur, @last_cur].compact
      changed = @dirty.keys + @drawn + layer
      cells = changed.filter_map do |x, y|
        r, c = (y - y0) / 2, x - x0
        [r, c] if y >= y0 && r < rows && c >= 0 && c < view_w
      end.uniq.sort
      @drawn = layer
    end
    @dirty.clear
    @last_cur = @cur

    pos = last = nil
    cells.each do |r, c|
      x, y = x0 + c, y0 + r * 2
      pair = [color_at(x, y), color_at(x, y + 1)]
      out << "\e[#{r + 1};#{c + 1}H" unless pos == [r, c]
      if pair != last
        top, bottom = pair
        out << "\e[38;5;#{top}m" << (bottom ? "\e[48;5;#{bottom}m" : "\e[49m")
        last = pair
      end
      out << "▀"
      pos = [r, c + 1]
    end
    out << "\e[0m\e[#{rows + 1};1H" << status << "\e[K"
    $stdout.write(out)
    $stdout.flush
  end

  def status
    where = @cur ? "A=(%3d,%3d)" % @cur : "done       "
    gained = @hits > 0 ? "\e[38;5;#{EDGE}m+#{@hits}\e[0m" : "  "
    "\e[1m squares: %-5d\e[0m  trees %4d/%-4d  %s  %s" % [@found.size, @trees_done, @trees_total, where, gained]
  end

  # Window start along one axis; only moves when A nears an edge
  def scroll(start, pos, size, total)
    return 0 if size >= total
    return start || 0 if pos.nil?
    margin = size / 4
    if start.nil? || pos < start + margin || pos >= start + size - margin
      start = (pos - size / 2).clamp(0, total - size)
    end
    start
  end

  def terminal_size
    lines, cols = IO.console&.winsize || [50, 160]
    [cols, lines]
  end
end

# ---- pt_2.rb, reporting to viz ----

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

def get_squares_from(tree_coords, viz)
  squares = Set.new
  tree_coords.each_with_index do |coordA, i|
    tree_coords.delete(coordA)
    viz.start_tree(coordA, tree_coords.size)
    tree_coords.each do |coordB|
      # Step around the potential square one corner at a time, clockwise
      dx, dy = [coordA[0]-coordB[0], coordA[1]-coordB[1]]
      coordC = [coordB[0] + dy, coordB[1] - dx]
      coordD = [coordC[0] + dx, coordC[1] + dy]
      viz.check(coordA, coordB, coordC, coordD, tree_coords)
      if tree_coords.include?(coordC) && tree_coords.include?(coordD)
        squares << [coordA, coordB, coordC, coordD].sort
        viz.found(coordA, coordB, coordC, coordD)
      end
    end
  end
  squares
end

viz = Viz.new(input, Float(ENV.fetch("DELAY", "0.003")), Integer(ENV.fetch("BOXES", "6")))
begin
  tree_coords = build_tree_coords(input)
  squares_count = get_squares_from(tree_coords, viz).count
ensure
  viz.finish
end

squares_count
