# Laws behind roast/S32-num/log.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @pos = flat tame-nums, (1 .. 40), rats.map(*.abs).grep(* > 0), positives(:n(60)).grep(* < 2 ** 200);
my @bases = 2, 3, 10, 0.5, 1.5e0, 7/3;

law 'log(1) is 0',                     [1, 1.0, 1e0], -> $x { log($x) == 0 && log2($x) == 0 && log10($x) == 0 };
law 'log(x) is a Num',                 @pos, -> $x { log($x) ~~ Num };
law 'x.log is log(x)',                 @pos, -> $x { same $x.log, log($x) };
law 'log(exp(x)) is x',                (^150).map({ (rnd(4001) - 2000) / 100 }).list, -> $x { near log(exp($x)), $x };
law 'log(a*b) is log(a) + log(b)',     pairs-of(tame-nums, tame-nums), -> $a, $b { near log($a * $b), log($a) + log($b) };
law 'log(1/x) is -log(x)',             tame-nums, -> $x { near log(1 / $x), -log($x) };
law 'log(x**n) is n * log(x)',         pairs-of(tame-nums.grep(* < 100), (1 .. 12)), -> $x, $n { near log($x ** $n), $n * log($x) };
law 'log is monotonic',                pairs-of(@pos, @pos), -> $a, $b { $a > $b || log($a) <= log($b) };
law 'log(x, b) is log(x) / log(b)',    pairs-of(@pos, @bases), -> $x, $b { near log($x, $b), log($x) / log($b) };
law 'x.log(b) is log(x, b)',           pairs-of(@pos, @bases), -> $x, $b { near $x.log($b), log($x, $b) };
law 'log2(x) is log(x) / log(2)',      @pos, -> $x { near log2($x), log($x) / log(2) };
law 'log10(x) is log(x) / log(10)',    @pos, -> $x { near log10($x), log($x) / log(10) };
law 'log2(2**n) is n',                 (-300 .. 300).list, -> $n { near log2(2e0 ** $n), $n };
law 'log10(10**n) is n',               (0 .. 300).list, -> $n { near log10(10 ** $n), $n };
law 'log of a string is log of the number', (1 .. 50).list, -> $n { near log(~$n), log($n) };

law 'log(0) is -Inf',                  [0, 0.0, 0e0], -> $x { log($x) == -Inf && log10($x) == -Inf && log2($x) == -Inf };
law 'log(Inf) is Inf',                 [Inf], -> $x { log($x) == Inf && log2($x) == Inf && log10($x) == Inf };
law 'log(NaN) is NaN',                 [NaN], -> $x { is-nan(log($x)) && is-nan(log2($x)) && is-nan(log10($x)) };

# An Int too large for a Num still has a logarithm.
law 'log(10**n) is n * log(10), however large', (300, 308, 309, 400, 1000, 5000), -> $n { near log(10 ** $n), $n * log(10) };

table 'log',   (flat @pos, 0, -1, -2.5, -0e0, Inf, -Inf, NaN, 10 ** 400), -> $x { log($x) },   :format(&rounded);
table 'log2',  (flat @pos, 0, -1, Inf, -Inf, NaN),                         -> $x { log2($x) },  :format(&rounded);
table 'log10', (flat @pos, 0, -1, Inf, -Inf, NaN),                         -> $x { log10($x) }, :format(&rounded);
table 'log-base', pairs-of(@pos, (flat @bases, 1, 0, -2, Inf)), -> $x, $b { log($x, $b) }, :format(&rounded);

# The logarithm as a series: ln m = 2 (t + t**3/3 + t**5/5 ...) with t = (m - 1) / (m + 1), after halving or doubling into 2/3 .. 4/3.
sub area($m) { my $t = ($m - 1) / ($m + 1); my $sum = 0e0; my $p = $t.Num; for 0 .. 25 -> $k { $sum += $p / (2 * $k + 1); $p *= $t * $t }; 2 * $sum }
my $ln2 = 2 * area(4/3) + area(9/8);
sub by-series($x is copy) { $x = $x.Num; my $k = 0; while $x > 4/3 { $x = $x / 2; $k++ }; while $x < 2/3 { $x = $x * 2; $k-- }; area($x) + $k * $ln2 }
my $ln10 = by-series(10);
law 'log, log2 and log10 are their series, as sub and method, of a number or a string', (5, 0.1, 2, 8, 10, 42, 100, 1/3, 2.5e0, 1e-5, 12345.678e0, |tame-nums(:n(40))).List, -> $x { my $l = by-series($x);
    ('log' => near(log($x), $l) && near($x.log, $l) && near(log($x.Num.Str), $l) && near($x.Num.Str.log, $l), 'log2' => near(log2($x), $l / $ln2) && near($x.log2, $l / $ln2) && near($x.Num.Str.log2, $l / $ln2) && near(log2($x.Num.Str), $l / $ln2), 'log10' => near(log10($x), $l / $ln10) && near($x.log10, $l / $ln10) && near($x.Num.Str.log10, $l / $ln10) && near(log10($x.Num.Str), $l / $ln10)) };
law 'log(x, b) is the quotient of the series, of numbers and of strings', (|((8, 2), (42, 23), (17, 17), (100, 10), (0.1, 5)), |pairs-of((5, 8, 42, 1/3, 2.5e0, 1000).list, (2, 10, 23, 0.5, 7/3).list, :n(40))).List, -> $x, $b { my $want = by-series($x) / by-series($b);
    ('sub' => near(log($x, $b), $want), 'method' => near($x.log($b), $want), 'strings' => near(log($x.Num.Str, $b.Num.Str), $want) && near($x.Num.Str.log($b.Num.Str), $want)) };
# Roast log.t:114, a TODO for Rakudo.
law 'log10 of 10**n is n, however large n',       (2, 15, 300, 308, 309, 1000, 5000), -> $n { near((10 ** $n).log10, $n) && near(log10(10 ** $n), $n) };

done-laws;
