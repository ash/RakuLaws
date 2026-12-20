# Laws behind roast/S32-trig/atan2.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Coordinates of every kind of real, none of them zero unless a law says so.
my @c = flat 1, -1, 4, -4, 10, -100, 0.1, -0.1, 1/3, 1e0, -2.5e0, 1e-5, 1e10,
    (^60).map({ rnd(2001) - 1000 }).grep(* != 0), (^60).map({ (1 + rnd(5000)) / (1 + rnd(50)) * (rnd(2) ?? 1 !! -1) }),
    (^60).map({ (1 + rnd(100000)) / 1000e0 * (rnd(2) ?? 1 !! -1) });
my @pos = @c.grep(* > 0).list;
my @pts = pairs-of(@c, @c);
my @angles = (^200).map({ (rnd(6281) - 3140) / 1000e0 }).list;      # inside -pi .. pi

law 'atan2(y, x) lies in -pi .. pi',       @pts, -> $y, $x { -pi <= atan2($y, $x) <= pi };
law 'atan2(y, x) == atan(y / x) for x > 0', pairs-of(@c, @pos), -> $y, $x { near(atan2($y, $x), atan($y / $x)) };
law 'atan2(y, x) == atan(y / x) + pi * sign(y) for x < 0', pairs-of(@c, @pos), -> $y, $x {
    near(atan2($y, -$x), atan($y / -$x) + pi * $y.sign) };
law 'the quadrant is told by the signs',   @pts, -> $y, $x { my $a = atan2($y, $x);
    ('sign' => $a.sign == $y.sign, 'half' => ($a.abs < pi / 2) == ($x > 0)) };
law 'atan2(-y, x) == -atan2(y, x)',        @pts, -> $y, $x { equal(atan2(-$y, $x), -atan2($y, $x)) };
law 'atan2(y, -x) == pi * sign(y) - atan2(y, x)', @pts, -> $y, $x { near(atan2($y, -$x), pi * $y.sign - atan2($y, $x)) };
law 'atan2(y, x) + atan2(x, y) == pi/2 in the first quadrant', pairs-of(@pos, @pos), -> $y, $x {
    near(atan2($y, $x) + atan2($x, $y), pi / 2) };
law 'atan2 does not depend on the scale',  triples-of(@c, @c, @pos), -> $y, $x, $k { near(atan2($k * $y, $k * $x), atan2($y, $x)) };
law 'atan2(sin(t), cos(t)) == t inside -pi .. pi', @angles, -> $t { near(atan2(sin($t), cos($t)), $t, :tol(1e-9)) || $t.abs < 1e-6 };
law 'the point comes back: r cos(a), r sin(a)', @pts, -> $y, $x { my $a = atan2($y, $x); my $r = sqrt($x * $x + $y * $y);
    ('x' => near($r * cos($a), $x, :tol(1e-6)) || $x.abs < $r * 1e-6, 'y' => near($r * sin($a), $y, :tol(1e-6)) || $y.abs < $r * 1e-6) };
law 'atan2(y, x) is the argument of x + yi', @pts, -> $y, $x { near(atan2($y, $x), Complex.new($x, $y).polar[1]) };
law 'tan(atan2(y, x)) == y / x',           @pts.grep(-> ($y, $x) { 1e-3 < ($y / $x).abs < 1e3 }).list, -> $y, $x { near(tan(atan2($y, $x)), $y / $x, :tol(1e-6)) };
law 'on the axes',                         @pos, -> $p {
    ('+x' => atan2(0, $p) == 0, '-x' => near(atan2(0, -$p), pi), '+y' => near(atan2($p, 0), pi / 2), '-y' => near(atan2(-$p, 0), -pi / 2)) };
law 'atan2(0, 0) is 0',                    [1], -> $ { atan2(0, 0) == 0 && atan2(0e0, 0e0) == 0 };

law 'with one argument x is 1: atan2(y) == atan(y)', (|@c, 0e0, |(30, 45, 135, 330, 390).map({ my $a = $_ * pi / 180; sin($a) / cos($a) })).List, -> $y {
    ('sub' => same(atan2($y), atan2($y, 1)), 'method' => same($y.atan2, atan2($y, 1)), 'with 1' => near($y.Num.atan2(1e0), atan($y)), 'atan' => near(atan2($y), atan($y))) };
law 'y.atan2(x) is atan2(y, x)',           @pts, -> $y, $x { same($y.atan2($x), atan2($y, $x)) };
law 'the result is a Num',                 @pts, -> $y, $x { atan2($y, $x) ~~ Num && $y.atan2 ~~ Num };
law 'Int, Rat, FatRat and Str arguments give what their Nums give', @pts, -> $y, $x { my $want = atan2($y.Num, $x.Num);
    ('value' => same(atan2($y, $x), $want), 'FatRat y' => same(atan2($y.FatRat, $x), atan2($y.FatRat.Num, $x.Num)),
     'FatRat x' => same($y.atan2($x.FatRat), atan2($y.Num, $x.FatRat.Num)),
     'Str y' => same(atan2(~$y, $x), atan2((~$y).Num, $x.Num)), 'Str x' => same($y.atan2(~$x), atan2($y.Num, (~$x).Num)),
     'Str both' => same((~$y).atan2(~$x), atan2((~$y).Num, (~$x).Num))) };

class DifferentReal is Real { has $.value; method Bridge { $!value.Num } }
law 'a Real class goes through its Bridge', @pts, -> $y, $x { my ($dy, $dx) = DifferentReal.new(value => $y), DifferentReal.new(value => $x);
    ('y' => same(atan2($dy, $x), atan2($y.Num, $x.Num)), 'x' => same($y.atan2($dx), atan2($y.Num, $x.Num)),
     'both' => same($dy.atan2($dx), atan2($y.Num, $x.Num)), 'one' => same($dy.atan2, atan2($y.Num))) };

law 'at the infinities',                   @pos, -> $p {
    ('y Inf' => near(atan2(Inf, $p), pi / 2) && near(atan2(-Inf, $p), -pi / 2),
     'x Inf' => atan2($p, Inf) == 0 && near(atan2($p, -Inf), pi) && near(atan2(-$p, -Inf), -pi)) };
law 'NaN gives NaN',                       @c, -> $v { is-nan(atan2(NaN, $v)) && is-nan(atan2($v, NaN)) };

my @special = 0e0, -0e0, 1e0, -1e0, Inf, -Inf, NaN;
table 'atan2-special', (@special X @special).map(*.List).list, -> $y, $x { atan2($y, $x) }, :format(&rounded);
table 'atan2', @pts.head(80), -> $y, $x { atan2($y, $x) }, :format(&rounded);

done-laws;
