# Laws behind roast/S03-operators/comparison.t, comparison-simple.t, relational.t, spaceship.t, spaceship-and-containers.t and cmp.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @x = flat ints(:n(80)), rats(:n(80));        # exact numbers
my @f = nums(:n(80));
my @s = strings(:n(80));

# The numeric order.
law '<=> gives Less, Same or More, as < == > say', pairs-of(@x, @x), -> $a, $b { my $o = $a <=> $b;
    $o ~~ Order && $o === ($a < $b ?? Less !! $a == $b ?? Same !! More) };
law 'exactly one of a < b, a == b, a > b',  pairs-of(@x, @x), -> $a, $b { equal(($a < $b) + ($a == $b) + ($a > $b), 1) };
law 'a <=> b is the reverse of b <=> a',    pairs-of(@x, @x), -> $a, $b { same(($a <=> $b).value, -($b <=> $a).value) };
law 'a <=> a is Same',                      @x, -> $a { ($a <=> $a) === Same && $a == $a && $a <= $a && $a >= $a && !($a < $a) && !($a != $a) };
law '< is transitive',                      triples-of(@x, @x, @x), -> $a, $b, $c { my ($p, $q, $r) = ($a, $b, $c).sort; $p <= $q <= $r && $p <= $r && (($p < $q || $q < $r) ?? $p < $r !! $p == $r) };
law '<= >= != are the negations of > < ==', pairs-of(@x, @x), -> $a, $b {
    ('<=' => same($a <= $b, !($a > $b)), '>=' => same($a >= $b, !($a < $b)), '!=' => same($a != $b, !($a == $b)), '>' => same($a > $b, $b < $a)) };
law 'the Unicode forms ≤ ≥ ≠',              pairs-of(@x, @x), -> $a, $b { same($a ≤ $b, $a <= $b) && same($a ≥ $b, $a >= $b) && same($a ≠ $b, $a != $b) };
law 'a < b iff b - a > 0',                  pairs-of(@x, @x), -> $a, $b { same($a < $b, $b - $a > 0) && same(($a <=> $b).value, ($a - $b).sign) };
law 'order is kept by adding, and by multiplying by a positive', triples-of(@x, @x, @x.grep(*.abs < 2 ** 64)), -> $a, $b, $c {
    ('+' => same($a + $c <=> $b + $c, $a <=> $b), '*' => $c == 0 || same($a * $c.abs <=> $b * $c.abs, $a <=> $b), 'negate' => same(-$a <=> -$b, $b <=> $a)) };
law 'a chained comparison is the and of its links', triples-of(@x, @x, @x), -> $a, $b, $c {
    ('< <' => same($a < $b < $c, $a < $b && $b < $c), '<= <' => same($a <= $b < $c, $a <= $b && $b < $c), '< ==' => same($a < $b == $c, $a < $b && $b == $c),
     '> >=' => same($a > $b >= $c, $a > $b && $b >= $c), '!= !=' => same($a != $b != $c, $a != $b && $b != $c)) };
law 'Nums are ordered the same way',        pairs-of(@f, @f), -> $a, $b { my $o = $a <=> $b;
    $o === ($a < $b ?? Less !! $a == $b ?? Same !! More) && same(($b <=> $a).value, -$o.value) };
law 'the infinities bound everything',      (flat @x, finite-nums(:n(60))), -> $a { -Inf < $a < Inf && ($a <=> Inf) === Less && ($a <=> -Inf) === More && ($a cmp Inf) === Less };
law 'nothing compares with NaN',            (flat @x, @f), -> $a { !($a < NaN) && !($a > NaN) && !($a == NaN) && !($a <= NaN) && $a != NaN };
law 'an Int and its Rat and Num compare Same', (-1000 .. 1000).list, -> $a { ($a <=> $a.Rat) === Same && ($a <=> $a.Num) === Same && ($a.Rat <=> $a.Num) === Same && $a == $a.Rat == $a.Num };
law 'numeric strings compare as numbers',   pairs-of((-200 .. 200).list, (-200 .. 200).list), -> $a, $b {
    same("$a" <=> "$b", $a <=> $b) && same("$a" < "$b", $a < $b) && same("$a" == $b, $a == $b) && same($a >= "$b", $a >= $b) };
law 'containers compare as their values',   pairs-of(@x, @x), -> $a, $b { my ($p, $q) = $a, $b; my @l = $a, $b; my %h = a => $a, b => $b;
    same($p <=> $q, $a <=> $b) && same(@l[0] <=> @l[1], $a <=> $b) && same(%h<a> <=> %h<b>, $a <=> $b) && same($p cmp $q, $a cmp $b) };

# The string order.
law 'leg gives Less, Same or More, as lt eq gt say', pairs-of(@s, @s), -> $a, $b { my $o = $a leg $b;
    $o ~~ Order && $o === ($a lt $b ?? Less !! $a eq $b ?? Same !! More) };
