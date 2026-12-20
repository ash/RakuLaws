# Laws behind roast/S32-trig/sinh.t, cosh.t, tanh.t, sech.t, cosech.t and cotanh.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Arguments small enough that exp does not overflow and cosh**2 keeps its digits.
my @xs = flat 0, 1, -1, 0.5, -0.5, 1/3, 2, -3, 7, (^150).map({ (rnd(16001) - 8000) / 1000e0 }),
    (^50).map({ (rnd(16001) - 8000) / 1000 });
my @small = @xs.grep({ .abs < 3 }).list;
my @nums = @xs.grep(Num).list;
my @non0 = @xs.grep({ .abs > 1e-3 }).list;
my @z    = complexes.grep({ .re.abs < 8 && .im.abs < 20 }).list;
my @unit = flat 0, 0.5, -0.5, (^150).map({ (rnd(1999) - 999) / 1000e0 });       # inside -1 .. 1
my @ge1  = flat 1, 1.5, 2, 10, (^120).map({ 1 + rnd(50000) / 1000e0 });         # 1 and above
my @any  = flat 0, 1, -1, (^150).map({ (rnd(200001) - 100000) / 100e0 });

# ---- the six functions ----

law 'sinh(x) == (exp(x) - exp(-x)) / 2',   @xs.grep({ .abs > 0.01 || $_ == 0 }).list, -> $x { near(sinh($x), (exp($x) - exp(-$x)) / 2, :tol(1e-9)) };
law 'cosh(x) == (exp(x) + exp(-x)) / 2',   @xs, -> $x { near(cosh($x), (exp($x) + exp(-$x)) / 2) };
law 'cosh(x)**2 - sinh(x)**2 == 1',        @xs.grep({ .abs < 4 }).list, -> $x { near(cosh($x) ** 2 - sinh($x) ** 2, 1, :tol(1e-9)) };
law 'cosh(x) + sinh(x) == exp(x)',         @small, -> $x { near(cosh($x) + sinh($x), exp($x)) };
law 'cosh(x) - sinh(x) == exp(-x)',        @small, -> $x { near(cosh($x) - sinh($x), exp(-$x)) };
law 'tanh(x) == sinh(x) / cosh(x)',        @xs, -> $x { near(tanh($x), sinh($x) / cosh($x)) };
law 'sech(x) == 1 / cosh(x)',              @xs, -> $x { near(sech($x), 1 / cosh($x)) };
law 'cosech(x) == 1 / sinh(x)',            @non0, -> $x { near(cosech($x), 1 / sinh($x)) };
law 'cotanh(x) == cosh(x) / sinh(x)',      @non0, -> $x { near(cotanh($x), cosh($x) / sinh($x)) };
law 'sinh and tanh are odd, cosh and sech are even', @xs, -> $x {
    ('sinh' => equal(sinh(-$x), -sinh($x)), 'tanh' => equal(tanh(-$x), -tanh($x)),
     'cosh' => equal(cosh(-$x), cosh($x)), 'sech' => equal(sech(-$x), sech($x))) };
law 'cosech and cotanh are odd',           @non0, -> $x {
    ('cosech' => near(cosech(-$x), -cosech($x)), 'cotanh' => near(cotanh(-$x), -cotanh($x))) };
law 'the ranges',                          @xs, -> $x {
    ('cosh' => cosh($x) >= 1, 'tanh' => -1 <= tanh($x) <= 1, 'sech' => 0 < sech($x) <= 1,
     'sinh' => sinh($x).sign == $x.sign) };
law '|cotanh(x)| >= 1',                    @non0, -> $x { cotanh($x).abs >= 1 };
law 'sinh and tanh are monotonic',         pairs-of(@nums, @nums), -> $a, $b {
    $a == $b || (($a < $b) == (sinh($a) < sinh($b)) && (tanh($a) <= tanh($b)) == ($a < $b) || tanh($a) == tanh($b)) };
law 'sinh(a + b) == sinh a cosh b + cosh a sinh b', pairs-of(@small, @small), -> $a, $b {
    near(sinh($a + $b), sinh($a) * cosh($b) + cosh($a) * sinh($b), :tol(1e-8)) || ($a + $b).abs < 0.01 };
