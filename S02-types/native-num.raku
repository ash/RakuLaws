# Laws behind the native halves of roast/S02-types/num.t, and its literals, with infinity.t and nan.t:
# operators and functions on native num variables, set or never set, and what a decimal literal stands for.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @finite = finite-nums(:n(60));
my @every  = (|@finite, Inf, -Inf, NaN).List;
my @small  = (-16 .. 16).list;
my @powers = (^60).map({ ((rnd(41) - 20), rnd(9) - 4) }).List;

# A num never set is zero.
law 'a num that was never set is 0e0 to + - * and to unary minus and abs', @finite, -> $v { my num $u; my num $x = $v; my $zero = ($v < 0 || is-neg-zero($v)) ?? -0e0 !! 0e0; my $same = $v == 0 ?? 0e0 !! $v;
    ('u + x' => same($u + $x, $same), 'x + u' => same($x + $u, $same), 'u + u' => same($u + $u, 0e0), 'u * x' => same($u * $x, $zero), 'x * u' => same($x * $u, $zero), 'u * u' => same($u * $u, 0e0), 'x - u' => same($x - $u, $v),
     '-u' => same(-$u, -0e0), '−u' => same(−$u, -0e0), 'abs' => same(abs($u), 0e0)) };
law 'a num that was never set is 0e0 to ** and %', (|(-8 .. 8), 0.5, -0.5).map(*.Num).List, -> $v { my num $u; my num $z = 0e0; my num $x = $v;
    ('u ** x' => same($u ** $x, $v > 0 ?? 0e0 !! $v < 0 ?? Inf !! 1e0), 'x ** u' => same($x ** $u, 1e0), 'u ** u' => same($u ** $u, 1e0), 'z ** u' => same($z ** $u, 1e0), 'u ** z' => same($u ** $z, 1e0), 'u % x' => $v == 0 || same($u % $x, 0e0)) };
law 'unary minus and abs of a num, also of zero', @every, -> $v { my num $x = $v; my $sign = $v < 0 || is-neg-zero($v);
    $v != $v ?? is-nan(-$x) && is-nan(abs($x)) !! ('-' => same(-$x, 0e0 - $v || ($sign ?? 0e0 !! -0e0)), '−' => same(−$x, 0e0 - $v || ($sign ?? 0e0 !! -0e0)), 'abs' => same(abs($x), $sign ?? 0e0 - $v !! $v), 'kept' => same($x, $v)) };
law '++ and -- on a num that is a whole number', (|(-30 .. 30), 2**31, 2**52, -(2**52)).map(*.Num).List, -> $v { my num $a = $v; my num $b = $v; my num $c = $v; my num $d = $v; my $up = $v + 1; my $down = $v - 1;
    my $pre = ++$a; my $post = $b++; my $pred = --$c; my $postd = $d--;
    ('++x' => same($pre, $up) && same($a, $up), 'x++' => same($post, $v) && same($b, $up), '--x' => same($pred, $down) && same($c, $down), 'x--' => same($postd, $v) && same($d, $down)) };
law 'x++ and x-- give the num as it was, whatever it was', @finite, -> $v { my num $b = $v; my num $d = $v; my $post = $b++; my $postd = $d--; ('x++' => same($post, $v) && same($b, $v + 1), 'x--' => same($postd, $v) && same($d, $v - 1)) };
law '++ and -- on a num or a Num that was never set, n times', (1 .. 12).list, -> $n { my num $a; my num $b; my num $c; my num $d; my Num $A; my Num $B; my Num $C; my Num $D; my (@a, @b, @c, @d, @A, @B, @C, @D);
    for ^$n { @a.push(++$a); @b.push($b++); @c.push(--$c); @d.push($d--); @A.push(++$A); @B.push($B++); @C.push(--$C); @D.push($D--) }
    my $up = (1 .. $n).map(*.Num).List; my $from = (^$n).map(*.Num).List;
    ('++num' => alike(@a.List, $up), 'num++' => alike(@b.List, $from), '--num' => alike(@c.List, $up.map(0e0 - *).List), 'num--' => alike(@d.List, $from.map(0e0 - *).List), 'left' => so((+$a, +$b, -$c, -$d).all === $n.Num),
     '++Num' => alike(@A.List, $up), 'Num++' => alike(@B.List, $from), '--Num' => alike(@C.List, $up.map(0e0 - *).List), 'Num--' => alike(@D.List, $from.map(0e0 - *).List), 'Left' => so(($A, $B, -$C, -$D).all === $n.Num)) };

