# Laws behind roast/S32-num/int.t, rat.t, cool-num.t, is-prime.t, expmod.t, polymod.t, negative-zero.t
# and sign.t: what is left of the whole numbers. Every expected value is worked out from plain Ints.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# ---- the same whole number in every guise ----
my &guises = -> $n { ('Int' => $n, 'IntStr' => IntStr.new($n, "$n"), 'Num' => $n.Num, 'NumStr' => NumStr.new($n.Num, "{$n}e0"), 'Rat' => Rat.new($n, 1), 'RatStr' => RatStr.new(Rat.new($n, 1), "$n.0"), 'FatRat' => FatRat.new($n, 1),
    'Complex' => Complex.new($n, 0), 'ComplexStr' => ComplexStr.new(Complex.new($n, 0), "$n+0i"), 'Str' => "$n", 'Str e' => "{$n}e0", 'Str .' => "$n.0", 'Str i' => "$n+0i", 'Duration' => Duration.new($n), 'IO' => "$n".IO, 'Match' => ("$n" ~~ /.+/)) };
# Things that count their parts.
my &counted = -> $n { ('Array' => [^$n], 'List' => (|^$n,), 'Range' => ^$n, 'Seq' => [^$n].Seq, 'Map' => (^$n).map({ $_ => 1 }).Map, 'Hash' => %((^$n).map({ $_ => 1 })), 'Instant' => Instant.from-posix($n - 10), 'StrDistance' => StrDistance.new(:before<a>, :after('b' x $n))) };
my @whole = (42, 0, 1, -7, 1000, -123456).List;
my @count = (42, 11, 17, 100).List;
law '.Rat and .FatRat of a whole number are it over 1, whatever it comes as', (|@whole, |@count).List, -> $n { (|guises($n), |($n > 10 ?? counted($n) !! Empty)).map(-> $p { $p.key => same($p.value.Rat, Rat.new($n, 1)) && same($p.value.FatRat, FatRat.new($n, 1)) }).List };
class Cooler is Cool { has $.v; method Numeric { $!v } }
my \whole-types = none <Complex ComplexStr IntStr>; # a Complex stays one, and an IntStr may stay one
law 'truncate takes anything Cool as its number', (|@whole, |@count).List, -> $n { (|guises($n).grep({ .key eq whole-types && .key ne 'Str i' }), 'IntStr' => equal(truncate(IntStr.new($n, 'x')), $n) ?? $n !! 'x', |($n > 10 ?? counted($n) !! Empty), 'Cool class' => Cooler.new(v => $n), 'Cool, Rat' => Cooler.new(v => $n + $n.sign / 3)).map(-> $p { $p.key => same(truncate($p.value), $n) }).List };
law 'truncate of a Bool is that Bool',            (True, False).list, -> $b { truncate($b) === $b && $b.truncate === $b };
law 'truncate drops the fraction of a numeric string and of a Match', (|(200.3e-2, 123.45, 17.25, -17.75, 0.5), |small-rats(:n(40)).grep({ .denominator == 1 | 2 | 4 | 5 | 10 })).List, -> $x { my $n = $x.Rat.numerator; my $d = $x.Rat.denominator; my $want = $n.sign * ($n.abs div $d); same(truncate(~$x), $want) && same(truncate(~$x ~~ /.+/), $want) && same(truncate($x), $want) && same((~$x).truncate, $want) };
law 'Int.new takes whatever counts or reads as a whole number', @count, -> $n { my int $native = $n; (|(|guises($n), |counted($n)).grep({ .key ne 'StrDistance' }).map({ .key => same(Int.new(.value), $n) }), 'fraction' => same(Int.new($n + 2/3), $n), 'int' => same(Int.new($native), $n), 'nothing' => same(Int.new, 0)) };
class SubInt is Int { }
law 'new on a subclass of Int gives that subclass', (42, 0, -3, 2 ** 80).list, -> $n { my @x = SubInt.new($n), SubInt.new(~$n); ('type' => so(@x.map({ .WHAT === SubInt }).all), 'value' => so(@x.map({ $_ == $n }).all), 'none' => SubInt.new.WHAT === SubInt && SubInt.new == 0, 'native' => $n > 100 || do { my int $i = $n; my $y = SubInt.new($i); $y.WHAT === SubInt && $y == $n }) };
role Marked { }
law 'Int.new gives a new object: mixing a role into it leaves the old one alone', (2, 42, -9).list, -> $n { my $old := $n + 0; my $new := Int.new: $old; $new does Marked; my int $i = $n; my $two := Int.new: $i; $two does Marked; my $lit := $n + 0; $old.^name eq 'Int' && $lit.^name eq 'Int' && $new ~~ Marked && $two ~~ Marked && $new == $n };

