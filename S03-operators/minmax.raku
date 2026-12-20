# Laws behind roast/S03-operators/minmax.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @x = flat ints(:n(80)), rats(:n(80));
my @s = strings(:n(80));

law 'min and max commute in value',        pairs-of(@x, @x), -> $a, $b { equal($a min $b, $b min $a) && equal($a max $b, $b max $a) };
law 'min and max are associative',         triples-of(@x, @x, @x), -> $a, $b, $c { same(($a min $b) min $c, $a min ($b min $c)) && same(($a max $b) max $c, $a max ($b max $c)) };
law 'min is one of the two, and no larger than either', pairs-of(@x, @x), -> $a, $b { my $m = $a min $b; ($m === $a || $m === $b) && $m <= $a && $m <= $b };
law 'max is one of the two, and no smaller than either', pairs-of(@x, @x), -> $a, $b { my $m = $a max $b; ($m === $a || $m === $b) && $m >= $a && $m >= $b };
law '(a min b) + (a max b) == a + b',      pairs-of(@x, @x), -> $a, $b { equal(($a min $b) + ($a max $b), $a + $b) };
law 'a min a is a',                        @x, -> $a { same($a min $a, $a) && same($a max $a, $a) };
law 'a min b is a when a <= b, else b',    pairs-of(@x, @x), -> $a, $b { equal($a min $b, $a <= $b ?? $a !! $b) && equal($a max $b, $a >= $b ?? $a !! $b) };
law 'min(-a, -b) == -max(a, b)',           pairs-of(@x, @x), -> $a, $b { equal(-$a min -$b, -($a max $b)) };
law 'min and max distribute over each other', triples-of(@x, @x, @x), -> $a, $b, $c {
    equal($a min ($b max $c), ($a min $b) max ($a min $c)) && equal($a max ($b min $c), ($a max $b) min ($a max $c)) };
law 'adding distributes over min and max', triples-of(@x, @x, @x), -> $a, $b, $c { equal(($a min $b) + $c, ($a + $c) min ($b + $c)) && equal(($a max $b) + $c, ($a + $c) max ($b + $c)) };
law 'the infinities are the identities',   @x, -> $a { same($a min Inf, $a) && same($a max -Inf, $a) && ($a max Inf) == Inf && ($a min -Inf) == -Inf };
law 'on strings, min and max go by cmp',   pairs-of(@s, @s), -> $a, $b { same($a min $b, ($a cmp $b) === More ?? $b !! $a) && same($a max $b, ($a cmp $b) === Less ?? $b !! $a) };
law 'of two that are equal by cmp, one of them is returned', (-200 .. 200).list, -> $a { my ($p, $q) = $a min $a.Rat, $a.Rat max $a;
    ($p === $a || $p === $a.Rat) && ($q === $a || $q === $a.Rat) };

my @lists = lists-of(@x, :n(100)).grep(*.elems).list;
law 'min and max of a list are the ends of the sorted list', @lists, -> @l { my @t = @l.sort;
    ('min' => equal(@l.min, @t.head), 'max' => equal(@l.max, @t.tail), 'sub min' => equal(min(@l), @t.head), 'sub max' => equal(max(@l), @t.tail),
     '[min]' => equal(([min] @l), @t.head), '[max]' => equal(([max] @l), @t.tail)) };
law 'min and max of several arguments',    triples-of(@x, @x, @x), -> $a, $b, $c { my ($least, $most) = min($a, $b, $c), max($a, $b, $c);
    # of 0 and 0.0 either may be given
    equal($least, $a min $b min $c) && equal($most, $a max $b max $c) && so(($a, $b, $c).any === $least) && so(($a, $b, $c).any === $most) };
law 'minmax is the Range from the min to the max', @lists, -> @l { my $r = @l.minmax;
    # Raku++ fills the memory when a range from below -2**62 to a fraction is asked for its ends, so that one is read; see the last law
    my $deep = @l.min ~~ Int && @l.min < -2 ** 62 && @l.max !~~ Int;
    $r ~~ Range && ($deep ?? same-str($r.raku, "{ @l.min.raku }..{ @l.max.raku }") !! equal($r.min, @l.min) && equal($r.max, @l.max)) && alike(minmax(@l), $r) };
law 'a minmax b is the Range of the two',  pairs-of(@x, @x), -> $a, $b { my $r = ($a minmax $b); $r ~~ Range && equal($r.min, $a min $b) && equal($r.max, $a max $b) };
law 'min and max of nothing are the infinities', [1], -> $ { min() == Inf && max() == -Inf && ().min == Inf && ().max == -Inf && ([min] ()) == Inf && ([max] ()) == -Inf };
law 'min and max with :by use the key',    @lists, -> @l { equal(@l.min(*.abs).abs, @l.map(*.abs).min) && equal(@l.max(-*), @l.min) && equal(min(@l, :by(-*)), @l.max) };
law 'min= and max= assign the result',     pairs-of(@x, @x), -> $a, $b { my $p = $a; $p min= $b; my $q = $a; $q max= $b; same($p, $a min $b) && same($q, $a max $b) };

table 'min max of different kinds', pairs-of((1, 1.0, 1e0, '1', 'a', 'B', 2, -1, 10, '10', '9', Inf, NaN, 'aa', ''), (1, 1.0, 1e0, '1', 'a', 'B', 2, -1, 10, '10', '9', Inf, NaN, 'aa', ''), :n(120)),
    -> $a, $b { show($a min $b) ~ ' | ' ~ show($a max $b) }, :format({ $_ });

law 'a range from a large integer to a fraction knows its ends', pairs-of((2 ** 63, 2 ** 64, 2 ** 70, 10 ** 30), (1/2, 5/2, 1e0, 1/3)), -> $a, $more { my $r = $a .. $a + $more;
    ('min' => equal($r.min, $a), 'max' => equal($r.max, $a + $more), 'bounds' => alike($r.bounds, ($a, $a + $more))) };

done-laws;