# Arithmetic, checked against integers.
law '% of two nums is the mod of the integers, and takes the sign of the divisor', (|((0, 4), (4, 5), (5, 4), (0, -4), (-4, 5), (5, -4)), |pairs-of(@small, @small.grep(* != 0).List)).List, -> $p, $q { my num $a = $p / 4e0; my num $b = $q / 4e0; my num $i = $p.Num; my num $j = $q.Num;
    ('whole' => same($i % $j, ($p mod $q).Num), 'quarters' => same($a % $b, ($p mod $q) / 4e0), 'zero' => same(0e0 % $j, 0e0)) };
law 'a num to a whole power is the power of the integer', (|@powers, (0, 0), (0, 1), (0, 2), (2, 0), (2, 1), (2, 2), (-2, 0), (-2, 1), (-2, 2), (2, -2), (-2, -2)).List, -> $p, $n { my num $x = $p.Num; my num $y = $n.Num;
    $n >= 0 ?? same($x ** $y, ($p ** $n).Num) !! $p == 0 ?? same($x ** $y, Inf) !! near($x ** $y, 1e0 / ($p ** -$n).Num) };
law 'a num to the power 1/n is the nth root, to the power k/n the kth power of that', (|((5, 3, 1), (5, 3, 2)), |triples-of((1 .. 12).list, (2 .. 6).list, (1 .. 6).list, :n(150))).List, -> $r, $n, $k { my num $x = ($r ** $n).Num; my num $one = (1 / $n).Num; my num $more = ($k / $n).Num;
    near($x ** $one, $r) && near($x ** $more, $r ** $k) };
law 'a num and a Num, a num and an Int together', pairs-of(tame-nums(:n(40)), tame-nums(:n(40))), -> $v, $w { my num $x = $v; my Num $Y = $w; my Int $I = 3; ('*' => same($x * $Y, $v * $w), '+' => same($x + $Y, $v + $w), 'Int' => same($x * $I, $v + $v + $v) || near($x * $I, $v + $v + $v)) };
law 'ceiling of a num is the next whole Num up, and infinities and NaN stay', (|(^60).map({ (rnd(4001) - 2000) / 8e0 }), 4.7e0, 4.2e0, -4.7e0, -4.2e0, 0e0, -0e0, Inf, -Inf, NaN).List, -> $v { my num $x = $v; my num $u; my $c = ceiling($x);
    ('type' => $c ~~ Num, 'value' => ($v != $v ?? is-nan($c) !! $v.abs == Inf || $v %% 1 ?? same($c, $v) !! equal($c, -((-$v * 8).Int div 8))), 'never set' => same(ceiling($u), 0e0)) };
law 'log of a num: none below zero, -Inf at zero, undone by exp', (|tame-nums(:n(60)), 42e0, 1e0, 0e0, -0e0, -42e0, -Inf, Inf, NaN).List, -> $v { my num $x = $v; my num $u; my $l = log($x);
    ('value' => ($v != $v || $v < 0 ?? is-nan($l) !! $v == 0 ?? same($l, -Inf) !! $v == 1 || $v == Inf ?? same($l, $v == 1 ?? 0e0 !! Inf) !! near(2.718281828459045e0 ** $l, $v)), 'never set' => same(log($u), -Inf)) };
