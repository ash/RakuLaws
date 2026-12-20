# Laws behind roast/S32-num/complex.t, cool-num.t, roots.t, power.t, exp.t, narrow.t, negative-zero.t
# and complex-logarithms.t: what is left of the Complex numbers. Answers come from the two parts.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @z     = complexes(:n(60));
my @nz    = @z.grep(*.abs > 0.05).List;
my @tame  = @nz.grep(*.abs < 12).List;
my @halves = (-42.7, -42.5, -42.3, 42.3, 42.5, 42.7, 72.3, 72.5, 72.7, -72.5, -72.7, 0.0, 1.2).List;
sub i-times($z) { Complex.new(-$z.im, $z.re) }
sub power($z, $n) { my $p = Complex.new(1e0, 0e0); $p = Complex.new($p.re * $z.re - $p.im * $z.im, $p.re * $z.im + $p.im * $z.re) for ^$n; $p }

# Making one, and the postfix i.
class Custom does Numeric { has $.v; multi method Numeric { $!v } }
class Cooled is Cool { has $.v; method Numeric { $!v } }
law 'x\\i is x times i, and a Complex, for a number, a numeric string and a Cool class', (|@z, 3, 2.5, 0, -7, 3e0, 17, 42).List, -> $x { my $want = i-times($x.Complex);
    ('(x)i' => equal(($x)i, $want) && ($x)i ~~ Complex, 'x\\i' => equal($x\i, $want), 'postfix:<i>' => equal(postfix:<i>($x), $want), 'Str' => equal((~$x)i, $want), 'Cool' => equal((Cooled.new(v => $x))i, $want), 'Numeric' => equal(postfix:<i>(Custom.new(v => $x)), $want)) };
law 'a literal makes a Complex with those parts', (('2i', 0, 2), ('1 + 2i', 1, 2), ('i', 0, 1), ('-i', 0, -1), ('1 - i', 1, -1), ('(3)i', 0, 3), ('3\\i', 0, 3), ('(2i)i', -2, 0), ('(2i + 3)i', -2, 3), ('<3-4i>', 3, -4), ('2i * i', -2, 0), ('1i', 0, 1)).list, -> $code, $re, $im { my $z = EVAL($code); $z ~~ Complex && equal($z.re, $re) && equal($z.im, $im) };
law 'negating gives a zero without a sign',       (1, 2.5, -3, 1e0).list, -> $y { my $z = $y\i; alike((-$z).reals.List, (0e0, -$y.Num)) && alike((-i).reals.List, (0e0, -1e0)) };
law 'a number is i, or a real, only when both parts say so', (@z X (0, 1, -1, 2.5, 1e0)).map(*.List).List, -> $z, $x { ('==' => ($z == $x) === ($z.re == $x && $z.im == 0), '!=' => ($z != $x) === !($z.re == $x && $z.im == 0), 'reversed' => ($x == $z) === ($z == $x), 'i' => i == 1i && i == Complex.new(0, 1) && 1 != 1i) };

