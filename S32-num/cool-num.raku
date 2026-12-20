# Laws behind roast/S32-num/cool-num.t, pi.t and real-bridge.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# A string that holds a number behaves as that number.
my @n = flat ints(:n(60)).grep(*.abs < 2 ** 60), (^80).map({ (rnd(20001) - 10000) / 100 }), 17, -17, 0, 3, 17.25;
my @p = (|@n.map(*.abs + 1), 3, 17).list;

law 'abs, sign and conj of a numeric string',  @n, -> $x {
    ('abs' => equal((~$x).abs, $x.abs), 'sign' => equal((~$x).sign, $x.sign), 'conj' => equal((~$x).conj, $x)) };
law 'the rounders of a numeric string',        @n, -> $x {
    ('floor' => equal((~$x).floor, $x.floor), 'ceiling' => equal((~$x).ceiling, $x.ceiling),
     'round' => equal((~$x).round, $x.round), 'truncate' => equal((~$x).truncate, $x.truncate)) };
law 'sqrt, log and exp of a numeric string',   @p.grep(* < 500).list, -> $x {
    ('sqrt' => near((~$x).sqrt, $x.sqrt), 'log' => near((~$x).log, $x.log), 'exp' => near((~$x).exp, $x.exp),
     'log10' => near((~$x).log10, $x.log10)) };
law 'two-argument forms take strings',         (|pairs-of(@p.grep(* < 50), (2 .. 9)), (3, 2), (17, 17), (42, 23)).List, -> $x, $b {
    ('log' => near((~$x).log(~$b), $x.log / $b.log) && near(log(~$x, ~$b), $x.log / $b.log), 'exp' => near((~$x).exp(~$b) / ($x * $b.log).exp, 1) ,
     'roots' => near((~$x).roots(~$b)[0], $x.roots($b)[0])) };
law 'arithmetic on numeric strings',           pairs-of(@n, @n), -> $a, $b {
    ('+' => equal(~$a + ~$b, $a + $b), '*' => equal(~$a * ~$b, $a * $b), '-' => equal(~$a - ~$b, $a - $b)) };
law 'the trigonometric functions take strings', @n.grep(*.abs < 100).list, -> $x {
    ('sin' => near((~$x).sin, $x.sin), 'cos' => near((~$x).cos, $x.cos), 'atan' => near((~$x).atan, $x.atan)) };
law 'a numeric string is not a number until asked', @n, -> $x { (~$x) !~~ Numeric && equal((~$x).Numeric, $x) };
law 'an array in numeric context is its length', (0 .. 12).list, -> $k { my @a = ^$k;
    ('abs' => equal(@a.abs, $k), '+' => equal(@a + 1, $k + 1), 'sqrt' => equal(@a.sqrt, $k.sqrt)) };

# A class that only says how to become a number.
class Wrapped is Cool { has $.v; method Numeric { $!v } }
law 'a Cool object uses its Numeric',          @p.grep(* < 500).list, -> $x { my $w = Wrapped.new(v => $x);
    ('abs' => equal($w.abs, $x.abs), 'sqrt' => near($w.sqrt, $x.sqrt), 'log' => near($w.log, $x.log),
     'floor' => equal($w.floor, $x.floor), 'sign' => equal($w.sign, $x.sign)) };

# A class that does Real by saying what Num it is.
class Bridged does Real { has $.v; method Bridge { $!v.Num } }
my @b = (^120).map({ (rnd(20001) - 10000) / 16 }).list;
law 'a Real class compares through its Bridge', pairs-of(@b, @b), -> $x, $y { my ($p, $q) = Bridged.new(v => $x), Bridged.new(v => $y);
    ('<' => ($p < $q) == ($x < $y), '==' => ($p == $q) == ($x == $y), '<=>' => ($p <=> $q) === ($x.Num <=> $y.Num)) };
law 'a Real class does arithmetic through its Bridge', pairs-of(@b, @b), -> $x, $y { my ($p, $q) = Bridged.new(v => $x), Bridged.new(v => $y);
    ('+' => equal($p + $q, $x + $y), '-' => equal($p - $q, $x - $y), '*' => equal($p * $q, $x * $y),
     '+ Int' => equal($p + 1, $x + 1), 'negate' => equal(-$p, -$x)) };
law 'a Real class has the methods of a real',  @b, -> $x { my $p = Bridged.new(v => $x);
    ('abs' => equal($p.abs, $x.abs), 'sign' => equal($p.sign, $x.sign), 'floor' => equal($p.floor, $x.floor),
     'ceiling' => equal($p.ceiling, $x.ceiling), 'round' => equal($p.round, $x.round), 'truncate' => equal($p.truncate, $x.truncate),
     'exp' => near($p.exp, $x.exp), 'Int' => equal($p.Int, $x.Int), 'Num' => equal($p.Num, $x.Num)) };

# pi, tau and e.
law 'pi is the Num nearest to pi',             [1], -> $ { pi === 3.141592653589793e0 && π === pi };
law 'tau is 2 * pi',                           [1], -> $ { tau === 2 * pi && τ === tau };
law 'e is the Num nearest to e',               [1], -> $ { e === 2.718281828459045e0 && 𝑒 === e && near(log(e), 1) };
law 'sin(pi) is 0 and cos(pi) is -1',          [1], -> $ { near(sin(pi), 0, :tol(1e-15)) && cos(pi) == -1 };
law 'pi and tau work as terms in arithmetic',  (1 .. 20).list, -> $k { 3 + pi == pi + 3 && near(sin($k * tau), 0, :tol(1e-12)) };

table 'cool-string', ('12', ' 12', '12 ', '1_0', '0x10', '1e2', '1/3', '-5', '+5', '', ' ', 'abc', '12abc', '1.5.2', 'Inf', '-Inf', 'NaN', '3+4i', '１２', '½'),
    -> $s { $s.abs };
table 'cool-numeric', ('12', ' 12', '12 ', '1_0', '0x10', '1e2', '1/3', '-5', '+5', '', ' ', 'abc', '12abc', '1.5.2', 'Inf', '-Inf', 'NaN', '3+4i', '１２', '½', '1 000', '0b12', '.5', '5.', '1e', '--5', '0x', '1__0', '_1', '1_'),
    -> $s { $s.Numeric };

done-laws;