law 'a num divided by zero fails, and says what was divided', (5e0, 0e0, -2.5e0, 1e300, -0e0).List, -> $v { my num $a = $v; my num $z; my $mod = exception-of({ $a % $z }); my $div = exception-of({ $a / $z });
    ('%' => $mod ~~ X::Numeric::DivideByZero && $mod.using eq '%' && $mod.numerator == $v, '/' => $div ~~ X::Numeric::DivideByZero && $div.using eq '/' && $div.numerator == $v, 'a Failure' => do { my $f = $a % $z; my $was = $f ~~ Failure; $f.so; $was }) };
law 'a power too small for a num fails with an underflow', (|pairs-of((5e0, 2e0, 10e0, 1e10, 1.5e0).List, (-1e20, -1e10, -1e6).List, :n(30)), (5e-324, 2e0), (1e-200, 2e0), (0.5e0, 1e20)).List, -> $v, $e { my num $a = $v; my num $b = $e; throws-a({ $a ** $b }, X::Numeric::Underflow) };

# The trigonometric functions at angles whose sines are known as square roots. An angle is k / 120 of pi.
sub prefix:<√>($x) { sqrt($x) }
my %sine = 0 => 0e0, 10 => (√6 - √2) / 4, 12 => (√5 - 1) / 4, 15 => √(2 - √2) / 2, 20 => 0.5e0, 24 => √(10 - 2 * √5) / 4, 30 => √2 / 2, 36 => (√5 + 1) / 4,
    40 => √3 / 2, 45 => √(2 + √2) / 2, 48 => √(10 + 2 * √5) / 4, 50 => (√6 + √2) / 4, 60 => 1e0;
sub sine(Int $k) { my $m = $k mod 240; $m > 120 ?? -sine($m - 120) !! %sine{$m > 60 ?? 120 - $m !! $m} }
sub cosine(Int $k) { sine($k + 60) }
my @known  = %sine.keys.map(*.Int).sort.List;
my @acute  = (|@known.map(-*), |@known).List;
my @angles = (|@acute, |@known.map(120 - *), |@known.map(* + 120), |@known.map(* - 240), 180, -180, 240, -240, 300, -300, 720).List;
law 'sin, cos, tan, sec, cosec and cotan of a num at the angles whose values are square roots', @angles, -> $k { my num $x = $k * pi / 120; my ($s, $c) = sine($k), cosine($k);
    ('sin' => near(sin($x), $s), 'cos' => near(cos($x), $c), 'tan' => $c == 0 || near(tan($x), $s / $c), 'sec' => $c == 0 || near(sec($x), 1 / $c), 'cosec' => $s == 0 || near(cosec($x), 1 / $s), 'cotan' => $s == 0 || near(cotan($x), $c / $s),
     'Num' => sin($x) ~~ Num && cotan($x) ~~ Num) };
law 'asin, acos, atan, asec and acotan of a num give those angles back', @acute, -> $k { my $want = $k * pi / 120; my ($s, $c) = sine($k), cosine($k); my num $x = $s; my num $cos = sine($k + 60 - 60 * 2 * ($k > 60)); my num $co = cosine($k + 60);
    ('asin' => near(asin($x), $want), 'acos' => near(acos($co), $want + pi / 2), 'atan' => $c == 0 || do { my num $t = $s / $c; near(atan($t), $want) },
     'asec' => $s == 0 || do { my num $t = 1 / -$s; near(asec($t), $want + pi / 2) }, 'acosec' => $s == 0 || do { my num $t = 1 / $s; near(acosec($t), $want) }, 'acotan' => $s == 0 || do { my num $t = $c / $s; near(acotan($t), $want) || $c.abs < 1e-12 }) };
law 'atan of a num is the area under 1 / (1 + x²)', (|(-12 .. 12).map(* / 4e0), pi, -pi).List, -> $v { my num $x = $v; my $n = 200; my $h = $v / $n; my $f = -> $t { 1 / (1 + $t * $t) };
    near(atan($x), $h / 3 * ($f(0) + $f($v) + 4 * (1, 3 ... $n - 1).map({ $f($_ * $h) }).sum + 2 * (2, 4 ... $n - 2).map({ $f($_ * $h) }).sum), :tol(1e-6)) };
