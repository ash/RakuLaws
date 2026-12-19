# Laws behind roast/S32-trig/sin.t, cos.t, tan.t, sec.t, cosec.t, cotan.t and simple.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Angles of ordinary size: Nums, Rats and Ints, with the multiples of pi/12 among them.
my @angles = flat (-24 .. 24).map(* * pi / 12), (^150).map({ (rnd(40001) - 20000) / 1000e0 }),
    (^60).map({ (rnd(40001) - 20000) / (1 + rnd(500)) }), (-12 .. 12);
my @nums   = @angles.grep(Num).list;
# Where sin, or cos, is not close to zero, so that a quotient by it means something.
my @no-sin0 = @angles.grep({ sin($_).abs > 1e-3 }).list;
my @no-cos0 = @angles.grep({ cos($_).abs > 1e-3 }).list;
my @z = complexes.grep({ .re.abs < 20 && .im.abs < 20 }).list;
# Arguments of the inverse functions.
my @unit    = flat -1, 1, 0, 0.5, -0.5, (^150).map({ (rnd(2001) - 1000) / 1000e0 });
my @outside = flat (^100).map({ my $x = 1 + (1 + rnd(5000)) / 500e0; rnd(2) ?? $x !! -$x }), 1, -1, 2, -3;
my @any     = flat (^150).map({ (rnd(40001) - 20000) / 100e0 }), 0, 1, -1, 1/3;

# ---- the six functions ----

law 'sin(x)**2 + cos(x)**2 == 1',          @angles, -> $x { near(sin($x) ** 2 + cos($x) ** 2, 1) };
law 'sin and cos stay within -1 .. 1',     @angles, -> $x { -1 <= sin($x) <= 1 && -1 <= cos($x) <= 1 };
law 'sin is odd, cos is even',             @angles, -> $x {
    ('sin' => equal(sin(-$x), -sin($x)), 'cos' => equal(cos(-$x), cos($x))) };
law 'tan, cosec and cotan are odd, sec is even', @no-sin0.grep({ cos($_).abs > 1e-3 }).list, -> $x {
    ('tan' => near(tan(-$x), -tan($x)), 'cosec' => near(cosec(-$x), -cosec($x)),
     'cotan' => near(cotan(-$x), -cotan($x)), 'sec' => near(sec(-$x), sec($x))) };
law 'a full turn changes nothing',         @angles, -> $x {
    ('sin' => near(sin($x + tau), sin($x), :tol(1e-12)), 'cos' => near(cos($x + tau), cos($x), :tol(1e-12))) };
law 'half a turn changes the sign',        @angles, -> $x {
    ('sin' => near(sin($x + pi), -sin($x), :tol(1e-12)), 'cos' => near(cos($x + pi), -cos($x), :tol(1e-12))) };
law 'cos(x) == sin(x + pi/2)',             @angles, -> $x { near(cos($x), sin($x + pi / 2), :tol(1e-12)) };
law 'sin(pi/2 - x) == cos(x)',             @angles, -> $x { near(sin(pi / 2 - $x), cos($x), :tol(1e-12)) };
law 'sin(a + b) == sin a cos b + cos a sin b', pairs-of(@angles, @angles), -> $a, $b {
    near(sin($a + $b), sin($a) * cos($b) + cos($a) * sin($b), :tol(1e-12)) };
law 'cos(a + b) == cos a cos b - sin a sin b', pairs-of(@angles, @angles), -> $a, $b {
    near(cos($a + $b), cos($a) * cos($b) - sin($a) * sin($b), :tol(1e-12)) };
law 'the double angle',                    @angles, -> $x {
    ('sin' => near(sin(2 * $x), 2 * sin($x) * cos($x), :tol(1e-12)),
     'cos' => near(cos(2 * $x), 1 - 2 * sin($x) ** 2, :tol(1e-12))) };
law 'tan(x) == sin(x) / cos(x)',           @no-cos0, -> $x { near(tan($x), sin($x) / cos($x)) };
law 'sec(x) == 1 / cos(x)',                @no-cos0, -> $x { near(sec($x), 1 / cos($x)) };
law 'cosec(x) == 1 / sin(x)',              @no-sin0, -> $x { near(cosec($x), 1 / sin($x)) };
law 'cotan(x) == cos(x) / sin(x)',         @no-sin0, -> $x { near(cotan($x), cos($x) / sin($x)) };
law 'sec(x)**2 == 1 + tan(x)**2',          @no-cos0, -> $x { near(sec($x) ** 2, 1 + tan($x) ** 2) };
law 'cosec(x)**2 == 1 + cotan(x)**2',      @no-sin0, -> $x { near(cosec($x) ** 2, 1 + cotan($x) ** 2) };
law '|sec(x)| >= 1 and |cosec(x)| >= 1',   @no-sin0.grep({ cos($_).abs > 1e-3 }).list, -> $x { sec($x).abs >= 1 && cosec($x).abs >= 1 };
law 'sin(x) < x < tan(x) on (0, pi/2)',    @nums.grep({ 0 < $_ < 1.5 }).list, -> $x { sin($x) < $x < tan($x) };

