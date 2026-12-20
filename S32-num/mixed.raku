# Laws behind roast/S32-num/rat.t, fatrat.t, complex.t and real-bridge.t: arithmetic and comparison
# between numbers of different types. Every expected answer is worked out with Ints only, or for a
# Complex from its two parts.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ops  = <+ - * />;
my %op   = '+' => &infix:<+>, '-' => &infix:<->, '*' => &infix:<*>, '/' => &infix:</>, '%' => &infix:<%>, '**' => &infix:<**>;
my $tiny = FatRat.new(1, 2 ** 128);
my @int  = (0, 1, -1, 2, 5, -7, 42, 61731, 2 ** 70).List;
my @rat  = (1/2, 2/3, -1/4, 4/5, 2/7, 65/8, 424/61731, 832/61733, 833/123462, 61731/832, 7/2, 0.0, 3.0, 1/4, 3/4, 5/4, 832/61731, 61731/61733, 61733/61731).List;
my @ratstr = (< 42/17>, <.5>, < -5/4>).List;
my @fat  = (FatRat.new(1, 4), FatRat.new(-1, 4), FatRat.new(2, 7), FatRat.new(65, 8 * 10 ** 100), FatRat.new(1, 2 ** 256), FatRat.new(-4, 5), FatRat.new(10 ** 40, 3), 1 + $tiny, 0.0.FatRat, FatRat.new(2, 3), FatRat.new(4, 1),
            |(^8).map({ FatRat.new(rnd(2001) - 1000, 1 + rnd(60)) })).List;
my @small-int = (0, 1, -1, 2, 5, -7, 42, 61731).List;
my @small = (|@rat, |@ratstr, |(^12).map({ (rnd(2001) - 1000) / (1 + rnd(60)) })).List;

# Any exact number as (numerator, denominator), and what an operator does with two of these.
sub nd($x) { $x ~~ Int ?? (+$x, 1) !! ((+$x).numerator, (+$x).denominator) }
sub reduced($n, $d) { my $g = $n gcd $d; $g *= -1 if $d < 0; ($n div $g, $d div $g) }
sub worked-out($op, $a, $b) { my ($an, $ad) = nd($a); my ($bn, $bd) = nd($b);
    $op eq '+' ?? reduced($an * $bd + $bn * $ad, $ad * $bd) !! $op eq '-' ?? reduced($an * $bd - $bn * $ad, $ad * $bd) !!
    $op eq '*' ?? reduced($an * $bn, $ad * $bd) !! $op eq '/' ?? reduced($an * $bd, $ad * $bn) !! reduced(($an * $bd) mod ($bn * $ad), $ad * $bd) }
# Every operator with every pair, in both orders, and no division by zero.
sub meetings(@o, @a, @b) { (@o X @a X @b).map(-> ($o, $a, $b) { |(($o, $a, $b), ($o, $b, $a)) }).grep({ .[0] ne '/' && .[0] ne '%' || .[2] != 0 }).List }

law 'a FatRat with a FatRat, Rat or Int in + - * / is the exact FatRat, reduced', meetings(@ops, @fat, (|@fat, |@rat, |@int)), -> $op, $a, $b { my $r = %op{$op}($a, $b);
    ('type' => $r.WHAT === FatRat, 'value' => alike($r.nude.List, worked-out($op, $a, $b))) };
law 'a Rat with a Rat or Int in + - * / is the exact Rat, reduced', meetings(@ops, @small, (|@small, |@small-int)), -> $op, $a, $b { my $r = %op{$op}($a, $b); my $want = worked-out($op, $a, $b);
    ('type' => $r.WHAT === ($want[1] < 2 ** 64 ?? Rat !! Num), 'value' => $want[1] >= 2 ** 64 || alike($r.nude.List, $want)) };
law '% gives the remainder with the sign of the divisor, exactly', meetings(['%'], @fat, (|@fat, |@rat, |@int)), -> $op, $a, $b { my $r = $a % $b;
    ('type' => $r.WHAT === FatRat, 'value' => alike($r.nude.List, worked-out('%', $a, $b)), 'sign' => $r == 0 || ($r < 0) == ($b < 0)) };
law '% of Rats and Ints, exactly',               meetings(['%'], (|@small, 13.0, -13.0, 4.0, -4.0), (|@small-int, 4.0, -4.0)), -> $op, $a, $b { my $r = $a % $b; ('type' => $r.WHAT === Rat, 'value' => alike($r.nude.List, worked-out('%', $a, $b))) };