# The Num called pi is short of the real one by this much, so near a pole a function is one over the distance to it.
my $short = 1.2246467991473532e-16;
law 'near a pole: tan, sec and cotan of a num are one over the distance', (1, -1, 2, -2, 4, -4, 8).List, -> $m { my num $half = $m * pi / 2; my num $whole = $m * pi; my $sign = $m < 0 ?? -1 !! 1; my ($a, $b);
    ('tan' => $m.abs != 1 || near(tan($half), 2 / ($m * $short), :tol(1e-4)),
     'sec' => $m.abs != 1 || near(sec($half), 2 / $short, :tol(1e-4)), 'cotan' => near(cotan($whole), -1 / ($m * $short), :tol(1e-4))) };

# The same functions at the ends: f(never set), f(0), f(-0), f(NaN), f(Inf), f(-Inf). An empty string is a point not asked about.
my %ends =
    sin    => (0e0, 0e0, -0e0, NaN, NaN, NaN),   cos   => (1e0, 1e0, 1e0, NaN, NaN, NaN),      tan   => (0e0, 0e0, -0e0, NaN, NaN, NaN),
    asin   => (0e0, 0e0, -0e0, NaN, NaN, NaN),   acos  => (pi/2, pi/2, pi/2, NaN, NaN, NaN),   atan  => (0e0, 0e0, -0e0, NaN, pi/2, -pi/2),
    sec    => (1e0, 1e0, 1e0, NaN, NaN, NaN),    asec  => (NaN, NaN, NaN, NaN, pi/2, pi/2),    cotan => (Inf, Inf, -Inf, NaN, NaN, NaN),
    acotan => (pi/2, pi/2, -pi/2, NaN, 0e0, -0e0), sinh => (0e0, 0e0, -0e0, NaN, Inf, -Inf),   cosh  => (1e0, 1e0, 1e0, NaN, Inf, Inf),
    tanh   => (0e0, 0e0, -0e0, NaN, 1e0, -1e0),  asinh => (0e0, 0e0, '', NaN, Inf, -Inf),      acosh => (NaN, NaN, NaN, NaN, Inf, NaN);
my %by-name = :&sin, :&cos, :&tan, :&asin, :&acos, :&atan, :&sec, :&asec, :&cotan, :&acotan, :&sinh, :&cosh, :&tanh, :&asinh, :&acosh, :&atanh;
law 'the functions at zero, NaN and the infinities, and of a num never set', %ends.keys.sort.List, -> $name { my &f = %by-name{$name}; my $want = %ends{$name}; my num $u; my num $zero = 0e0; my num $minus = -0e0; my num $nan = NaN; my num $inf = Inf; my num $ninf = -Inf;
    my @got = f($u), f($zero), f($minus), f($nan), f($inf), f($ninf);
    (<unset zero minus-zero NaN Inf -Inf> Z=> (^6).map(-> $i { $want[$i] ~~ Str || same(@got[$i], $want[$i].Num) || ($want[$i].abs == pi/2 && near(@got[$i], $want[$i])) })).List };
law 'asin and acos outside -1 .. 1, asec inside it, acosh below 1: all NaN', (|tame-nums(:n(60)).grep(* > 1), 1.1e0, 1e100, 1e200, e, pi, tau, 1e20).List, -> $v { my num $out = $v; my num $neg = -$v; my num $in = 1 / $v; my num $nin = -1 / $v; my num $one = -1e0;
    ('asin' => is-nan(asin($out)) && is-nan(asin($neg)), 'acos' => is-nan(acos($out)) && is-nan(acos($neg)), 'asec' => is-nan(asec($in)) && is-nan(asec($nin)), 'acosh' => is-nan(acosh($in)) && is-nan(acosh($neg)) && is-nan(acosh($one))) };
