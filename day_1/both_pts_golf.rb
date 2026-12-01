[-1,1].map{|m|eval $*[0].split.tally.max_by(3){m*_2}.map{_1[0]}*?*}
