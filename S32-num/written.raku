# Laws behind roast/S32-num/stringify.t, rat.t, fatrat.t, negative-zero.t, base.t and int.t:
# how numbers are written and read. The text is worked out here digit by digit from Ints.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# The digits of a natural number, in any base, and a fixed-point number of $d places from a scaled one.
my @digit = (|('0' .. '9'), |('A' .. 'Z')).List;
sub digits($n is copy, $b) { my @d; repeat { @d.unshift: @digit[$n % $b]; $n div= $b } while $n; @d.join }
sub fixed($scaled, $b, $d) { my $whole = digits($scaled div $b ** $d, $b); $d ?? $whole ~ '.' ~ digits($scaled % $b ** $d + $b ** $d, $b).substr(1) !! $whole }
sub half-up($n, $d) { (2 * $n + $d) div (2 * $d) }
sub trimmed($s) { $s.contains('.') ?? $s.subst(/0+ $/, '').subst(/'.' $/, '') !! $s }
sub minus($x) { $x < 0 ?? '-' !! '' }
sub number($s, $b) { my ($w, $p) = |$s.subst('-', '').split('.'), ''; my $n = 0; $n = $n * $b + @digit.first($_, :k) for ($w ~ $p).comb; FatRat.new($s.starts-with('-') ?? -$n !! $n, $b ** $p.chars) }

# ---- Rats ----
my @rat = (|(1/2, -1/2, 7/4, 1/4, 1/5, 1/10, 0/2, 1/1, 13/39, -2/3, 1000001/10000, -1000001/10000, 555555555555555555555555555555555555555555555/5, 241025348275725.3352, Rat.new(7, -1), 1/128, 99999/7),
    |pairs-of((-5000 .. 5000).list, (|(1 .. 60), 625, 1024, 9999, 50000).list, :n(150)).map(-> ($n, $d) { $n / $d })).grep({ .numerator == 0 || .abs > 1e-3 }).List;
law 'a Rat with a denominator below 100000 is written with six decimals at most, rounded', @rat, -> $x { my $want = minus($x) ~ trimmed(fixed(half-up($x.numerator.abs * 10 ** 6, $x.denominator), 10, 6)); my $f = $x.FatRat;
    ('~' => same-str(~$x, $want), 'Str' => same-str($x.Str, $want), 'gist' => same-str($x.gist, $want), 'FatRat ~' => same-str(~$f, $want), 'FatRat Str' => same-str($f.Str, $want), 'FatRat gist' => same-str($f.gist, $want)) };
law 'Rat.raku is the whole decimal when there is one, and <n/d> when there is none', @rat, -> $x { my ($n, $d) = $x.nude; my $k = (^20).first({ 10 ** $_ %% $d }); my $raku = $x.raku;
    my $want = $k.defined ?? minus($x) ~ (trimmed(fixed($n.abs * 10 ** $k div $d, 10, $k)) ~ ($d == 1 ?? '.0' !! '')) !! "<$n/$d>"; ('raku' => same-str($raku, $want), 'back' => EVAL($raku) === $x) };
law 'a Rat with more than 64 bits below the line is written <n/d> by raku', (20 .. 30).list, -> $k { my $x = EVAL('0.' ~ '9' x $k); same-str($x.raku, "<{ 10 ** $k - 1 }/{ 10 ** $k }>") && EVAL($x.raku) === $x };

# ---- Nums ----
law 'a Num that is a short decimal is written as that decimal', (('0.1', '0.3', '0.5', '123.456', '-0.25'), (^150).map({ my $s = (1 + rnd(99999)) ~ '.' ~ rnd(1000) ~ (1 + rnd(9)); rnd(2) ?? $s !! "-$s" })).flat.List, -> $s { same-str($s.Num.Str, $s) && same-str(~($s.Num), $s) && same-str($s.Num.gist, $s) };
law 'a Num is written with as few digits as read back as it', (pi, .1e0 + .2e0, e, tau, |finite-nums(:n(200)).grep({ 1e-4 < .abs < 1e15 && $_ != .floor })).List, -> $x { my $s = $x.Str.subst('-', ''); my $k = $s.chars - $s.index('.') - 1; my $cut = number($s, 10); my $step = FatRat.new(1, 10 ** ($k - 1)); my $low = ($cut / $step).floor * $step;
    ('reads back' => $s.Num === $x.abs, 'one digit less does not' => $k < 2 || ($low.Num !=== $x.abs && ($low + $step).Num !=== $x.abs)) };
law 'a format writes the sign of negative zero', (('%f', '0.000000'), ('%e', '0.000000e+00'), ('%g', '0'), ('%.2f', '0.00'), ('%.0e', '0e+00')).list, -> $f, $zero {
    ('sub' => same-str(sprintf($f, -0e0), "-$zero"), 'method' => same-str($f.sprintf(-0e0), "-$zero"), 'fmt' => same-str((-0e0).fmt($f), "-$zero"), 'zero' => same-str(sprintf($f, 0e0), $zero)) };