# ---- native ints ----
my @small = (0, 1, 2, 3, 5, 6, 8, -1, -7, 100).List;
law 'native ints calculate as Ints do, and one without a value is 0', pairs-of(@small, @small, :n(100)), -> $a, $b { my int $x = $a; my int $y = $b; my int $u; my $n = 0; my $e = $b.abs min 8; my int $f = $e;
    ('**' => same($x ** $f, [*] 1, |($a xx $e)) && same($u ** $f, $e ?? 0 !! 1) && same($x ** $u, 1), '+ - *' => same($x + $y, $a + $b) && same($x - $y, $a - $b) && same($x * $y, $a * $b) && same($u * $y, 0) && same($x * $u, 0),
     'div %' => $b == 0 || same($x div $y, ($a / $b).floor) && same($x % $y, $a - $b * ($a / $b).floor) && same($u div $y, 0) && same($u % $y, 0), 'gcd lcm' => $a < 0 || $b < 0 || $a == $b == 0 || same($x gcd $y, $a gcd $b) && same($x lcm $y, $a lcm $b) && same($u gcd $y, $b) && ($b == 0 || same($u lcm $y, 0)),
     '===' => ($x === $y) === ($a == $b) && ($u === $x) === ($a == 0), '== <' => ($x == $y) === ($a == $b) && ($x < $y) === ($a < $b)) };
law 'chr of a native int',                        (0, 8, 65, 955, 0x1F600).list, -> $c { my int $i = $c; my int $u; $i.chr eq $c.chr && $i.chr.ord == $c && $u.chr eq "\0" };
law 'div and % by zero throw, native or not, when the result is used', (5, 0, -3, 2 ** 70).list, -> $n { my int $zero = 0; my int $none; my int $five = 5; ('div' => throws-a({ $n div 0 }, X::Numeric::DivideByZero), '%' => throws-a({ +($n % 0) + 1 }, X::Numeric::DivideByZero), 'int div' => throws-a({ $five div $zero }) && throws-a({ $five div $none }), 'mod' => throws-a({ $n mod 0 })) };

# ---- bits ----
law 'the lowest bit set is the number of twos that divide n, for negative n too', (|(1 .. 130), 32768, 2 ** 64, 3 * 2 ** 99, |positives(:n(60))).List, -> $n { my $k = 0; $k++ while $n %% 2 ** ($k + 1); same($n.lsb, $k) && same(lsb($n), $k) && same((-$n).lsb, $k) && same(lsb(-$n), $k) };
law 'the highest bit of a negative number is the sign bit of the shortest two\'s complement that holds it', (|(1 .. 260), 32768, 32769, 2 ** 64, 2 ** 64 + 1, |positives(:n(60))).List, -> $n { my $k = 0; $k++ while 2 ** $k < $n; same((-$n).msb, $k) && same(msb(-$n), $k) };
law 'zero has no lowest and no highest bit',      (0, 0 * 2 ** 70).list, -> $z { $z.lsb === Nil && $z.msb === Nil && lsb($z) === Nil && msb($z) === Nil };

