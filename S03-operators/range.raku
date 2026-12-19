# Laws behind roast/S03-operators/range.t, range-basic.t and range-int.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub fails($type, &code) { my $r = try code(); my $e = $!; $e = $r.exception if !$e && $r ~~ Failure; $r.defined; $e ~~ $type }
my @i = (-40 .. 40).list;
my @ii = pairs-of(@i, @i);
my @big = ints(:n(60));

law 'a..b has max(0, b - a + 1) elements',   @ii, -> $a, $b { equal(($a .. $b).elems, max(0, $b - $a + 1)) };
law 'the exclusive forms drop an end',       @ii, -> $a, $b {
    ('^..' => equal(($a ^.. $b).elems, max(0, $b - $a)), '..^' => equal(($a ..^ $b).elems, max(0, $b - $a)), '^..^' => equal(($a ^..^ $b).elems, max(0, $b - $a - 1))) };
law 'a..b lists a, a+1, ... b',              @ii, -> $a, $b { my @l; my $k = $a; while $k <= $b { @l.push: $k; $k++ }; alike(($a .. $b).list, @l.List) };
law 'the exclusive forms are slices of the list', @ii, -> $a, $b { my @l = ($a .. $b).list;
    alike(($a ^.. $b).list, @l.skip.List) && alike(($a ..^ $b).list, @l.head(max(0, @l - 1)).List) && alike(($a ^..^ $b).list, ($a + 1 .. $b - 1).list) };
law '^n is 0..^n',                           (-3 .. 40).list, -> $n { alike(^$n, 0 ..^ $n) && equal((^$n).elems, max(0, $n)) && alike((^$n).list, (0 .. $n - 1).list) };
law 'min, max, bounds and the excludes flags', @ii, -> $a, $b { my $r = $a ^.. $b; my $s = $a ..^ $b;
    same($r.min, $a) && same($r.max, $b) && $r.excludes-min && !$r.excludes-max && $s.excludes-max && !$s.excludes-min && alike($r.bounds, ($a, $b))
    && alike(($a .. $b).int-bounds, ($a, $b)) && alike(($a ^..^ $b).int-bounds, ($a + 1, $b - 1)) };
law 'x ~~ a..b iff a <= x <= b',             triples-of(@i, @i, (flat @i, (-40.5, 0.5, 39.99, 1e0, -3e0))), -> $a, $b, $x {
    ('..' => same($x ~~ $a .. $b, $a <= $x <= $b), '^..' => same($x ~~ $a ^.. $b, $a < $x <= $b), '..^' => same($x ~~ $a ..^ $b, $a <= $x < $b),
     '^..^' => same($x ~~ $a ^..^ $b, $a < $x < $b)) };
