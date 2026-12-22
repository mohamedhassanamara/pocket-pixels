/// The thirty tracks, five per cup. The first line of a track is its pieces,
/// driven one after another: `S` straight, `L` `R` tight bends, `l` `r` wide
/// bends. A track must close: it ends where it starts, without crossing itself.
///
/// The second line has one glyph per piece for what lies on it: `b` `l` `r`
/// boost pad in the middle or to a side, `?` a row of boxes, `o` `p` `q` puddle,
/// `{` `}` a postcard on the grass to the left or right.
const List<(String, String)> kRallyTracks = [
  // Meadow Cup
  (
    'SSSSlRRSSRSlSRSSSSSRRSSSlLSSSSRRSS', //
    '..}....?......{br.?....l}p...?....',
  ),
  (
    'SSSSRSSSSSRSlRRSSSSRRlLSSlSSSSRRSS', //
    '....p..?.}......r.?...{br...}?....',
  ),
  (
    'SSSSSSRSSRRllLSRRSSSSSSRRSSlLSSSRRSS', //
    '..r....?....{....}.?..b..b.....?}p..',
  ),
  (
    'SSSSSSRRSSSSSLLSSSSRRlSRRSlSRlRRSS', //
    '..l{{r..?.......o.?.....{l.?......',
  ),
  (
    'SSSRSSSLRRSRSSSLlSRRSlRSSSRSSSRRSlLS', //
    '......?....{..q.....?...l..r.l..?...',
  ),
  // Harbour Cup
  (
    'SSSSSRSSSRRSlLSSlSRRSSLRRSSSSlSSRRSS', //
    '..b..o.?...b.{.}{.p.?.......l..?....',
  ),
  (
    'SSSSRSSRRSLllSRRSSSRSSSLlSSRRSSSSRSS', //
    '...b}.?....p.{..rr..?....o.}...?....',
  ),
  (
    'SSSSRRSlLSSRSSSRRSllRRlRRSSLlSRRSS', //
    '..{...?.p.l.b{.q.?.......}b..?....',
  ),
  (
    'SSSSRRSSLLSSRRSlSSLRRSSSRRlSSSlSRRSS', //
    '..p....?..l{..l..}p..?.l..{....?....',
  ),
  (
    'SSRSSlLSSSRRSSSSRSSLRSSSRRSlSlLRRLRRSS', //
    '........?......l..l..?...{b.?.....op..',
  ),
  // Canyon Cup
  (
    'SSSSRRSlSSlSRRSSSRSSLRRLSLlSSRRSSSSRSS', //
    '..q...q.?......bb..?.o{{...r...b.?}...',
  ),
  (
    'SSSRSSSSRRLlLSSRRSSSSSRRlSRSlLSSSSRRSS', //
    '..l..q.?.......{.b.{?...p.q.{.rl.?....',
  ),
  (
    'SSSSSSRRSSSLLRRLlSSRRSSSSRLSSRRSllSSRRSS', //
    '.....r..?.p.q..}..l..?}.l.....{r...?.p..',
  ),
  (
    'SSRRSSSLLSSSRRSLlRRSSRSllSRRSSLRRSlRSS', //
    '..o...l..?.r...o..}.?.o}.r.}l....?....',
  ),
  (
    'SSSSSRRSlLSRSSSRRSSLlRRlSRRSSlLSSSRRSS', //
    '..{bl..?..o.rb....?..o........o..?....',
  ),
  // Frost Cup
  (
    'SSSSSRSSSSSRRSSSlLSSLRRLRSSSRRSlSlSSRRSS', //
    '....b...?.l.}b...}.?.p..p..r}....p.?.q..',
  ),
  (
    'SSSSRSSRRSLLSSSRSSlSRRSSSRSSllLSRRSLRRSS', //
    '...r.b{..?....l.r{....?.pq{q.o....?.....',
  ),
  (
    'SSSRRLlLSRRSSSSRRSLSLRSSSSRRSSllSLRRSRSS', //
    '....o...?.}rbll.....p.?.....p.q{...{?...',
  ),
  (
    'SSSRRSSLlSRSSSSRRSSSLLRRLSlSRRSSSRSlLSRRSS', //
    '..q...b..?.po....r.l.....?...{{.b{...?.p..',
  ),
  (
    'SSSSSRRSlSlRRSSRlSLLRRSRSSRSLRRLLSLSSSRRSS', //
    '..q.l..o.?}...b..l....?..l.p........?.p...',
  ),
  // Neon Cup
  (
    'SSSSSRRSSlSLSRLSRRlRRSlRSSSLLSSSRRSSSLRRSS', //
    '..p..}p.?......l...o.?..rrl{..{.p.b.?..q..',
  ),
  (
    'SSSRRLlRSSRRlLSSSRRSSlLRRSSRRLSlLSSSRRSS', //
    '..r..p}.?...{.l{q...?.o..bb.p.p..r.?....',
  ),
  (
    'SSSSRSSSRlLRRLRRSSSLLSRRSSRSSlLSSSlRRSSRSS', //
    '...b.o.?.q...p..rr...?..b.{l.}.q.q.{.?....',
  ),
  (
    'SSSSSRRSSLLSSRSSRRlLSSSRRSSLRRLllSRRSSSRSS', //
    '...r....?..r.}l..pp.l.?..q.{}o...q..?.l...',
  ),
  (
    'SSSSSRSSSSSRRSSSllLRRLLRRSRSlLRRSRSSLLSSRRSS', //
    '...b.{b..?..p......o.o.q.?.b......lr..?.q...',
  ),
  // Cloud Cup
  (
    'SSRRSSlLSSRRllSRRSSSRSSSLLSSSRRSSLRRLRLSSRSS', //
    '...}.r.p.?..q.r..{lb.r.?.p..p....o..{q.?....',
  ),
  (
    'SSSRRSSLSSlLSSRRSSSSSRRSLSLLRRSRlRRlSlRRSS', //
    '.....bb.?}..l...{o.l...?.q.oo.l{....?.pp..',
  ),
  (
    'SSSSRRSlLSSRRLlRRSSLRRLSSRRSSlLSRSlLRRSRSS', //
    '..bl..l..?.{p}q.qp..pp.?....l.{..l....?...',
  ),
  (
    'SSSRRSlLSLRRSSRRLlLSSSRRSSSSRSSLSSRRSlLSRRSS', //
    '...pop..?...l.q.....r.q.?..b..l{b{..{o.?....',
  ),
  (
    'SSSSRSLRSRRLSRRLLSLSSLRSSRRllRRSSSSRRlLSlSRRSS', //
    '...r.b..?.p..oq....b.q..?...p{.rb.q....?......',
  ),
];
