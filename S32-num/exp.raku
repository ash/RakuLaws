# Laws behind roast/S32-num/exp.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @x = flat (^150).map({ (rnd(4001) - 2000) / 100 }), (-5 .. 5), (^50).map({ (rnd(4001) - 2000) / 100e0 });
my @bases = 0.5, 2, 3, 10, 1.5e0, 7/3;

law 'exp(0) is 1',                       [0, 0.0, 0e0], -> $x { exp($x) == 1 };
law 'exp(x) > 0',                        @x, -> $x { exp($x) > 0 };
law 'exp(x) is a Num',                   @x, -> $x { exp($x) ~~ Num };
law 'x.exp is exp(x)',                   @x, -> $x { same $x.exp, exp($x) };
law 'exp(a+b) is exp(a) * exp(b)',       pairs-of(@x, @x), -> $a, $b { near exp($a + $b), exp($a) * exp($b) };
law 'exp(-x) is 1 / exp(x)',             @x, -> $x { near exp(-$x), 1 / exp($x) };
law 'exp is monotonic',                  pairs-of(@x, @x), -> $a, $b { $a > $b || exp($a) <= exp($b) };
law 'exp(log(x)) is x',                  tame-nums, -> $x { near exp(log($x)), $x };
law 'exp(x, b) is b ** x',               pairs-of(@x.grep(*.abs < 8), @bases), -> $x, $b { near exp($x, $b), $b ** $x };
law 'x.exp(b) is exp(x, b)',             pairs-of(@x.grep(*.abs < 8), @bases), -> $x, $b { near $x.exp($b), exp($x, $b) };
law 'exp(Inf) is Inf, exp(-Inf) is 0',   [1], -> $ { exp(Inf) == Inf && exp(-Inf) == 0 };
law 'exp(NaN) is NaN',                   [NaN], -> $x { is-nan exp($x) };

# Euler's formula.
my @t = (^150).map({ (rnd(20001) - 10000) / 1000 });
law 'exp(i*t) is cos(t) + i*sin(t)',     @t, -> $t { near exp(i * $t), cos($t) + i * sin($t) };
law 'exp(i*t) * exp(-i*t) is 1',         @t, -> $t { near exp(i * $t) * exp(-i * $t), 1 };
law 'exp(z + w) is exp(z) * exp(w)',     pairs-of(complexes.grep(*.abs < 20), complexes.grep(*.abs < 20)),
    -> $z, $w { near exp($z + $w), exp($z) * exp($w), :tol(1e-7) };

table 'exp', (flat @x, 709, 710, -745, -746, 1e3, Inf, -Inf, NaN), -> $x { exp($x) }, :format(&rounded);
table 'exp-base', pairs-of(@x.grep(*.abs < 8), (flat @bases, 0, 1, -2, Inf, NaN)), -> $x, $b { exp($x, $b) }, :format(&rounded);

done-laws;
