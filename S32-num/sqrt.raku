# Laws behind roast/S32-num/sqrt.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @pos = flat naturals, rats.map(*.abs), tame-nums, 2, 5, 42, 1/42, 1e2;

law 'sqrt(x)**2 is x',            @pos, -> $x { near $x.sqrt ** 2, $x };
law 'sqrt(x) >= 0',               @pos, -> $x { $x.sqrt >= 0 };
law 'sqrt(x) is a Num',           @pos, -> $x { $x.sqrt ~~ Num };
law 'x.sqrt is sqrt(x)',          @pos, -> $x { same $x.sqrt, sqrt($x) };
law 'sqrt(x*x) is abs(x)',        (flat ints, small-rats, tame-nums), -> $x { near sqrt($x * $x), $x.abs };
law 'sqrt is monotonic',          pairs-of(@pos, @pos), -> $a, $b { $a > $b || $a.sqrt <= $b.sqrt };
law 'sqrt(a*b) is sqrt(a) * sqrt(b)', pairs-of(tame-nums, tame-nums), -> $a, $b { near sqrt($a * $b), $a.sqrt * $b.sqrt };
law 'sqrt of a perfect square is exact below 2**52', (^300).map({ rnd(2 ** 26) }).list, -> $n { sqrt($n * $n) == $n };

law 'sqrt(0) is 0, sqrt(1) is 1',          [0, 1, 0.0, 1.0, 0e0, 1e0], -> $x { $x.sqrt == $x };
law 'sqrt(NaN) is NaN',                    [NaN],  -> $x { is-nan sqrt($x) };
law 'sqrt(Inf) is Inf',                    [Inf],  -> $x { sqrt($x) == Inf };
law 'sqrt keeps the sign of a Num zero',   [-0e0], -> $x { is-neg-zero sqrt($x) };

law 'sqrt(z)**2 is z for complex z',       complexes, -> $z { near sqrt($z) ** 2, $z, :tol(1e-7) };
law 'the complex square root has a non-negative real part', complexes, -> $z { sqrt($z).re >= 0 };

table 'sqrt', (flat reals, NaN), -> $x { $x.sqrt }, :format(&rounded);

done-laws;
