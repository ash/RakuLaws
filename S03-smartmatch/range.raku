# Laws behind roast/S03-smartmatch/range-range.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @i = (-12 .. 12).list;
my @v = flat @i, (-12.5, -0.5, 0.5, 3.25, 11.99), (-3e0, 0e0, 4.5e0);
my @ii = pairs-of(@i, @i);
my @rr = pairs-of(@ii, @ii);

law 'x ~~ a..b iff a <= x <= b, and so for the exclusive forms', triples-of(@v, @i, @i), -> $x, $a, $b {
    ('..' => same($x ~~ $a .. $b, $a <= $x <= $b), '^..' => same($x ~~ $a ^.. $b, $a < $x <= $b), '..^' => same($x ~~ $a ..^ $b, $a <= $x < $b), '^..^' => same($x ~~ $a ^..^ $b, $a < $x < $b),
     '!~~' => same($x !~~ $a .. $b, !($a <= $x <= $b))) };
law 'a range is its ends: both ends match it when it is not empty', @ii.grep(-> ($a, $b) { $a <= $b }).list, -> $a, $b { $a ~~ $a .. $b && $b ~~ $a .. $b && !($a ~~ $a ^.. $b) && !($b ~~ $a ..^ $b) && !($a - 1 ~~ $a .. $b) && !($b + 1 ~~ $a .. $b) };
law 'nothing matches a range whose ends are the wrong way round', triples-of(@v, @i, (1 .. 5).list), -> $x, $a, $d { !($x ~~ $a .. $a - $d) };
law 'half-open ranges to infinity',          pairs-of(@v, @i), -> $x, $a { same($x ~~ $a .. Inf, $x >= $a) && same($x ~~ -Inf .. $a, $x <= $a) && same($x ~~ $a ^.. *, $x > $a) && $x ~~ -Inf .. Inf };
law 'a numeric string matches a numeric range as its number', triples-of(@i, @i, @i), -> $x, $a, $b { same("$x" ~~ $a .. $b, $a <= $x <= $b) };
law 'a string matches a string range by string order', triples-of(words-domain(:n(60)), <a f m A>, <c k z Z zz>), -> $w, $a, $b { same($w ~~ $a .. $b, $a le $w le $b) && same($w ~~ $a ^..^ $b, $a lt $w lt $b) };

# Range against Range: the left one lies inside the right one.
law 'a..b ~~ c..d iff c <= a and b <= d',    @rr, -> ($a, $b), ($c, $d) { same(($a .. $b) ~~ ($c .. $d), $c <= $a && $b <= $d) };
law 'a range matches itself, and any range that is wider', @rr.grep(-> ($p, $q) { $p[0] <= $p[1] }).list, -> ($a, $b), ($m, $n) { my ($lo, $hi) = $a - $m.abs, $b + $n.abs;
    ($a .. $b) ~~ ($a .. $b) && ($a .. $b) ~~ ($lo .. $hi) && same(($lo .. $hi) ~~ ($a .. $b), $m == 0 && $n == 0) && ($a .. $b) ~~ (-Inf .. Inf) };
law 'containment of ranges is transitive',   triples-of(@ii, @ii, @ii), -> ($a, $b), ($c, $d), ($e, $f) { !((($a .. $b) ~~ ($c .. $d)) && (($c .. $d) ~~ ($e .. $f))) || (($a .. $b) ~~ ($e .. $f)) };
law 'an excluded end on the right must not be reached from the left', @rr, -> ($a, $b), ($c, $d) {
    ('.. in ..^' => same(($a .. $b) ~~ ($c ..^ $d), $c <= $a && $b < $d), '.. in ^..' => same(($a .. $b) ~~ ($c ^.. $d), $c < $a && $b <= $d),
     '..^ in ..^' => same(($a ..^ $b) ~~ ($c ..^ $d), $c <= $a && $b <= $d), '^.. in ^..' => same(($a ^.. $b) ~~ ($c ^.. $d), $c <= $a && $b <= $d),
     '^..^ in ..' => same(($a ^..^ $b) ~~ ($c .. $d), $c <= $a && $b <= $d)) };
law 'a range matches Range, and its number of elements', @ii, -> $a, $b { ($a .. $b) ~~ Range && ($a .. $b) ~~ Iterable && same(($a .. $b) ~~ ($a .. $b).elems, True) && !(($a .. $b) ~~ List) };
law 'when with a range picks by containment', pairs-of(@v, @i), -> $x, $a { my $r = do given $x { when $a .. $a + 3 { 'in' }; when * < $a { 'below' }; default { 'above' } }; same-str($r, $x < $a ?? 'below' !! $x <= $a + 3 ?? 'in' !! 'above') };

table 'range against range', pairs-of((1 .. 5, 1 ..^ 5, 1 ^.. 5, 1 ^..^ 5, 2 .. 4, 5 .. 1, 1 .. 1, 1 ..^ 1, 'a' .. 'e', 1.5 .. 2.5, 1 .. Inf, -Inf .. 5),
                                      (1 .. 5, 1 ..^ 5, 1 ^.. 5, 1 ^..^ 5, 0 .. 6, 1 .. 4, 5 .. 1, 'a' .. 'z', 1 .. Inf, -Inf .. Inf, 1.0 .. 5.0, 1 .. 4.999), :n(144)), -> $p, $q { $p ~~ $q };

done-laws;