# A Rat may have a denominator below 2**64; a result that would need more is a Num.
my @near64 = (2 ** 31, 2 ** 32 - 1, 2 ** 32, 2 ** 32 + 1, 2 ** 34, 2 ** 34 + 1, 2 ** 40 + 1, 3, 5).List;
law 'when the denominator outgrows 64 bits the result is the Num', meetings(@ops, @near64.map(1 / *).List, (|@near64.map(1 / *), |@near64.map(* / 3), |@near64.map(7 / *))), -> $op, $a, $b {
    my ($n, $d) = worked-out($op, $a, $b); my $r = %op{$op}($a, $b);
    ('type' => $r.WHAT === ($d < 2 ** 64 ?? Rat !! Num), 'value' => near($r.Num, FatRat.new($n, $d).Num, :tol(1e-18)) && ($n == 0 || near($r.Num / FatRat.new($n, $d).Num, 1))) };
law 'a power whose denominator outgrows 64 bits is the Num', pairs-of(@near64, (2 .. 9).list), -> $n, $k { my $r = (1 / $n) ** $k; my $want = FatRat.new(1, [*] $n xx $k);
    ('type' => $r.WHAT === ($want.denominator < 2 ** 64 ?? Rat !! Num), 'value' => near($r.Num / $want.Num, 1)) };
law 'a long sum of Rats turns into a Num and keeps its value', (200, 1000).list, -> $n { my $s = 0; $s += 1 / $_ ** 2 for 1 .. $n; my $want = FatRat.new(0, 1); my $scale = 10 ** 30; my $sum = 0; $sum += $scale div $_ ** 2 for 1 .. $n;
    ('type' => $s.WHAT === Num, 'value' => near($s, $sum / $scale)) };
law 'a Rat to a large power is the true value, never NaN', ((1.015, 200), (1.1, 300), (2/3, 150), (0.99, 1000), (7/5, 64)).list, -> $x, $k { my $r = $x ** $k; my $want = FatRat.new($x.numerator ** $k, $x.denominator ** $k);
    ('NaN' => $r == $r && $r !~~ NaN, 'value' => near($r.Num / $want.Num, 1, :tol(1e-8))) };

# With a Num or a Complex.
my @num  = (3.5e0, 6.6e0, 2e0, -0.75e0, 0e0, 1e-3).List;
my @z    = (3.5+1i, 6.6+1i, 2i, -1i, 1i, -2i, -1+0i, 2+0i, -2+0i, cis(5.1), 1+0i, 0i, 2+3i, 2-3i, -2+3i, -2-3i, cis(1.1), cis(3.1), 35.unpolar(0.8), 40.unpolar(3.7), |complexes(:n(10))).List;
my @real = (|@rat, |@ratstr, |@fat.head(6), |@num, 0, 1, 2, 5, -7).List;
law 'a Rat or FatRat with a Num is a Num, the same as of two Nums', meetings(@ops, (|@rat, |@ratstr, |@fat), @num), -> $op, $a, $b { my $r = %op{$op}($a, $b);
    ('type' => $r.WHAT === Num, 'value' => near($r, %op{$op}($a.Num, $b.Num))) };
law 'a real with a Complex works on the two parts', meetings(@ops, @z, @real), -> $op, $a, $b { my $r = %op{$op}($a, $b);
    my ($ar, $ai, $br, $bi) = |($a ~~ Complex ?? ($a.re, $a.im) !! ($a.Num, 0)), |($b ~~ Complex ?? ($b.re, $b.im) !! ($b.Num, 0)); my $size = $br ** 2 + $bi ** 2;
    my ($re, $im) = $op eq '+' ?? ($ar + $br, $ai + $bi) !! $op eq '-' ?? ($ar - $br, $ai - $bi) !! $op eq '*' ?? ($ar * $br - $ai * $bi, $ar * $bi + $ai * $br) !! (($ar * $br + $ai * $bi) / $size, ($ai * $br - $ar * $bi) / $size);
    ('type' => $r.WHAT === Complex, 're' => near($r.re, $re, :tol(1e-8)), 'im' => near($r.im, $im, :tol(1e-8))) };
law 'a numeric string with a Complex is the number with it', meetings(<+ - * / **>, (3i, 2+1i, -1.5i).list, ('1', '2', '-3', '0.5', '1e1').list), -> $op, $a, $b {
    my $r = %op{$op}($a, $b); my $want = %op{$op}($a ~~ Str ?? val($a).Numeric !! $a, $b ~~ Str ?? val($b).Numeric !! $b); same($r, $want) };

