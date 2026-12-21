/// 30 original hand-made Rune Gate levels, checked by `RuneSolver` in tests.
///
/// Map legend:
/// `#` wall, space floor, `@` hero, `G` gate (opens when every crystal is lit),
/// `o` boulder, `z` / `s` sliding mirrors with a fixed slant (like `/` and `\`),
/// `/` `\` mirrors on a pedestal that turn when bumped,
/// `^` `>` `v` `<` lamps, `*` crystals,
/// `a` `b` `c` plates, `1` `2` `3` levers for the same three groups,
/// `A` `B` `C` doors that open, `D` `E` `F` doors that close when their group
/// is switched on. A plate and a lever of one group cancel each other out.
library;

class RuneLevelData {
  const RuneLevelData(this.name, this.map, {required this.moves});

  /// Shown above the board, at most 22 characters.
  final String name;
  final String map;

  /// Fewest moves, found by the solver.
  final int moves;
}

const List<RuneLevelData> runeLevels = [
  // 1
  RuneLevelData('HOLD THE DOOR', '''
########
#@   # #
# o a# #
#    A G
########
''', moves: 8),
  // 2
  RuneLevelData('ONE EACH', '''
##########
#@   #   #
# o  Ao  #
#  a ##  #
#    ##  #
#######b #
########B#
########G#
''', moves: 17),
  // 3
  RuneLevelData('AROUND THE CORNER', '''
#########
#   #   #
# o A   #
#   ### G
#  ######
#@    a##
#########
''', moves: 27),
  // 4
  RuneLevelData('THERE AND BACK', '''
#########
#@  A   #
#   #   #
#1###   #
G   #  2#
#   B   #
#########
''', moves: 20),
  // 5
  RuneLevelData('ONE OPENS, ONE SHUTS', '''
##########
#@   D   #
#    #   #
#1####  1#
#    A   #
#    #####
####G#####
''', moves: 15),
  // 6
  RuneLevelData('SPECIAL DELIVERY', '''
###########
#@    #   #
#  o  D  b#
#     #   #
#1###A#####
#####  B  G
###########
''', moves: 28),
  // 7
  RuneLevelData('BUMP THE MIRROR', '''
#########
#>   /  #
#@      #
#       #
#    *  G
#########
''', moves: 10),
  // 8
  RuneLevelData('ZIGZAG', r'''
###########
#@  #     #
# >   /   #
#   #     #
### \ \ ###
#     #   #
#   *     #
#####G#####
''', moves: 13),
  // 9
  RuneLevelData('LET THERE BE DOOR', '''
###########
#@    #   #
#     #   #
#>    A / #
#     #   #
#  1  #   #
########* #
#########G#
''', moves: 18),
  // 10
  RuneLevelData('NO PARKING', '''
#########
#@  #   #
#       #
#> o o *#
#   #   #
#  ##   #
#####G###
''', moves: 13),
  // 11
  RuneLevelData('THE LONG CORRIDOR', '''
##########
#@  #  a #
#  o   # #
#   #    #
###### ###
#>  A  / #
######G ##
#######*##
''', moves: 17),
  // 12
  RuneLevelData('SLIDE INTO THE LIGHT', '''
##########
#@  #    #
# s      #
#        G
#>       #
##### ####
#####*####
''', moves: 14),
  // 13
  RuneLevelData('LEFT TURN ONLY', '''
###########
#@   #    #
#  s    z #
#   #     #
#>        #
#    #    #
#*        #
#####G#####
''', moves: 24),
  // 14
  RuneLevelData('WHO HOLDS THE DOOR?', '''
##########
#@    a  #
#   s    #
#   o    #
#        #
#>     #A#
### ####G#
###*######
''', moves: 24),
  // 15
  RuneLevelData('THE DOORMAT', '''
#########
#@   #1##
#       #
### ### #
#>  D   *
### #####
#   aG###
#########
''', moves: 16),
  // 16
  RuneLevelData('FOOT IN THE DOOR', '''
###########
#@  ##    #
# oa A    #
#   ##  b #
###### ####
######  B G
###########
''', moves: 19),
  // 17
  RuneLevelData('DOORSTOP', '''
###########
#@   #   ##
#  o D   AG
#1   #   ##
###########
''', moves: 19),
  // 18
  RuneLevelData('BUSY CROSSING', '''
###########
#@    v   #
#         #
#>  o /  o*
#     o   #
#  #   #  #
######*#G##
''', moves: 19),
  // 19
  RuneLevelData('RING OF MIRRORS', r'''
###########
#@   #    #
#>      / #
#  ##     #
# \ A  *  #
#  ##  1  #
# /     \ #
#    #    #
####G######
''', moves: 27),
  // 20
  RuneLevelData('TWO DELIVERIES', r'''
###########
#@    #   #
# o   A b #
#  ao #   #
#     #   #
########B##
#   \  <  #
#  #      G
####*######
''', moves: 32),
  // 21
  RuneLevelData('MIND THE GAP', '''
###########
#@ ##  1  #
# oaA     #
#  ##     #
######D####
#>     s  #
#        AG
###*#######
''', moves: 33),
  // 22
  RuneLevelData('BOULDER, COME BACK', '''
########1##
#@    #   #
#  o  D   #
#     #  2#
##A########
#   #  v  #
#  s B    *
#   #     #
########G##
''', moves: 36),
  // 23
  RuneLevelData('SWAP SIDES', '''
###########
#@   #    #
#  z   s  #
#      #  #
#>       <#
# #o #  # #
#    #    G
###*###*###
''', moves: 40),
  // 24
  RuneLevelData('TRADING PLACES', '''
###########
#@   #    #
# s  A  o #
#  a #    G
#    #    #
#>    #####
####*######
''', moves: 41),
  // 25
  RuneLevelData('THREE PLATES', '''
###########
#@      a #
# o ## #  #
#  s   #b #
##   o    #
#c    #   #
### #######
#   A B C G
###########
''', moves: 43),
  // 26
  RuneLevelData('MIRROR IN THE DOORWAY', '''
###########
#@   v   1#
#         #
#      #  #
####*D##A##
#      #  #
#  z   #  G
#      ####
###########
''', moves: 47),
  // 27
  RuneLevelData('FULL HOUSE', '''
###########
#@  #   a #
#  o      #
#  ## o # #
#   s  #  G
# b       #
######## ##
#>  A B  ##
########*##
''', moves: 48),
  // 28
  RuneLevelData('A SHINY PAPERWEIGHT', '''
###########
#@   # b  #
#  s   #  #
#   # o   #
#  o #    #
######    #
#>  B  a  #
####### #A#
#######*#G#
''', moves: 49),
  // 29
  RuneLevelData('EVERYBODY MOVES', '''
###########
#@   #b   #
# s  A o  #
#  a #  o #
#    ##B###
#>    #   #
#### ##   #
#   /    *#
######G####
''', moves: 51),
  // 30
  RuneLevelData('THE GRAND TOUR', '''
###########
#@   #  2 #
# o  D  s #
#  a #    #
##A#### ###
#   #     #
#   E     #
#   #>B   #
## ##### ##
G       / *
###########
''', moves: 55),
];