law 'cosh(a + b) == cosh a cosh b + sinh a sinh b', pairs-of(@small, @small), -> $a, $b {
    near(cosh($a + $b), cosh($a) * cosh($b) + sinh($a) * sinh($b), :tol(1e-8)) };
law 'the double argument',                 @xs, -> $x {
    ('sinh' => near(sinh(2 * $x), 2 * sinh($x) * cosh($x)), 'cosh' => near(cosh(2 * $x), 1 + 2 * sinh($x) ** 2)) };
law 'sinh(ix) == i sin(x) and cosh(ix) == cos(x)', @nums, -> $x {
    ('sinh' => near(sinh($x * i), i * sin($x)), 'cosh' => near(cosh($x * i), cos($x) + 0i)) };

law 'at the infinities',                   [1], -> $ {
    ('sinh' => sinh(Inf) == Inf && sinh(-Inf) == -Inf, 'cosh' => cosh(Inf) == Inf && cosh(-Inf) == Inf,
     'tanh' => tanh(Inf) == 1 && tanh(-Inf) == -1, 'sech' => sech(Inf) == 0 && sech(-Inf) == 0,
     'cosech' => cosech(Inf) == 0 && !is-neg-zero(cosech(Inf)) && is-neg-zero(cosech(-Inf)), 'cotanh' => cotanh(Inf) == 1 && cotanh(-Inf) == -1) };
law 'NaN gives NaN',                       [NaN], -> $x { is-nan(sinh($x)) && is-nan(cosh($x)) && is-nan(tanh($x)) };

law 'the result is a Num for a real argument', @xs, -> $x {
    sinh($x) ~~ Num && cosh($x) ~~ Num && tanh($x) ~~ Num && sech($x) ~~ Num };
law 'the method is the sub',               @non0, -> $x {
    ('sinh' => same($x.sinh, sinh($x)), 'cosh' => same($x.cosh, cosh($x)), 'tanh' => same($x.tanh, tanh($x)),
     'sech' => same($x.sech, sech($x)), 'cosech' => same($x.cosech, cosech($x)), 'cotanh' => same($x.cotanh, cotanh($x))) };
law 'Int, Rat, FatRat and Str give what their Num gives', @xs, -> $x { my $n = $x.Num;
    ('value' => same(sinh($x), sinh($n)) && same(cosh($x), cosh($n)) && same(tanh($x), tanh($n)),
     'FatRat' => same(sinh($x.FatRat), sinh($x.FatRat.Num)) && same($x.FatRat.cosh, cosh($x.FatRat.Num)),
     'Str' => same(sinh(~$x), sinh((~$x).Num)) && same((~$x).cosh, cosh((~$x).Num)) && same((~$x).tanh, tanh((~$x).Num))) };

# ---- complex arguments ----

law 'sinh(z) == (exp(z) - exp(-z)) / 2',   @z, -> $z { near(sinh($z), (exp($z) - exp(-$z)) / 2, :tol(1e-8)) };
law 'cosh(z) == (exp(z) + exp(-z)) / 2',   @z, -> $z { near(cosh($z), (exp($z) + exp(-$z)) / 2, :tol(1e-8)) };
law 'the quotients, for a complex argument', @z.grep({ sinh($_).abs > 1e-3 && cosh($_).abs > 1e-3 }).list, -> $z {
    ('tanh' => near(tanh($z), sinh($z) / cosh($z)), 'sech' => near(sech($z), 1 / cosh($z)),
     'cosech' => near(cosech($z), 1 / sinh($z)), 'cotanh' => near(cotanh($z), cosh($z) / sinh($z))) };
law 'sinh(z) == -i sin(iz) and cosh(z) == cos(iz)', @z, -> $z {
    ('sinh' => near(sinh($z), -i * sin(i * $z), :tol(1e-8)), 'cosh' => near(cosh($z), cos(i * $z), :tol(1e-8))) };
law 'the result is a Complex for a complex argument', @z, -> $z { sinh($z) ~~ Complex && $z.cosh ~~ Complex && tanh($z) ~~ Complex };

class NotComplex is Cool { has $.value; method Numeric { $!value } }
class DifferentReal is Real { has $.value; method Bridge { $!value.Num } }
law 'a Real class goes through its Bridge', @nums.grep({ .abs > 1e-3 }).list, -> $x { my $d = DifferentReal.new(value => $x);
    ('sinh' => same($d.sinh, sinh($x)), 'cosh' => same(cosh($d), cosh($x)), 'tanh' => same($d.tanh, tanh($x)),
     'sech' => same(sech($d), sech($x)), 'cosech' => same($d.cosech, cosech($x)), 'cotanh' => same(cotanh($d), cotanh($x))) };