# Comparing.
my @part = (-12, -2, 0, 2, 12, 1.5).List;
my @grid = (@part X @part).map({ Complex.new(.[0].Num, .[1].Num) }).List;
sub order($a, $b) { $a.re < $b.re ?? Less !! $a.re > $b.re ?? More !! $a.im < $b.im ?? Less !! $a.im > $b.im ?? More !! Same }
law 'cmp orders by the real part, then the imaginary; a real has 0i', (|pairs-of(@grid, @grid), |@grid.map({ ($_, $_) }), |pairs-of(@grid, (1, 2, 12, 1.5, -2e0).list, :n(150)), |pairs-of((1, 2, 12, 1.5, -2e0).list, @grid, :n(150))).List, -> $a, $b { ($a cmp $b) === order($a.Complex, $b.Complex) };
law 'a part that is NaN sorts after a number',    @grid, -> $z { (Complex.new(NaN, $z.im) cmp $z) === More && (Complex.new($z.re, NaN) cmp $z) === More };
law '< > <= >= refuse numbers that are not real', (@grid X @grid).grep({ .[0].im != 0 || .[1].im != 0 }).head(200).map(*.List).List, -> $a, $b { ('<' => throws-a({ $a < $b }), '>' => throws-a({ $a > $b }), '<=' => throws-a({ $a <= $b }), '>=' => throws-a({ $a >= $b })) };
my @near = ((41, 42, 43, 41e0, 42e0, 42.0, 43.0, 0.5).list X (41, 42, 43).list X (0, 1e-15, -1e-15)).map({ (.[0], Complex.new(.[1].Num, .[2].Num)) }).List;
law 'an imaginary part next to nothing is nothing for <=> and ≅', @near, -> $x, $z { ('<=>' => ($x <=> $z) === ($x < $z.re ?? Less !! $x > $z.re ?? More !! Same), 'reversed' => ($z <=> $x) === ($z.re < $x ?? Less !! $z.re > $x ?? More !! Same), '≅' => ($x ≅ $z) === ($x == $z.re), '=~=' => ($x =~= $z) === ($x == $z.re)) };
law 'two that differ in either part by one bit are different', (1180591620717411303424e0, 1e0, 0.1e0, 1e300, 3e-5).list, -> $x { my $y = $x * (1 + 2e0 ** -52); my $z = Complex.new($x, $x); my @other = Complex.new($y, $x), Complex.new($x, $y), Complex.new($y, $y);
    ('!=' => so(@other.map({ $_ != $z && !($_ == $z) }).all), '!===' => so(@other.map({ $_ !=== $z }).all), 'WHICH' => so(@other.map({ .WHICH ne $z.WHICH }).all), 'itself' => Complex.new($x, $x) === $z && Complex.new($x, $x).WHICH eq $z.WHICH) };
my @zeros = ((0e0, -0e0) X (0e0, -0e0)).map({ Complex.new(.[0], .[1]) }).List;
law '=== tells the signs of both zeros',          (@zeros X @zeros).map(*.List).List, -> $a, $b { my $same = is-neg-zero($a.re) == is-neg-zero($b.re) && is-neg-zero($a.im) == is-neg-zero($b.im); ($a === $b) === $same && $a == $b };
law 'raku reads back with the signs of both zeros', @zeros, -> $z { my $b = EVAL($z.raku); $b === $z && is-neg-zero($b.re) == is-neg-zero($z.re) && is-neg-zero($b.im) == is-neg-zero($z.im) };

# To a real.
law 'with nothing in the imaginary part it converts as its real part', (1, 1.2, -3.7, 0, 42, 0.932, 2.5e0, -1e0).list, -> $x { my $z = $x + 0i;
    ('Real' => $z.Real ~~ Real && equal($z.Real, $x), 'Int' => same($z.Int, $x.Int), 'Rat' => $z.Rat ~~ Rat && near($z.Rat, $x), 'Num' => same($z.Num, $x.Num), 'Complex' => $z.Complex === $z) };
law 'it has a Num exactly when its imaginary part is within $*TOLERANCE', ((1e-20, 1e-15, 1e-9).list X (1e-22, 1e-17, 1e-12, 1e-5, 1)).map(*.List).List, -> $tol, $im { my $z = Complex.new(-1e0, $im.Num); my $*TOLERANCE = $tol; $im < $tol ?? equal(Num($z), -1) !! throws-a({ Num($z) }) };
law 'narrow: to the narrowest type that holds it, a last digit too many forgiven', ((1 .. 9).list X (1 .. 9)).map(*.List).List, -> $a, $b { my $n = $a + 10 * $b; my $bit = 2e0 ** -52;
    ('Num' => same(($n * (1 + $bit)).narrow, $n) && same(((.1e0 + .2e0) * 10).narrow, 3), 'Complex Int' => same(Complex.new($n, 0).narrow, $n), 'Complex Num' => same(Complex.new($n + 0.5, 0).narrow, ($n + 0.5).Num),
     'exp(i k pi)' => $a > 8 || same(exp(i * pi * $a).narrow, $a %% 2 ?? 1 !! -1), 'zero' => same((0+0i).narrow, 0), 'stays' => Complex.new(0, $a + 0.5).narrow ~~ Complex && Complex.new($a, $b).narrow === Complex.new($a, $b)) };

