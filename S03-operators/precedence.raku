# Laws behind roast/S03-operators/precedence.t, nesting.t and reduce-le1arg.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @i = (-9 .. 9).list;
my @p = (1 .. 5).list;
my @iii = triples-of(@i, @i, @i);
my @s = ascii-strings(:n(40));
my @v = 0, 1, 2, '', 'a', Int, 3.5;

law 'multiplication binds tighter than addition', @iii, -> $a, $b, $c { same($a + $b * $c, $a + ($b * $c)) && same($a * $b + $c, ($a * $b) + $c) && same($a - $b * $c, $a - ($b * $c)) && same($a + $b % ($c || 1), $a + ($b % ($c || 1))) };
law 'addition and subtraction go left to right', @iii, -> $a, $b, $c { same($a - $b - $c, ($a - $b) - $c) && same($a - $b + $c, ($a - $b) + $c) && same($a * $b div ($c || 1), ($a * $b) div ($c || 1)) };
law 'exponentiation binds tighter than unary minus, and goes right to left', triples-of(@i, (0 .. 3).list, (0 .. 3).list), -> $a, $b, $c {
    same(-$a ** 2, -($a ** 2)) && same($a ** $b ** $c, $a ** ($b ** $c)) && same(2 * $a ** 2, 2 * ($a ** 2)) && same($a ** 2 * 2, ($a ** 2) * 2) };
law 'unary operators bind tighter than binary', @iii, -> $a, $b, $c { same(-$a + $b, (-$a) + $b) && same(-$a * $b, (-$a) * $b) && same(!$a == $b, (!$a) == $b) && same(+^$a +& $b, (+^$a) +& $b) && same(?$a + 1, (?$a) + 1) };
law 'increments bind tighter than exponentiation', pairs-of(@p, @p), -> $a, $b { my $x = $a; my $r = $x++ ** 2; my $y = $a; my $s = ++$y ** 2; same($r, $a ** 2) && same($s, ($a + 1) ** 2) };
law 'method calls bind tighter than prefixes', @i, -> $a { same(-$a.abs, -($a.abs)) && same(!$a.Bool, !($a.Bool)) && same(-$a.succ, -($a + 1)) };
law 'x and ~ : replication is tighter than concatenation, + tighter than both', triples-of(@s, @s, (0 .. 3).list), -> $a, $b, $n {
    same($a ~ $b x $n, $a ~ ($b x $n)) && same($a x $n ~ $b, ($a x $n) ~ $b) && same($a x $n + 1, $a x ($n + 1)) && same($a ~ $n + 1, $a ~ ($n + 1)) };
law 'bitwise and shifts: +& with *, +| with +', @iii, -> $a, $b, $c { same($a +| $b +& $c, $a +| ($b +& $c)) && same($a + $b +& $c, $a + ($b +& $c)) && same($a +| $b + $c, ($a +| $b) + $c) && same($a * $b +< 1, ($a * $b) +< 1) };
law 'comparisons bind looser than arithmetic and tighter than && and ||', @iii, -> $a, $b, $c {
    same($a + $b < $c * 2, ($a + $b) < ($c * 2)) && same($a < $b && $b < $c, ($a < $b) && ($b < $c)) && same($a == $b || $b == $c, ($a == $b) || ($b == $c)) && same($a ~ $b eq $c ~ $b, ($a ~ $b) eq ($c ~ $b)) };
