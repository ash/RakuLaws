# Laws behind roast/S32-num/abs.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @reals = reals;

law 'abs(x) is x or -x by comparison with zero', @reals, -> $x { $x.abs == ($x < 0 ?? -$x !! $x) };
law 'abs(x) >= 0',                               @reals, -> $x { $x.abs >= 0 };
law 'abs keeps the type',                        @reals, -> $x { $x.abs.WHAT === $x.WHAT };
law 'x.abs is abs(x)',                           @reals, -> $x { same $x.abs, abs($x) };
law 'abs(NaN) is NaN',                           [NaN],  -> $x { is-nan abs($x) };
law 'abs of negative zero is positive zero',     [-0e0], -> $x { $x.abs == 0 && !is-neg-zero($x.abs) };

# Consequences.
law 'abs(abs(x)) == abs(x)',         @reals, -> $x { $x.abs.abs == $x.abs };
law 'abs(-x) == abs(x)',             @reals, -> $x { (-$x).abs == $x.abs };
law 'abs(x) == 0 only for x == 0',   @reals, -> $x { ($x.abs == 0) == ($x == 0) };
law 'abs(a*b) == abs(a) * abs(b)',   pairs-of(ints, rats), -> $a, $b { ($a * $b).abs == $a.abs * $b.abs };
law 'abs(a+b) <= abs(a) + abs(b)',   pairs-of((flat ints, small-rats), (flat ints, small-rats)),
    -> $a, $b { ($a + $b).abs <= $a.abs + $b.abs };

# Other types that have an abs.
law 'abs of a numeric string is abs of the number', ints, -> $n { abs(~$n) == abs($n) };
law 'abs(z)**2 is re**2 + im**2',                   complexes, -> $z { near $z.abs ** 2, $z.re ** 2 + $z.im ** 2 };

table 'abs', (flat @reals, NaN, -0e0), -> $x { $x.abs };

done-laws;