# The rounders work on each part.
law 'floor, ceiling, round and truncate of a Complex are those of its parts', (@halves X @halves).map(*.List).List, -> $re, $im { my $z = Complex.new($re.Num, $im.Num); my sub parts(&f) { Complex.new(f($re), f($im)) };
    my &low = -> $x { $x.numerator div $x.denominator }; my &high = -> $x { -(-$x.numerator div $x.denominator) };
    ('floor' => equal($z.floor, parts(&low)), 'ceiling' => equal($z.ceiling, parts(&high)), 'truncate' => equal($z.truncate, parts({ $_ < 0 ?? high($_) !! low($_) })), 'round' => equal($z.round, parts({ low($_ + 1/2) }))) };
law 'round to a scale rounds both parts to it',   pairs-of((5.123456789+3.987654321i, -2.5+7.25i, 0.04-0.06i, |@z.head(30)).list, (1, 5, 1/100, 1e-3, 0.1, 2).list), -> $z, $s { my $r = $z.round($s); my &fits = -> $got, $x { ($got - $x).abs <= $s * 0.500001 && ($got / $s - ($got / $s).round).abs < 1e-6 };
    ('Complex' => $r ~~ Complex, 're' => fits($r.re, $z.re), 'im' => fits($r.im, $z.im)) };

# Powers.
law 'z ** n is z times itself n times',           ((|@tame.head(20), 4+0i, 1i, 5i, 3i, -3i, |(1, 5, 9, 13).map({ Complex.new(1.681792830507429e0 * cos($_ * pi / 8), 1.681792830507429e0 * sin($_ * pi / 8)) })).list X (0 .. 7)).map(*.List).List, -> $z, $n { my $want = power($z, $n); my $r = $z ** $n; ('type' => $r ~~ Complex, 'value' => ($r - $want).abs <= 1e-9 * (1 max $want.abs), 'Complex n' => (($z ** ($n + 0i)) - $want).abs <= 1e-8 * (1 max $want.abs)) };
law 'z ** w is exp(w log z), from size and angle', pairs-of(@tame, (|@tame, 0.5, 3.0, -1.5e0)), -> $z, $w { my $l = Complex.new($z.abs.log, atan2($z.im, $z.re)); my $want = exp($w * $l); my $d = 1e-7 * (1e-3 max $want.abs); $want.abs > 1e200 || (('**' => ($z ** $w - $want).abs <= $d, 'exp' => (exp($w * log($z)) - $want).abs <= $d)).map(*.value).all.so };
law 'a real to a Complex power turns by its logarithm', (|pairs-of((2, 10, 0.5, 2.5e0, exp(1)).list, (|@tame.grep(*.abs < 5), pi * 1i)), (exp(1), pi * 1i)).List, -> $x, $w { my $want = Complex.new(cos($w.im * $x.log), sin($w.im * $x.log)) * ($x.log * $w.re).exp; ($x ** $w - $want).abs <= 1e-8 * (1 max $want.abs) };
law 'zero to a power, when one of them is Complex', (2, 2.5, 1, 3e0, 2+0i, 1.5+0i).list, -> $w { my $z = 0+0i; my $r = 0 ** $w.Complex;
    ('0i ** w' => near($z ** $w, 0), '0 ** w' => near($r, 0), 'to zero' => same($z ** 0, 1+0i) && same($z ** $z, 1+0i) && same(0 ** $z, 1+0i)) };
law 'z ** 0.5 is sqrt(z): half the angle, so the right half of the plane', (|@nz, 4+0i, -1+0i, -4+0i, 1i, -9+0i).List, -> $z { my $r = $z.abs.sqrt; my $t = atan2($z.im, $z.re) / 2; my $want = Complex.new($r * cos($t), $r * sin($t)); ('sqrt' => near(sqrt($z), $want), '** 0.5' => near($z ** 0.5, $want), 'method' => near($z.sqrt, $want)) };

