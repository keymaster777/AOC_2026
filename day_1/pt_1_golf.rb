#$*[0].lines.map{_1.chomp}.tally.sort_by{|i,c| c}.last(3).reduce(1){|v,r| v*r[0].to_i}
#$*[0].lines.tally.sort_by{|i,c| c}.last(3).reduce(1){|v,r| v*r[0].to_i}
#$*[0].lines.tally.sort_by{_2}.last(3).reduce(1){|v,r| v*r[0].to_i}
#$*[0].lines.tally.sort_by{_2}[-3,3].reduce(1){|v,r| v*r[0].to_i}
#$*[0].lines.tally.sort_by{_2}[-3,3].map{_1[0].to_i}.reduce(:*)
#$*[0].lines.tally.sort_by{_2}[-3,3].reduce(1){_1*_2[0].to_i}
#eval $*[0].lines.tally.sort_by{_2}[-3,3].map{_1[0].to_i}*?*
#eval $*[0].lines.tally.max_by(3){_2}.map{_1[0].to_i}*?*
eval $*[0].split.tally.max_by(3){_2}.map{_1[0]}*?*

# I think 50 chars is as small as I can get it