# ---- truth, types ----
law '? and ! make a Bool: False for zero only',   (|(-3 .. 3), 42, 2 ** 70, -(2 ** 70)).List, -> $n { (?$n) === ($n != 0) && (!$n) === ($n == 0) && (so $n) === ($n != 0) };
my @types = Numeric, Int, UInt, Num, Rat, FatRat, Complex, Real;
law 'a numeric type object does not match a value, and asking does not throw', (@types X (-42, 42, pi, .5, 1+3i, <-42>, <42>, <1e0>, <1/3>, <-1-3i>, 0)).map(*.List).List, -> $T, $v { ($T ~~ $v) === False };
law 'a UInt variable takes the Ints from 0 up and nothing else', (|(0, 42, 2 ** 70, -1, -42, -(2 ** 70)), |ints(:n(40))).List, -> $n { my UInt $u = 7; my $r = try { $u = $n }; $n >= 0 ?? same($u, $n) !! $u === 7 && throws-a({ my UInt $v = $n }, X::TypeCheck::Assignment) && !($n ~~ UInt) };
law 'a UInt variable refuses what is not an Int', ("foo", 1.5, 2e0, "42", -1.0).list, -> $x { throws-a({ my UInt $v = $x }, X::TypeCheck::Assignment) };
law 'a UInt starts as its type object, and can be assigned Nil', [1], -> $ { my UInt $u; my $before = $u.defined; $u = 5; $u = Nil; $before === False && !$u.defined && $u.^name eq 'UInt' };
law 'a numeric function asked of a type object throws', ((Int, Num, Rat).list X (&sign, &floor, &ceiling, &round, &truncate, &sqrt, &exp, &log, &log10)).map(*.List).List, -> $T, &f { throws-a({ quietly f($T) }) };
my @zero = ('0e0' => 0e0, '-0e0' => -0e0).List;
law 'the two zeros: == and cmp say the same, === and eqv do not, native num or not', (@zero X @zero).map(*.List).List, -> $p, $q { my num $a = $p.value; my num $b = $q.value; my ($x, $y) = $p.value, $q.value; my $same = $p.key eq $q.key; my &lit = -> $op { EVAL "{ $p.key } $op { $q.key }" };
    ('native' => ($a cmp $b) === Same && ($a <=> $b) === Same && ($a == $b) && ($a === $b) === $same && ($a eqv $b) === $same, 'one native' => ($x cmp $b) === Same && ($a cmp $y) === Same && ($x === $b) === $same && ($a === $y) === $same && ($x eqv $b) === $same,
     'boxed' => ($x cmp $y) === Same && ($x === $y) === $same && ($x eqv $y) === $same, 'literals' => lit('cmp') === Same && lit('===') === $same && lit('eqv') === $same) };

# ---- exact, however big ----
law 'n + 1 is exact above 2 ** 53, for a literal in any radix', (|(9930972392403501, 9930972392403503, 9007199254740993), |(^40).map({ 2 ** 53 + rnd-bits(53) })).List, -> $n { my $up = $n.Str.comb.reverse; my $i = 0; my @d = $up.map(*.Int); while $i < @d && @d[$i] == 9 { @d[$i] = 0; $i++ }; $i < @d ?? (@d[$i]++) !! @d.push(1);
    my $want = @d.reverse.join; my sub digits($b) { my $m = $n; my @x; while $m { @x.unshift: ('0' .. '9', 'a' .. 'f').flat[$m % $b]; $m div= $b }; @x.join }
    so ("$n", '0x' ~ digits(16), '0o' ~ digits(8), '0b' ~ digits(2)).map({ EVAL("$_ + 1").Str eq $want }).all };
# Schoolbook doubling of a string of digits.
sub doubled(@d) { my $carry = 0; my @out = @d.map({ my $v = 2 * $_ + $carry; $carry = $v div 10; $v % 10 }); @out.push($carry) if $carry; @out }
law 'a power of two has the digits that doubling by hand gives', (64, 200, 1000, 1500).list, -> $k { my @d = 1; @d = doubled(@d) for ^$k; same-str((2 ** $k).Str, @d.reverse.join) };
law 'squaring 2 again and again gives 2 ** (2 ** k), digit for digit', (6 .. 16).list, -> $k { my $n = 2; $n *= $n for ^$k; my $s = $n.Str; my $back = 0; $back = $back * 10 ** 18 + .Int for $s.flip.comb(18).map(*.flip).reverse; ('same' => $n == 2 ** (2 ** $k) && $n == 1 +< 2 ** $k, 'length' => equal($s.chars, (2 ** $k * 2.log10).floor + 1), 'reads back' => $back == $n, 'ends' => $s.ends-with((2.expmod(2 ** $k, 10 ** 9)).fmt('%09d')), 'begins' => $k < 16 || $s.starts-with('2003529930406846464979072351560255750447825475569751419265016973')) };

# ---- is-prime ----
my @mersenne = 521, 607, 1279;
law 'the next Mersenne primes are prime, and their neighbours are not', (127, 521, 607, 1279, 131, 137, 523, 541, 1277).list, -> $p { (2 ** $p - 1).is-prime === so($p == any(127, |@mersenne)) };
sub trial($n) { $n > 1 && so (2 .. $n.sqrt.Int).map({ !($n %% $_) }).all }
law 'is-prime takes every kind of number, and only a whole one can be prime', (|((^60).list X (0, 1/10, 1/2)), |((^9).list X (3/10, 2/5, 7/10, 4/5))).map(*.List).List, -> $n, $f { my $x = $n + $f; my $want = $f == 0 && ($n < 2 ?? False !! $n < 4 ?? True !! trial($n));
    my @as = $x.Rat, $x.Num, $x.FatRat, $x.Complex, ~$x, "{$x}e0", RatStr.new($x.Rat, "$x"), NumStr.new($x.Num, "$x"), ComplexStr.new($x.Complex, "$x"); @as.push($n, IntStr.new($n, "$n")) if $f == 0;
    so @as.map({ .is-prime === $want && is-prime($_) === $want }).all };
