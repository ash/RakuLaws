# Laws behind roast/S02-types/num.t, infinity.t, nan.t, fatrat.t and built-in.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @finite = finite-nums;
my @tame   = tame-nums;
my @reals  = finite-reals(:n(60));
my @two    = pairs-of(@finite, @finite, :n(300));

# Num itself.
law 'Num.new coerces what can be a Num',         (flat ints(:n(30)), rats(:n(30)), finite-nums(:n(30))), -> $x { same(Num.new($x), $x.Num) && Num.new === 0e0 && same(Num.new(~$x.Num), $x.Num) };
law '++ and -- add and subtract one',            @finite, -> $v { my $a = $v; my $b = $v; my $c = $v; my $d = $v; my $pre = ++$a; my $post = $b++; my $pred = --$c; my $postd = $d--;
    ('++x' => same($pre, $v + 1) && same($a, $v + 1), 'x++' => same($post, $v) && same($b, $v + 1), '--x' => same($pred, $v - 1) && same($c, $v - 1), 'x--' => same($postd, $v) && same($d, $v - 1)) };
law 'succ and pred are + 1 and - 1',             @finite, -> $v { same($v.succ, $v + 1) && same($v.pred, $v - 1) };
law 'the minus sign U+2212 is the hyphen',       @finite, -> $v { same(−$v, -$v) && same(1 − $v, 1 - $v) && same(-(-$v), $v) && same(abs($v), $v < 0 || is-neg-zero($v) ?? -$v !! $v) };
law 'addition and multiplication are commutative', @two, -> $a, $b { same($a + $b, $b + $a) && same($a * $b, $b * $a) };
law 'the results of arithmetic on Nums are Nums', @two, -> $a, $b { so ($a + $b, $a - $b, $a * $b, $a % ($b || 1e0), -$a, $a.abs).all ~~ Num };
law 'x + 0, x * 1, x - x, x / x',                @finite, -> $v { $v + 0e0 == $v && same($v * 1e0, $v) && $v - $v == 0 && ($v == 0 || $v / $v == 1) };
law 'a Num and an Int or a Rat give a Num',      pairs-of(@tame, small-rats(:n(40))), -> $a, $r { ($a + 1) ~~ Num && ($a * $r) ~~ Num && (1 - $a) ~~ Num && ($r / $a) ~~ Num && $a + 1 == $a + 1e0 };
law '% has the sign of the divisor and is below it', pairs-of((-800 .. 800).list, (1 .. 400).list), -> $p, $q { my ($a, $b) = $p / 8e0, $q / 8e0; my $m = $a % $b; my $o = $a % -$b;
    ('range' => 0 <= $m < $b, 'negative divisor' => -$b < $o <= 0, 'exact' => same($m, $a - $b * ($a / $b).floor), 'as Rat' => equal($m, ($p / 8) % ($q / 8))) };
law 'x ** 0 is 1, x ** 1 is x, x ** 2 is x * x',  @tame, -> $v { $v ** 0 == 1 && same($v ** 1, $v) && near($v ** 2, $v * $v) && near($v ** 0.5e0, $v.sqrt) && near($v ** -1, 1 / $v) };
law 'a Num is true unless it is zero',           (flat @finite, Inf, -Inf, NaN), -> $v { ?$v === !($v == 0) && $v.Bool === ?$v };
law 'Num.raku and Str give the same Num back',   @finite, -> $v { use MONKEY-SEE-NO-EVAL; same(EVAL($v.raku), $v) && same((~$v).Num, $v) && +(~$v) == $v };
law 'a Num literal is the Num nearest to its decimal value', (^200).map({ my $digits = (1 + rnd(9)) ~ (^rnd(17)).map({ rnd(10) }).join; my $e = rnd(61) - 30; ($digits, $e) }).List, -> $digits, $e {
    use MONKEY-SEE-NO-EVAL; my $lit = EVAL($digits ~ 'e' ~ $e); my $exact = FatRat.new(+$digits, 1) * FatRat.new(10, 1) ** $e;
    ('nearest' => same($lit, $exact.Num), 'string' => same(($digits ~ 'e' ~ $e).Num, $lit), 'point' => same(EVAL($digits.substr(0, 1) ~ '.' ~ $digits.substr(1) ~ '0e' ~ ($e + $digits.chars - 1)), $lit)) };