law '&& binds tighter than ||, || tighter than the ternary, the ternary tighter than assignment', triples-of(@v, @v, @v), -> $a, $b, $c {
    ($a || $b && $c) === ($a || ($b && $c)) && ($a && $b || $c) === (($a && $b) || $c) && ($a || $b ?? 1 !! 2) === (($a || $b) ?? 1 !! 2) && (my $t = $a ?? $b !! $c) === ($a ?? $b !! $c)
    && ($a // $b || $c) === (($a // $b) || $c) && ($a ^^ $b || $c) === (($a ^^ $b) || $c) };
law 'the word forms are looser than assignment and than the symbol forms', triples-of(@v, @v, @v), -> $a, $b, $c {
    my ($n, $m) = 0, 0; my $x = $a or $n++; my $y = ($a or $b); my $z = $a || $b; my $w = $a and $m++;
    $x === $a && $n == (!$a).Int && $y === ($a || $b) && $z === ($a || $b) && $w === $a && $m == (?$a).Int && ($a or $b and $c) === ($a || ($b && $c)) && (not $a || $b) === !($a || $b) && (so $a && $b) === ?($a && $b)
    && ($a || $b and $c) === (($a || $b) && $c) };
law 'the comma is looser than assignment, and tighter than the list operators', @iii, -> $a, $b, $c { my $n = 0; my $x = $a, $n++; my @l = $a, $b, $c; my ($p, $q) = $a + 1, $b * 2;
    same($x, $a) && $n == 1 && equal(+@l, 3) && same($p, $a + 1) && same($q, $b * 2) && alike((1, 2 X+ $a, $b).List, ((1, 2) X+ ($a, $b)).List) && alike(($a, $b Z $c, $a).List, (($a, $b) Z ($c, $a)).List) };
law 'the range operator is looser than + and tighter than comparison and comma', pairs-of(@p, @p), -> $a, $b {
    alike($a .. $a + $b, $a .. ($a + $b)) && alike(($a + 1 .. $b + 7).list, (($a + 1) .. ($b + 7)).list) && equal((0 .. $a, 9).elems, 2) && alike(^$a + 1, (^$a) + 1) && equal((^$a).elems, $a) };
law '=> is tighter than the comma; and has an item on each side', triples-of(@i, @i, @i), -> $a, $b, $c { my @l = $a => $b, $c; equal(+@l, 2) && @l[0] ~~ Pair && same(@l[0].value, $b)
    && alike(($a => $b + $c), ($a => ($b + $c))) && alike(($a => $b => $c), ($a => ($b => $c))) };
law 'junction operators: & binds tighter than |, both looser than +', @iii, -> $a, $b, $c { same(so(0 == $a + 1 | $b & $c), so(0 == (($a + 1) | ($b & $c)))) };
law 'parentheses and brackets nest any depth', @iii, -> $a, $b, $c { same(((($a + $b)) * (($c))), ($a + $b) * $c) && same([[$a, [$b]], [[[$c]]]][1][0][0][0], $c) && same({ x => { y => [$a, { z => $b }] } }<x><y>[1]<z>, $b)
    && same((($a, ($b, $c)))[1][1], $c) && same(do { do { do { $a } } }, $a) && same(({ { $^x + $b }($^y) })($a), $a + $b) };
law 'quotes and blocks nest inside each other', pairs-of(@i, @s), -> $a, $s { same-str("a{ "b{ "c{ $a }c" }b" }a", "abc{$a}cba") && same-str("{ $s ~ "{ $a + 1 }" }", $s ~ ($a + 1)) && same-str("<{ '}' }>", '<}>')
    && same-str('{' ~ "{ '{' }" ~ '}', '{{}') };

# A reduction of no arguments gives the identity of the operator; of one, that argument.
my @x = flat ints(:n(40)), small-rats(:n(40));
law '[op] () is the identity element',       pairs-of(@x, ints(:n(40))), -> $a, $n {
    ('+' => same(([+] ()), 0) && same($a + [+](), $a), '*' => same(([*] ()), 1) && same($a * [*](), $a), '~' => same(([~] ()), '') && same(~$a ~ [~](), ~$a),
     '**' => same(([**] ()), 1), '-' => same(([-] ()), 0), 'min' => equal(([min] ()), Inf) && same($a min [min](), $a), 'max' => equal(([max] ()), -Inf) && same($a max [max](), $a),
     '+&' => same(([+&] ()), -1) && same($n +& [+&](), $n), '+|' => same(([+|] ()), 0) && same($n +| [+|](), $n), '+^' => same(([+^] ()), 0) && same($n +^ [+^](), $n),
     '&&' => same(([&&] ()), True) && same(([&&] ()) && $a, $a), '||' => same(([||] ()), False) && same(([||] ()) || $a, $a), '^^' => same(([^^] ()), False), '//' => !([//] ()).defined,
     ',' => alike(([,] ()), ()), 'Z' => equal(([Z] ()).elems, 0), 'X' => equal(([X] ()).elems, 0), '?|' => same(([?|] ()), False), '?&' => same(([?&] ()), True), '?^' => same(([?^] ()), False),
     '~|' => same(([~|] ()), ''), '~^' => same(([~^] ()), '')) };
law '[op] of nothing is True for every comparison', [1], -> $ {
    ([<] ()) === True && ([<=] ()) === True && ([>] ()) === True && ([>=] ()) === True && ([==] ()) === True && ([!=] ()) === True && ([eq] ()) === True && ([ne] ()) === True
    && ([lt] ()) === True && ([le] ()) === True && ([gt] ()) === True && ([ge] ()) === True && ([===] ()) === True && ([eqv] ()) === True && ([~~] ()) === True
    && ([before] ()) === True && ([after] ()) === True && ([=:=] ()) === True };
law '[op] of one argument is that argument', @x, -> $a {
    ('+' => same(([+] $a), $a), '*' => same(([*] $a), $a), '-' => same(([-] $a), $a), '/' => same(([/] $a), $a), '**' => same(([**] $a), $a), 'min' => same(([min] $a), $a), 'max' => same(([max] $a), $a),
     '%' => same(([%] $a), $a), '&&' => same(([&&] $a), $a), '||' => same(([||] $a), $a), '//' => same(([//] $a), $a), '^^' => same(([^^] $a), $a), '~' => same(([~] $a), ~$a),
     ',' => alike(([,] $a), ($a,)), 'x' => same(([x] $a), ~$a)) };
law '[op] of one argument is True for every comparison', @x, -> $a {
    ([<] $a) === True && ([<=] $a) === True && ([>] $a) === True && ([==] $a) === True && ([!=] $a) === True && ([eq] $a) === True && ([ne] $a) === True && ([lt] $a) === True
    && ([===] $a) === True && ([eqv] $a) === True && ([~~] $a) === True && ([before] $a) === True && ([after] $a) === True };
law 'operators with no identity fail on nothing', [1], -> $ { my @r = ([/] ()), ([%] ()), ([x] ()), ([gcd] ()), ([xx] ()), ([%%] ()), ([+<] ()); my $ok = so @r.all ~~ Failure; .defined for @r;
    $ok && so @r.map(*.exception).all ~~ X::NoZeroArgMeaning };

done-laws;