# Logarithms and exponentials with a base.
sub ln($z) { Complex.new($z.Complex.abs.log, atan2($z.Complex.im, $z.Complex.re)) }
law 'log, log2, log10 and log to any base, for a Complex', pairs-of((1+i, -1+i, -2-3i, -1i, -1+0i, |@nz).List, (2, 10, 1i, 2+1i, 0.5, 10i).list), -> $z, $b { my $l = ln($z);
    ('log' => near(log($z), $l) && log($z) ~~ Complex, 'log2' => near(log2($z), $l / 2.log) && near($z.log2, $l / 2.log), 'log10' => near(log10($z), $l / 10.log) && log10($z) ~~ Complex, 'base' => near(log($z, $b), $l / ln($b), :tol(1e-8)) && near($z.log($b), $l / ln($b), :tol(1e-8))) };
law 'a real to a Complex base',                   pairs-of((2, e, 1.01, 10, 17).list, (1i, 2+1i, 10i, -1+1i).list), -> $x, $b { near($x.log($b), $x.log / ln($b)) && near(log($x, $b), $x.log / ln($b)) };
law 'exp(z, b) is b ** z, with either one Complex', pairs-of((|@tame.grep(*.abs < 4), pi * 1i, -1i * pi).List, (2, 10, 0.5, 2+1i, pi * 1i).list), -> $z, $b { my $want = exp($z * ln($b)); my $two = exp(2 * ln($b));
    ('method' => near($z.exp($b), $want, :tol(1e-7)), 'sub' => near(exp($z, $b), $want, :tol(1e-7)), 'real z' => near(2.exp($b), $two, :tol(1e-7))) };
law 'exp(x, b) at the ends, and back from log(x, b)', (2, 10, 1.5, 7).list, -> $b { ('Inf' => exp(Inf, $b) == Inf && Inf.exp($b) == Inf, '-Inf' => exp(-Inf, $b) == 0, 'NaN' => is-nan(exp(NaN, $b)), 'log' => so((100, 2, 0.3, 12.5).map({ near(exp(log($_, $b), $b), $_) }).all)) };

# Cool things in place of numbers.
law 'a Cool class that is a Complex: each function uses its Numeric, as invocant and as argument', (|@tame, 1.1+2.1i).List, -> $z { my $c = Cooled.new(v => $z); my @f = <conj exp log log2 log10 sqrt abs cis>;
    (|@f.map(-> $m { $m => same($c."$m"(), $z."$m"()) }), 'exp with' => same($c.exp('2'), $z.exp(2)) && same('3'.exp($c), 3.exp($z)) && same($c.exp($c), $z.exp($z)),
     'log with' => same($c.log('17'), $z.log(17)) && same('17'.log($c), 17.log($z)) && same($c.log($c), $z.log($z)), 'roots' => near($c.roots('3')[0] ** 3, $z, :tol(1e-6)) && $c.roots('3').elems == 3) };
law 'cis(x) is exp(ix), for a real, a string and a Complex', (17, '17', 0.5, i, 4+2i, |@tame.grep(*.abs < 6)).List, -> $x { my $z = $x.Numeric.Complex; my $want = Complex.new(cos($z.re), sin($z.re)) * exp(-$z.im); near($x.cis, $want) && ($x !~~ Real || near(cis($x), $want)) };
law 'every root of a numeric string is there, once', ((1, 17, 8, 100, 2.5).list X (1 .. 8)).map(*.List).List, -> $x, $n { my @got = (~$x).roots(~$n); my $r = ($x.log / $n).exp;
    equal(+@got, $n) && so((^$n).map(-> $k { my $want = Complex.new($r * cos(tau * $k / $n), $r * sin(tau * $k / $n)); @got.grep({ ($_ - $want).abs < 1e-6 }) == 1 }).all) };