law 'ceiling, floor, round and truncate of a Num are Ints around it', @finite.grep(*.abs < 1e15).list, -> $v {
    $v.floor ~~ Int && $v.floor <= $v <= $v.ceiling && $v.ceiling - $v.floor <= 1 && ($v.round - $v).abs <= 0.5 && $v.truncate.abs <= $v.abs };
law 'log and exp undo each other; log of a negative Num is NaN', @tame, -> $v { near(exp(log($v)), $v) && near(log($v ** 2), 2 * log($v)) && is-nan(log(-$v)) && log(0e0) == -Inf };

# The trigonometric functions of a Num (num.t goes through each).
my @angles = (^150).map({ (rnd(20001) - 10000) / 1000e0 }).list;
my @unit   = (^150).map({ (rnd(2001) - 1000) / 1000e0 }).list;
law 'sin² + cos² is 1; tan is sin / cos',        @angles, -> $x { near(sin($x) ** 2 + cos($x) ** 2, 1) && near(tan($x), sin($x) / cos($x), :tol(1e-6)) && sin($x) ~~ Num };
law 'sec, cosec and cotan are the reciprocals',  @angles.grep({ sin($_).abs > 1e-3 && cos($_).abs > 1e-3 }).list, -> $x { near(sec($x), 1 / cos($x)) && near(cosec($x), 1 / sin($x)) && near(cotan($x), 1 / tan($x), :tol(1e-6)) };
law 'the inverse functions undo the functions',  @unit, -> $x { near(sin(asin($x)), $x) && near(cos(acos($x)), $x) && near(tan(atan($x)), $x) && near(asin($x) + acos($x), pi / 2) };
law 'asin and acos outside -1 .. 1 are NaN',     @tame.grep(* > 1).list, -> $x { is-nan(asin($x)) && is-nan(acos($x)) && is-nan(asin(-$x)) };
law 'the hyperbolic functions by exp',           @angles, -> $x { near(sinh($x), (exp($x) - exp(-$x)) / 2, :tol(1e-6)) && near(cosh($x), (exp($x) + exp(-$x)) / 2) && near(tanh($x), sinh($x) / cosh($x)) && near(cosh($x) ** 2 - sinh($x) ** 2, 1, :tol(1e-5)) };
law 'the inverse hyperbolic functions undo them', @angles.grep(*.abs < 5).list, -> $x { near(asinh(sinh($x)), $x, :tol(1e-6)) && near(acosh(cosh($x)), $x.abs, :tol(1e-5)) && near(atanh(tanh($x)), $x, :tol(1e-4)) };
law 'acosh below 1 and atanh outside -1 .. 1 are NaN', @tame.grep(* > 1).list, -> $x { is-nan(acosh(1 / $x - 1e-9)) && is-nan(atanh($x)) && is-nan(atanh(-$x)) };
law 'sin is odd, cos is even, both have period tau', @angles, -> $x { near(sin(-$x), -sin($x)) && near(cos(-$x), cos($x)) && near(sin($x + tau), sin($x), :tol(1e-7)) && near(cos($x + tau), cos($x), :tol(1e-7)) };

# Infinity.
law 'Inf is above and -Inf below every finite real', @reals, -> $x { $x < Inf && $x > -Inf && Inf > $x && (Inf max $x) == Inf && (-Inf min $x) == -Inf && ($x <=> Inf) === Less && ($x cmp -Inf) === More };
law 'a finite number does not move an infinity',  @reals, -> $x { Inf + $x == Inf && Inf - $x == Inf && -Inf + $x == -Inf && $x - Inf == -Inf && $x / Inf == 0 };
law 'an infinity times a number takes its sign; times zero is NaN', @reals, -> $x { $x == 0 ?? is-nan(Inf * $x.Num) !! Inf * $x == ($x > 0 ?? Inf !! -Inf) && -Inf * $x == ($x > 0 ?? -Inf !! Inf) };
law 'Inf - Inf, Inf / Inf are NaN; Inf + Inf is Inf', [1], -> $ { is-nan(Inf - Inf) && is-nan(Inf / Inf) && Inf + Inf == Inf && Inf * Inf == Inf && -Inf * Inf == -Inf && Inf == Inf && -Inf == -Inf && Inf != -Inf };
law 'Inf is a Num, written Inf or ∞',             [1], -> $ { use MONKEY-SEE-NO-EVAL; Inf ~~ Num && ∞ === Inf && -∞ === -Inf && same-str(~Inf, 'Inf') && same-str(~-Inf, '-Inf') && same-str(Inf.raku, 'Inf')
    && 'Inf'.Num === Inf && '-Inf'.Num === -Inf && EVAL(Inf.raku) === Inf && EVAL((-Inf).raku) === -Inf && Inf.abs === Inf && (-Inf).abs === Inf };