# Comparison is exact: nothing goes through Num, where 1 + 2**-128 is 1.
my @beside = (1 - $tiny, 1 + $tiny, FatRat.new(1, 1), -1 + $tiny, 3 - $tiny, FatRat.new(1, 3), 1/3 + $tiny, FatRat.new(2 ** 60 + 1, 2 ** 60)).List;
my @plain  = (1, 1.0, -1, 3, 1/3, 3.0, 0.5, 0).List;
law 'a FatRat is compared with an Int, Rat or FatRat exactly', (@beside X (|@plain, |@beside)).map({ |(($_[0], $_[1]), ($_[1], $_[0])) }).List, -> $a, $b {
    my ($an, $ad) = nd($a); my ($bn, $bd) = nd($b); my $x = $an * $bd; my $y = $bn * $ad; my $o = $x < $y ?? Less !! $x > $y ?? More !! Same;
    ('<' => ($a < $b) === ($x < $y), '<=' => ($a <= $b) === ($x <= $y), '>' => ($a > $b) === ($x > $y), '>=' => ($a >= $b) === ($x >= $y),
     '==' => ($a == $b) === ($x == $y), '!=' => ($a != $b) === ($x != $y), '<=>' => ($a <=> $b) === $o, 'cmp' => ($a cmp $b) === $o) };
law '=== of two FatRats: exactly the same value', (@beside X @beside).map(*.List).List, -> $a, $b { ($a === $b) === ($a.nude eqv $b.nude) && ($a eqv $b) === ($a === $b) };
law 'an allomorph compares by its number',       (@ratstr X (5, 0.5, -1, 42/17, 2.5e0)).map(*.List).List, -> $s, $x { my ($n, $d) = nd($s); my $v = $n / $d;
    ('cmp' => ($s cmp $x) === ($v < $x ?? Less !! $v > $x ?? More !! Same), 'reversed' => ($x cmp $s) === ($v < $x ?? More !! $v > $x ?? Less !! Same), '<' => ($s < $x) === ($v < $x)) };

# One more and one less.
law '++ and -- on a Rat or FatRat: one more or less, before or after, of the same type', (|@fat, |@rat, FatRat.new(-15, 8), -15/8, 5/2, 3/2, FatRat.new(5, 2)).List, -> $x { my ($n, $d) = nd($x);
    my sub is-it($v, $k) { $v.WHAT === $x.WHAT && $v.nude eqv ($n + $k * $d, $d) }; my ($a, $b, $c, $e) = $x xx 4; my ($ra, $rb, $rc, $re) = ++$a, $b++, --$c, $e--;
    ('++a' => is-it($ra, 1) && is-it($a, 1), 'a++' => is-it($rb, 0) && is-it($b, 1), '--a' => is-it($rc, -1) && is-it($c, -1), 'a--' => is-it($re, 0) && is-it($e, -1)) };
law '+= starts from the type object, and from nothing', (0.1, 0.25, 1/3).list, -> $x { my Rat $a; my FatRat $b; $a += $x for ^12; $b += $x.FatRat for ^12; my $c += $x; my $e += $x.FatRat;
    ('Rat' => $a == 12 * $x && $a ~~ Rat, 'FatRat' => $b == 12 * $x && $b ~~ FatRat, 'Any' => $c.WHAT === Rat && $e.WHAT === FatRat) };
law 'negation keeps the type and negates the numerator', (|@fat, |@rat).List, -> $x { (-$x).WHAT === $x.WHAT && alike((-$x).nude.List, (-$x.numerator, $x.denominator)) };
law 'a Rat or FatRat to a whole power is the product that many times', ((|@rat.head(8), |@fat.head(4), FatRat.new(2, 3)).list X (0 .. 5)).map(*.List).List, -> $x, $k { my $r = $x ** $k; my $want = [*] FatRat.new(1, 1), |($x.FatRat xx $k);
    ('value' => equal($r, $want), 'type' => $r.WHAT === $x.WHAT || $want.denominator >= 2 ** 64) };
law 'to a negative power it is the inverse, and to a broken one a Num', ((2/3, 10.0, 9.0, 3, 10, -7/2).list X (1 .. 4)).map(*.List).List, -> $x, $k { my ($n, $d) = nd($x ** $k);
    ('value' => alike(($x ** -$k).nude.List, reduced($d, $n)), 'type' => ($x ** -$k).WHAT === Rat, 'Num' => $x < 0 || ($x ** ($k + 0.5)).WHAT === Num) };

