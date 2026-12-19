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
law 'x ** y is exp(y * log(x))',         pairs-of(tame-nums.grep(* < 1000), (^80).map({ (rnd(801) - 400) / 100 })),
    -> $x, $y { near $x ** $y, exp($y * log($x)), :tol(1e-8) };
law 'x ** -y is 1 / x ** y',             pairs-of(tame-nums.grep(* < 1000), (^80).map({ rnd(400) / 100 })),
    -> $x, $y { near $x ** -$y, 1 / $x ** $y };
law 'Num ** Int is a Num',               pairs-of(tame-nums, (-3 .. 3)), -> $x, $n { ($x ** $n) ~~ Num };

my @special = 0, 1, -1, 2, -8, 0.5, 2.5, 1/3, 0e0, -0e0, 1e0, 2.5e0, -2.5e0, Inf, -Inf, NaN, 4553535345364535345634543534;
table 'pow', (@special X @special).map(*.list).list, -> $x, $y { $x ** $y }, :format(&rounded);

done-laws;