law 'an infinity has no Int; its Rat is n/0; floor leaves it',          (Inf, -Inf, NaN), -> $x { !(try $x.Int).defined && !(try $x.Rat.Int).defined && !(try { my Int $i = $x; 1 }) && $x.Rat.denominator == 0 && $x.floor ~~ Num && $x.round ~~ Num };
law 'a number too large for a Num is Inf, too small is 0', (310 .. 400).list, -> $e { use MONKEY-SEE-NO-EVAL; EVAL("1e$e") == Inf && EVAL("-1e$e") == -Inf && EVAL("1e-" ~ ($e + 30)) == 0 && (10 ** $e).Num == Inf };
law 'a Num divided by zero throws; it is not Inf', @tame, -> $x { !(try $x / 0e0).defined && !(try $x % 0e0).defined };

# NaN.
law 'NaN is not equal to, below or above anything', (flat @reals, Inf, -Inf, NaN), -> $x { !(NaN == $x) && !(NaN < $x) && !(NaN > $x) && !(NaN <= $x) && !(NaN >= $x) && (NaN != $x) && !($x == NaN) };
law 'arithmetic with NaN is NaN',                 @reals, -> $x { is-nan(NaN + $x) && is-nan($x - NaN) && is-nan(NaN * $x) && is-nan($x / NaN) && is-nan(NaN ** 2) && is-nan(-NaN) && is-nan(NaN.abs) && is-nan(sqrt(NaN)) };
law 'NaN is itself by ===, eqv and ~~',           [1], -> $ { NaN === NaN && NaN eqv NaN && NaN ~~ NaN && NaN ~~ Num && !(1e0 ~~ NaN) && NaN.isNaN && !1e0.isNaN && !Inf.isNaN && same-str(~NaN, 'NaN') && is-nan('NaN'.Num) && NaN.raku eq 'NaN' };
law 'sqrt and log of a negative Num, 0 * Inf: all NaN', @tame, -> $x { is-nan(sqrt(-$x)) && is-nan(log(-$x)) && is-nan(0e0 * Inf) && is-nan(Inf % $x) };
law 'NaN among Complex: either part NaN',         @tame, -> $x { Complex.new(NaN, $x).isNaN && Complex.new($x, NaN).isNaN && !Complex.new($x, $x).isNaN };
law 'min and max see NaN as the largest',         @reals, -> $x { is-nan(NaN max $x) && ($x min NaN) == $x && (NaN cmp $x) === More && ($x cmp NaN) === Less && (NaN cmp NaN) === Same };

# FatRat (fatrat.t) and ObjAt (built-in.t).
law 'a FatRat stays a FatRat and keeps every digit', pairs-of(positives(:n(40)), positives(:n(40))), -> $n, $d { my $f = FatRat.new($n, $d);
    $f ~~ FatRat && ($f + 1) ~~ FatRat && ($f * $f) ~~ FatRat && ($f + 0.5) ~~ FatRat && equal($f * $d, $n) && equal($f.numerator * $d, $f.denominator * $n) && same-str($f.raku, EVAL($f.raku).raku) };
law 'ObjAt: WHICH values compare as their strings', strings(:n(60)), -> $s { my $a = ObjAt.new($s); my $b = ObjAt.new($s); $a ~~ ObjAt && $a === $b && same-str(~$a, $s) && ($a eqv $b) && !(try { ObjAt.new(:val($s)); 1 }) };

table 'num-str', (flat @finite[^40], Inf, -Inf, NaN), -> $v { ~$v };

done-laws;