law 'sinh, cosh and tanh of a large num have reached their limits', (1e20, 1e5, 1e100, 1e3).List, -> $v { my num $x = $v; my num $m = -$v;
    ('sinh' => same(sinh($x), Inf) && same(sinh($m), -Inf), 'cosh' => same(cosh($x), Inf) && same(cosh($m), Inf), 'tanh' => same(tanh($x), 1e0) && same(tanh($m), -1e0)) };
law 'the hyperbolic functions of a num by powers of e, and their inverses by log', (|(^60).map({ rnd(6000) / 1000e0 }), e, 0e0, 1e0, pi, tau, 1e2).List, -> $v { my num $x = $v; my num $m = -$v; my num $big = $v + 1; my num $part = $v / 101; my ($p, $q) = 2.718281828459045e0 ** $v, 2.718281828459045e0 ** -$v;
    ('sinh' => near(sinh($x), ($p - $q) / 2) && near(sinh($m), ($q - $p) / 2), 'cosh' => near(cosh($x), ($p + $q) / 2) && near(cosh($m), ($p + $q) / 2), 'tanh' => near(tanh($x), ($p - $q) / ($p + $q)) && near(tanh($m), ($q - $p) / ($p + $q)),
     'asinh' => near(asinh($x), log($v + sqrt($v * $v + 1))) && near(asinh($m), -log($v + sqrt($v * $v + 1))), 'acosh' => near(acosh($big), log($big + sqrt($big * $big - 1)), :tol(1e-7)),
     'atanh' => near(atanh($part), log((1 + $part) / (1 - $part)) / 2) && near(atanh(-$part), log((1 - $part) / (1 + $part)) / 2)) };
law 'acosh of 1e20 and atanh at its ends', (1,), -> $ { my num $x = 1e20; my num $one = 1e0; my num $minus = -1e0; near(acosh($x), log(2e0) + 20 * log(10e0)) && same(atanh($one), Inf) && same(atanh($minus), -Inf) };
# Roast asks for infinity where the square of the argument is too large for a Num.
law 'asinh and acosh of a num whose square is too large are Inf', (1e200, 1e160, 1.5e300).List, -> $v { my num $x = $v; same(asinh($x), Inf) && same(acosh($x), Inf) };
law 'asinh is odd, down to the sign of zero, and -Inf where the square is too large', (-0e0, -1e200, -1e160).List, -> $v { my num $x = $v; same(asinh($x), $v == 0 ?? -0e0 !! -Inf) && same-str(~asinh($x), $v == 0 ?? '-0' !! '-Inf') };

# Infinities and NaN.
law 'anything to the power 0 is 1',       (|@every, 0, 4, -3, 10**40, 0.5, -2.5).List, -> $x { equal($x ** 0, 1) && equal($x ** 0e0, 1) };
law '-x² is -(x²), with either minus sign', (|finite-nums(:n(40)).grep({ $_ == 0 || .abs > 1e-150 }), Inf, |ints(:n(20)), |small-rats(:n(20))).List, -> $x { my $want = 0 - $x * $x; ('-' => equal(-$x², $want), '−' => equal(−$x², $want), '**' => equal(-$x ** 2, $want), '∞' => (-∞² === -Inf && −∞² === -Inf && -Inf² === -Inf && −Inf² === -Inf)) };
law 'truncate, floor, ceiling and round leave what has no whole part', (Inf, -Inf, NaN).List, -> $x { ('truncate' => same(truncate($x), $x) && ?(truncate($x) ~~ $x), 'method' => same($x.truncate, $x), 'others' => same($x.floor, $x) && same($x.ceiling, $x) && same($x.round, $x)) };
law 'no Int in an infinity or NaN: X::Numeric::CannotConvert', (Inf, -Inf, NaN).List, -> $x { my $e = exception-of({ $x.Int }); $e ~~ X::Numeric::CannotConvert && $e.source === $x && $e.target === Int };
law 'only NaN matches NaN',               (|finite-reals(:n(30)), Inf, -Inf, '4', 4, 4e0).List, -> $x { !($x ~~ NaN) && ?(NaN ~~ NaN) };
law 'a Num and a num hold every Num, infinities and NaN among them', @every, -> $v { my Num $N = $v; my num $x = $v; my num $y = $v; ('Num' => same($N, $v) && $N === $v, '===' => $x === $y, 'eqv' => $x eqv $y, 'raku' => same(EVAL($N.raku), $v)) };
law 'an object of a subclass of Num that is NaN: not ==, not ===', (NaN,), -> $n { my class Own is Num { }; my $own = Own.new($n); ($own == NaN) === False && ($own === NaN) === False && ($own != NaN) === True };

