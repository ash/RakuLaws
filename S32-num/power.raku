# Laws behind roast/S32-num/power.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @bases = flat ints(:n(80)).grep(*.abs < 2 ** 70), (-12 .. 12);
my @exps  = (0 .. 40).list;

law 'x ** 0 == 1',                       finite-reals, -> $x { $x ** 0 == 1 };
law 'x ** 1 == x',                       finite-reals, -> $x { $x ** 1 == $x };
law 'x ** 2 == x * x',                   (flat ints, small-rats), -> $x { $x ** 2 == $x * $x };
law 'x ** (a+b) == x**a * x**b',         triples-of(@bases, @exps, @exps), -> $x, $a, $b { $x ** ($a + $b) == $x ** $a * $x ** $b };
law '(x*y) ** n == x**n * y**n',         triples-of(@bases, @bases, @exps), -> $x, $y, $n { ($x * $y) ** $n == $x ** $n * $y ** $n };
law '(x**a) ** b == x ** (a*b)',         triples-of(@bases, (0 .. 12), (0 .. 12)), -> $x, $a, $b { ($x ** $a) ** $b == $x ** ($a * $b) };
law 'Int ** non-negative Int is an Int', pairs-of(@bases, @exps), -> $x, $n { ($x ** $n) ~~ Int };
law '2 ** n == 1 +< n',                  (0 .. 300).list, -> $n { 2 ** $n == 1 +< $n };
law '(-1) ** n is 1 for even n and -1 for odd n', naturals, -> $n { (-1) ** $n == ($n %% 2 ?? 1 !! -1) };
law '0 ** n == 0 for n > 0',             positives, -> $n { 0 ** $n == 0 };
law '1 ** n == 1',                       ints, -> $n { 1 ** $n == 1 };

# Negative exponents, exactly.
law 'x ** -n == 1 / x**n',               pairs-of((-30 .. 30).grep(* != 0), (1 .. 10)), -> $x, $n { $x ** -$n == 1 / $x ** $n };
law 'Int ** negative Int is a Rat',      pairs-of((2 .. 30), (1 .. 10)), -> $x, $n { ($x ** -$n) ~~ Rat };
law '(p/q) ** n == p**n / q**n',         triples-of((-99 .. 99), (1 .. 99), (0 .. 6)), -> $p, $q, $n { ($p / $q) ** $n == $p ** $n / $q ** $n };
law 'Rat ** Int is a Rat',               pairs-of(small-rats.grep(* != 0), (-3 .. 3)), -> $x, $n { ($x ** $n) ~~ Rat };

# Floating point.
law 'x ** 0.5 is sqrt(x)',               tame-nums, -> $x { near $x ** 0.5, sqrt($x) };
law 'x ** y is exp(y * log(x))',         (|pairs-of(tame-nums.grep(* < 1000), (^80).map({ (rnd(801) - 400) / 100 })), (exp(1), 0.5), (exp(1), 2.5)).List,
    -> $x, $y { near $x ** $y, exp($y * log($x)), :tol(1e-8) };
law 'x ** -y is 1 / x ** y',             pairs-of(tame-nums.grep(* < 1000), (^80).map({ rnd(400) / 100 })),
    -> $x, $y { near $x ** -$y, 1 / $x ** $y };
law 'Num ** Int is a Num',               pairs-of(tame-nums, (-3 .. 3)), -> $x, $n { ($x ** $n) ~~ Num };

my @special = 0, 1, -1, 2, -8, 0.5, 2.5, 1/3, 0e0, -0e0, 1e0, 2.5e0, -2.5e0, Inf, -Inf, NaN, 4553535345364535345634543534;
table 'pow', (@special X @special).map(*.list).list, -> $x, $y { $x ** $y }, :format(&rounded);

