# Laws behind roast/S05-modifier/ignorecase.t, ignoremark.t, ignorecase-and-ignoremark.t, ii.t and samemark.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @letters = flat 'a' .. 'f', 'A' .. 'F', 'é', 'É', 'Ж', 'ж', 'λ', 'Λ', '1', '-', ' ';
my @s = (^150).map({ (^(1 + rnd(8))).map({ one-of(@letters) }).join }).eager;
my @t = (^60).map({ (^(1 + rnd(2))).map({ one-of(@letters) }).join }).eager;
sub swapped($s) { $s.comb.map({ .uc eq $_ ?? .lc !! .uc }).join }
sub places($m) { $m.map({ (.from, .to) }).List }

# :i
law ':i matches where the lower case strings match', pairs-of(@s, @t, :n(300)), -> $s, $t {
    alike(places($s.match(/ :i $t /, :g)), places($s.lc.match(/ $($t.lc) /, :g))) };
law ':i does not see the case of either side',       @s, -> $s {
    my $o = swapped($s);
    ('whole' => so($s ~~ / :i ^ $o $ /), 'outside' => so($s ~~ m:i/ ^ $o $ /), 'long name' => so($s ~~ m:ignorecase/ ^ $o $ /),
     'without' => alike(so($s ~~ / ^ $o $ /), $s eq $o)) };
law ':i in a pattern holds to the end of its group', pairs-of(<ab AB Ab aB>.list, <cd CD Cd cD>.list, :n(16)), -> $a, $b {
    my $s = $a ~ $b;
    ('( )' => alike(so($s ~~ / ^ ( :i ab ) cd $ /), $b eq 'cd'), '[ ]' => alike(so($s ~~ / ^ [ :i ab ] cd $ /), $b eq 'cd'),
     'to the end' => alike(so($s ~~ / ^ ab :i cd $ /), $a eq 'ab'), ':!i' => alike(so($s ~~ m:i/ ^ ab :!i cd $ /), $b eq 'cd')) };
law ':i does not reach into a subrule',              <hello Hello HELLO hELLO>.list, -> $s {
    my regex mixed { Hello }
    ('subrule' => alike(so($s ~~ m:i/ ^ <&mixed> $ /), $s eq 'Hello'), 'direct' => so($s ~~ m:i/ ^ Hello $ /)) };
law ':i and a character class',                      @letters, -> $c {
    ('set' => alike(so($c ~~ / :i <[a..c É]> /), $c.lc eq any(<a b c é>)), 'negated' => alike(so($c ~~ / :i <-[a..c É]> /), !($c.lc eq any(<a b c é>)))) };
law ':i and | still take the longest',               @s, -> $s {
    my $m = $s ~~ / :i ^ [ a | ab | abc ] /;
    my $want = <abc ab a>.first({ $s.lc.starts-with($_) });
    $want.defined ?? ($m && equal($m.chars, $want.chars)) !! !$m };
my @folds = ('ß', 'ss', rx/ :i ß /, rx/ :i ss /, rx/ ss /), ('ﬁ', 'fi', rx/ :i ﬁ /, rx/ :i fi /, rx/ fi /),
    ('ﬆ', 'st', rx/ :i ﬆ /, rx/ :i st /, rx/ st /), ('ﬀ', 'ff', rx/ :i ﬀ /, rx/ :i ff /, rx/ ff /);
law 'what folds to two letters matches them',        (0 .. 3).list, -> $i {
    my ($one, $two, $of-one, $of-two, $strict) = @folds[$i].list;
    ('one in the string' => so($one ~~ $of-two), 'one in the pattern' => so($two ~~ $of-one), 'itself' => so($one ~~ $of-one),
     'without :i' => !($one ~~ $strict)) };

# :m
my @marks = "\x[301]", "\x[300]", "\x[308]", "\x[323]";
my @marked = (^150).map({ (^(1 + rnd(7))).map({ one-of(<a b c o>.list) ~ (rnd(2) ?? one-of(@marks) !! '') }).join }).eager;
sub bare($s) { $s.comb.map({ .samemark('a') }).join }
law ':m matches where the strings without marks match', pairs-of(@marked, @marked.map(*.substr(0, 2)).eager, :n(300)), -> $s, $t {
    alike(places($s.match(/ :m $t /, :g)), places(bare($s).match(/ $(bare($t)) /, :g))) };