law 'exactly one of a lt b, a eq b, a gt b', pairs-of(@s, @s), -> $a, $b { equal(($a lt $b) + ($a eq $b) + ($a gt $b), 1) };
law 'a leg b is the reverse of b leg a',    pairs-of(@s, @s), -> $a, $b { same(($a leg $b).value, -($b leg $a).value) };
law 'lt is transitive',                     triples-of(@s, @s, @s), -> $a, $b, $c { my ($p, $q, $r) = ($a, $b, $c).sort(&[leg]); $p le $q le $r && $p le $r && (($p lt $q || $q lt $r) ?? $p lt $r !! $p eq $r) };
law 'le ge ne are the negations of gt lt eq', pairs-of(@s, @s), -> $a, $b {
    ('le' => same($a le $b, !($a gt $b)), 'ge' => same($a ge $b, !($a lt $b)), 'ne' => same($a ne $b, !($a eq $b)), 'gt' => same($a gt $b, $b lt $a)) };
law 'strings are ordered by their code points', pairs-of(@s, @s), -> $a, $b { my @p = $a.NFC.list; my @q = $b.NFC.list;
    my $k = (^min(+@p, +@q)).first({ @p[$_] != @q[$_] }); same($a leg $b, $k.defined ?? @p[$k] <=> @q[$k] !! +@p <=> +@q) };
law 'a string sorts before any extension of itself', pairs-of(@s, @s.grep(*.chars)), -> $a, $b { ($a leg $a ~ $b) === Less && $a lt $a ~ $b && $a ~ $b gt $a };
law 'a common prefix does not change the order', triples-of(@s, @s, ascii-strings), -> $a, $b, $p { same($p ~ $a leg $p ~ $b, $a leg $b) };
law 'leg compares numbers as strings',      pairs-of(naturals(:n(80)), naturals(:n(80))), -> $a, $b { same($a leg $b, ~$a leg ~$b) && same($a lt $b, ~$a lt ~$b) };
law 'chained string comparisons',           triples-of(@s, @s, @s), -> $a, $b, $c { same($a lt $b lt $c, $a lt $b && $b lt $c) && same($a le $b eq $c, $a le $b && $b eq $c) };

# cmp: by number for numbers, by string for strings, by element for lists.
law 'cmp on numbers is <=>',                ((3, 3), (2, 3), (3, 4), |pairs-of(@x, @x)).List, -> $a, $b { same($a cmp $b, $a <=> $b) };
law 'cmp on strings is leg',                (('a', 'a'), ('a', 'b'), ('b', 'a'), |pairs-of(@s, @s)).List, -> $a, $b { same($a cmp $b, $a leg $b) };
law 'before and after are cmp',             pairs-of((flat @x, @s), (flat @x, @s)), -> $a, $b { my $o = $a cmp $b;
    same($a before $b, $o === Less) && same($a after $b, $o === More) && same($a !before $b, $o !=== Less) && same($a !after $b, $o !=== More) };
law 'a cmp b is the reverse of b cmp a, for any two values', pairs-of((flat @x, @s), (flat @x, @s)), -> $a, $b { same(($a cmp $b).value, -($b cmp $a).value) };
my @lists = int-lists;
law 'cmp on lists goes by the first difference, then by length', pairs-of(@lists, @lists), -> @a, @b {
    my $k = (^min(+@a, +@b)).first({ @a[$_] != @b[$_] }); same(@a cmp @b, $k.defined ?? @a[$k] <=> @b[$k] !! +@a <=> +@b) };
law 'cmp on lists is the reverse when swapped, and Same on a copy', pairs-of(@lists, @lists), -> @a, @b {
    same((@a cmp @b).value, -(@b cmp @a).value) && (@a cmp [@a.list]) === Same && (@a.List cmp @a) === Same };
law 'cmp on Pairs goes by key, then by value', pairs-of(pairs-of(<a b c>, (1, 2, 3)), pairs-of(<a b c>, (1, 2, 3))), -> ($k1, $v1), ($k2, $v2) {
    same(($k1 => $v1) cmp ($k2 => $v2), ($k1 cmp $k2) || ($v1 cmp $v2)) };
law 'sorting agrees with cmp',              lists-of(@x, :n(60)), -> @l { my @t = @l.sort; so all((^(@t - 1)).map({ (@t[$_] cmp @t[$_ + 1]) !=== More })) };
law 'Order values are -1, 0 and 1, and combine with ||', pairs-of(@x, @x), -> $a, $b { my $o = $a <=> $b;
    $o.value == (-1, 0, 1).any && same($o || More, $o === Same ?? More !! $o) && same(+$o, $o.value) };
law 'unicmp and coll order equal strings Same', @s, -> $a { ($a unicmp $a) === Same && ($a coll $a) === Same };

table 'cmp of different kinds', pairs-of((1, 1.0, 1e0, '1', 'a', 'B', True, 2, -1, 10, '10', 9, '9', Inf, 1.5, <1/2>, 'aa', ''),
                                         (1, 1.0, 1e0, '1', 'a', 'B', True, 2, -1, 10, '10', 9, '9', Inf, 1.5, <1/2>, 'aa', ''), :n(150)), -> $a, $b { $a cmp $b };
table 'mixed exact and Num comparison', pairs-of((2**53, 2**53 + 1, 2**63, 2**64 + 1, 10**30, 1/3, 0.1, 10**15 + 0.5),
                                                 (9007199254740992e0, 9223372036854775808e0, 1e30, 0.1e0, 0.3333333333333333e0, 1e15), :n(48)), -> $a, $b { $a <=> $b };

done-laws;