law 'the result is a Num for a real argument', @angles, -> $x {
    ('sin' => sin($x) ~~ Num, 'cos' => cos($x) ~~ Num, 'tan' => tan($x) ~~ Num,
     'sec' => sec($x) ~~ Num, 'cosec' => cosec($x) ~~ Num, 'cotan' => cotan($x) ~~ Num) };
law 'the method is the sub',               @angles, -> $x {
    ('sin' => same($x.sin, sin($x)), 'cos' => same($x.cos, cos($x)), 'tan' => same($x.tan, tan($x)),
     'sec' => same($x.sec, sec($x)), 'cosec' => same($x.cosec, cosec($x)), 'cotan' => same($x.cotan, cotan($x))) };
law 'Int, Rat, FatRat and Str give what their Num gives', @angles, -> $x { my $n = $x.Num;
    ('value' => same(sin($x), sin($n)) && same(cos($x), cos($n)) && same(tan($x), tan($n)),
     'FatRat' => same(sin($x.FatRat), sin($x.FatRat.Num)) && same($x.FatRat.cos, cos($x.FatRat.Num)),
     'Str' => same(sin(~$x), sin((~$x).Num)) && same((~$x).cos, cos((~$x).Num)) && same((~$x).sec, sec((~$x).Num))) };
law 'sin, cos and tan of an infinity or NaN are NaN', [Inf, -Inf, NaN], -> $x {
    is-nan(sin($x)) && is-nan(cos($x)) && is-nan(tan($x)) };

# ---- complex arguments ----

law 'sin(z) == (exp(iz) - exp(-iz)) / 2i', @z, -> $z { near(sin($z), (exp($z * i) - exp(-$z * i)) / 2i) };
law 'cos(z) == (exp(iz) + exp(-iz)) / 2',  @z, -> $z { near(cos($z), (exp($z * i) + exp(-$z * i)) / 2) };
law 'sin(z)**2 + cos(z)**2 == 1',          @z.grep({ .im.abs < 5 }).list, -> $z { near(sin($z) ** 2 + cos($z) ** 2, 1+0i, :tol(1e-6)) };
law 'the quotients, for a complex argument', @z.grep({ .im.abs < 15 && sin($_).abs > 1e-3 && cos($_).abs > 1e-3 }).list, -> $z {
    ('tan' => near(tan($z), sin($z) / cos($z)), 'sec' => near(sec($z), 1 / cos($z)),
     'cosec' => near(cosec($z), 1 / sin($z)), 'cotan' => near(cotan($z), cos($z) / sin($z))) };
law 'a function of the conjugate is the conjugate', @z, -> $z {
    ('sin' => near(sin($z.conj), sin($z).conj), 'cos' => near(cos($z.conj), cos($z).conj)) };
law 'the result is a Complex for a complex argument', @z, -> $z {
    sin($z) ~~ Complex && cos($z) ~~ Complex && $z.sin ~~ Complex && $z.cos ~~ Complex };
law 'a complex number on the real axis gives the real answer', @nums, -> $x {
    ('sin' => near(sin($x + 0i), sin($x) + 0i), 'cos' => near(cos($x + 0i), cos($x) + 0i)) };

# ---- classes that are numbers only by conversion ----

class NotComplex is Cool { has $.value; method Numeric { $!value } }
class DifferentReal is Real { has $.value; method Bridge { $!value.Num } }
law 'a Real class goes through its Bridge', @nums, -> $x { my $d = DifferentReal.new(value => $x);
    ('sin' => same($d.sin, sin($x)), 'cos' => same(cos($d), cos($x)), 'tan' => same($d.tan, tan($x)),
     'sec' => same(sec($d), sec($x)), 'cosec' => same($d.cosec, cosec($x)), 'cotan' => same(cotan($d), cotan($x))) };
law 'a Cool class goes through its Numeric', @z, -> $z { my $c = NotComplex.new(value => $z);
    ('sin' => same($c.sin, sin($z)), 'cos' => same(cos($c), cos($z)), 'tan' => same($c.tan, tan($z))) };

# ---- the inverses ----

law 'sin(asin(y)) == y on -1 .. 1',        @unit, -> $y { near(sin(asin($y)), $y) };
law 'cos(acos(y)) == y on -1 .. 1',        @unit, -> $y { near(cos(acos($y)), $y) };
law 'tan(atan(y)) == y',                   @any,  -> $y { near(tan(atan($y)), $y) };
law 'sec(asec(y)) == y for |y| >= 1',      @outside, -> $y { near(sec(asec($y)), $y) };
law 'cosec(acosec(y)) == y for |y| >= 1',  @outside, -> $y { near(cosec(acosec($y)), $y) };
law 'cotan(acotan(y)) == y',               @any.grep(* != 0).list, -> $y { near(cotan(acotan($y)), $y) };
law 'asin(sin(x)) == x on -pi/2 .. pi/2',  @nums.grep({ .abs <= 1.5 }).list, -> $x { near(asin(sin($x)), $x) };
law 'acos(cos(x)) == x on 0 .. pi',        @nums.grep({ 0.01 <= $_ <= 3.13 }).list, -> $x { near(acos(cos($x)), $x) };
law 'atan(tan(x)) == x on -pi/2 .. pi/2',  @nums.grep({ .abs <= 1.5 }).list, -> $x { near(atan(tan($x)), $x) };
law 'the ranges of asin, acos and atan',   @unit, -> $y {
    ('asin' => -pi / 2 <= asin($y) <= pi / 2, 'acos' => 0 <= acos($y) <= pi, 'atan' => -pi / 2 < atan($y) < pi / 2) };