law ':m and a character class',                         @marked, -> $s {
    ('set' => alike($s.comb(/ :m <[ab]> /).List, $s.comb.grep({ bare($_) eq any(<a b>) }).List),
     'negated' => alike($s.comb(/ :m <-[ab]> /).List, $s.comb.grep({ bare($_) eq any(<c o>) }).List), 'range' => alike($s.comb(/ :m <[a..c]> /).List, $s.comb.grep({ bare($_) ne 'o' }).List)) };
law 'without :m a mark matters',                        @marked, -> $s { alike(so($s ~~ / ^ $(bare($s)) $ /), $s eq bare($s)) };
law ':m does not touch case, :i does not touch marks, :i:m touch both', @marked, -> $s {
    my $b = bare($s); my $up = $b.uc;
    (':m' => !($s ~~ / :m ^ $up $ /), ':i' => alike(so($s ~~ / :i ^ $up $ /), $s eq $b), ':i:m' => so($s ~~ / :i :m ^ $up $ /), ':m:i' => so($s ~~ m:m:i/ ^ $up $ /)) };
law ':ignoremark is :m',                                @marked, -> $s {
    alike(so($s ~~ m:ignoremark/ ab /), so($s ~~ m:m/ ab /)) && alike(so($s ~~ / :ignoremark ab /), so($s ~~ m:m/ ab /)) };

# :ii and :mm, the case and the marks of what is replaced.
my @plain = (^80).map({ (^(1 + rnd(6))).map({ one-of((flat 'a' .. 'e', 'A' .. 'E').list) }).join }).eager;
law ':ii carries case over, letter by letter', pairs-of(@plain, @plain), -> $s, $new {
    my $got = $s.subst(/ .+ /, $new, :ii);
    my @case = $s.comb.map({ $_ eq .uc }); 
    my @want = $new.comb.kv.map(-> $i, $c { @case[$i min @case.end] ?? $c.uc !! $c.lc });
    ('.subst' => same-str($got, @want.join), '.samecase' => same-str($new.samecase($s), @want.join), 's:ii' => do { my $v = $s; $v ~~ s:ii/ .+ /$new/; same-str($v, @want.join) }) };
law ':ii finds without regard to case',        pairs-of(@plain, @plain), -> $s, $new {
    my $head = $s.substr(0, 2); my $v = $s;
    $v ~~ s:ii/ ^ $(swapped($head)) /$new/;
    same-str($v, $new.samecase($head) ~ ($s.chars > 2 ?? $s.substr(2) !! '')) };
law ':mm carries the marks over, letter by letter', pairs-of(@marked, <x xyz uvwxyz>.list, :n(150)), -> $s, $new {
    my $v = $s; $v ~~ s:mm/ .+ /$new/;
    my @c = $s.comb;
    my @want = $new.comb.kv.map(-> $i, $c { $c ~ (@c[$i min @c.end].NFD.list.skip.map(*.chr).join) });
    ('s:mm' => same-str($v, @want.join), '.samemark' => same-str($new.samemark($s), @want.join)) };
law 'with :s, :ii works word by word',         pairs-of((^40).map({ (^3).map({ one-of(@plain) }).join(' ') }), (^40).map({ (^3).map({ one-of(@plain) }).join(' ') }), :n(100)), -> $s, $new {
    my sub kind($w) { $w eq $w.lc ?? 'lc' !! $w eq $w.uc ?? 'uc' !! $w eq $w.lc.tc ?? 'tc' !! 'mixed' }
    my $v = $s; $v ~~ s:ii:s/ .+ /$new/;
    [&&] ($s.words.List Z $v.words.List Z $new.words.List).map(-> ($from, $got, $to) {
        my $kind = kind($from);
        $kind eq 'lc' ?? same-str($got, $to.lc) !! $kind eq 'uc' ?? $from.chars == 1 || same-str($got, $to.uc)
            !! $kind eq 'tc' ?? same-str($got, $to.lc.tc) !! True }) };

done-laws;
