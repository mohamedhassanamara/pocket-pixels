/// A made-up team. [attack] and [defence] run from 1 to 5.
class Team {
  const Team(this.name, this.code, this.kit, this.trim, this.attack, this.defence);

  final String name;
  final String code;

  /// Palette indices of the shirt and its second colour.
  final int kit;
  final int trim;
  final int attack;
  final int defence;
}

/// Sixteen fictional teams. Their index is also the index of their crest.
const List<Team> kTeams = [
  Team('Red Foxes', 'FOX', 5, 4, 4, 3),
  Team('Tin Owls', 'OWL', 3, 0, 2, 5),
  Team('Dock Crabs', 'CRB', 6, 0, 3, 3),
  Team('Moss Town', 'MOS', 9, 7, 2, 4),
  Team('Loud Bees', 'BEE', 7, 0, 5, 1),
  Team('Sky Kites', 'KIT', 11, 4, 4, 2),
  Team('Calm Moles', 'MOL', 15, 14, 1, 5),
  Team('Salt Marsh', 'SLT', 4, 11, 3, 2),
  Team('Ember Rooks', 'ROK', 0, 6, 5, 3),
  Team('Pine Rovers', 'PIN', 8, 0, 3, 4),
  Team('Cloud Hops', 'HOP', 12, 4, 2, 3),
  Team('Brickfield', 'BRK', 5, 0, 1, 4),
  Team('Moon Otters', 'OTR', 10, 0, 4, 4),
  Team('Old Lamps', 'LMP', 14, 5, 3, 1),
  Team('Sunny Goats', 'GOT', 7, 9, 2, 2),
  Team('River Yaks', 'YAK', 13, 2, 5, 2),
];