# Making and converting.
law 'Rat.new and FatRat.new reduce, and the casts of Int, Rat and Num give the type', (|pairs-of((|(-40 .. 40), 1451234131, -32).list, (|(1 .. 40), 60, 33).list), (-1, 7), (32, 33), (2, 4), (39, 33), (0, 33), (1451234131, 60), (9, 33), (1, 3), (1, 1)).List, -> $n, $d { my $want = reduced($n, $d); my @all = Rat.new($n, $d), Rat.new(-$n, -$d), ($n / $d).Rat, FatRat.new($n, $d), ($n / $d).FatRat, FatRat.new(-$n, -$d);
    ('nude' => so(@all.map({ .nude.List eqv $want }).all), 'types' => alike(@all.map(*.^name).List, <Rat Rat Rat FatRat FatRat FatRat>), 'Int' => $n.Rat.WHAT === Rat && $n.FatRat.WHAT === FatRat && $n.Rat == $n == $n.FatRat,
     'Num' => $n.Num.Rat.WHAT === Rat && $n.Num.FatRat.WHAT === FatRat && $n.Num.Rat == $n == $n.Num.FatRat) };
law 'norm gives the reduced rational',           (|@fat, |@rat, 2/3 + 1/3, FatRat.new(2, 3) + 1/3, 241025348275725.3352, Rat.new(9, 33)).List, -> $x { my $r = quietly $x.norm; ($x !~~ Rat || $x.Rat.norm.nude eqv $x.nude) && $r.WHAT === $x.WHAT && alike($r.nude.List, reduced(|$x.nude)) };
# The first convergent of its continued fraction within epsilon is a simple Rat for a Num; what comes back is no less simple
# (give or take one: the Num 1e-3 is 1/999 by this rule, and Rakudo says 1/1000).
sub convergent($x, $eps) { my $exact = FatRat.new(($x * 2e0 ** 60).Int, 2 ** 60); my ($p0, $q0, $p, $q) = 0, 1, 1, 0; my $rest = $exact;
    loop { my $a = $rest.floor; ($p0, $q0, $p, $q) = $p, $q, $a * $p + $p0, $a * $q + $q0; return ($p, $q) if (FatRat.new($p, $q) - $exact).abs < $eps || $rest == $a; $rest = 1 / ($rest - $a) } }
law 'Num.Rat(eps) is a Rat within eps, and as simple as the first convergent that is', (|((exp(1), pi).list X (1e-2, 1e-4, 1/10000, 1e-6, 1e-8)), |pairs-of(( 0.1e0, 1.2e0.sin, 2e0.sqrt, 1e0 / 3e0, |tame-nums(:n(40)).grep(* < 1000)).list, (1e-2, 1e-4, 1/10000, 1e-6, 1e-8).list)).map(*.List).List, -> $x, $eps { my $r = $x.Rat($eps);
    ('type' => $r.WHAT === Rat, 'within' => ($r.Num - $x).abs <= $eps * 1.0001, 'simple' => $r.denominator <= convergent($x, $eps)[1] + 1 && $r.nude.List eqv reduced(|$r.nude), 'default' => alike($x.Rat.nude.List, $x.Rat(1e-6).nude.List)) };

# Written down.
my @digits = (^60).map({ my $k = 1 + rnd(45); ((^$k).map({ rnd(10) }).join, rnd($k + 1)) }).map(-> ($d, $at) { (($d.substr(0, $at) || '0') ~ '.' ~ ($d.substr($at) || '0'), $d) }).List;
my @literals = EVAL '(' ~ (@digits.map(*[0]), '0.88888888888', '241025348275725.3352', '4.99999999999999999999999999999999999999999999', '0.9999999999999999999999').flat.join(', ') ~ ')';
law 'a decimal literal is exactly the Rat of its digits, however many', (^@literals).list, -> $i { my $text = (|@digits.map(*[0]), '0.88888888888', '241025348275725.3352', '4.99999999999999999999999999999999999999999999', '0.9999999999999999999999')[$i];
    my ($whole, $part) = $text.split('.'); my $x = @literals[$i]; ('type' => $x.WHAT === Rat, 'value' => alike($x.nude.List, reduced(($whole ~ $part).Int, 10 ** $part.chars)), 'FatRat' => $x.FatRat.WHAT === FatRat && $x.FatRat == $x) };
