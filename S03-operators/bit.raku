# Laws behind roast/S03-operators/bit.t, numeric-shift.t and boolean-bitwise.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @i = ints;
my @n = naturals;
my @s = (0 .. 70).list;

law '+& +| +^ commute',                   pairs-of(@i, @i), -> $a, $b { same($a +& $b, $b +& $a) && same($a +| $b, $b +| $a) && same($a +^ $b, $b +^ $a) };
law '+& +| +^ are associative',           triples-of(@i, @i, @i), -> $a, $b, $c {
    ('+&' => same(($a +& $b) +& $c, $a +& ($b +& $c)), '+|' => same(($a +| $b) +| $c, $a +| ($b +| $c)), '+^' => same(($a +^ $b) +^ $c, $a +^ ($b +^ $c))) };
law '+& distributes over +| and +^, +| over +&', triples-of(@i, @i, @i), -> $a, $b, $c {
    ('& over |' => same($a +& ($b +| $c), ($a +& $b) +| ($a +& $c)), '& over ^' => same($a +& ($b +^ $c), ($a +& $b) +^ ($a +& $c)),
     '| over &' => same($a +| ($b +& $c), ($a +| $b) +& ($a +| $c))) };
law 'identities and annihilators',        @i, -> $a {
    ('a +& a' => same($a +& $a, $a), 'a +| a' => same($a +| $a, $a), 'a +^ a' => same($a +^ $a, 0), 'a +| 0' => same($a +| 0, $a),
     'a +& 0' => same($a +& 0, 0), 'a +^ 0' => same($a +^ 0, $a), 'a +& -1' => same($a +& -1, $a), 'a +| -1' => same($a +| -1, -1)) };
