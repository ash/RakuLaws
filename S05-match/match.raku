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

law 'a match sets $/ in whatever block it stands, also when its result is not used', @words, -> $w { my %seen; my $want = $w.substr(0, 1); my $loop = 1;
    while $loop { $w ~~ / . /; %seen<while> = ~$/; $loop = 0 }
    { $w ~~ / . /; %seen<bare> = ~$/ }
    my $discarded = do { $w ~~ / . /; %seen<do> = ~$/; 1 };
    given $w { if $_ ~~ / . / { %seen<given> = ~$/ } }
    for $w { m/(.)/; %seen<void> = ~$/; %seen<captured> = ~$0; %seen<type> = $/ ~~ Match ?? $want !! '' }
    <while bare do given void captured type>.map({ $_ => same-str(%seen{$_}, $want) }).List };
law '$0 is $/[0] whatever $/ is', ('foobar', 42, ('a', 'b'), [1, 2, 3], Any, Nil, Str), -> $v { my $/ := $v; my $zero = $0; my $one = $1; my $want = quietly $v[0];
    ('$0' => $v.defined ?? $zero eqv $want !! !$zero.defined, '$1' => alike($one.defined, $v ~~ Positional && $v.elems > 1)) };
law '$0 is Any when $/ is', [1], -> $ { my $/ := Any; $0 === Any };
law '$/.list has one item for each group, however often the group repeats', (3 .. 9).list, -> $n { my $s = 'a' x $n; my $items = 0; $s ~~ / (.)+ /; $items++ for $/.list; my $one = $items; $items = 0; $s ~~ / (.)**2 (.) /; $items++ for $/.list; my $two = $items; $s ~~ / (.)* (b)* (.) /; my $three = $/.list.elems;
    ('(.)+' => equal($one, 1), '(.)**2 (.)' => equal($two, 2), '(.)* (b)* (.)' => equal($three, 3)) };
my @ruled = (^60).map({ my @w = (^(1 + rnd(4))).map({ (<rule1 rule2>[rnd(2)], (' foo ', ' bar', 'x', ' ')[rnd(4)]) }); (@w.map(*.join).join, @w.map(*[0]).List, @w.map(*[1]).List) }).eager;
law 'after backtracking a repeated group holds what was kept and no more', (|(('rule1 foo rule2 bar', <rule1 rule2>, (' foo ', ' bar')),), |@ruled), -> $s, $items, $between { my $m = $s ~~ / ^ ( 'rule1' || 'rule2' )* %% (.+?) $ /; ('items' => alike($m[0].map(~*).List, $items), 'between' => alike($m[1].map(~*).List, $between)) };
law 'and so after going back in |', (|('abcde', 'abcdea', 'bcde', 'bcbc', 'abc', 'abcd', 'cdebc'), |(^60).map({ (^(1 + rnd(4))).map({ <a b bc cde>[rnd(4)] }).join })), -> $s { my $m = $s ~~ / ^ (a | b | bc | cde)+» /; my $all = $s ne 'abcd';
    $all ?? ('whole' => same-str(~$m, $s), 'one after the other' => same-str($m[0].join, $s) && alike($m[0].map(*.from).List, (0, |[\+] $m[0].map(*.chars)).head(+$m[0]).List), 'each is one of them' => so($m[0].map({ $_ eq any(<a b bc cde>) }).all)) !! !$m };
law 'a match has the string methods of its text', (|("a \n \b \n c \n d", "a\nb\nc"), |@texts.head(40)), -> $s { my $m = $s ~~ / .* /; my $t = ~$m; ('.lines' => alike($m.lines.List, $t.lines.List) && $m.can('lines').Bool, '.words' => alike($m.words.List, $t.words.List), '.comb' => alike($m.comb.List, $t.comb.List), '.uc' => same-str($m.uc, $t.uc), '.flip' => same-str($m.flip, $t.flip), '.index' => alike($m.index('a'), $t.index('a'))) };
law 'a new value for the variable that was matched leaves the match as it was', triples-of(@words, @words, @words, :n(60)), -> $a, $b, $c { my $s = "$a x $b"; my $t = $s; $s ~~ / ^ (.+) ' x ' (.+) $ /; my $orig = $/.orig; $s = ~$0; my $first = ~$0; my $second = ~$1; my $u = "<$c"; $u = $u ~~ / \< (.*) /;
    ('$0' => same-str($first, $a), '$1' => same-str($second, $b), '.orig' => same-str($orig, $t), 'the match itself' => same-str(~$u, "<$c") && same-str(~$u[0], $c)) };

done-laws;
