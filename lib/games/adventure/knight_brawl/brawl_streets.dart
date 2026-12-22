/// One screen of street: what stands in the two lanes and who turns up.
class Block {
  const Block(this.back, this.front, [this.waves = const []]);

  /// Nine cells per lane, 20 pixels each: `c` crate with a snack or coins,
  /// `f` crate with a meal, `w` crate with a weapon, `P` crate with a recipe
  /// page (the secret), `h` a trap of the area.
  final String back;
  final String front;

  /// Groups of the area's creatures `1`-`4`. The way on opens when all are
  /// beaten.
  final List<String> waves;
}

abstract final class BrawlStreets {
  static const Map<String, Block> all = {
    // --- a walk between fights -------------------------------------------------
    'a': Block('..c......', '......c..'),
    'b': Block('....f....', '.c.......'),
    'c': Block('...h.....', '......h..'),
    'd': Block('.w.......', '.....c...'),
    // --- fights --------------------------------------------------------------------
    'g': Block('.........', '.........', ['11', '11']),
    'h': Block('.c.......', '.........', ['12', '11']),
    'i': Block('.........', '.......c.', ['111', '2']),
    'j': Block('.w.......', '.........', ['12', '12', '1']),
    'k': Block('.........', '.........', ['3', '11', '2']),
    'l': Block('.......c.', '.........', ['13', '12']),
    'm': Block('.........', '.f.......', ['112', '31', '1']),
    'n': Block('....h....', '.........', ['22', '13']),
    'o': Block('.........', '....h....', ['311', '22']),
    'p': Block('.c.....w.', '.........', ['123', '113']),
    'q': Block('.........', '.........', ['4', '11']),
    'r': Block('.........', '.c.......', ['14', '22']),
    's': Block('.......f.', '.........', ['41', '32', '1']),
    't': Block('.h.....h.', '.........', ['33', '41']),
    'u': Block('.........', '.w.......', ['44', '123']),
    'v': Block('.........', '....f....', ['234', '113', '2']),
    // --- with a page of the recipe -----------------------------------------------------
    'A': Block('.......P.', '..c......'),
    'B': Block('.........', '.P.......', ['12', '12']),
    'C': Block('P...h....', '......h..'),
    'D': Block('.......P.', '.........', ['31', '22']),
    'E': Block('..c......', '...P..c..'),
    'F': Block('....P....', '.........', ['41', '13']),
  };

  /// `|` is a checkpoint, `Z` the boss.
  static const List<String> routes = [
    // 1: Market Town
    'gAhjB|biEkjl', 'hEgmA|dkBilj', 'jBnhE|alkAmi', 'kAojD|bmEnlp', 'gdhB|jbZ',
    // 2: Kipper Docks
    'hAknB|dlmEqj', 'lEqoD|bnkAro', 'nDcpA|bqlBsm', 'qCtlF|dorEpk', 'kwdA|qbZ',
    // 3: Whisper Wood
    'lBroA|bsnDqp', 'oEtkF|dqpArm', 'rCqnD|buoBtl', 'sDcuA|bprEvq', 'ndrB|sbZ',
    // 4: Frostbite Pass
    'qArpD|btoEus', 'tFcsB|dvrAqu', 'uDorC|bstFvp', 'rEvtA|bcuDsq', 'qdtF|ubZ',
    // 5: Rondo's Big Top
    'sBuqF|dtrAvp', 'uCvoD|brsEtu', 'tAcvF|bqsBur', 'vDtrE|buvFcs', 'rdsD|vbZ',
    // 6: Castle Vinegar
    'uFsvA|dtuDvr', 'vCtuF|bsvBtu', 'tDuvE|bvrFsu', 'uAvtD|bcvFuvs', 'udvF|tbZ',
  ];

  static List<String> blocksOf(String route) => [
    for (final c in route.split(''))
      if (all.containsKey(c) || c == '|' || c == 'Z') c,
  ];
}