law 'a negative number is not prime, in any type', (2, 3, 4, 6, 7, 8).list, -> $n { so (-$n, (-$n).Rat, (-$n).Num, (-$n).Complex, "-$n", "\x[2212]$n", "-$n.0", FatRat.new(-$n, 1)).map({ .is-prime === False && is-prime($_) === False }).all };
law 'a Complex that is not real cannot be asked', ((3, 2, 0, -3).list X (-3, 5, 31337, 1)).map(*.List).List, -> $re, $im { my $z = Complex.new($re, $im); throws-a({ $z.is-prime }, X::Numeric::Real) && throws-a({ is-prime($z) }, X::Numeric::Real) };

# ---- expmod and polymod ----
law 'expmod takes strings, Nums and Rats as their Ints', (|((10, 0, 11),), |triples-of((0 .. 30).list, (0 .. 9).list, (1 .. 20).list)).List, -> $b, $e, $m { my $want = $b ** $e % $m; same(expmod("$b", $e.Num, $m.Rat), $want) && same(expmod($b.Rat, "$e", $m.Num), $want) };
my @back = triples-of((1 .. 45).list, (1 .. 42).list, (2 .. 45).list, :n(200));
law 'a negative exponent: a power of the inverse, where there is one', (|@back.grep({ .[0] gcd .[2] == 1 }), (3, 4, 4)).List, -> $b, $e, $m { my $inv = (^$m).first({ $b * $_ % $m == 1 % $m }); my $r = expmod($b, -$e, $m); ('congruent' => $r % $m == $inv ** $e % $m, 'below m' => $r.abs < $m, 'method' => $b.expmod(-$e, $m) === $r) };
law 'a negative exponent of a number with no inverse throws', (|@back.grep({ .[0] gcd .[2] > 1 }), (42, 42, 42), (42, 1, 7)).List, -> $b, $e, $m { throws-a({ $b.expmod(-$e, $m) }) };
law 'polymod(b xx *) is the digits in base b, last first, whatever b', (|pairs-of((0x1234567890, |positives(:n(40))).List, (3, 7, 12, 16, 36, 60, 1000).list), (1234567890, 10), (0x1234567890, 16), (12, 14)).List, -> $n, $b { my @d; my $m = $n; while $m { @d.push: $m % $b; $m div= $b }; alike($n.polymod($b xx *).List, @d.List) };
law 'a count of divisors gives that many remainders, and the rest', (|triples-of((0x1234567890, 1234567, 0, 5, |naturals(:n(30))).List, (2, 10, 16, 256).list, (1 .. 7).list), (0x1234567890, 16, 5), (1234567, 256, 7)).List, -> $n, $b, $k { my @d; my $m = $n; for ^$k { @d.push: $m % $b; $m div= $b }; @d.push: $m; alike($n.polymod($b xx $k).List, @d.List) };
law 'an endless list of divisors stops at a 1',   (100, 7, 255, 1).list, -> $n { ('1' => alike($n.polymod(1 xx *).List, ($n,)), '10, 1' => $n < 10 || alike($n.polymod(10, 1 xx *).List, ($n % 10, $n div 10))) };
law 'polymod of a Num or Rat: the remainders rebuild it', pairs-of((10e0, 17.5, 7.25, 42.0, 3.5e0, 100e0).list, ((1.5,), (2, 1.5), (1.25e0, 2), (2, 3)).list), -> $x, @d { my @r = $x.polymod(@d); my $sum = 0; my $unit = 1; for @r.kv -> $i, $v { $sum += $v * $unit; $unit *= @d[$i] if $i < @d };
    ('rebuilds' => near($sum, $x), 'count' => equal(+@r, @d + 1), 'below' => so(@d.kv.map(-> $i, $d { 0 <= @r[$i] < $d }).all), 'whole turns' => (@r[1] - @r[1].round).abs < 1e-9 || @d > 1) };

