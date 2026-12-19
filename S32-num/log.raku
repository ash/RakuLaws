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

done-laws;
