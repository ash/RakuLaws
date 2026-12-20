# Laws behind every function test of roast/S32-trig (sin.t ... cotanh.t, atan2.t): all twenty-four
# functions, each as a sub and as a method, with every kind of number they take.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @forward = (sin => &sin, cos => &cos, tan => &tan, sec => &sec, cosec => &cosec, cotan => &cotan, sinh => &sinh, cosh => &cosh, tanh => &tanh, sech => &sech, cosech => &cosech, cotanh => &cotanh).List;
my @inverse = (asin => &asin, acos => &acos, atan => &atan, asec => &asec, acosec => &acosec, acotan => &acotan, asinh => &asinh, acosh => &acosh, atanh => &atanh, asech => &asech, acosech => &acosech, acotanh => &acotanh).List;
my @all = (|@forward, |@inverse).List;

class NotComplex is Cool { has $.value; method Numeric { $!value } }
class DifferentReal is Real { has $.value; method Bridge { $!value.Num } }

# Where each function has a finite answer: inside -1 .. 1, above 1, or anywhere but zero.
my @inside  = (0.5, -0.25, 1/3, 0.7853982, |(^12).map({ (1 + rnd(998)) / 1000 * (rnd(2) ?? 1 !! -1) })).List;
my @above   = (1.5, 2, 1.4142135623834, 3, 26/5, |(^12).map({ 1 + (1 + rnd(5000)) / 1000 })).List;
my @angle   = (-2.0943951, -0.5235988, 0.7853982, 2, -3, 8.6393798, 1/3, |(^12).map({ (1 + rnd(8000)) / 1000 * (rnd(2) ?? 1 !! -1) })).List;
sub arguments($name) { $name eq 'asin' | 'acos' | 'atanh' ?? @inside !! $name eq 'asech' ?? @inside.map(*.abs) !! $name eq 'asec' | 'acosec' | 'acosh' | 'acotanh' ?? @above !! @angle }
my @with-args = @all.map(-> $f { |arguments($f.key).map({ ($f, $_) }) }).List;
my @z = (0.785398163404734+2i, 2.3561944902142+2i, 0.5+0.5i, 2i, -1.5-0.5i, |complexes(:n(20)).grep({ .re.abs < 6 && .im.abs < 6 && .abs > 0.3 && ($_ ** 2 - 1).abs > 0.01 && ($_ ** 2 + 1).abs > 0.01 })).List;
my @with-z = (@all X @z).map(*.List).List;

law 'a Rat, FatRat, Int, Str, allomorph or Real class gives what its Num gives, as sub and method', @with-args, -> $f, $x { my &f = $f.value; my $m = $f.key; my $want = f($x.Num);
    my sub both($v) { same(f($v), $want) && same($v."$m"(), $want) };
    ('a number' => $want ~~ Num && $want.abs < Inf, 'itself' => both($x), 'FatRat' => both($x.FatRat), 'Str' => near(f($x.Num.Str), $want) && near($x.Num.Str."$m"(), $want), 'Real class' => both(DifferentReal.new(value => $x)), 'Cool class' => both(NotComplex.new(value => $x)), 'RatStr' => both(RatStr.new($x.Rat, 'x'))) };
law 'a Complex gives a Complex, and a Cool class that is one the same, as sub and method', @with-z, -> $f, $z { my &f = $f.value; my $m = $f.key; my $want = f($z); my $c = NotComplex.new(value => $z);
    ('type' => $want ~~ Complex && $want == $want, 'method' => same($z."$m"(), $want), 'Cool class' => same(f($c), $want) && same($c."$m"(), $want)) };
law 'each inverse undoes its function, for a Complex', ((^12).list X @z).map(*.List).List, -> $i, $z { my &f = @forward[$i].value; near(f((@inverse[$i].value)($z)), $z, :tol(1e-6)) };
law 'each inverse undoes its function, for a real', ((^12).list X (^17)).map(-> ($i, $k) { my $f = @inverse[$i]; my @a = arguments($f.key); ($i, @a[$k % @a]) }).List, -> $i, $x { near((@forward[$i].value)((@inverse[$i].value)($x)), $x, :tol(1e-8)) };
law 'the six circular functions of an infinity or NaN are NaN', (@forward.head(6) X (Inf, -Inf, NaN)).map(*.List).List, -> $f, $x { is-nan(($f.value)($x)) && is-nan($x."{$f.key}"()) };
law 'the six circular functions from exp, for a real and a Complex', (@angle[^7], @z).flat.grep({ (sin($_) * cos($_)).abs > 1e-3 && (.im.abs < 5 with .Complex) }).List, -> $x { my $e = exp($x * i); my $s = ($e - 1 / $e) / 2i; my $c = ($e + 1 / $e) / 2;
    ('sin' => near(sin($x), $s, :tol(1e-8)), 'cos' => near(cos($x), $c, :tol(1e-8)), 'tan' => near(tan($x), $s / $c, :tol(1e-8)), 'sec' => near(sec($x), 1 / $c, :tol(1e-8)), 'cosec' => near(cosec($x), 1 / $s, :tol(1e-8)), 'cotan' => near(cotan($x), $c / $s, :tol(1e-8))) };
law 'the six hyperbolic functions from exp, for a real and a Complex', (@angle[^7], @z).flat.grep({ (sinh($_) * cosh($_)).abs > 1e-3 }).List, -> $x { my $e = exp($x); my $s = ($e - 1 / $e) / 2; my $c = ($e + 1 / $e) / 2;
    ('sinh' => near(sinh($x), $s, :tol(1e-8)), 'cosh' => near(cosh($x), $c, :tol(1e-8)), 'tanh' => near(tanh($x), $s / $c, :tol(1e-8)), 'sech' => near(sech($x), 1 / $c, :tol(1e-8)), 'cosech' => near(cosech($x), 1 / $s, :tol(1e-8)), 'cotanh' => near(cotanh($x), $c / $s, :tol(1e-8))) };

# atan2 takes two, of any kinds.
my @kinds = ('Num' => { .Num }, 'Rat' => { .Rat(1e-9) }, 'FatRat' => { .FatRat }, 'Str' => { .Str }, 'Real class' => { DifferentReal.new(value => $_) }, 'Cool class' => { NotComplex.new(value => $_) }).List;
law 'atan2 with any two kinds, and with one, is the angle of the point', (@kinds X @kinds X (|((-100, -10, -1, -0.1, 0.1, 1, 10, 100) X (-100, -10, -1, -0.1, 0.1, 1, 10, 100)), |((4, -4) X (4, -4)))).map({ (.[0], .[1], .[2]) }).List, -> $k, $l, $p { my ($y, $x) = ($k.value)($p[0]), ($l.value)($p[1]);
    my $angle = Complex.new($p[1].Num, $p[0].Num).log.im; ('sub' => near(atan2($y, $x), $angle), 'method' => near($y.atan2($x), $angle), 'one' => near(atan2($y), atan($p[0].Num)) && near($y.atan2, atan($p[0].Num))) };

done-laws;