# ---- others ----
law 'X with an operator gives one value for each pair', pairs-of((0 .. 6).list, (0 .. 6).list), -> $m, $n { my @a = (1 .. $m); my @b = (1 .. $n); my @got = @a X+> @b; my @want; for @a -> $a { for @b -> $b { @want.push: $a div 2 ** $b } }; equal(+@got, $m * $n) && alike(@got.List, @want.List) && equal(+(@a X~ @b), $m * $n) };
law 'roll over a range is not uneven',            ((0, 4), (3, 12), (-5, 1)).list, -> $from, $to { my $k = $to - $from + 1; my %h; %h{$_}++ for ($from .. $to).roll(400 * $k); equal(+%h, $k) && so(%h.values.map({ 250 < $_ < 550 }).all) };

# ---- UInt, defaults, ranges, programs ----
law 'UInt is a subset of Int: no value of its own to make, its type object fits, and Nil puts the default back', (42, 0, 2 ** 70).list, -> $n { my UInt $u; my UInt $v is default(72); my $first = $v; my $stored = ($v = 1337); my $back = ($v = Nil); my $undefined = $u.defined; my $fits = $u ~~ UInt; my $set = ($u = $n); my $nil = ($u = Nil);
    ('undefined' => $undefined === False, 'fits' => $fits === True && (Int ~~ UInt) === True, 'kind' => UInt.HOW ~~ Metamodel::SubsetHOW, 'new' => throws-a({ UInt.new }), 'stores' => same($set, $n), 'Nil' => $nil === UInt, 'default' => same($first, 72) && same($stored, 1337) && same($back, 72), 'negative' => throws-a({ my UInt $w = -$n - 1 }, X::TypeCheck::Assignment)) };
law 'Int.new of a type object dies',              (Int, Str, Num).list, -> $T { throws-a({ quietly Int.new($T) }) };
law 'Int.new of a string gives a new object too', (2, 42, 7).list, -> $n { my $orig := 2; my $new := Int.new: "$n"; $new does Marked; my $one := 2; my $other := Int.new: $one; $other does Marked; $orig.^name eq 'Int' && $one.^name eq 'Int' && $new ~~ Marked && $new == $n && $other == 2 };
law 'the Range of a numeric type is what fits in it', ((Int, -Inf ^..^ Inf), (UInt, 0 ..^ Inf), (Num, -Inf .. Inf), (Rat, -Inf .. Inf), (FatRat, -Inf .. Inf)).list, -> $T, $want { my $r = $T.Range; $r === $want && equal($r.min, $want.min) && equal($r.max, $want.max) && $r.excludes-min === $want.excludes-min && $r.excludes-max === $want.excludes-max };
law 'rand and int are no functions: such a program is refused, and how', (('rand()', X::Obsolete), ('rand(3)', X::Obsolete), ('int 3.14', X::Syntax::Confused), ('int 3', X::Syntax::Confused)).list, -> $code, $type { throws-a({ EVAL $code }, $type) };
law 'minus zero is zero for an Int, however it is written', (-0, 0 * -1, -(0), 0 - 0).list, -> $z { same($z, 0) && same-str(~$z, '0') && same-str($z.raku, '0') && same(EVAL($z.raku), 0) };
# Miller-Rabin by hand, with the first thirteen primes as bases.
sub powmod($b, $e is copy, $m) { my $r = 1; my $x = $b % $m; while $e { $r = $r * $x % $m if $e % 2; $x = $x * $x % $m; $e = $e div 2 }; $r }
my @first = 2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41;
sub miller-rabin($n) { return False if $n < 2; for @first { return $n == $_ if $n %% $_ }; my ($d, $s) = $n - 1, 0; while $d %% 2 { $d = $d div 2; $s++ };
    for @first -> $a { my $x = powmod($a, $d, $n); next if $x == 1 || $x == $n - 1; my $ok = False; for 1 ..^ $s { $x = $x * $x % $n; if $x == $n - 1 { $ok = True; last } }; return False unless $ok }; True }
my @primes = (2801, 104743, 105517, 1300129, 15485867, 179424691, 32416187773, 2 ** 127 - 1, 45724385972894572891, 0, 1, 2, 32416187771, 32416187772, 32416187775, 2 ** 127 - 3, -2, -5, -99).List;
law 'is-prime agrees with the Miller-Rabin test by hand, as sub and method, every time it is asked', (|@primes, |positives(:n(60)).map(* * 6 + 1), |naturals(:n(60)).map(* * 2 + 1)).List, -> $n { my $want = miller-rabin($n); ($n.is-prime, is-prime($n), $n.is-prime, is-prime($n), $n.is-prime).map({ $_ === $want }).all.so };

done-laws;