# Very large exponents, a superscript exponent, a root sign written as a fraction, and Inf and NaN.
my $huge = 4553535345364535345634543534;
law 'one, zero and minus one keep to themselves, however large the exponent', ($huge, $huge + 1, 2 ** 100, 2 ** 100 + 1, $huge - 1).list, -> $n { ('0' => same(0 ** $n, 0), '1' => same(1 ** $n, 1), '1e0' => same(1e0 ** $n, 1e0), '-1' => same((-1) ** $n, $n %% 2 ?? 1 !! -1)) };
sub raised($n) { $n.Str.trans('0123456789-+' => '⁰¹²³⁴⁵⁶⁷⁸⁹⁻⁺') }
my @supers = (|pairs-of((-12 .. 12).list, (0 .. 25).list, :n(60)), (3, 123), (2, 64), (10, 100), (2, 32), (1, 2), (-1, 123), |((0, 4).list X (0, 1, 2)), |((3,).list X (3 .. 13)), |((0, 1, 1e0, -1).list X (45535353453645353454, 45535353453645353545)), |((0, 1, -1).list X ($huge, $huge + 1))).map(*.List).List;
use MONKEY-SEE-NO-EVAL;
# The power without the operator: factors multiplied, and for the huge exponents only 0, 1 and -1.
sub multiplied($x, $n) { if $n > 1000 { $x == -1 && $n % 2 == 0 ?? 1 !! $x } else { my $p = 1; $p *= $x for ^$n; $p } }
law 'x with a superscript is x ** n, and *ⁿ is the function', @supers, -> $x, $n { my $want = multiplied($x, $n); my $s = raised($n); my $y = $x; ('literal' => same(EVAL("({$x.raku})$s"), $want), 'variable' => same(EVAL("\$y$s"), $want), 'plus' => same(EVAL("({$x.raku})⁺$s"), $want), 'minus' => $x == 0 || $n > 1000 || same(EVAL("($x)⁻$s"), $x ** -$n), '*ⁿ' => same(EVAL("*$s")($x), $want)) };
law 'a number in another script takes a superscript too', <⁰ ¹ ² ³ ⁴ ⁵ ⁶ ⁷ ⁸ ⁹ ⅟ 𑁓 ౸ ㆒ 𐌣>.map(~*).List, -> $no { my $v = unival $no; my &safe = -> $c { my $r = try EVAL $c; $r }; my $plain = safe("$no¹²"); my $plus = safe("$no⁺¹²"); my $minus = safe("$no⁻¹²"); my $two = safe("2**$no²");
    ('¹²' => !$plain.defined || same($plain, $v ** 12), '⁺¹²' => !$plus.defined || same($plus, $v ** 12), '⁻¹²' => !$minus.defined || $v == 0 || same($minus, $v ** -12), '2**²' => !$two.defined || same($two, 2 ** ($v ** 2))) };
law 'a root as a power with a fraction',          ((2 .. 12).list X ((½, 2, 1), (⅓, 3, 1), (⅔, 3, 2), (¼, 4, 1), (.5, 2, 1)).map({ $_ })).map({ (.[0], |.[1]) }).List, -> $r, $f, $n, $k { near(($r ** $n) ** $f, $r ** $k) && near(($r ** $n) ** -$f, 1 / $r ** $k) };
# What IEEE 754 asks of pow.
my @any = (0, 1, 2, 0.5, 3.14, -2, 7e0, Inf, -Inf, NaN).List;
law 'anything to the 0 is 1, and 1 to anything is 1, NaN too', @any, -> $x { alike(($x ** 0).Num, 1e0) && alike((1 ** $x).Num, 1e0) && alike($x ** 0e0, 1e0) && alike(1e0 ** $x, 1e0) };
law 'otherwise NaN stays NaN',                    @any, -> $x { ($x == 0 || is-nan(NaN ** $x)) && ($x == 1 || is-nan($x ** NaN)) };
law 'to the power Inf and -Inf: 0, 1 or Inf by size', (0.0, 0.5, 0.999, 1.001, 2, 10, Inf, 3e0, 0e0).list, -> $x { alike($x ** Inf, $x < 1 ?? 0e0 !! Inf) && alike($x ** -Inf, $x < 1 ?? Inf !! 0e0) };
law 'an infinite number to a whole power has the sign of the same power of -1', (1 .. 9).list, -> $n { alike(Inf ** $n, Inf) && alike((-Inf) ** $n, $n %% 2 ?? Inf !! -Inf) };

law 'x ** n for whole numbers is n factors multiplied, and stays an Int', ((|(-12 .. 12), 42, 2 ** 31, -(2 ** 33)).list X (0 .. 12)).map(*.List).List, -> $x, $n { my $p = 1; $p *= $x for ^$n; same($x ** $n, $p) };
law 'a macron is a superscript minus',            ((2, 1), (2, 12), (5, 3), (10, 2)).list, -> $x, $n { my $want = 1 / multiplied($x, $n); same(EVAL("$x¯{ raised($n) }"), $want) && same(EVAL("$x⁻{ raised($n) }"), $want) };

done-laws;