law '+^a == -a - 1, and twice is a',      @i, -> $a { same(+^$a, -$a - 1) && same(+^+^$a, $a) };
law 'De Morgan',                          pairs-of(@i, @i), -> $a, $b { same(+^($a +& $b), +^$a +| +^$b) && same(+^($a +| $b), +^$a +& +^$b) };
law 'a +^ -1 is +^a',                     @i, -> $a { same($a +^ -1, +^$a) && same($a +& +^$a, 0) && same($a +| +^$a, -1) };
law 'a + b == (a +^ b) + 2 * (a +& b)',   pairs-of(@i, @i), -> $a, $b { equal($a + $b, ($a +^ $b) + 2 * ($a +& $b)) };
law 'a +| b == (a +^ b) + (a +& b)',      pairs-of(@i, @i), -> $a, $b { equal($a +| $b, ($a +^ $b) + ($a +& $b)) && equal($a + $b, ($a +| $b) + ($a +& $b)) };
law '(a +^ b) +^ b == a',                 pairs-of(@i, @i), -> $a, $b { same(($a +^ $b) +^ $b, $a) };
law 'absorption',                         pairs-of(@i, @i), -> $a, $b { same($a +& ($a +| $b), $a) && same($a +| ($a +& $b), $a) };
law 'on naturals, +& is no larger and +| no smaller', pairs-of(@n, @n), -> $a, $b { 0 <= ($a +& $b) <= min($a, $b) && max($a, $b) <= ($a +| $b) <= $a + $b };
law 'bitwise operators work digit by digit in base 2', pairs-of(@n, @n), -> $a, $b {
    my $w = max($a.msb // 0, $b.msb // 0) + 1; my @x = $a.polymod(|(2 xx $w)); my @y = $b.polymod(|(2 xx $w));
    my &value = -> @d { [+] @d.kv.map(-> $k, $v { $v * 2 ** $k }) };
    ('+&' => equal($a +& $b, value((@x Z* @y).list)), '+|' => equal($a +| $b, value((@x Zmax @y).list)), '+^' => equal($a +^ $b, value((@x Z!= @y).map(+*).list))) };

# Shifts.
law 'a +< n == a * 2 ** n',               pairs-of(@i, @s), -> $a, $n { same($a +< $n, $a * 2 ** $n) };
law 'a +> n == a div 2 ** n',             pairs-of(@i, @s), -> $a, $n { same($a +> $n, $a div 2 ** $n) };
law 'a negative shift goes the other way', pairs-of(@i, @s), -> $a, $n { same($a +< -$n, $a +> $n) && same($a +> -$n, $a +< $n) };
law 'shifts add up',                      triples-of(@i, @s, @s), -> $a, $m, $n { same(($a +< $m) +< $n, $a +< ($m + $n)) && same(($a +> $m) +> $n, $a +> ($m + $n)) };
law '(a +< n) +> n == a',                 pairs-of(@i, @s), -> $a, $n { same(($a +< $n) +> $n, $a) };
law 'shifting by zero changes nothing',   @i, -> $a { same($a +< 0, $a) && same($a +> 0, $a) };
law 'a shift left distributes over the bitwise operators', triples-of(@i, @i, @s), -> $a, $b, $n {
    same(($a +& $b) +< $n, ($a +< $n) +& ($b +< $n)) && same(($a +| $b) +< $n, ($a +< $n) +| ($b +< $n)) && same(($a +^ $b) +> $n, ($a +> $n) +^ ($b +> $n)) };
law 'a +& (2**n - 1) == a mod 2**n',      pairs-of(@i, @s), -> $a, $n { same($a +& (2 ** $n - 1), $a mod 2 ** $n) };
law 'a shifted far right is 0 or -1',     @i, -> $a { same($a +> 300, $a < 0 ?? -1 !! 0) };

# Numeric strings and other Cool values are taken as Ints.
law 'bitwise operators take numeric strings', pairs-of((-300 .. 300).list, (-300 .. 300).list), -> $a, $b {
    same("$a" +& "$b", $a +& $b) && same("$a" +| $b, $a +| $b) && same($a +^ "$b", $a +^ $b) && same("$a" +< 3, $a +< 3) };

# String bitwise operators work on the code points.
my @a = ascii-strings;
sub pad(@x, $n) { (flat @x, 0 xx ($n - @x)).list }
law '~| and ~^ are as long as the longer side, ~& as the shorter', pairs-of(@a, @a), -> $a, $b { my $n = max($a.chars, $b.chars);
    equal(($a ~| $b).chars, $n) && equal(($a ~^ $b).chars, $n) && equal(($a ~& $b).chars, min($a.chars, $b.chars)) };
law 'string bitwise operators are the numeric ones on each code point', pairs-of(@a, @a), -> $a, $b { my $n = max($a.chars, $b.chars);
    my @x = pad($a.ords, $n); my @y = pad($b.ords, $n);
    ('~&' => alike(($a ~& $b).ords.list, ($a.ords Z+& $b.ords).list), '~|' => alike(($a ~| $b).ords.list, (@x Z+| @y).list),
     '~^' => alike(($a ~^ $b).ords.list, (@x Z+^ @y).list)) };
law '(a ~^ b) ~^ b eq a for equal lengths', pairs-of(@a, @a), -> $a, $b { my $n = min($a.chars, $b.chars); my ($x, $y) = $a.substr(0, $n), $b.substr(0, $n);
    same-str(($x ~^ $y) ~^ $y, $x) };
law 'a ~& a eq a and a ~| a eq a',        @a, -> $a { same-str($a ~& $a, $a) && same-str($a ~| $a, $a) };

# Boolean bitwise operators.
my @v = 0, 1, 2, -1, '', 'a', '0', 0.0, 0e0, 1.5, True, False, Int, Any, Nil, (), (0,), [], [0], {}, 'False';
law '?& ?| ?^ are and, or and xor of the truth values', pairs-of(@v, @v), -> $a, $b {
    ('?&' => same($a ?& $b, ?$a && ?$b), '?|' => same($a ?| $b, ?$a || ?$b), '?^' => same($a ?^ $b, ?$a != ?$b)) };
law 'prefix ?^ is boolean negation',      @v, -> $a { same(?^$a, !$a) };
law '?& ?| ?^ commute and are associative', triples-of(@v, @v, @v), -> $a, $b, $c {
    same($a ?& $b, $b ?& $a) && same($a ?| $b, $b ?| $a) && same($a ?^ $b, $b ?^ $a)
    && same(($a ?& $b) ?& $c, $a ?& ($b ?& $c)) && same(($a ?^ $b) ?^ $c, $a ?^ ($b ?^ $c)) };

table 'bit', pairs-of((0, 1, -1, 5, -5, 255, 2**64, -(2**64), 2**100 + 1, 3.7, -3.7, '12', True), (0, 1, -1, 3, 12, 2**64 - 1, -(2**70), 2.9), :n(80)),
    -> $a, $b { ($a +& $b, $a +| $b, $a +^ $b, $a +< 2, $a +> 1).map({ show($_) }).join(' | ') }, :format({ $_ });

done-laws;