law 'a Cool class goes through its Numeric', @z, -> $z { my $c = NotComplex.new(value => $z);
    ('sinh' => same($c.sinh, sinh($z)), 'cosh' => same(cosh($c), cosh($z)), 'tanh' => same($c.tanh, tanh($z))) };

# ---- the inverses ----

law 'sinh(asinh(y)) == y',                 @any, -> $y { near(sinh(asinh($y)), $y) };
law 'cosh(acosh(y)) == y for y >= 1',      @ge1, -> $y { near(cosh(acosh($y)), $y) };
law 'tanh(atanh(y)) == y inside -1 .. 1',  @unit, -> $y { near(tanh(atanh($y)), $y) };
law 'sech(asech(y)) == y on 0 .. 1',       @unit.grep(* > 0).list, -> $y { near(sech(asech($y)), $y) };
law 'cosech(acosech(y)) == y',             @any.grep(* != 0).list, -> $y { near(cosech(acosech($y)), $y) };
law 'cotanh(acotanh(y)) == y for |y| > 1', @ge1.grep(* > 1).list, -> $y { near(cotanh(acotanh($y)), $y) && near(cotanh(acotanh(-$y)), -$y) };
law 'asinh(sinh(x)) == x',                 @nums, -> $x { near(asinh(sinh($x)), $x) };
law 'acosh(cosh(x)) == |x|',               @nums.grep({ .abs > 0.01 }).list, -> $x { near(acosh(cosh($x)), $x.abs, :tol(1e-6)) };
law 'atanh(tanh(x)) == x',                 @nums.grep({ .abs < 5 }).list, -> $x { near(atanh(tanh($x)), $x, :tol(1e-6)) };
law 'asinh(y) == log(y + sqrt(y*y + 1))',  @any.grep(* >= 0).list, -> $y { near(asinh($y), log($y + sqrt($y * $y + 1))) };
law 'acosh(y) == log(y + sqrt(y*y - 1))',  @ge1, -> $y { near(acosh($y), log($y + sqrt($y * $y - 1))) };
law 'atanh(y) == log((1 + y) / (1 - y)) / 2', @unit, -> $y { near(atanh($y), log((1 + $y) / (1 - $y)) / 2) };
law 'asinh and atanh are odd',             @unit, -> $y { ('asinh' => near(asinh(-$y), -asinh($y)), 'atanh' => near(atanh(-$y), -atanh($y))) };
law 'asinh(-x) == -asinh(x) for huge x',   (|(0 .. 41).map({ 10e0 ** $_ }), |(0 .. 41).map({ 10 ** $_ })).List, -> $x { equal(asinh(-$x), -asinh($x)) && equal(-$x.asinh, asinh(-$x)) && equal((-$x).asinh, -$x.asinh) };
# Over the whole range of Num: no overflow on the way to an answer of ordinary size, no loss of a tiny one.
my @tiny = (^80).map({ (1 + rnd(9999)) / 10e0 ** (10 + rnd(290)) * (rnd(2) ?? 1 !! -1) }).list;
my @huge = (^80).map({ (1 + rnd(9999)) * 10e0 ** rnd(300) * (rnd(2) ?? 1 !! -1) }).list;
law 'asinh is odd over every finite Num',  (flat @tiny, @huge), -> $x { equal(asinh(-$x), -asinh($x)) };
# Where x * x is too large for a Num, infinity is right too: Roast (S02-types/num.t) wants it of 1e200 and -1e200.
law 'asinh of a huge number is sign(x) * (log|x| + log 2), or past 1.3e154 infinite with that sign', (-1e200, 1e200, |@huge.grep({ .abs > 1e10 })).List, -> $x {
    $x.abs > 1.3e154 && asinh($x) == $x.sign * Inf || near(asinh($x), $x.sign * (log($x.abs) + log(2))) };