law 'a literal just below a whole number is below it', ((@literals[*-2], 5), (@literals[*-1], 1)).List, -> $x, $n { ('<' => $x < $n, 'not >' => !($x > $n), 'in ..^' => ($x ~~ 0 ..^ $n) === True, 'ceiling' => $x.ceiling == $n) };
my @long = ((1, 99999999999999999999), (10 ** 400, 9 ** 999), (-(10 ** 40), 3 ** 70), (7 ** 90, 2 ** 200), (1, 3 ** 500), (3 ** 900, 2 ** 1000), (9999999999999999999999, 10000000000000000000000)).list;
law 'Str and gist of a rational with huge parts are digits, close to its value, never Inf', (@long X (Rat, FatRat)).map(-> ($l, $T) { ($l, $T) }).List, -> $l, $T { my ($n, $d) = $l; my $x = $T.new($n, $d); my $s = $x.Str; my ($w, $p) = |$s.subst('-', '').split('.'), '';
    ('same' => same-str($x.gist, $s), 'shape' => so($s ~~ /^ '-'? <[0..9]>+ ['.' <[0..9]>* <[1..9]>]? $/), 'value' => (FatRat.new($n.abs, $d) - FatRat.new(($w ~ $p).Int, 10 ** $p.chars)).abs * 10 ** 6 <= 1) };
law 'a Rat far too small for its digits is written 0', (@long[1], (1, 7 ** 800), (3, 10 ** 600)).list, -> $n, $d { same-str(Rat.new($n, $d).Str, '0') && same-str(Rat.new($n, $d).gist, '0') };
law 'a unit fraction of nines is written without zeros at the end', (5 .. 30).list, -> $k { my $x = Rat.new(1, 10 ** $k - 1); my $s = $x.Str; same-str($x.gist, $s) && !$s.ends-with('0') && ($s eq '0' || $s.starts-with('0.' ~ '0' x ($k - 1) ~ '1')) };

# As an index, and as a key.
law 'an index that is a Rat or FatRat is cut to its whole part', (0 .. 23).list, -> $k { my $want = <a b c d e f g h>[$k div 3]; ('Rat' => same-str(<a b c d e f g h>[$k / 3], $want), 'FatRat' => same-str(<a b c d e f g h>[FatRat.new($k, 3)], $want)) };
law 'equal rationals have one WHICH, and unique keeps one of them', (|pairs-of((|@rat, 1.0, 4/2).list, (|@rat, 1/2).list), (0.0, 1/2), (0.0, 16/5)).List, -> $a, $b { my $x = $a + $b; my $y = Rat.new(|reduced($a.numerator * $b.denominator + $b.numerator * $a.denominator, $a.denominator * $b.denominator));
    ('Rat' => same-str($x.WHICH.Str, $y.WHICH.Str) && $x === $y && $x eqv $y, 'FatRat' => same-str(($a.FatRat + $b).WHICH.Str, $y.FatRat.WHICH.Str) && ($a.FatRat + $b) === $y.FatRat && ($a.FatRat + $b) eqv $y.FatRat, 'unique' => equal(($x, $y).unique.elems, 1) && equal(($a.FatRat + $b, $y.FatRat).unique.elems, 1), 'types differ' => equal(($x, $y.FatRat).unique.elems, 2)) };

# Classes of rationals, and what nothing turns into.
class Mine does Rational[Int, Int] { }
class Below is Mine { }
law 'a subclass of a class that does Rational makes its own kind, reduced', ((42, 31337), (2, 4), (-3, 9), (0, 5)).list, -> $n, $d { my $x = Below.new($n, $d); ('type' => $x.WHAT === Below && $x ~~ Mine && $x ~~ Rational, 'nude' => alike($x.nude.List, reduced($n, $d))) };
law 'Rational is found among the roles of a rational, and the list of them ends', (42.2, Rat, FatRat, FatRat.new(1, 3)).list, -> $x { my $r = $x.^roles.grep(Rational).head; $r ~~ Rational && $r.^name.starts-with('Rational') };
law 'Nil as a Rat or FatRat is the zero of that type', (Rat, FatRat).list, -> $T { my $x = quietly Nil."{$T.^name}"(); $x.WHAT === $T && $x.defined && alike($x.nude.List, (0, 1)) };
law 'dividing by a Rat zero blames the division asked for, with its own numerator reduced to a sign', (42, 7, -3, 1/2).list, -> $x { my $e = exception-of({ ~($x / (.1 + .2 - .3)) }); $e ~~ X::Numeric::DivideByZero && $e.numerator == $x.sign };

done-laws;
