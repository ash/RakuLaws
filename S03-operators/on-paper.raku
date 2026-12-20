# Laws behind roast/S03-operators/arith.t, overflow.t, div.t, gcd.t, lcm.t, is-divisible-by.t, increment.t, autoincrement.t, inplace.t, misc.t, names.t, nesting.t, u2212-minus.t and basic-types.t:
# arithmetic on whole numbers and decimals against the same sum done on paper, on the decimal digits and with no arithmetic operator.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# A digit is so many dots; a column is added by putting its dots together and counting them.
my %dots = (^10).map({ ~$_ => '.' x $_ });
sub strip($s is copy) { $s = $s.substr(1) while $s.chars > 1 && $s.starts-with('0'); $s }
sub not-less($a, $b) { $a.chars == $b.chars ?? $a ge $b !! $a.chars > $b.chars }
sub plus($a, $b) { my @p = $a.flip.comb; my @q = $b.flip.comb; my $carry = ''; my $r = '';
    for (@p > @q ?? @p !! @q).keys -> $i { my $s = ((%dots{@p[$i] // '0'}) ~ (%dots{@q[$i] // '0'}) ~ $carry).chars.Str; $r ~= $s.substr(*-1); $carry = $s.chars == 2 ?? '.' !! '' }
    ($carry ?? $r ~ '1' !! $r).flip }
sub minus($a, $b) { my @p = $a.flip.comb; my @q = $b.flip.comb; my $owed = ''; my $r = '';            # $a is not less than $b
    for @p.keys -> $i { my $have = %dots{@p[$i]}; my $take = %dots{@q[$i] // '0'} ~ $owed; my $short = !$have.starts-with($take);
        $have = '..........' ~ $have if $short; $owed = $short ?? '.' !! ''; $r ~= $have.substr($take.chars).chars }
    strip($r.flip) }
sub times($a, $b) { my $r = '0'; for $b.comb -> $d { $r = $r ~ '0'; $r = plus($r, $a) for %dots{$d}.comb }; strip($r) }
sub divide($a, $b) { my $q = ''; my $r = '0'; for $a.comb -> $d { $r = strip($r ~ $d); my $n = ''; while not-less($r, $b) { $r = minus($r, $b); $n ~= '.' }; $q ~= $n.chars }; (strip($q), $r) }
# The same with signs. The quotient is rounded down, so that the rest has the sign of the divisor.
sub signed($neg, $s) { $neg && $s ne '0' ?? "-$s" !! $s }
sub split-sign($s) { $s.starts-with('-') ?? (True, $s.substr(1)) !! (False, $s) }
sub neg($s) { my ($n, $a) = split-sign($s); signed(!$n, $a) }
sub add($x, $y) { my ($m, $a) = split-sign($x); my ($n, $b) = split-sign($y); $m === $n ?? signed($m, plus($a, $b)) !! not-less($a, $b) ?? signed($m, minus($a, $b)) !! signed($n, minus($b, $a)) }
sub mul($x, $y) { my ($m, $a) = split-sign($x); my ($n, $b) = split-sign($y); signed($m !=== $n, times($a, $b)) }
sub floored($x, $y) { my ($m, $a) = split-sign($x); my ($n, $b) = split-sign($y); my ($q, $r) = divide($a, $b); return (signed($m !=== $n, $q), signed($n, $r)) if $m === $n || $r eq '0'; (signed(True, plus($q, '1')), signed($n, minus($b, $r))) }
sub common($x, $y) { my ($a, $b) = ($x, $y).map({ split-sign($_)[1] }); ($a, $b) = ($b, divide($a, $b)[1]) while $b ne '0'; $a }
sub multiple($x, $y) { my $g = common($x, $y); $g eq '0' ?? '0' !! split-sign(mul(divide(split-sign($x)[1], $g)[0], $y))[1] }
sub power($x, $n) { my $r = '1'; $r = mul($r, $x) for ('.' x $n).comb; $r }
# A whole number with these digits.
sub int-of($got, $digits) { same-str("{$got.^name} $got", "Int $digits") }

# Every pair of whole numbers that Roast adds, subtracts, multiplies or divides, the one list for all the operators.
my @signed = ((13, 4), (46339, 46341), (65535, 65535), (65535, 65537), (65537, 65535), (65537, 65537), (46340, 46342), (46342, 46340), (65536, 32768), (32768, 65536), (9, 4), (9, 9), (8, 3), (28, 14), (28, 7), (28, 4), (28, 2), (0x80000000, 1)).map(-> ($a, $b) { |(($a, $b), ($a, -$b), (-$a, $b), (-$a, -$b)) });
my @roast = (1, 1), (4, -2), (-10, 100), (-7, -9), (-63, 2), (4, -1), (-1, 1), (29, -29), (-1, 4), (4, -17), (3, 1), (3, 15), (3, -7), (-156, 5), (-156, -5), (-5, -12), (-3, -3), (15, 15), (2147483647, 0), (0, -2147483647), (1, 3), (2, 3), (-2, 3), (3, -3), (-4, -3),
    (4850761783423467784, 256), (2804985923338703271682399481743033703427656749129565173066, 256), (-0x7FFFFFFF, 1), (4063328477, 65535), (4063328477, 4063328476), (4063328477, 2031664238), (2031664238, 4063328477),
    (18446744073709551616, 1), (18446744073709551616, 2), (18446744073709551616, 4294967296), (18446744073709551616, 9223372036854775808),
    (2147483647, 1), (2147483640, 10), (2147483647, 2147483647), (2147483647, 2147483649), (4294967294, 2), (4294967295, 4294967295), (2147483648, -1), (2147483650, -10), (-1, 2147483648), (-10, 4294967294), (-2147483648, -2147483648), (-2147483640, -10),
    (2147483648, 0), (-2147483648, 0), (2000000000, 4000000000), (-1, -2147483648), (2, -2147483648), (4294967294, 3), (-2147483648, -1), (2147483647, -1), (2147483647, -2147483648), (4294967294, -3), (-2147483648, 1), (2147483648, 2147483650),
    (3, 8), (2, 2), (42, 1), (42, 70), (-42, 70), (42, 40), (6, 3), (6, 4), (23067200747291880127814827277075079921671259751791, 100000000000000000000000000000000000000000000000577), (1127, 1000), (127, 167772160), (42, 6), (4, 3), (3, 2), (2, 1), (7, 2), (8, 8), (9, 1), (5, 4), (41, 41);
my @digits = (|@roast, |@signed, |(1 .. 10).map({ ($_, 3) }), |pairs-of(ints(:n(60)).grep(*.abs < 10 ** 25), ints(:n(60)).grep(*.abs < 10 ** 25), :n(50))).List;
law '+, - and * on whole numbers give the digits that the sum on paper gives', @digits, -> $a, $b { my ($p, $q) = ~$a, ~$b; my $sum = add($p, $q); my $less = add($p, neg($q)); my $many = mul($p, $q);
    ('+' => int-of($a + $b, $sum), '-' => int-of($a - $b, $less), '*' => int-of($a * $b, $many), '− (U+2212)' => int-of($a − $b, $less), '×' => int-of($a × $b, $many), 'infix:<+>( )' => int-of(infix:<+>($a, $b), $sum), 'infix:<->( )' => int-of(infix:<->($a, $b), $less),
     '&infix:<+>( )' => int-of(&infix:<+>($a, $b), $sum), '&infix:<->( )' => int-of(&infix:<->($a, $b), $less), '&[+]( )' => int-of(&[+]($a, $b), $sum), 'prefix -' => int-of(-$a, neg($p)), 'prefix −' => int-of(−$a, neg($p)), 'prefix + and ~' => int-of(+$a, $p) && same-str(~$a, $p),
     '== itself on paper' => same($a + $b == $sum.Int, True) && same($a * $b == $many.Int, True)) };
law 'div, mod, % and %% on whole numbers give the quotient and the rest of the long division, rounded down', @digits.grep(*[1] != 0), -> $a, $b { my ($q, $r) = floored(~$a, ~$b);
    ('div' => int-of($a div $b, $q), 'mod' => int-of($a mod $b, $r), '%' => int-of($a % $b, $r), '%%' => same($a %% $b, $r eq '0'), '!%%' => same($a !%% $b, $r ne '0')) };
law 'div on native numbers rounds down too', @digits.grep({ .[1] != 0 && .[0].abs < 2 ** 62 && .[1].abs < 2 ** 62 }), -> $a, $b { my int $n = $a; int-of($n div $b, floored(~$a, ~$b)[0]) };
law 'the quotient of two whole numbers is a Rat in lowest terms', (|((1, 4), (2, 3), (4, 5), (12, 4), (1, 5)), |@digits.grep({ .[1] != 0 && .[1].abs < 2 ** 63 })), -> $a, $b { my $r = $a / $b; my $s = $a ÷ $b; my ($n, $d) = ~$r.numerator, ~$r.denominator;
    ('type' => $r.WHAT === Rat, 'cross products' => same-str(mul($n, ~$b), mul(~$a, $d)), 'lowest terms' => same-str(common($n, $d), '1') && !$d.starts-with('-'), '÷' => same-str("{$s.^name} {$s.numerator} {$s.denominator}", "Rat $n $d")) };

my @many = 123123123123123123123123123;
my @shared = (|((10, 5), (-432, 63), (4342, 65536), (0, 42), (42, 0), (0, 0), (25, 26), (1, 2), (2, 3), (50, 70), (@many[0], 3), (@many[0], 2), (3, @many[0]), (7, @many[0]), (123123123123123123123123123123, @many[0])), |pairs-of(ints(:n(40)).grep(*.abs < 10 ** 20), ints(:n(40)).grep(*.abs < 10 ** 20), :n(60))).List;
law 'gcd and lcm are what dividing again and again gives on paper', @shared, -> $a, $b { ('gcd' => int-of($a gcd $b, common(~$a, ~$b)), 'lcm' => ($a === $b === 0) || int-of($a lcm $b, multiple(~$a, ~$b))) };
law '[gcd] and [lcm] take in one number after the other', ((25 .. 26), (1 .. 3), [50, 70, 100, 2005], (12, 18, 24), (7,), (4, 6, 10, 15, 9)).List, -> $l { my $g = '0'; $g = common($g, ~$_) for $l.list; my $m = '1'; $m = multiple($m, ~$_) for $l.list;
    ('[gcd]' => int-of(([gcd] $l.list), $g), '[lcm]' => int-of(([lcm] $l.list), $m)) };

# Powers.
my @powers = (2, 2), (1, 0), (1, 1), (0, 0), (2, 3), (3, 4), (2, 65), (2, 8), (2, 81), (2, 5), (5, 4), (4, 5), (10, 1), (10, 2), (10, 3), (10, 4), (-2, 2), (-2, 3), (7, 1), (3, 1), (3, 2), (2, 16);
law 'a ** n is the product of n factors a', (|@powers, |pairs-of((-12 .. 12).List, (0 .. 12).List, :n(60))), -> $a, $n { my $w = power(~$a, $n); int-of($a ** $n, $w) && same($a ** $n == $w.Int, True) };
law 'a ** b ** c is worked out from the right', ((2, 3, 4), (2, 2, 3), (3, 2, 2), (2, 2, 2), (2, 1, 5), (5, 0, 7), (1, 3, 3)).List, -> $a, $b, $c { my $w = power(~$a, power(~$b, $c).Int); int-of($a ** $b ** $c, $w) && int-of(([**] $a, $b, $c), $w) };
law 'a to a negative power is the long division of one', (7, 2, 3, 10, 64).List, -> $a { my $r = $a ** -1; my $w = divide('1' ~ '0' x 30, ~$a)[0]; ('value' => near($r, $w.Int / 10 ** 30), 'times a' => same-str(mul(~$r.numerator, ~$a), ~$r.denominator)) };
law 'multiplying on from 1 gives the factorial', (25, 5, 10, 1, 13, 21).List, -> $n { my $f = 1; $f *= $_ for 2 .. $n; my $w = '1'; $w = times($w, ~$_) for 2 .. $n; int-of($f, $w) && same($f == $w.Int, True) };
law 'the square of a Complex, from its parts', ((0, 1), (1, 0), (1, 1), (3, -4), (-2, 5), (0, -7)).List, -> $x, $y { my $z = Complex.new($x, $y) ** 2; my $re = add(mul(~$x, ~$x), neg(mul(~$y, ~$y))); my $im = mul('2', mul(~$x, ~$y)); near($z.re, +$re, :tol(1e-8)) && near($z.im, +$im, :tol(1e-8)) };

# Decimals: the same sums, with the point moved out and back.
sub places($s) { $s.contains('.') ?? $s.split('.')[1].chars !! 0 }
sub whole($s, $k) { my $t = $s.subst('.', '') ~ '0' x ($k - places($s)); my ($n, $a) = split-sign($t); signed($n, strip($a)) }
sub pointed($s, $k) { my ($n, $a) = split-sign($s); return $s if $k == 0; $a = '0' x ($k + 1 - $a.chars) ~ $a if $a.chars <= $k; my $i = $a.substr(0, $a.chars - $k); my $f = $a.substr(*-$k); $f = $f.chop while $f.ends-with('0'); signed($n, $f eq '' ?? $i !! "$i.$f") }
sub value($s) { $s.contains('.') ?? $s.Rat !! $s.Int }
my @decimals = (|(<13.0 4.0>, <13.0 -4.0>, <-13.0 4.0>, <-13.0 -4.0>, <5 2.5>, <2.5 1>, <4.8 1>, <4 1.1>, <42.0 40.0>, <42.0 40>, <42 40.0>, <2.2 2.2>, <2.0 1>, <127 167772160.0>, <0.5 0.25>).map({ .map(*.Str).List }),
    |(^60).map({ ((^2).map({ (rnd(2) ?? '-' !! '') ~ (1 + rnd(400)) ~ '.' ~ (1 + rnd(99)) }).eager.List) })).List;
law '+, -, * and % on decimals are those on whole numbers with the point put back, and Rats', @decimals, -> $p, $q { my $k = (places($p), places($q)).max; my ($x, $y) = whole($p, $k), whole($q, $k); my ($a, $b) = value($p), value($q); my &is = -> $got, $want { same-str("{$got.^name} $got", "Rat $want") };
    ('+' => is($a + $b, pointed(add($x, $y), $k)), '-' => is($a - $b, pointed(add($x, neg($y)), $k)), '−' => is($a − $b, pointed(add($x, neg($y)), $k)), '*' => is($a * $b, pointed(mul($x, $y), $k + $k)), '%' => is($a % $b, pointed(floored($x, $y)[1], $k)),
     'prefix -' => same-str(~(-$a), pointed(neg($x), $k)) && same-str(~(−$a), pointed(neg($x), $k)), '** 2' => same-str(~($a ** 2), pointed(mul($x, $x), $k + $k))) };
law '% on great Nums is near the rest of the long division', ((13, 4), (13, -4), (-13, 4), (-13, -4), (9, 2), (100, 7)).List, -> $a, $b { my $z = '0' x 21; my $w = floored("$a$z", "$b$z")[1]; my $got = ($a ~ 'e21').Num % ($b ~ 'e21').Num; $got ~~ Num && near($got, $w.Int, :tol(1e-9)) };

# The infinities and NaN.
law 'Inf takes in every finite number, and what has no answer is NaN', (100, 1, 0, -100, 2.5, -0.5, 1e300, 10 ** 30).List, -> $n { my $zero = $n.sign == 0; my $minus = (~$n).starts-with('-');
    my &is = -> $got, $w { same-str("{$got.^name} $got", "Num $w") };
    ('Inf + n' => is(Inf + $n, 'Inf'), 'Inf - n' => is(Inf - $n, 'Inf'), 'n - Inf' => is($n - Inf, '-Inf'), 'Inf * n' => is(Inf * $n, $zero ?? 'NaN' !! $minus ?? '-Inf' !! 'Inf'), 'n / Inf' => same(($n / Inf) == 0, True) && ($n / Inf) ~~ Num,
     'Inf - Inf' => is(Inf - Inf, 'NaN'), 'Inf * Inf' => is(Inf * Inf, 'Inf'), 'Inf / Inf' => is(Inf / Inf, 'NaN'), 'Inf * Inf / Inf' => is(Inf * Inf / Inf, 'NaN'), 'Inf, -Inf and abs' => is(Inf, 'Inf') && is(-Inf, '-Inf') && is((-Inf).abs, 'Inf'), 'Inf == -Inf' => same(Inf == -Inf, False)) };
law 'NaN stays NaN', (100, 1, 0, -100, 2.5, 1e300, Inf).List, -> $n { my &is = -> $got { same-str("{$got.^name} $got", 'Num NaN') };
    ('NaN' => is(NaN) && is(-NaN), '+' => is(NaN + $n) && is($n + NaN), '-' => is(NaN - $n), '*' => is(NaN * $n) && is($n * NaN), '/' => is(NaN / ($n || 1)), '**' => same-str(~(NaN ** $n), $n eq '0' ?? '1' !! 'NaN')) };

# Nothing yet, and one step further.
law 'a variable with nothing in it counts as nought for += and -=, also after Nil', (1, -1, 2, 4294967290, -4294967290, 4294967297, -4294967297, 5, 0).List, -> $n { my $a; $a += $n; my $s; $s -= $n; my $b = 5; $b = Nil; $b += $n; my Int $t; $t += $n; my %h; %h<x>[1] += $n;
    ('+=' => int-of($a, ~$n), '-=' => int-of($s, neg(~$n)), 'after Nil' => int-of($b, ~$n), 'typed' => int-of($t, ~$n), 'made on the way' => int-of(%h<x>[1], ~$n)) };
law 'a type object counts as nought of its own kind after a minus, and is warned of', ((Int, Int), (Any, Int), (Num, Num), (Rat, Rat), ((class Nothing { }), Int)).List, -> $t, $kind { my &nought = -> $x { $x == 0 && same-str($x.^name, $kind.^name) };
    quietly ('-' => nought(-$t), '−' => nought(−$t), 'between' => $t ~~ Numeric || nought($t − $t) && nought($t - $t)) };
law '++ and -- on a whole number: the old one or the new, whatever its size and place', (2147483647, -2147483648, 2147483648, 1, 4, 42, 0, -1, 5, 10000, 2 ** 63 - 1, -(2 ** 63), 2 ** 64, 10 ** 20).List, -> $n { my $s = ~$n; my $up = add($s, '1'); my $down = add($s, '-1');
    my $a = $n; my $b = $n; my $c = $n; my $d = $n; my $e = $n; $e = $e + 1; my $f = $n; $f = $f - 1; my $g = -$n; my $h = -$n; my $k = $n; my @l = 7, $n, 7; my %h = x => $n, y => 7; my $at = 1; my $key = 'x'; my Int $t = $n;
    ('a++' => int-of($a++, $s) && int-of($a, $up), '++a' => int-of(++$b, $up) && int-of($b, $up), 'a--' => int-of($c--, $s) && int-of($c, $down), '--a' => int-of(--$d, $down) && int-of($d, $down), 'a = a + 1' => int-of($e, $up) && int-of($f, $down),
     'the opposite, down' => int-of($g--, neg($s)) && int-of($g, neg($up)) && int-of(--$h, neg($up)), '-(++a)' => int-of(-(++$k), neg($up)), 'array' => int-of(@l[$at]++, $s) && int-of(@l[1], $up) && int-of($at, '1') && same-str(~@l, "7 $up 7"),
     'hash' => int-of(%h{$key}++, $s) && int-of(%h<x>, $up) && int-of(%h<y>, '7'), 'typed' => int-of($t++, $s) && int-of($t, $up), 'topic' => do { $_ = $n; .++; int-of($_, $up) }, 'succ, pred' => int-of($n.succ, $up) && int-of($n.pred, $down)) };
law 'a step inside an expression: taken before for the prefix, after for the postfix', (10000, 0, -1, 99, 2147483647).List, -> $n { my $x = $n; my @x = $n; my %x = 0 => $n;
    my &all = -> \v { (0 + ++v - 1, 0 + v-- - 1, 1 * v, 0 + v-- - 0, 1 + v, 1 + v++, 0 + v, 0 + --v + 1, 0 + ++v + 0, v).map(+*).List }; my $w = (~$n xx 10).join(' ');
    ('variable' => same-str(~all($x), $w), 'array element' => same-str(~all(@x[0]), $w), 'hash element' => same-str(~all(%x{0}), $w),
     'array, in turn' => do { my @x = $n; same-str(~(0 + ++@x[0] - 1, 0 + @x[0]-- - 1, 1 * @x[0], 0 + @x[0]-- - 0, 1 + @x[0], 1 + @x[0]++, 0 + @x[0], 0 + ++@x[0] - 1, 0 + --@x[0] + 0, @x[0]).map(+*).List, $w) },
     'hash, in turn' => do { my %z = 0 => $n; same-str(~(0 + ++%z{0} - 1, 0 + %z{0}-- - 1, 1 * %z{0}, 0 + %z{0}-- - 0, 1 + %z{0}, 1 + %z{0}++, 0 + %z{0}, 0 + ++%z{0} - 1, 0 + --%z{0} + 0, %z{0}).map(+*).List, $w) }) };
law 'the place to step is worked out once', ((42, 0), (5, 3), (0, 1)).List, -> $v, $i { my $times = ''; my sub at { $times ~= '.'; $i }; my @a = 10, 20, 30, 40; @a[$i] = $v; my $r = ++@a[+at()]; my $next = $i + 1; my @b = 1, 2, 3, 4, 5; my $was = ~@b[$i]; @b[--$next]++;
    ('value' => int-of($r, add(~$v, '1')) && int-of(@a[$i], add(~$v, '1')), 'once' => same-str($times, '.'), 'index moved first' => int-of(@b[$i], add($was, '1')) && int-of($next, ~$i)) };
law 'a Num steps by one and stays a Num', (0, 3, -1, 41).List, -> $n { my $z = $n.Num; ('succ' => same-str("{$z.succ.^name} {$z.succ}", "Num {add(~$n, '1')}"), 'pred' => same-str("{$z.pred.^name} {$z.pred}", "Num {add(~$n, '-1')}"), 'Num.new' => Num.new() == 0 && Num.new().succ === 1e0 && Num.new().pred === -1e0) };

done-laws;
