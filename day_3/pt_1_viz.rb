require "io/console"

# AI DISCLOSURE: Claude wrote this based on my pt1 approach

# Terminal visualization of pt_1.rb. Same scan, same square check; the only
# change is that the solution reports what it does to a Viz object.
#
#   ./aoc day3 pt1_viz
#   DELAY=0.02 ./aoc day3 pt1_viz    # slower; DELAY=0 for as fast as possible
#   BOXES=10 ./aoc day3 pt1_viz      # theoretical boxes drawn per tree
#
# For each tree, the view draws the diagonal and the largest box it allows
# (max_square_size), then sweeps theoretical boxes of growing size inside it,
# marking the three corners checked. Every square found is drawn too.
#
# Each grid cell is half a character tall (drawn with "▀"), so two map rows
# share one terminal line. If the map doesn't fit, the view follows the scan.

class Viz
  EMPTY  = 236 # ground
  TREE   = 28  # tree not scanned yet
  DONE   = 22  # tree already scanned
  CORNER = 136 # tree that is a corner of a square found earlier
  BOUND  = 208 # outline of the largest box the diagonal allows (orange)
  DIAG   = 33  # the diagonal itself
  BOX    = 51  # theoretical box being checked
  MISS   = 196 # checked corner that is not a tree
  CURSOR = 201 # tree being scanned
  EDGE   = 226 # outline of a square found from the current tree
  HIT    = 231 # corner that is a tree

  def initialize(tree_map, delay, boxes)
    @map = tree_map
    @h = tree_map.size
    @w = tree_map[0].size
    @delay = delay
    @boxes = boxes
    @trees_total = tree_map.sum { |row| row.count("#") }
    @trees_done = 0
    @found = 0
    @hits = 0
    # Colors that last: the map, scanned trees, corners of found squares
    @base = tree_map.map { |row| row.map { _1 == "#" ? TREE : EMPTY } }
    @tree_layer = {} # current tree: cursor, diagonal, bound, squares found
    @box_layer = {}  # the theoretical box being drawn right now
    @dirty = {}
    @drawn = []      # layer cells drawn last frame, to erase next frame
    print "\e[?25l\e[2J" # hide cursor, clear screen
  end

  # Before count_squares_from runs for the tree at (x, y)
  def start_tree(x, y)
    @cur = [x, y]
    @hits = 0
    @samples = []
    @tree_layer = {}
    @box_layer = {}
  end

  # Once count_squares_from knows how far down the diagonal it can go
  def diagonal(x, y, max_square_size)
    return if max_square_size < 1

    outline(x, y, max_square_size).each { @tree_layer[_1] = BOUND }
    (1..max_square_size).each { |d| @tree_layer[[x + d, y + d]] = DIAG }
    # Box sizes to draw: evenly spread, always ending at the largest
    @samples = (1..@boxes).map { |n| (max_square_size * n.fdiv(@boxes)).ceil }.uniq
    frame(1)
  end

  # For every size i that count_squares_from checks
  def check(x, y, i, is_square)
    if is_square
      @hits += 1
      @found += 1
      @box_layer = {}
      outline(x, y, i).each { @tree_layer[_1] = EDGE }
      corners(x, y, i).each do |c|
        @tree_layer[c] = HIT
        persist(c, CORNER)
      end
      frame(8)
    elsif @samples.include?(i)
      @box_layer = {}
      outline(x, y, i).each { @box_layer[_1] = BOX }
      corners(x, y, i).drop(1).each do |cx, cy| # the three corners checked
        @box_layer[[cx, cy]] = @map[cy][cx] == "#" ? HIT : MISS
      end
      frame(1)
    end
  end

  # After count_squares_from returns for the current tree
  def end_tree
    @trees_done += 1
    persist(@cur, DONE) if @base[@cur[1]][@cur[0]] == TREE
  end

  def finish
    @cur = nil
    @tree_layer = {}
    @box_layer = {}
    render
  ensure
    print "\e[0m\e[?25h\n" # reset colors, show cursor
  end

  private

  def frame(pause)
    render
    sleep(@delay * pause) if @delay > 0
  end

  def outline(x, y, i)
    (0..i).flat_map { |d| [[x + d, y], [x + d, y + i], [x, y + d], [x + i, y + d]] }
  end

  def corners(x, y, i)
    [[x, y], [x + i, y], [x, y + i], [x + i, y + i]]
  end

  def persist(cell, color)
    @base[cell[1]][cell[0]] = color
    @dirty[cell] = true
  end

  def color_at(x, y)
    return nil if y >= @h
    return CURSOR if [x, y] == @cur
    @box_layer[[x, y]] || @tree_layer[[x, y]] || @base[y][x]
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
      layer = @box_layer.keys + @tree_layer.keys + [@cur, @last_cur].compact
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
    where = @cur ? "(%3d,%3d)" % @cur : "done     "
    gained = @hits > 0 ? "\e[38;5;#{EDGE}m+#{@hits}\e[0m" : "  "
    "\e[1m squares: %-5d\e[0m  trees %4d/%-4d  %s  %s" % [@found, @trees_done, @trees_total, where, gained]
  end

  # Window start along one axis; only moves when the scan nears an edge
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

# ---- pt_1.rb, reporting to viz ----

input = ARGV[0].lines.map{_1.chomp}.map(&:chars)
map_size = input.size

squares_count = 0

def count_squares_from(tree_map, x, y, viz)
  # largest offset i where y+i and x+i are still inside the grid
  max_square_size = [tree_map.size - 1 - y, tree_map[0].size - 1 - x].min
  viz.diagonal(x, y, max_square_size)
  count = 0
  for i in 1..max_square_size # empty range when max_square_size is 0
     is_square =[
        tree_map[y+i][x], # bottom left
        tree_map[y][x+i], # top right
        tree_map[y+i][x+i], # bottom right
     ].all?("#")
     viz.check(x, y, i, is_square)
     if is_square
      count +=1
     end
  end
  count
end

viz = Viz.new(input, Float(ENV.fetch("DELAY", "0.003")), Integer(ENV.fetch("BOXES", "6")))
begin
  for y in 0...map_size do
    for x in 0...input[y].size do
      if input[y][x] == "#"
        viz.start_tree(x, y)
        squares_count += count_squares_from(input, x, y, viz)
        viz.end_tree
      end
    end
  end
ensure
  viz.finish
end

squares_count
