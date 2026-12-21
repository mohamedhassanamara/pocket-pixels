/// 30 original hand-made Crate Push levels, verified by `CrateSolver` in tests.
///
/// Map legend: `#` wall, `.` goal, `o` crate, `O` crate on goal, `@` player,
/// `+` player on goal, space floor. [CrateLevelData.pushes] and
/// [CrateLevelData.moves] are the optimal counts found by the solver.
library;

class CrateLevelData {
  const CrateLevelData(this.map, {required this.pushes, required this.moves});

  final String map;
  final int pushes;
  final int moves;

  List<String> get rows => map.split('\n').where((r) => r.trim().isNotEmpty).toList();
}

const List<CrateLevelData> crateLevels = [
  // 1
  CrateLevelData(
    '''
#######
#@ o .#
#######
''',
    pushes: 2,
    moves: 3,
  ),
  // 2
  CrateLevelData(
    '''
######
#@   #
# o  #
##   #
 #  .#
 #####
''',
    pushes: 4,
    moves: 7,
  ),
  // 3
  CrateLevelData(
    '''
 #####
 #   #
##o# #
#@   #
#  # #
#.   #
######
''',
    pushes: 4,
    moves: 17,
  ),
  // 4
  CrateLevelData(
    '''
#######
#.    #
### # #
#   o #
# #  ##
#@  ##
#####
''',
    pushes: 5,
    moves: 23,
  ),
  // 5
  CrateLevelData(
    '''
########
#   #  #
#  o # #
## #   #
#  .## #
#@     #
########
''',
    pushes: 4,
    moves: 30,
  ),
  // 6
  CrateLevelData(
    '''
########
#   #  #
# o    #
## ##  #
#    # #
#@ #  .#
########
''',
    pushes: 7,
    moves: 26,
  ),
  // 7
  CrateLevelData(
    '''
 ######
 #.   #
##o## #
#  @  #
# ##o #
#    .#
######
''',
    pushes: 3,
    moves: 13,
  ),
  // 8
  CrateLevelData(
    '''
 #######
 #  .  #
## #o# #
#  o  .#
# #  ###
#@  ##
#####
''',
    pushes: 4,
    moves: 8,
  ),
  // 9
  CrateLevelData(
    '''
#########
#   #   #
# o @ o #
## ### ##
 #.   .#
 #######
''',
    pushes: 4,
    moves: 13,
  ),
  // 10
  CrateLevelData(
    '''
#######
#.  # #
# o   #
#  #o #
## @  #
 #   .#
 ######
''',
    pushes: 5,
    moves: 14,
  ),
  // 11
  CrateLevelData(
    '''
########
#@  #  #
# o    #
# #o## #
#  ..  #
########
''',
    pushes: 5,
    moves: 22,
  ),
  // 12
  CrateLevelData(
    '''
#######
#@    #
# oo  #
# #   #
#  ..##
######
''',
    pushes: 6,
    moves: 15,
  ),
  // 13
  CrateLevelData(
    '''
########
#.    .#
# #oo# #
#   @  #
########
''',
    pushes: 6,
    moves: 20,
  ),
  // 14
  CrateLevelData(
    '''
########
#  .   #
# #o## #
# #  o #
#  .#  #
##@    #
 #######
''',
    pushes: 6,
    moves: 36,
  ),
  // 15
  CrateLevelData(
    '''
########
#..    #
## o## #
 #  o  #
 # #  ##
 #@   #
 ######
''',
    pushes: 7,
    moves: 29,
  ),
  // 16
  CrateLevelData(
    '''
#########
#  #    #
# o  ## #
#  #  o #
## ## # #
#.  @  .#
#########
''',
    pushes: 7,
    moves: 36,
  ),
  // 17
  CrateLevelData(
    '''
 #######
 #   . #
## o#o##
#.  @  #
# o##  #
#   . ##
######
''',
    pushes: 7,
    moves: 27,
  ),
  // 18
  CrateLevelData(
    '''
########
#   #  #
# oo . #
#  #.  #
## #o# #
#.   @ #
########
''',
    pushes: 7,
    moves: 27,
  ),
  // 19
  CrateLevelData(
    '''
#######
#.  ..#
# o#  #
#  oo #
## @  #
 #    #
 ######
''',
    pushes: 8,
    moves: 24,
  ),
  // 20
  CrateLevelData(
    '''
#########
#   .   #
# #o#o# #
#. @   .#
# #o# # #
#       #
#########
''',
    pushes: 8,
    moves: 41,
  ),
  // 21
  CrateLevelData(
    '''
  #####
###   #
#.  o #
#.#o  #
#. o ##
#  @ #
######
''',
    pushes: 9,
    moves: 22,
  ),
  // 22
  CrateLevelData(
    '''
########
#@     #
# ooo  #
#  #   #
## ... #
 #######
''',
    pushes: 13,
    moves: 47,
  ),
  // 23
  CrateLevelData(
    '''
#########
#...    #
#  ## # #
#  o oo #
##   @  #
 ########
''',
    pushes: 14,
    moves: 41,
  ),
  // 24
  CrateLevelData(
    '''
########
#  ...@#
# o ## #
#  o   #
## # o #
 #     #
 #######
''',
    pushes: 16,
    moves: 56,
  ),
  // 25
  CrateLevelData(
    '''
 #######
 #. ..##
 # oo  #
## # o #
# .o @ #
#  ##  #
########
''',
    pushes: 10,
    moves: 36,
  ),
  // 26
  CrateLevelData(
    '''
##########
#   ##   #
# o .. o #
#  #  #  #
# o .. o #
#   @#   #
##########
''',
    pushes: 10,
    moves: 38,
  ),
  // 27
  CrateLevelData(
    '''
#########
#  .#.  #
# o o o #
#  ###  #
# o .  .#
#   @   #
#########
''',
    pushes: 11,
    moves: 35,
  ),
  // 28
  CrateLevelData(
    '''
#########
#.  #  .#
# o o o #
## # # ##
#.  o  .#
#   @   #
#########
''',
    pushes: 12,
    moves: 31,
  ),
  // 29
  CrateLevelData(
    '''
 ########
 #  #   #
 # o  o #
## #..# #
#  #..# #
# o  o  #
#  @  ###
#######
''',
    pushes: 12,
    moves: 36,
  ),
  // 30
  CrateLevelData(
    '''
 #######
##  .  #
# o#o#.#
#  @   #
#.#o#  #
#   .o #
########
''',
    pushes: 14,
    moves: 60,
  ),
];
