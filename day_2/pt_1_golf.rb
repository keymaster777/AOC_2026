#S='roygbv'.chars;["r",*$*[0].chars].each_cons(2).sum{(S.index(_2)-S.index(_1)-1)%6+1}
#S='roygbv';["r",*$*[0].chars].each_cons(2).sum{(S.index(_2)-S.index(_1)-1)%6+1}
#i=->c{'roygbv'.index c};["r",*$*[0].chars].each_cons(2).sum{(i[_2]-i[_1]-1)%6+1}
# lambda version is the same length darn
# I think 73 is as small as I can get this
#["r",*$*[0].chars].map{'roygbv'.index _1}.each_cons(2).sum{(_2-_1-1)%6+1}
# Nvm got it to 70 with string literal of "r" and ~ operator to shorten the summing
#(?r+$*[0]).chars.map{'roygbv'.index _1}.each_cons(2).sum{(_2+~_1)%6+1}

# Here at 50 dropping the each_cons and pre-pad with "r", this version
# strictly tracks position beginning with 0 so no need to account for unshifted "r"
# this is also kind of exploiting the scope of p to reuse in sum loops but it saves 
# a lot of space.
p=0;$*[0].chars.sum{(~p+p='roygbv'.index(_1))%6+1}