# ---- Complex numbers ----
my @part = (0e0, -0e0, 3e0, -4e0, 3.5e0, 1e100, 1e-7, Inf, -Inf, NaN, -3e0, 4e0, 4.5e0).List;
law 'a Complex is its two parts, a sign between them, and \\i after Inf or NaN', (@part X @part).map(*.List).List, -> $re, $im { my $z = Complex.new($re, $im); my $i = $im.Str; my $want = $re.Str ~ ($i.starts-with('-') ?? '' !! '+') ~ $i ~ ($im - $im == 0 ?? '' !! '\\') ~ 'i';
    ('Str' => same-str($z.Str, $want), '~' => same-str(~$z, $want), 'gist' => same-str($z.gist, $want), 'raku' => same-str($z.raku, "<$want>")) };
law 'Complex.raku reads back as the same Complex, with the sign of each zero', (@part.head(7) X @part.head(7)).map(*.List).List, -> $re, $im { my $z = Complex.new($re, $im); my $b = EVAL($z.raku); $b ~~ Complex && $b === $z && same($b.re, $re) && same($b.im, $im) };

# ---- the types ----
law 'the type itself: gist is (T), raku is T, and Str lives', (Int, Num, Rat, FatRat, Complex, Real, Numeric).list, -> $T { my $s = quietly { ~$T }; my $t = quietly { $T.Str };
    ('gist' => same-str($T.gist, "({ $T.^name })"), 'raku' => same-str($T.raku, $T.^name), 'Str' => $s ~~ Str && $s eq $t eq '') };

# ---- other bases ----
my @x = (|(3.25, 10.5, -3.5, 1/3, 2/3, 1/2, 16.0, 16.5, 3/2, 49/999, 98/99, 100/99, 1/100, :8<773320.123>), |small-rats(:n(60)).grep(* != 0)).List;
# A negative number halfway between two is left out: nothing says which way it goes (Rakudo goes up, as round does).
law 'x.base(b, d) has d digits after the point, rounded, and no point for none', triples-of(@x, (2, 3, 8, 10, 16, 36).list, (0, 1, 2, 3, 9, 40).list), -> $x, $b, $d { my $scaled = half-up($x.numerator.abs * $b ** $d, $x.denominator); my $want = fixed($scaled, $b, $d);
    $x < 0 && ($scaled == 0 || ($x * $b ** $d * 2) %% 1 && !(($x * $b ** $d) %% 1)) || same-str($x.base($b, $d), minus($x) ~ $want) };
law 'the digits argument with the radix as a string', (|((121, 11, 3), (121, 11, 0)), |triples-of((121, 42, 0, -12, 255).list, (2 .. 36).list, (0 .. 5).list)).List, -> $n, $b, $d { same-str($n.base(~$b, $d), $n.base($b, $d)) && same-str($n.Int.base(~$b, $d), minus($n) ~ digits($n.Int.abs, $b) ~ ($d ?? '.' ~ '0' x $d !! '')) };
law 'Num.base(b, d): d digits, within half of the last one', triples-of((16.99999e0, 16.999e0, pi, 6.02214129e0, 16e0, 16.5e0, 0.1e0, 1.5e0).list, (2, 3, 10, 16).list, (0, 1, 3, 4, 9).list), -> $x, $b, $d { my $s = $x.base($b, $d); my $exact = FatRat.new(($x * 2e0 ** 48).Int, 2 ** 48);
    ('digits' => $d ?? equal($s.split('.')[1].chars, $d) !! !$s.contains('.'), 'value' => (number($s, $b) - $exact).abs <= FatRat.new(1, 2 * $b ** $d) * 1.000001) };
my @ends = pairs-of((2, 10, 16, 36).list, pairs-of((1 .. 4000).list, (0 .. 4).list), :n(150)).map(-> ($b, ($n, $k)) { ($n, $b, $k) }).List;
law 'an expansion that ends is written whole, by base(b) and base(b, *)', (|@ends, (21, 2, 1), (1, 10, 2), (78125, 10, 7), (12, 16, 3), (52, 16, 1), (-56, 16, 1)).List, -> $n, $b, $k { my $x = Rat.new($n, $b ** $k); my $want = minus($n) ~ trimmed(fixed($n.abs, $b, $k));
    ('default' => $k > 5 || same-str($x.base($b), $want), '*' => same-str($x.base($b, *), $want)) };
law 'an expansion that goes on: base(b) is close, and not 0', (|((1 / 10000000000) X (2 .. 36)), |pairs-of(@x, (2 .. 36).list, :n(150))).map(*.List).List, -> $x, $b { my $s = $x.base($b); my $v = number($s, $b); my $k = $s.contains('.') ?? $s.split('.')[1].chars !! 0;
    ('close' => ($v - $x.FatRat).abs <= FatRat.new(1, $b ** $k), 'not zero' => $v != 0, 'six places' => ($v - $x.FatRat).abs <= FatRat.new(1, $b ** 5)) };
