/// 8x8 pictures for Odd One Out. None may look the same after a turn or a
/// mirror flip; the tests check that.
abstract final class OddSprites {
  static const List<String> fish = [
    '........',
    '6...66..',
    '66.6666.',
    '66664066',
    '66767666',
    '66.6666.',
    '6...77..',
    '........',
  ];
  static const List<String> snail = [
    '........',
    '..ccc.e.',
    '.cc4cc.e',
    '.c4ccc.e',
    '.cc44cee',
    '..cccee.',
    'eeeeeee.',
    '........',
  ];
  static const List<String> mug = [
    '...4....',
    '....4...',
    'aaaaa...',
    'a4aaaaa.',
    'a4aaa.a.',
    'aaaaaaa.',
    'aaaaa...',
    '.777....',
  ];
  static const List<String> boat = [
    '...4....',
    '...44...',
    '...444..',
    '...4444.',
    '...f....',
    '5555555.',
    '.55555..',
    'bb.bb.bb',
  ];
  static const List<String> bird = [
    '.bbb....',
    'bb0bb...',
    '7bbbb...',
    '.bbbbb.b',
    '.b44bbbb',
    '.b444bb.',
    '..bbbb..',
    '..6.6...',
  ];
  static const List<String> rocket = [
    '.....444',
    '...55544',
    '..544554',
    '.b54455.',
    'bb5555..',
    'b.555b..',
    '66..bb..',
    '7.6.b...',
  ];
  static const List<String> carrot = [
    '...8.8.8',
    '...88888',
    '...6688.',
    '..667688',
    '..6666..',
    '.6766...',
    '.66.....',
    '6.......',
  ];
  static const List<String> hat = [
    '..c.....',
    '.cc4....',
    '..ccc...',
    '..c4cc..',
    '.ccccc..',
    '.7777c..',
    'cccccccc',
    '........',
  ];
  static const List<String> sprout = [
    '.88.....',
    '.888.88.',
    '..88888.',
    '...888..',
    '...8....',
    '.eeeeee.',
    '.6eeee..',
    '..eeee..',
  ];
  static const List<String> key = [
    '.777....',
    '77.77...',
    '7...7...',
    '77.77...',
    '.777....',
    '..7.....',
    '..777...',
    '..77....',
  ];
  static const List<String> sock = [
    '.dddd...',
    '.4444...',
    '.dddd...',
    '.4444...',
    '.dddd...',
    '.dddddd.',
    '.dddddcc',
    '..ddddc.',
  ];
  static const List<String> cat = [
    'e...e...',
    'eeeee..e',
    'e0e0e..e',
    'eedee..e',
    '.eeeeee.',
    '.e66eee.',
    '.eeeeee.',
    '.e.ee.e.',
  ];

  static const List<List<String>> all = [fish, snail, mug, boat, bird, rocket, carrot, hat, sprout, key, sock, cat];
}
