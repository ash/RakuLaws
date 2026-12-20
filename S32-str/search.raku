# Laws behind roast/S32-str/index.t, rindex.t, indices.t, contains.t, starts-with.t, ends-with.t and substr-eq.t:
# positions out of range, several needles, the adverbs :i and :m in every spelling on a Str and on a Match, and junctions.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# The same text as a Str and as a Match.
sub as-match($x) { $x.match(/.*/) }

# A position that no string has
my @far = (1e34, 1e35, 99999999999999999999999999999, 2 ** 64, 2 ** 100).List;
my @below = (-1, -42, -1e34, -1e35, -(2 ** 64)).List;
my @searches = (index => &index, indices => &indices, contains => -> $x, |c { $x.contains(|c) }, substr-eq => -> $x, |c { $x.substr-eq(|c) }).List;
law 'a position below zero or beyond any Int size is a Failure of X::OutOfRange that says what it got', pairs-of(@searches, (|@far, |@below), :n(200)), -> $p, $pos { my $name = $p.key;
    my $r = 'xxy'."$name"('y', $pos); my $s = $p.value.('xxy', 'y', $pos);
    ('method' => $r ~~ Failure && $r.exception ~~ X::OutOfRange && equal($r.exception.got, $pos), 'sub' => $s ~~ Failure && $s.exception ~~ X::OutOfRange && equal($s.exception.got, $pos), 'handled' => !$r && !$s) };
law 'rindex too refuses a position below zero or beyond any Int size', (|@far, |@below), -> $pos { my $r = 'xxyxx'.rindex('y', $pos); my $s = rindex('xxyxx', 'y', $pos);
    ('method' => $r ~~ Failure && $r.exception ~~ X::OutOfRange, 'sub' => $s ~~ Failure && $s.exception ~~ X::OutOfRange, 'got' => equal($r.exception.got, $pos), 'handled' => !$r && !$s) };
law 'rindex answers with an Int where the needle is, and with Nil otherwise', (|pairs-of(strings(:n(60)), ('b', 'd', 'a', 'zz', ' ')), ('abc', 'b'), ('abc', 'd')), -> $x, $n { my \r = $x.rindex($n); $x.contains($n) ?? r ~~ Int:D !! r === Nil };
law 'rindex from a position past the end finds nothing', triples-of(strings(:n(40)), ('', 'a', 'o'), (1, 2, 999, 10 ** 6)), -> $x, $n, $by { !rindex($x, $n, $x.chars + $by).defined && !$x.rindex($n, $x.chars + $by).defined };

# Places worked out by trying each one.
sub places($x, $n) { (0 .. $x.chars - $n.chars).grep({ $x.substr($_, $n.chars) eq $n }).List }
my @abc = (^160).map({ (^(1 + rnd(12))).map({ one-of(<a b c>) }).join }).List;
my @needles = (^160).map({ (^(1 + rnd(5))).map({ (^(1 + rnd(4))).map({ one-of(<a b c>) }).join }).eager.List }).List;
my @overlapping = ('ab', <ab b>), ('ab', <b ab>), ('abc', <ab bc>), ('abc', <bc ab>), ('abcbc', <bc abc>), ('abccbccbab', <ccbc bccb cbcc bcc bab ccbc>), ('abcab', <abc ab>), ('acbc', <cbc ac bc>),
    ('accbabccbccbab', <ccbc bccb ccba cbcc cbba bcc ccba ccbc>), ('foobar', <o a>), ('foobar', <a o>), ('foobar', <x y>);
law 'index and rindex of several needles: the first place and the last place of any of them', (|@overlapping, |pairs-of(@abc, @needles)), -> $x, $l { my @at = $l.map({ |places($x, $_) }); my \first = @at ?? @at.min !! Nil; my \last = @at ?? @at.max !! Nil; my $m = as-match($x);
    ('index' => $x.index($l) === first && index($x, $l) === first, 'rindex' => $x.rindex($l) === last && rindex($x, $l) === last, 'Match' => $m.index($l) === first && $m.rindex($l) === last && index($m, $l) === first && rindex($m, $l) === last,
     'order' => $x.index($l.reverse.List) === first && $x.rindex($l.reverse.List) === last) };
law 'indices from a position: the places clear of each other in the rest, for any kind of number', triples-of(('blablabla', '42424242', '4442444', '111111', '1212121'), ('b', '4', '44', '42', '1', '121', 'a', '11'), (0 .. 9)), -> $x, $n, $from {
    my @want; my $at = $from; while $at + $n.chars <= $x.chars { if $x.substr($at, $n.chars) eq $n { @want.push: $at; $at += $n.chars } else { $at++ } };
    my $N = $n ~~ /^ \d+ $/ ?? $n.Int !! $n; my $X = $x ~~ /^ \d+ $/ ?? $x.Int !! $x;
    ('Int' => alike($x.indices($n, $from).List, @want.List), 'Rat' => alike($x.indices($n, $from + 0.0).List, @want.List) && alike($x.indices($n, $from + 0.5).List, @want.List), 'Str' => alike($x.indices($n, ~$from).List, @want.List),
     'numbers' => alike($X.indices($N, $from).List, @want.List) && alike($x.indices($N, $from + 0.0).List, @want.List) && alike($X.indices($N, $from + 0.0).List, @want.List), 'sub' => alike(indices($X, $N, $from).List, @want.List)) };