law 'an Int is in the list of a range iff it matches the range', triples-of(@i, @i, @i), -> $a, $b, $x { same(?(($a .. $b).first($x).defined), $x ~~ $a .. $b) };
law 'the sum of a..b is the closed form',    @ii, -> $a, $b { equal(($a .. $b).sum, $b < $a ?? 0 !! ($a + $b) * ($b - $a + 1) div 2) && equal(([+] $a .. $b), ($a .. $b).list.sum) };
law 'the sum of a huge range is the closed form', pairs-of(@big, (0, 1, 1000, 10**12, 10**20)), -> $a, $n { equal(($a .. $a + $n).sum, ($a + $a + $n) * ($n + 1) div 2) && equal(($a .. $a + $n).elems, $n + 1) };
law 'the reverse of a range',                @ii, -> $a, $b { my @l = ($a .. $b).list; alike(($a .. $b).reverse.List, @l.reverse.List) && alike((reverse $a .. $b).List, @l.reverse.List) };
law 'indexing a range is adding to its start', triples-of(@big, (0 .. 50).list, (0 .. 50).list), -> $a, $n, $k {
    equal(($a .. $a + $n)[$k] // -1, $k <= $n ?? $a + $k !! -1) && equal(($a .. Inf)[$k], $a + $k) && equal(($a ^.. Inf)[$k], $a + $k + 1) };
law 'a range plus or times a number moves its ends', triples-of(@i, @i, (1 .. 9).list), -> $a, $b, $k {
    alike(($a .. $b) + $k, ($a + $k) .. ($b + $k)) && alike(($a ..^ $b) - $k, ($a - $k) ..^ ($b - $k)) && alike(($a .. $b) * $k, ($a * $k) .. ($b * $k)) && alike($k + ($a .. $b), ($a + $k) .. ($b + $k)) };
law 'a range in numeric context is its number of elements', @ii, -> $a, $b { equal(+($a .. $b), max(0, $b - $a + 1)) && equal(($a ^..^ $b).Numeric, max(0, $b - $a - 1)) };
law 'head, tail, first and last of a range', @ii.grep(-> ($a, $b) { $a <= $b }).list, -> $a, $b { my $r = $a .. $b;
    equal($r.head, $a) && equal($r.tail, $b) && equal($r[0], $a) && equal($r[*-1], $b) && alike($r.head(3).List, $r.list.head(3).List) && alike($r.tail(2).List, $r.list.tail(2).List) };
law 'a range is not its list, but is eqv to a range with the same ends', @ii, -> $a, $b { ($a .. $b) eqv ($a .. $b) && !(($a .. $b) eqv ($a .. $b).list) && ($a .. $b) ~~ Range && ($a .. $b) === ($a .. $b) };
law 'a range of ranges: a..b contains c..d iff the ends are inside', pairs-of(@ii.grep(-> ($a, $b) { $a <= $b }), @ii.grep(-> ($a, $b) { $a <= $b })), -> ($a, $b), ($c, $d) {
    same(($c .. $d) ~~ ($a .. $b), $a <= $c && $d <= $b) };

# Rat and Num ends: steps of one from the start.
my @q = small-rats(:n(60)).grep(*.abs < 50).list;
law 'a range from a Rat steps by one while it stays inside', pairs-of(@q, @q), -> $a, $b { my @l; my $k = $a; while $k <= $b { @l.push: $k; $k += 1 };
    alike(($a .. $b).list, @l.List) && equal(($a .. $b).elems, $b < $a ?? 0 !! ($b - $a).floor + 1) };
law 'x ~~ a..b with Rat ends',               triples-of(@q, @q, @q), -> $a, $b, $x { same($x ~~ $a .. $b, $a <= $x <= $b) && same($x ~~ $a ^..^ $b, $a < $x < $b) };
law 'numeric strings as ends make a numeric range when the other end is a number', @ii, -> $a, $b { alike(($a .. "$b").list, ($a .. $b).list) };

# String ranges.
my @letters = 'a' .. 'z';
law 'a range of letters lists the letters between', pairs-of((0 .. 25).list, (0 .. 25).list), -> $p, $q { my ($a, $b) = @letters[$p], @letters[$q];
    alike(($a .. $b).list, @letters[$p .. $q].List) && equal(($a .. $b).elems, max(0, $q - $p + 1)) && alike(($a ^..^ $b).list, @letters[$p + 1 .. $q - 1].List) };
law 'a string is in a string range by string comparison', triples-of(@letters, @letters, words-domain(:n(60))), -> $a, $b, $x { same($x ~~ $a .. $b, $a le $x le $b) };
law 'a range of words of one length varies each position over its own range', triples-of(('a' .. 'e').list, ('a' .. 'e').list, ('a' .. 'c').list).grep(-> ($p, $q, $r) { $p le $q }).list, -> $p, $q, $r {
    alike(("a$p" .. "{$r}$q").list, (('a' .. $r) X~ ($p .. $q)).List) };

# Infinite ranges.
law 'a..Inf and a..* never end',             @big, -> $a { ($a .. Inf).infinite && ($a .. *).infinite && ($a .. *).is-lazy && alike(($a .. *)[^3].List, ($a, $a + 1, $a + 2)) && ($a .. Inf).max == Inf
    && !($a .. $a + 5).infinite && fails(X::Cannot::Lazy, { ($a .. *).elems }) };

table 'range elems', pairs-of((1, 1.5, -1, 0, 'a', 'aa', 3, 2.5e0, Inf, -Inf, '5', 10), (1, 3.5, 4, 'c', 'bb', 0, -2, Inf, '7', 2.5e0), :n(100)), -> $a, $b { ($a .. $b).elems };
table 'range list',  pairs-of((1, 1.5, -1, 0, 'a', 'aa', 3, 2.5e0, '5', 'A', 'x'), (1, 3.5, 4, 'c', 'bb', 0, -2, '7', 2.5e0, 'e', 'ab'), :n(100)), -> $a, $b { ($a .. $b).head(30).List.raku }, :format({ $_ });

done-laws;