law 'acosh of a huge number is log(x) + log 2, or past 1.3e154 infinite', (1e200, |@huge.grep({ $_ > 1e10 })).List, -> $x { $x > 1.3e154 && acosh($x) == Inf || near(acosh($x), log($x) + log(2)) };
law 'near zero sinh, tanh, asinh and atanh are x', @tiny, -> $x { my &is-x = -> $v { ($v / $x - 1).abs < 1e-9 };
    ('sinh' => is-x(sinh($x)), 'tanh' => is-x(tanh($x)), 'asinh' => is-x(asinh($x)), 'atanh' => is-x(atanh($x))) };
law 'asech(y) == acosh(1/y), acosech(y) == asinh(1/y), acotanh(y) == atanh(1/y)', @unit.grep(* > 0).list, -> $y {
    ('asech' => near(asech($y), acosh(1 / $y)), 'acosech' => near(acosech($y), asinh(1 / $y)),
     'acotanh' => near(acotanh(1 / $y), atanh($y))) };
law 'acosh below 1 and atanh outside -1 .. 1 are NaN', @ge1.grep(* > 1).list, -> $y { is-nan(acosh(1 / $y - 0.001)) && is-nan(atanh($y)) && is-nan(atanh(-$y)) };
law 'atanh(1) is Inf, atanh(-1) is -Inf, acosh(1) is 0', [1], -> $ { atanh(1) == Inf && atanh(-1) == -Inf && acosh(1) == 0 };
law 'the inverse methods are the subs',    @unit.grep(* > 0).list, -> $y {
    ('asinh' => same($y.asinh, asinh($y)), 'atanh' => same($y.atanh, atanh($y)), 'acosh' => same((1 / $y).acosh, acosh(1 / $y)),
     'asech' => same($y.asech, asech($y)), 'acosech' => same($y.acosech, acosech($y)),
     'acotanh' => same((1 / $y).acotanh, acotanh(1 / $y)),
     'Str' => same((~$y).asinh, asinh($y.Str.Num)) && same(atanh(~$y), atanh($y.Str.Num))) };
law 'the inverses of a complex number undo the function', @z.grep({ .abs < 15 && .abs > 0.1 }).list, -> $z {
    ('asinh' => near(sinh(asinh($z)), $z, :tol(1e-6)), 'acosh' => near(cosh(acosh($z)), $z, :tol(1e-6)),
     'atanh' => $z == 1+0i | -1+0i || near(tanh(atanh($z)), $z, :tol(1e-6))) };

table 'sinh', (flat @nums.head(50), 710, -710, 1000, Inf, -Inf, NaN), -> $x { sinh($x) }, :format(&rounded);
table 'cosh', (flat @nums.head(50), 710, -710, 1000, Inf, -Inf, NaN), -> $x { cosh($x) }, :format(&rounded);
table 'tanh', (flat @nums.head(50), 20, 1000, Inf, -Inf, NaN), -> $x { tanh($x) }, :format(&rounded);
table 'sech', (flat @nums.head(30), 1000, Inf, NaN), -> $x { sech($x) }, :format(&rounded);
table 'cosech', (flat @nums.head(30), 0, 1000, Inf, NaN), -> $x { cosech($x) }, :format(&rounded);
table 'cotanh', (flat @nums.head(30), 0, 1000, Inf, NaN), -> $x { cotanh($x) }, :format(&rounded);
table 'asinh', (flat @any.head(40), 1e200, -1e200, Inf, -Inf, NaN), -> $x { asinh($x) }, :format(&rounded);
table 'acosh', (flat @ge1.head(40), 0, -1, 1e200, Inf, NaN), -> $x { acosh($x) }, :format(&rounded);
table 'atanh', (flat @unit.head(40), 1, -1, 2, Inf, NaN), -> $x { atanh($x) }, :format(&rounded);
table 'asech', (flat @unit.head(30), 0, 1, 2, Inf, NaN), -> $x { asech($x) }, :format(&rounded);
table 'acosech', (flat @any.head(30), 0, Inf, -Inf, NaN), -> $x { acosech($x) }, :format(&rounded);
table 'acotanh', (flat @ge1.head(30), 0, 0.5, -1, Inf, NaN), -> $x { acotanh($x) }, :format(&rounded);
table 'sinh-complex', @z.head(40), -> $z { sinh($z) }, :format(&rounded);
table 'atanh-complex', @z.head(40), -> $z { atanh($z) }, :format(&rounded);

done-laws;
