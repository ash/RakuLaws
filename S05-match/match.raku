# Laws behind roast/S05-match/basics.t, blocks.t, capturing-contexts.t, non-capturing.t, positions.t and arrayhash.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @words = words-domain(:n(60));
my @ab = (^120).map({ (^rnd(9)).map({ <a b c>[rnd(3)] }).join }).eager;
my @texts = strings(:n(80));

# Coercion.
law 'a Match becomes a Str where one is asked for', @words, -> $w {
    my $m = $w ~~ / . /;
    my Str(Match) $s = $m;
    ('type' => $s.WHAT === Str, 'text' => same-str($s, $w.substr(0, 1)), '.Str' => same($m.Str, $s)) };

# Where $/ is seen.
law 'the result of ~~ is $/', @texts, -> $s {
    my $m = $s ~~ / \w+ /;
    $m ?? $m === $/ !! !$/ };
law 'a match in a condition sets $/ for the block and for what follows', @ab, -> $s {
    my $inside = 'none';
    if $s ~~ / b . / { $inside = ~$/ }
    my $after = $/ ?? ~$/ !! 'none';
    my $at = $s.index('b');
    my $want = $at.defined && $at + 1 < $s.chars ?? $s.substr($at, 2) !! 'none';
    ('inside' => same-str($inside, $want), 'after' => same-str($after, $want)) };
law 'a bare pattern in a condition is matched against $_', @ab, -> $s {
    my $found = do given $s { if / bc / { ~$/ } else { 'none' } };
    ('if' => same-str($found, $s.contains('bc') ?? 'bc' !! 'none'),
     '?' => alike(do given $s { ?/ bc / }, $s.contains('bc')), 'so' => alike(do given $s { so / bc / }, $s.contains('bc')),
     '!' => alike(do given $s { !/ bc / }, !$s.contains('bc')), 'not' => alike(do given $s { not / bc / }, !$s.contains('bc'))) };
law 'a while loop on a match ends when nothing is left to find', @ab, -> $s {
    my $rest = $s; my $n = 0;
    while $rest ~~ / b / { $n++; $rest = $/.prematch ~ $/.postmatch }
    ('times' => equal($n, $s.comb('b').elems), 'left' => same-str($rest, $s.subst('b', '', :g))) };
law 'an operator made of matches: ~~ in grep is .contains', lists-of(@ab, :n(60)), -> @l {
    alike(@l.grep(/ bc /).List, @l.grep(*.contains('bc')).List) };

# Positions.
law 'a literal is found where .index finds it', pairs-of(@ab, @ab.map(*.substr(0, 2))), -> $s, $t {
    my $m = $s ~~ / $t /;
    my $at = $s.index($t);
    $at.defined ?? ($m && equal($m.from, $at) && equal($m.to, $at + $t.chars)) !! !$m };
law 'a subrule has its own place in the string', @ab, -> $s {
    my regex bs { b+ }
    my $m = $s ~~ / ^ .*? <bs> /;
    !$m || ('from' => equal($m<bs>.from, $s.index('b')), 'to' => equal($m<bs>.to, $m.to), 'whole' => equal($m.from, 0)) };
law 'a list of matches starts at the first and ends at the last', @ab, -> $s {
    my $m = $s ~~ m:g/ b /;
    !$m || ('from' => equal($/.from, $s.index('b')), 'to' => equal($/.to, $s.rindex('b') + 1)) };
law 'a block in a pattern sees how far the match has come', (0 .. 8).list, -> $n {
    my @at;
    'a' x $n ~ 'b' ~~ / ^ { @at.push: $/.to } [ a { @at.push: $/.to } ]* b { @at.push: $/.to } /;
    alike(@at.List, (|(0 .. $n), $n + 1)) };

# Failure.
law 'a failed match is false, undefined and empty', @words, -> $w {
    my $m = $w.match(/ \d /);
    ('false' => $m.Bool === False, 'undefined' => !$m.defined) };
law 'a backreference to a capture that is not there does not match', @words, -> $w { !($w ~~ / (.) $1 /) };

# <( and )> .
law '<( and )> say what part is the match', triples-of(@words, @words, @words, :n(150)), -> $a, $b, $c {
    my $s = "$a-$b-$c";
    my $m = $s ~~ / ^ <-[-]>+ '-' <( <-[-]>+ )> '-' .+ $ /;
    ('text' => same-str(~$m, $b), 'from' => equal($m.from, $a.chars + 1), 'prematch' => same-str($m.prematch, "$a-"), 'postmatch' => same-str($m.postmatch, "-$c"),
     'only <(' => same-str(~($s ~~ / ^ <-[-]>+ <( .+ /), "-$b-$c"), 'only )>' => same-str(~($s ~~ / ^ <-[-]>+ )> .+ /), $a)) };
law '<( )> inside a token narrows what it captures, not what it consumes', pairs-of(@words, @words, :n(100)), -> $a, $b {
    my token quoted { '<' <( <-[>]>* )> '>' }
    my $m = "<$a><$b>" ~~ / ^ <quoted> <quoted> $ /;
    ('matched' => so $m, 'texts' => $m && alike($m<quoted>.map(~*).List, ($a, $b)), 'all' => $m && same-str(~$m, "<$a><$b>")) };
law '<( )> in .comb and .subst', @ab, -> $s {
    ('comb' => alike($s.comb(/ a <( . )> /).List, $s.match(/ a (.) /, :g).map(~*[0]).List),
     'subst' => same-str($s.subst(/ a <( b )> /, 'X', :g), $s.subst('ab', 'aX', :g))) };

# A list or a hash on the left.
law 'a list matches when one of its elements does', lists-of(@ab, :n(100)), -> @l {
    ('contains' => alike(so(@l ~~ / bc /), so @l.first(*.contains('bc'), :k).defined),
     'starts' => alike(so(@l ~~ / ^ b /), so @l.first(*.starts-with('b'), :k).defined)) };
law 'a hash matches when one of its keys does', lists-of(@ab, :n(100)), -> @l {
    my %h = @l.map(* => 1);
    ('contains' => alike(so(%h ~~ / bc /), so @l.first(*.contains('bc'), :k).defined),
     'ends' => alike(so(%h ~~ / b $ /), so @l.first(*.ends-with('b'), :k).defined)) };

done-laws;