# What a decimal literal stands for, worked out in integers: the 53-bit number nearest to n / d, as m * 2 ** e.
sub nearest(Int $n, Int $d) {
    my $e = $n.msb - $d.msb - 52; my ($m, $r, $den);
    loop {
        my $num = $e < 0 ?? $n +< -$e !! $n; $den = $e > 0 ?? $d +< $e !! $d;
        ($m, $r) = $num div $den, $num mod $den;
        if $m >= 2 ** 53 { $e++; next }
        if $m < 2 ** 52 { $e--; next }
        last
    }
    $m++ if 2 * $r > $den || 2 * $r == $den && $m !%% 2;
    if $m == 2 ** 53 { $m = 2 ** 52; $e++ }
    ($m, $e)
}
# A positive Num taken apart the same way, with multiplications that are exact.
my @steps = (512, 256, 128, 64, 32, 16, 8, 4, 2, 1).map({ ($_, 2e0 ** $_) }).List;
sub parts(Num $v) {
    my $x = $v; my $e = 0;
    for @steps -> ($k, $f) { while $x < 2e0 ** 53 / $f { $x = $x * $f; $e -= $k } }
    for @steps -> ($k, $f) { while $x >= 2e0 ** 52 * $f { $x = $x / $f; $e += $k } }
    ($x.Int, $e)
}
# digits, and the power of ten of the last one
my @decimals = (('24143104533155777044', -163), ('241431045331557783896', -164), ('86004303003045451885', -278), ('860430300304545505660', -279), ('33111563566342757550', 185), ('311156356634276029730', 184), ('2026887777243374', -63),
    ('9998999999999999', -15), ('99989999999999991', -16), ('1', -1), ('2', -1), ('3', -1), ('1180591620717411303424', 0), ('1180591620717409992704', 0), ('777777777777777777777', -21), ('7777777777777777777771', -22), ('60221409', 16), ('12', 307),
    |(^80).map({ ((1 + rnd(9)) ~ (^rnd(24)).map({ rnd(10) }).join, rnd(500) - 260) })).List;
