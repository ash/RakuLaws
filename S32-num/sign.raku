# Laws behind roast/S32-num/sign.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @reals = (|reals, 100, -100, 3/2, -3/2, 1.5e0, -1.5e0, 1.5e1, -1.5e1).List;

law 'sign(x) is -1, 0 or 1 by comparison with zero', @reals, -> $x { $x.sign == ($x < 0 ?? -1 !! $x == 0 ?? 0 !! 1) };
law 'sign(x) is an Int',                             @reals, -> $x { $x.sign ~~ Int };
law 'x.sign is sign(x)',                             @reals, -> $x { $x.sign === sign($x) };
law 'sign(NaN) is NaN',                              [NaN],  -> $x { is-nan sign($x) };

# Consequences.
law 'sign(-x) == -sign(x)',           @reals, -> $x { (-$x).sign == -$x.sign };
law 'sign(x) * abs(x) == x',          @reals, -> $x { $x.sign * $x.abs == $x };
law 'sign(sign(x)) == sign(x)',       @reals, -> $x { $x.sign.sign == $x.sign };
law 'sign(a*b) == sign(a) * sign(b)', pairs-of(ints, rats), -> $a, $b { ($a * $b).sign == $a.sign * $b.sign };

table 'sign', (flat @reals, NaN, -0e0), -> $x { $x.sign };

done-laws;