law 'every kind of Real gives all its digits to base(b, *)', pairs-of((1, 255, 4095, 77).list, (2, 10, 16, 36).list), -> $n, $b { my $want = digits($n, $b); my $instant = Instant.from-posix($n);
    ('Int' => same-str($n.base($b, *), $want), 'Num' => same-str($n.Num.base($b, *), $want), 'Rat' => same-str($n.Rat.base($b, *), $want), 'FatRat' => same-str($n.FatRat.base($b, *), $want),
     'Duration' => same-str(Duration.new($n).base($b, *), $want), 'Instant' => same-str($instant.base($b, *), digits($instant.Num.Int, $b))) };
# Long division, with the remainders seen.
sub long-division($x, $b) { my ($n, $d) = $x.numerator.abs, $x.denominator; my $whole = minus($x) ~ digits($n div $d, $b); my $r = $n % $d; my (@out, %seen);
    while $r && !(%seen{$r}:exists) { %seen{$r} = +@out; $r *= $b; @out.push: @digit[$r div $d]; $r %= $d }
    my $at = $r ?? %seen{$r} !! +@out; ($whole ~ '.' ~ @out[^$at].join, @out[$at .. *].join) }
law 'base-repeating gives what comes before the cycle, and the cycle', (|((1/65535, 10), (1/7, 10), (3.1416, 36)), |pairs-of(small-rats(:n(80)).grep({ .denominator > 1 }).List, (2, 3, 10, 16, 36).list, :n(150))).List, -> $x, $b { my ($head, $cycle) = long-division($x, $b); my ($h, $c) = $x.base-repeating($b);
    ('before' => same-str($h, $head), 'cycle' => same-str($c, $cycle)) };
my @bad = ((1, 10, -1), (1, '10', -1), (1.5, 10, -1), (1.5e0, 10, -1), (255, 16, -100), (1, -1), (1, '-1'), (1, 1), (1, 37), (1.1, 1), (1.1, 37), (1.5, 0), (1, 0), (1, '1')).List;
law 'a radix outside 2 .. 36 and a negative number of digits are out of range', @bad.map({ (.[0], .[1 .. *].List) }).List, -> $x, $args { throws-a({ $x.base(|$args) }, X::OutOfRange) };
law 'Inf and NaN have no digits', pairs-of((Inf, -Inf, NaN).list, (2, 10, 16).list, :n(20)), -> $x, $b { throws-a({ $x.base($b) }, X::Numeric::CannotConvert) };

# ---- to an Int ----
law 'x.Int cuts the fraction off, for every type', (|(1.999, 1.1, 0.1, -0.1, 1.9e3, 3.14159265, 1.25, 1234.0, 0.0, 0.999, 0.51, 0.5, 0.49, 1.51, 1.5, 1.49, 50.0, 60.0, 99.99, 0.4, 0.6, 3147483648.0, <3147483648/1>), |small-rats(:n(80))).List, -> $r { my ($n, $d) = $r.Rat.nude; my $want = $n.sign * ($n.abs div $d);
    ('Rat' => $r.Rat.Int === $want, 'Num' => $r.Num.Int === $want, 'FatRat' => $r.FatRat.Int === $want, 'Int()' => Int($r) === $want, 'negative' => (-$r).Num.Int === -$want && (-$r).Rat.Int === -$want, 'Str' => $r.Num.Str.Int === $want, 'RatStr' => RatStr.new($r.Rat, 'x').Int === $want, 'truncate' => $r.Rat.truncate === $want) };
law 'a whole Num is its exact Int, however large', (^120).map({ (rnd-bits(53), rnd(900)) }).List, -> $m, $e { my $x = $m * 2 ** $e; $x.Num.Int === $x && Int($x.Num) === $x };
law 'two spellings of one Num have one Int', ((2 .. 9).list X (20 .. 40)).map(*.List).List, -> $m, $e { my $a = "{$m}e$e".Num; my $b = "{$m}0e{$e - 1}".Num; Int($a) === Int($b) && Int($a) eq Int($b) };
my @read = (291, 456, 8, 1, 0, 1023).map(-> $n { |(('0x', 16), ('0d', 10), ('0o', 8), ('0b', 2), ('', 10)).map(-> ($p, $b) { ($p ~ digits($n, $b), $n) }) }).List;
law 'a string with a radix in front, or a minus, reads as its Int', (|@read, ('-1.999', -1), ('1.5e2', 150), ('-0x1F', -31), ('1_000', 1000)).List, -> $s, $n { $s.Int === $n };
law 'a string with more after the number, or with no number, has no Int', <0o678 3e4d5 0b12 0x1G 12abc abc 1.2.3 0d4f>.map(~*).List, -> $s { throws-a({ $s.Int }, X::Str::Numeric) };
law 'Inf and NaN have no Int, alone or in arithmetic', (Inf, -Inf, NaN).list, -> $x { throws-a({ $x.Int }, X::Numeric::CannotConvert) && throws-a({ $x.Int / 1 }, X::Numeric::CannotConvert) && throws-a({ Int($x) + 1 }, X::Numeric::CannotConvert) };

done-laws;