law 'unpolar and round with string arguments',    pairs-of((17, 1.01, 2.5, 17.25).list, (42, -3.14, 0.1).list), -> $r, $t { near((~$r).unpolar(~$t), Complex.new($r * cos($t), $r * sin($t))) && near((~$r).round('0.1'), ($r * 10 + 1/2).floor / 10) };

# Roots where there are none, or not enough.
my @odd = (0, 1, 100, Inf, -Inf, NaN, -8, 2.5).List;
law 'roots(x, n) for n below 1 is one NaN',       (@odd X (0, -1, -3)).map(*.List).List, -> $x, $n { my @r = roots($x, $n); @r == 1 && @r[0] ~~ NaN };
law 'the first root of x is x itself, for Inf, NaN and zero too', @odd, -> $x { my @r = roots($x, 1); equal(+@r, 1) && ($x != $x ?? @r[0] ~~ NaN !! @r[0] ~~ $x || near(@r[0], $x)) };
law 'zero has n roots, all zero',                 ((0, 0e0, 0.0).list X (1 .. 6)).map(*.List).List, -> $x, $n { my @r = $x.roots($n); equal(+@r, $n) && so(@r.map({ .abs < 1e-12 }).all) };
law 'the roots of any number, from its size and angle', (|pairs-of((4, -1, 16, -8, 8.5, 1i, 1+1i, -8e0, |@tame).List, (1 .. 6).list), (4, 2), (-1, 2), (16, 4), (1i, 2), (1+1i, 2), (8, 3), (-8e0, 3), (8.5, 4), (8i, 4)).List, -> $x, $n { my $l = ln($x); my @r = roots($x, $n); my @m = $x.roots($n);
    equal(+@r, $n) && equal(+@m, $n) && so(@m.map(-> $v { @r.grep({ ($_ - $v).abs < 1e-6 }) == 1 }).all) && so((^$n).map(-> $k { my $want = exp(($l + 2i * pi * $k) / $n); @r.grep({ ($_ - $want).abs < 1e-6 }) == 1 }).all) };

law 'a Complex with a Complex in + - * /, worked out from the parts', (|(<+ - * />.list X ((3+4i, 2-1i), (1+1i, 1-1i), (2i, 1i), (0+0i, 2+3i), (1.5+0i, 0-2i))).map({ (.[0], |.[1]) }), |triples-of(<+ - * />.list, @tame, @nz)).List, -> $op, $a, $b { my ($p, $q, $r, $s) = $a.re, $a.im, $b.re, $b.im; my $size = $r * $r + $s * $s;
    my ($re, $im) = $op eq '+' ?? ($p + $r, $q + $s) !! $op eq '-' ?? ($p - $r, $q - $s) !! $op eq '*' ?? ($p * $r - $q * $s, $p * $s + $q * $r) !! (($p * $r + $q * $s) / $size, ($q * $r - $p * $s) / $size);
    my $got = $op eq '+' ?? $a + $b !! $op eq '-' ?? $a - $b !! $op eq '*' ?? $a * $b !! $a / $b; ('type' => $got ~~ Complex, 're' => near($got.re, $re, :tol(1e-8)), 'im' => near($got.im, $im, :tol(1e-8))) };
law 'a numeric type makes its zero when it is given nothing', ((Complex, Complex.new(0, 0)), (Num, 0e0), (Rat, 0/1), (FatRat, FatRat.new(0, 1)), (Int, 0), (Duration, Duration.new(0))).list, -> $T, $zero { alike($T.new, $zero) && $T.new == 0 && $T.new.WHAT === $T };
# Roast power.t:67. With the principal logarithm of -1, i pi, the answer is e ** pi.
law 'a negative real to a Complex power turns by pi', (((-1), -1i), ((-1), 1i), (-1, 0.5+0i), (-2, 1i), (-2.5, 1+1i), (-3e0, 0.5-1i)).list, -> $x, $w { my $want = exp($w * Complex.new(log(-$x), pi)); near($x ** $w, $want, :tol(1e-8)) };

done-laws;
