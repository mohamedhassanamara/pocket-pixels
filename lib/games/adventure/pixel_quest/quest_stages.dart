/// The chunks of every stage, in order. `start` and `bell` are added around
/// them; `point` is a checkpoint.
abstract final class QuestStages {
  static List<String> _s(String chunks) => chunks.split(' ');

  static final List<List<String>> all = [
    // World 1: Clover Fields. Room to try things.
    _s(
      'walk row gap snack star_deck decks bumps point stairs isles star_spring row duo m_burrow point '
      'pyramid gap cagey star_room walk leap',
    ),
    _s(
      'row m_logs decks thorns star_perch gift swarm point isles m_tree crumb twins star_room hill point '
      'bumps lift snack star_spring bridge walk',
    ),
    _s(
      'walk ferry perch hill star_ferry m_burrow point pyramid double m_logs star_blocks gift thorns point '
      'leap decks star_deck stairs swarm m_tree gap',
    ),
    _s(
      'duo bridge lift star_lift gun snack point pillars twins star_crumb m_tree roof leap point crumb highway '
      'star_high spikes m_logs mound isles',
    ),
    _s('walk star_perch gift gap hill ferry twins'),
    // World 2: Glimmer Caves. Low roofs, shafts and drops.
    _s(
      'walk k_roof gap row star_cellar thorns point swarm k_glow isles gift star_deck double point k_shaft '
      'roof star_room mound crumb k_roof',
    ),
    _s(
      'k_glow bumps star_nook lift perch k_roof point spikes star_spikes gift ferry double point hill k_shaft '
      'star_crumb roof guards walk leap',
    ),
    _s(
      'roof pillars k_glow star_isle snack twins point crumb k_shaft star_lift swarm thorns k_roof point gun '
      'star_climb gap cagey bridge k_glow',
    ),
    _s(
      'k_roof hopper star_gap gift spikes k_shaft point double star_roof valley lift k_glow perch point '
      'star_nook pillars guards roof ferry k_roof',
    ),
    _s('k_roof star_cellar gift k_glow lift spikes roof'),
    // World 3: Sunbaked Dunes. Sinking sand and long jumps.
    _s(
      'walk d_sink row star_blocks leap d_ruin point duo d_sinks star_spring gift isles hill point d_ruin '
      'pyramid star_deck d_sink swarm gap',
    ),
    _s(
      'd_sinks gun star_ferry d_ruin snack stairs point pillars d_sink star_high mound double d_sinks point '
      'highway star_isle crumb perch d_ruin leap',
    ),
    _s(
      'd_ruin d_sinks star_climb thorns gift ferry point twins d_sink valley star_gap hopper point d_sinks '
      'bridge star_crumb guards decks d_ruin isles',
    ),
    _s(
      'leap d_sinks pillars star_isle gun gift point d_ruin spikes d_sinks star_lift swarm hopper point crumb '
      'd_sink star_perch highway mound d_ruin',
    ),
    _s('d_sink star_high gift d_ruin d_sinks pillars'),
    // World 4: Frostbell Peaks. Ice underfoot.
    _s(
      'walk f_ice gap f_slip star_deck row point f_ledge swarm f_ice star_room gift leap point bumps f_slip '
      'star_ferry stairs f_ice duo',
    ),
    _s(
      'f_slip lift f_ledge star_spring thorns f_ice point pillars star_spikes gift f_slip mound point hopper '
      'f_ledge star_nook gun crumb f_ice',
    ),
    _s(
      'f_ice twins f_slip star_climb double gift point f_ledge spikes ferry star_isle f_ice perch point f_slip '
      'valley star_crumb highway f_ledge leap',
    ),
    _s(
      'f_ledge pillars f_slip star_gap guards f_ice point hopper gift star_high f_slip double spikes point '
      'star_roof f_ledge gun crumb f_slip isles',
    ),
    _s('f_slip star_isle gift f_ledge gun hopper f_ice'),
    // World 5: Cloudwork Tower. Updrafts and blinking floors.
    _s(
      'walk t_draft row t_blink star_lift swarm point t_vent gap star_spring gift ferry duo point t_blink '
      'isles star_high t_draft perch bridge',
    ),
    _s(
      't_vent t_blink star_ferry pillars gift double point t_draft gun star_climb hopper crumb point t_blink '
      'star_nook highway t_vent spikes leap',
    ),
    _s(
      't_blink guards t_draft star_gap swarm lift point gift t_vent pillars star_crumb t_blink mound point '
      'star_perch hopper t_draft gun ferry t_vent',
    ),
    _s(
      't_draft t_blink spikes star_isle gift gun point t_vent hopper star_spikes twins t_draft point crumb '
      't_blink star_lift guards valley t_vent leap',
    ),
    _s('t_blink star_climb gift t_vent gun t_draft hopper'),
    // World 6: Inkwell Castle. Everything at once.
    _s(
      'walk c_hall gap c_moat star_cellar gift point c_blink guards star_lift valley c_stairs double point '
      'pillars c_hall star_spikes gun c_moat leap',
    ),
    _s(
      'c_moat hopper c_hall star_gap spikes gift point c_stairs crumb star_nook c_blink twins point ferry '
      'c_moat star_climb guards highway c_hall',
    ),
    _s(
      'c_blink gun c_moat star_isle swarm gift point c_hall pillars star_crumb c_stairs valley point hopper '
      'c_blink star_roof spikes lift c_moat double',
    ),
    _s(
      'c_hall c_blink star_ferry guards c_moat gift point hopper c_stairs star_high gun spikes point c_blink '
      'pillars star_gap valley c_hall c_moat leap',
    ),
    _s('c_hall c_moat star_spikes gift c_blink guards c_stairs hopper'),
  ];

  /// The secret seventh world.
  static final List<List<String>> blankPage = [
    _s(
      'z_dots z_thorn z_crumb gun z_guard point z_ferry hopper z_blink z_dots spikes point z_crumb z_guard c_moat z_thorn',
    ),
    _s('z_blink z_ferry valley z_crumb point z_guard z_dots f_slip z_thorn gun point c_blink z_blink hopper z_ferry'),
    _s(
      'z_guard z_crumb t_blink z_ferry point d_sinks z_thorn z_dots c_moat z_guard point z_blink z_crumb pillars gun z_thorn',
    ),
    _s(
      'z_thorn z_blink z_guard c_moat z_crumb point z_ferry z_dots c_blink z_thorn hopper point z_guard z_blink '
      'z_ferry z_crumb d_sinks z_dots',
    ),
  ];
}
