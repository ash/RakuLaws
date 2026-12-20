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

# The power series, so that the value rests on no other function.
sub series($z) { my $sum = 0e0 + 0i; my $term = 1e0 + 0i; for 1 .. 90 -> $k { $sum += $term; $term *= $z / $k }; $sum }
my $pi = 312689/99532;
law 'exp(z) is its power series, for an Int, Rat, Num and Complex, as sub and method', (|(5, 5.0, 5e0, 0, 0.0, 0e0, -1, 1, -1.0, 2.5, 0.5, 4.605170185988091e0), |(1i, -1i).map(* * $pi), |(1 .. 20).map({ |(1i * (2.0 * $pi / $_), -1i * (2.0 * $pi / $_)) }), 1+2i, -2-1.5i).List, -> $z { my $want = series($z); my $w = $z ~~ Complex ?? $want !! $want.re;
    ('sub' => near(exp($z), $w, :tol(1e-11)), 'method' => near($z.exp, $w, :tol(1e-11)), 'type' => exp($z).WHAT === ($z ~~ Complex ?? Complex !! Num)) };
law 'exp(n, b) for a whole n is b that many times, or one over it, whatever type n comes in', ((-5 .. 8).list X (2, 3, 10, 1/2, 1.5e0)).map(*.List).List, -> $n, $b { my $p = 1; $p *= $b for ^$n.abs; $p = 1 / $p if $n < 0;
    (|($n, $n.Rat, $n.Num, $n.FatRat).map({ .^name => near(.exp($b) / $p, 1) && near(exp($_, $b) / $p, 1) })) };

done-laws;