# One program gives every literal in four spellings.
sub spellings($digits, $e) { my $p = 1 + $digits.chars div 2; my $whole = $digits.substr(0, $p); my $rest = $digits.substr($p) ~ '0'; ($digits ~ 'e' ~ $e, $whole ~ '.' ~ $rest ~ 'e' ~ ($e + $digits.chars - $p), "0.{$digits}e{$e + $digits.chars}", "0.00{$digits}e{$e + $digits.chars + 2}") }
my @literals = @decimals.map({ spellings(|$_) }).List;
my $values  = EVAL('(' ~ @literals.map({ '(' ~ .join(', ') ~ ')' }).join(",\n") ~ ')');
my $angled  = EVAL('(' ~ @literals.map({ '(' ~ .map({ "<$_>" }).join(', ') ~ ')' }).join(",\n") ~ ')');
sub exact($digits, $e) { $e < 0 ?? nearest($digits.Int, 10 ** -$e) !! nearest($digits.Int * 10 ** $e, 1) }
my @numbered = (^@decimals).list;
law 'a Num literal is the Num nearest to what is written, in every spelling', @numbered, -> $i { my $want = exact(|@decimals[$i]); so($values[$i].map({ parts($_) eqv $want }).all) || Mismatch.new(got => $values[$i].map({ parts($_) }).List, want => $want, how => @literals[$i].join(' ')) };
law 'a Num literal in angle brackets is that Num and its spelling', @numbered, -> $i { my $want = exact(|@decimals[$i]); ('value' => so($angled[$i].map({ parts(.Num) eqv $want }).all), 'NumStr' => so($angled[$i].map(* ~~ NumStr).all), 'spelling' => alike($angled[$i].map(*.Str).List, @literals[$i])) };
law 'a string made a Num in any way is the Num nearest to it', @numbered, -> $i { my $want = exact(|@decimals[$i]); my $s = @literals[$i][1]; ('Num' => alike(parts($s.Num), $want), 'prefix +' => alike(parts(+$s), $want), 'Numeric' => alike(parts($s.Numeric), $want), 'val' => alike(parts(val($s).Numeric), $want)) };
law 'a Rat or an Int made a Num is the Num nearest to it', @decimals.grep({ -60 < .[1] < 60 }).List, -> $digits, $e { my $r = $e < 0 ?? $digits.Int / 10 ** -$e !! $digits.Int * 10 ** $e; alike(parts($r.Num), exact($digits, $e)) && alike(parts(Num($r)), exact($digits, $e)) };
law 'making Nums of Rats keeps their order', pairs-of((1 .. 200).list, (15 .. 30).list, :n(80)), -> $n, $places { my $a = Rat.new($n * 10 ** $places div 201, 10 ** $places); my $b = Rat.new(($n * 10 ** $places div 201) * 10 + 1, 10 ** ($places + 1)); $a < $b && $a.Num <= $b.Num };
law 'the sum of two Nums is the Num nearest to the exact sum, so .1 + .2 is not .3', (|pairs-of((1 .. 99).list, (1 .. 99).list, :n(80)), (1, 2)).List, -> $p, $q { my ($a, $b) = exact(~$p, -1), exact(~$q, -1); my $low = min($a[1], $b[1]);
    my $sum = nearest($a[0] * 2 ** ($a[1] - $low) + $b[0] * 2 ** ($b[1] - $low), 2 ** -$low); my $got = ($p ~ 'e-1').Num + ($q ~ 'e-1').Num; my $third = (($p + $q) ~ 'e-1').Num;
    ('sum' => alike(parts($got), $sum), 'next to the literal' => ($got == $third) === ($sum eqv exact(~($p + $q), -1)), '.1 + .2' => .1e0 + .2e0 != .3e0 && 1.0e-1 + 2.0e-1 != 3.0e-1) };
law 'two whole numbers one bit apart are two literals', (|(^20).map({ 2 ** 52 + rnd-bits(52) }), 4503599627370500).List, -> $m { my $k = 18; my ($x, $y) = EVAL("({$m * 2 ** $k}e0, {($m + 1) * 2 ** $k}e0)"); $x != $y && !($x === $y) && !($x.WHICH === $y.WHICH) && equal($y - $x, 2 ** $k) };
law 'a literal near the largest Num is twice the literal of half of it', (2 .. 89).map(* * 2).List, -> $h { my ($x, $half) = "{$h / 100}e308".Num, "{$h / 200}e308".Num; near($x / 2, $half) && $x == 2 * $half && $x < Inf && 1.2e308 == 2 * .6e308 };
my @huge = ('1e309', '1e400', '9.99e1000', '1e100000000', '1e1000000000000000000000000000000000000000000000000000000').List;
law 'an exponent too large for any Num makes Inf, at once', @huge, -> $s { my ($v, $a) = EVAL("($s, <$s>)");
    ('literal' => $v === Inf, 'prefix +' => +$s === Inf, 'Numeric' => $s.Numeric === Inf, 'Num' => $s.Num === Inf, 'angle brackets' => alike($a, NumStr.new(Inf, $s))) };
law 'the same exponent in the program itself', (1,), -> $ { 1e100000000 === Inf && 1e1000000000000000000000000000000000000000000000000000000 === Inf && <1e100000000> eqv NumStr.new(Inf, '1e100000000')
    && <1e1000000000000000000000000000000000000000000000000000000> eqv NumStr.new(Inf, '1e1000000000000000000000000000000000000000000000000000000') };