law 'asin(y) + acos(y) == pi/2',           @unit, -> $y { near(asin($y) + acos($y), pi / 2) };
law 'asin and atan are odd; acos(-y) == pi - acos(y)', @unit, -> $y {
    ('asin' => equal(asin(-$y), -asin($y)), 'atan' => equal(atan(-$y), -atan($y)), 'acos' => near(acos(-$y), pi - acos($y))) };
law 'asec(y) == acos(1/y), acosec(y) == asin(1/y)', @outside, -> $y {
    ('asec' => near(asec($y), acos(1 / $y)), 'acosec' => near(acosec($y), asin(1 / $y))) };
law 'acotan(y) == atan(1/y)',              @any.grep(* != 0).list, -> $y { near(acotan($y), atan(1 / $y)) };
law 'atan(y) == asin(y / sqrt(1 + y*y))',  @any, -> $y { near(atan($y), asin($y / sqrt(1 + $y * $y)), :tol(1e-7)) };
law 'asin and acos are monotonic',         pairs-of(@unit, @unit), -> $a, $b {
    $a == $b || (($a < $b) == (asin($a) < asin($b)) && ($a < $b) == (acos($a) > acos($b))) };
law 'asin and acos outside -1 .. 1 are NaN', @outside.grep({ .abs > 1 }).list, -> $y { is-nan(asin($y)) && is-nan(acos($y)) };
law 'asec and acosec inside -1 .. 1 are NaN', @unit.grep({ 0 < .abs < 1 }).list, -> $y { is-nan(asec($y)) && is-nan(acosec($y)) };
law 'the inverse methods are the subs',    @unit, -> $y {
    ('asin' => same($y.asin, asin($y)), 'acos' => same($y.acos, acos($y)), 'atan' => same($y.atan, atan($y)),
     'acotan' => $y == 0 || same($y.acotan, acotan($y)),
     'Str' => same((~$y).asin, asin($y.Str.Num)) && same(acos(~$y), acos($y.Str.Num)) && same(atan(~$y), atan($y.Str.Num))) };
law 'the inverses of a complex number undo the function', @z.grep({ .abs < 15 }).list, -> $z {
    ('asin' => near(sin(asin($z)), $z, :tol(1e-6)), 'acos' => near(cos(acos($z)), $z, :tol(1e-6)),
     'atan' => $z == i | -i || near(tan(atan($z)), $z, :tol(1e-6))) };
my @tiny = (^80).map({ (1 + rnd(9999)) / 10e0 ** (10 + rnd(290)) * (rnd(2) ?? 1 !! -1) }).list;
law 'near zero sin, tan, asin and atan are x', @tiny, -> $x { my &is-x = -> $v { ($v / $x - 1).abs < 1e-9 };
    ('sin' => is-x(sin($x)), 'tan' => is-x(tan($x)), 'asin' => is-x(asin($x)), 'atan' => is-x(atan($x))) };
law 'the limits of atan',                  [1], -> $ { near(atan(Inf), pi / 2) && near(atan(-Inf), -pi / 2) };

table 'sin',  (flat @nums.head(60), Inf, -Inf, NaN, 1e22, 1e300), -> $x { sin($x) }, :format(&rounded);
table 'cos',  (flat @nums.head(60), Inf, -Inf, NaN, 1e22, 1e300), -> $x { cos($x) }, :format(&rounded);
table 'tan',  @nums.head(60).grep({ cos($_).abs > 1e-3 }).list, -> $x { tan($x) }, :format(&rounded);
table 'asin', (flat @unit.head(40), 2, -2, Inf, NaN), -> $x { asin($x) }, :format(&rounded);
table 'acos', (flat @unit.head(40), 2, -2, Inf, NaN), -> $x { acos($x) }, :format(&rounded);
table 'atan', (flat @any.head(40), Inf, -Inf, NaN), -> $x { atan($x) }, :format(&rounded);
table 'asec', (flat @outside.head(30), 0, 0.5, Inf, -Inf, NaN), -> $x { asec($x) }, :format(&rounded);
table 'acosec', (flat @outside.head(30), 0, 0.5, Inf, -Inf, NaN), -> $x { acosec($x) }, :format(&rounded);
table 'acotan', (flat @any.head(30), 0, Inf, -Inf, NaN), -> $x { acotan($x) }, :format(&rounded);
table 'sin-complex', @z.head(40), -> $z { sin($z) }, :format(&rounded);
table 'asin-complex', @z.head(40), -> $z { asin($z) }, :format(&rounded);

done-laws;
