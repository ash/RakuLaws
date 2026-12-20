# Laws behind roast/S32-num/abs.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @reals = (|reals, 50, 60e0, 99.99, -50, -60e0, -9999/100).List;

law 'abs(x) is x or -x by comparison with zero', @reals, -> $x { $x.abs == ($x < 0 ?? -$x !! $x) };
law 'abs(x) >= 0',                               @reals, -> $x { $x.abs >= 0 };
law 'abs keeps the type',                        (|@reals, 70596).List, -> $x { $x.abs.WHAT === $x.WHAT && abs($x).WHAT === $x.WHAT };
law 'x.abs is abs(x)',                           @reals, -> $x { same $x.abs, abs($x) };
law 'abs(NaN) is NaN',                           [NaN],  -> $x { is-nan abs($x) };
law 'abs of negative zero is positive zero',     [-0e0], -> $x { my num $n = $x; my $v = $x;
    ('value' => $x.abs == 0 && !is-neg-zero($x.abs), 'sub' => same(abs($x), 0e0), 'variable' => same($v.abs, 0e0) && same(abs($v), 0e0), 'literal' => same((-0e0).abs, 0e0) && same(abs(-0e0), 0e0), 'native' => same($n.abs, 0e0) && same(abs($n), 0e0) && same(abs(my num $ = -0e0), 0e0)) };

# Consequences.
law 'abs(abs(x)) == abs(x)',         @reals, -> $x { $x.abs.abs == $x.abs };
law 'abs(-x) == abs(x)',             @reals, -> $x { (-$x).abs == $x.abs };
law 'abs(x) == 0 only for x == 0',   @reals, -> $x { ($x.abs == 0) == ($x == 0) };
law 'abs(a*b) == abs(a) * abs(b)',   pairs-of(ints, rats), -> $a, $b { ($a * $b).abs == $a.abs * $b.abs };
law 'abs(a+b) <= abs(a) + abs(b)',   pairs-of((flat ints, small-rats), (flat ints, small-rats)),
    -> $a, $b { ($a + $b).abs <= $a.abs + $b.abs };

# Other types that have an abs.
law 'abs of a numeric string is abs of the number', (|ints, -10).List, -> $n { equal(abs(~$n), $n < 0 ?? -$n !! $n) && equal((~$n).abs, abs($n)) };
law 'abs(z)**2 is re**2 + im**2',                   complexes, -> $z { near($z.abs ** 2, $z.re ** 2 + $z.im ** 2) && $z.abs >= 0 && same(abs($z), $z.abs) };

table 'abs', (flat @reals, NaN, -0e0), -> $x { $x.abs };

done-laws;