# Writing numbers out.
sub point(Int $n, Int $places) { my $s = $n.abs.Str; $s = '0' x ($places + 1 - $s.chars) ~ $s if $s.chars <= $places; my $t = $places ?? $s.substr(0, *-$places) ~ '.' ~ $s.substr(*-$places) !! $s; $t = $t.subst(/ '.'? 0* $ /, '') if $places; ($n < 0 ?? '-' !! '') ~ $t }
law 'a short decimal is written as it is, whether Rat or Num', (|(^150).map({ (rnd(200001) - 100000, rnd(4)) }), (1, 0), (-10, 1), (1, 1), (-1, 1), (1001, 2), (1000, 0), (10010, 0), (10000000, 4), (1000000000000000, 1)).List, -> $n, $places { my $want = point($n, $places); my $r = Rat.new($n, 10 ** $places);
    ('Rat' => same-str(~$r, $want) && same-str("$r", $want), 'Num' => same-str(~$r.Num, $want) && same-str("{$r.Num}", $want), 'one' => ~(1 / 1) eq '1') };
law 'a Num with a large or small exponent is written with its digits and exponent', (('2026887777243374', -48), ('9998999999999999', -20), |(^60).map({ ((1 + rnd(9)) ~ (^rnd(13)).map({ rnd(10) }).join ~ (1 + rnd(9)), rnd(2) ?? -20 - rnd(200) !! 20 + rnd(200)) })).List, -> $d, $e {
    my $s = $d.substr(0, 1) ~ '.' ~ $d.substr(1) ~ 'e' ~ ($e < 0 ?? $e !! "+$e"); my $n = $s.Num; ('raku' => same-str($n.raku, $s), 'Str' => same-str(~$n, $s), 'val' => same-str(val($s).Numeric.Str, $s), 'EVAL' => same-str(EVAL($s).Str, $s)) };
law 'sixteen digits are written out when all are needed', (9.998999999999999e0,), -> $n { EVAL('9.998999999999999e0').Str eq '9.998999999999999' && '9.998999999999999e0'.Num.Str eq '9.998999999999999' && val('9.998999999999999e0').Numeric.Str eq '9.998999999999999' && (2026887777243374 / 10 ** 63).raku eq '2.026887777243374e-48' };
law 'the Int of a decimal in a string is its whole part', (|((1, 1),), |pairs-of((0 .. 40).list, (0 .. 99).list, :n(100))).List, -> $w, $f { my $s = $w ~ '.' ~ $f.fmt('%02d'); same($s.Int, $w) && same("-$s".Int, -$w) && same('1.01'.Int, 1) };
my @under = (^60).map({ (^(2 + rnd(5))).map({ rnd(10) }).join('_').subst(/^ <[1..9]> /, { rnd(2) ?? '0_' ~ $/ !! $/ }) }).List;
my $read  = EVAL('no worries; (' ~ @under.join(', ') ~ ', 0_1)');
law 'underscores in a literal, and a zero in front, change nothing', @under.keys.List, -> $i { same($read[$i], @under[$i].subst('_', '', :g).Int) && $read[*-1] === 1 };

# The types themselves.
law 'the Range of a numeric type',        ((Num, -Inf .. Inf), (num, -Inf .. Inf), (Int, -Inf ^..^ Inf), (UInt, 0 ..^ Inf), (Rat, -Inf .. Inf)).List, -> $T, $want { $T === UInt | num || alike($T.Range, $want) };
law 'Num.new of a Complex on the real line is its real part; off it, or of no number at all, it dies', tame-nums(:n(40)), -> $v { my class Not { }; ('real' => same(Num.new($v + 0i), $v), 'off' => throws-a({ Num.new($v + 1i) }), 'no number' => throws-a({ Num.new(Not) }) && throws-a({ Num.new(Not.new) })) };

done-laws;