# The adverbs. Each character is folded by itself: :i by lower case, :m by its base letter alone; then places are tried one by one.
my @letters = <a A á À o ö Ö O b B f>;
sub folded($x, $i, $m) { $x.comb.map({ my $c = $m ?? .NFD.list[0].chr !! $_; $i ?? $c.lc !! $c }).List }
sub found(@x, @n) { (0 .. @x - @n).grep(-> $at { (^@n).map({ @x[$at + $_] eq @n[$_] }).all.so || !@n }).List }
# How the adverbs may be written, with what they mean: ignore case, ignore marks.
my @adverbs = (\(), False, False), (\(:!i), False, False), (\(:!ignorecase), False, False), (\(:!m), False, False), (\(:!ignoremark), False, False), (\(:!i, :!m), False, False), (\(:!ignorecase, :!ignoremark), False, False),
    (\(:i), True, False), (\(:ignorecase), True, False), (\(:m), False, True), (\(:ignoremark), False, True), (\(:i, :m), True, True), (\(:ignorecase, :ignoremark), True, True), (\(:i, :!m), True, False), (\(:!i, :m), False, True);
my @hay = ('foobara', 'foöbÀra', 'aaa', |(^40).map({ (^(1 + rnd(9))).map({ one-of(@letters) }).join })).List;
sub needle-for($x) { my $from = rnd($x.chars); my $part = $x.substr($from, 1 + rnd(4)); my $kind = rnd(6); my $more = one-of(@letters);
    ($part.uc, $part.lc, folded($part, False, True).join, folded($part, True, True).join, $part ~ $more, $part)[$kind] }
my @cases = (|(('foobara', 'bar'), ('foobara', 'foobar'), ('foobara', 'goo'), ('foobara', 'foobarx'), ('foöbÀra', 'bar'), ('foöbÀra', 'BAR'), ('foöbÀra', 'BÀR'), ('foöbÀra', 'bAr'), ('foöbÀra', 'foobar')),
    |(^250).map({ my $x = one-of(@hay); ($x, needle-for($x)) })).List;
# Every needle of the first nine with every way to write the adverbs, and then a sample of the others.
my @tried = (|(@cases.head(9) X @adverbs X (0, 3)).map(-> ($c, $how, $from) { (|$c, $how, $from) }), |(^500).map({ (|one-of(@cases), one-of(@adverbs), rnd(8)) })).List;
law 'index, indices and contains with the adverbs, on a Str and on a Match, by method and sub', @tried, -> $x, $n, $how, $from { my (\c, $i, $m) := $how.List; my @at = found(folded($x, $i, $m), folded($n, $i, $m)); my @rest = @at.grep(* >= $from); my $M = as-match($x);
    my @clear; for @rest { @clear.push: $_ if !@clear || $_ >= @clear[*-1] + $n.chars }; my \first = @at ?? @at[0] !! Nil; my \next = @rest ?? @rest[0] !! Nil; my $inside = $from <= $x.chars;
    ('index' => $x.index($n, |c) === first && $M.index($n, |c) === first && index($x, $n, |c) === first && index($M, $n, |c) === first,
     'index from' => $x.index($n, $from, |c) === next && $M.index($n, ~$from, |c) === next && index($x, $n, ~$from, |c) === next && index($M, $n, $from, |c) === next,
     'indices' => alike($x.indices($n, $from, |c).List, @clear.List) && alike($M.indices($n, ~$from, |c).List, @clear.List) && alike(indices($x, $n, ~$from, |c).List, @clear.List) && alike(indices($M, $n, $from, |c).List, @clear.List),
     'contains' => $x.contains($n, |c) === ?@at && $M.contains($n, |c) === ?@at && (!$inside || $x.contains($n, $from, |c) === ?@rest && $M.contains($n, ~$from, |c) === ?@rest)) };
law 'starts-with, ends-with and substr-eq with the adverbs, on a Str and on a Match', @tried, -> $x, $n, $how, $from { my (\c, $i, $m) := $how.List; my @at = found(folded($x, $i, $m), folded($n, $i, $m)); my $M = as-match($x);
    my $starts = ?@at.grep(0); my $ends = ?@at.grep($x.chars - $n.chars); my $there = ?@at.grep($from); my $inside = $from <= $x.chars;
    ('starts-with' => $x.starts-with($n, |c) === $starts && $M.starts-with($n, |c) === $starts, 'ends-with' => $x.ends-with($n, |c) === $ends && $M.ends-with($n, |c) === $ends,
     'substr-eq' => $x.substr-eq($n, |c) === $starts && $M.substr-eq($n, |c) === $starts, 'substr-eq at' => !$inside || $x.substr-eq($n, $from, |c) === $there && $M.substr-eq($n, ~$from, |c) === $there) };
law 'index of several needles with the adverbs', (^200).map({ my $x = one-of(@hay); ($x, (needle-for($x), needle-for($x)), one-of(@adverbs)) }), -> $x, $l, $how { my (\c, $i, $m) := $how.List; my @at = $l.map({ |found(folded($x, $i, $m), folded($_, $i, $m)) }); my \first = @at ?? @at.min !! Nil; my $M = as-match($x);
    $x.index($l, |c) === first && $M.index($l, |c) === first && index($x, $l, |c) === first && index($M, $l, |c) === first };

# A junction is searched state by state.
law 'a search in a junction is the junction of the searches', (|(('Hello', 'World', 'l'),), |triples-of(strings(:n(30)), strings(:n(30)), ('l', 'a', 'o', ' '))).List, -> $x, $y, $n { my $j = $x | $y; my ($a, $b) = ($x, $y).map({ .index($n) // -1 });
    ('states' => !($x.contains($n) && $y.contains($n)) || so(index($j, $n) == $a) && so(index($j, $n) == $b) && so($j.index($n) == $a) && so($j.index($n) == $b) && !so($j.index($n) == -5),
     'all' => so(($x & $y).contains($n)) === ($x.contains($n) && $y.contains($n)), 'none' => so(none($x, $y).contains($n)) === !($x.contains($n) || $y.contains($n))) };

done-laws;
