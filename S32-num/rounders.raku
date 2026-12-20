# Laws behind roast/S32-num/rounders.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Exact numbers: the laws hold with no rounding to worry about.
my @exact = flat ints, rats, 1.4999, -0.1, -5.9, -0.5, 1.1, 1234567890123456789012345678903;

law 'floor(x) <= x < floor(x) + 1',          @exact, -> $x { $x.floor <= $x < $x.floor + 1 };
law 'ceiling(x) - 1 < x <= ceiling(x)',      @exact, -> $x { $x.ceiling - 1 < $x <= $x.ceiling };
law 'ceiling(x) == -floor(-x)',              @exact, -> $x { $x.ceiling == -(-$x).floor };
law 'truncate(x) rounds towards zero',       @exact, -> $x { $x.truncate == ($x < 0 ?? $x.ceiling !! $x.floor) };
law 'round(x) == floor(x + 1/2)',            @exact, -> $x { $x.round == ($x + 1/2).floor };
law 'round(x) is within 1/2 of x',           @exact, -> $x { ($x.round - $x).abs <= 1/2 };
law 'the four rounders return an Int',       @exact, -> $x {
    $x.floor ~~ Int && $x.ceiling ~~ Int && $x.round ~~ Int && $x.truncate ~~ Int };
law 'an Int is left alone',                  (|ints, 1234567890123456789012345678903).List, -> $n {
    $n.floor === $n && $n.ceiling === $n && $n.round === $n && $n.truncate === $n };
law 'method and sub forms agree',            @exact, -> $x {
    floor($x) === $x.floor && ceiling($x) === $x.ceiling && round($x) === $x.round && truncate($x) === $x.truncate };
law 'rounding twice changes nothing',        @exact, -> $x { $x.floor.floor == $x.floor && $x.round.round == $x.round };
law 'floor(x + n) == floor(x) + n',          pairs-of(rats, ints), -> $x, $n { ($x + $n).floor == $x.floor + $n };

my @scales = 1/10, 1/100, 1/4, 1/3, 1, 5, 10, 3/7;
law 'round(x, s) == floor(x / s + 1/2) * s', pairs-of(small-rats, @scales), -> $x, $s {
    $x.round($s) == ($x / $s + 1/2).floor * $s };
law 'round(x, s) is within s/2 of x',        pairs-of(small-rats, @scales), -> $x, $s { ($x.round($s) - $x).abs <= $s / 2 };

# Nums small enough to have a fraction: the same laws, in floating point.
my @nums = (|finite-nums.grep(*.abs < 2 ** 53), -0.499e0, -5.499e0, 2e0).list;

law 'floor(x) <= x < floor(x) + 1 (Num)',     @nums, -> $x { $x.floor <= $x < $x.floor + 1 };
law 'ceiling(x) == -floor(-x) (Num)',         @nums, -> $x { $x.ceiling == -(-$x).floor };
law 'truncate(x) rounds towards zero (Num)',  @nums, -> $x { $x.truncate == ($x < 0 ?? $x.ceiling !! $x.floor) };
law 'round(x) is within 0.5 of x (Num)',      @nums, -> $x { ($x.round - $x).abs <= 0.5e0 };
law 'a Num closer to zero than 0.5 rounds to 0', @nums.grep(*.abs < 0.5e0).list, -> $x { $x.round == 0 };
law 'a Num with no fraction rounds to itself', @nums.grep({ $_ == .floor }).list, -> $x { $x.round == $x };
law 'the four rounders return an Int (Num)',  @nums, -> $x {
    $x.floor ~~ Int && $x.ceiling ~~ Int && $x.round ~~ Int && $x.truncate ~~ Int };

# Nums too large to have a fraction are already whole.
my @huge = (|finite-nums.grep(*.abs >= 2 ** 53), 5e33).list;
law 'a huge Num is its own floor, ceiling, round and truncate', @huge, -> $x {
    $x.floor == $x && $x.ceiling == $x && $x.round == $x && $x.truncate == $x && $x.round ~~ Int && round($x) == $x && floor($x) == $x && ceiling($x) == $x && truncate($x) == $x };

law 'NaN and the infinities pass through', [NaN, Inf, -Inf], -> $x {
    same($x.floor, $x) && same($x.ceiling, $x) && same($x.round, $x) && same($x.truncate, $x)
        && same(floor($x), $x) && same(ceiling($x), $x) && same(round($x), $x) && same(truncate($x), $x) };

my @all = flat reals, NaN;
table 'floor',    @all, -> $x { $x.floor };
table 'ceiling',  @all, -> $x { $x.ceiling };
table 'round',    @all, -> $x { $x.round };
table 'truncate', @all, -> $x { $x.truncate };
table 'round-scale', pairs-of((flat small-rats, finite-nums.grep(*.abs < 1e6)), (flat @scales, 0.1e0, 0.01e0, 2, -1, 0)),
    -> $x, $s { $x.round($s) };

# Round to a scale: the type comes from the scale, unless the number is a Complex.
my @typed = 'Int' => -> $n { $n }, 'IntStr' => -> $n { IntStr.new($n, ~$n) }, 'Num' => -> $n { $n.Num }, 'NumStr' => -> $n { NumStr.new($n.Num, "{$n}e0") }, 'Rat' => -> $n { $n.Rat }, 'RatStr' => -> $n { RatStr.new($n.Rat, "$n.0") },
    'Complex' => -> $n { Complex.new($n, 0) }, 'ComplexStr' => -> $n { ComplexStr.new(Complex.new($n, 0), "$n+0i") };
my %result = Int => Int, IntStr => Int, Num => Num, NumStr => Num, Rat => Rat, RatStr => Rat, Complex => Num, ComplexStr => Num;
law 'the type of round(x, s) is that of s, or Complex for a Complex x', (@typed.List X @typed.List X ($(42, 42), $(100, 7), $(-17, 5), $(3, 8))).map(-> $t { ($t[0], $t[1], $t[2][0], $t[2][1]) }).List, -> $a, $b, $n, $s { my $r = $a.value.($n).round($b.value.($s)); my $want = (2 * $n + $s) div (2 * $s) * $s;
    ('type' => $r.WHAT === ($a.key.starts-with('Complex') ?? Complex !! %result{$b.key}), 'value' => equal($r, $want)) };
law 'Int.round(s) is the nearest multiple of s, half going up', pairs-of((987654321, 2, |ints(:n(60))).list, (1, 5, 10, 1000, 3/20, 1/7, 2.5).list), -> $n, $s { my ($p, $q) = $s.Rat.nude; equal($n.round($s), (2 * $n * $q + $p) div (2 * $p) * $s) && equal(round($n, $s), $n.round($s)) };
law 'Int.round(1e5) and the like',                pairs-of((987654321, 123456, -55, 0).list, (1e5, 1e2, 1e1, 1e0).list), -> $n, $s { my $k = $s.Int; same($n.round($s), ((2 * $n + $k) div (2 * $k) * $k).Num) };
law 'x.round(s) for a Num s is the multiple of s nearest to x, up to rounding', pairs-of((123.456789, 5.5, 2.71828, -1.23456, |small-rats(:n(60))).list, (1e-5, 1e-3, 0.25e0, 0.1e0, 5e0).list), -> $x, $s { my $r = $x.round($s); ('Num' => $r ~~ Num, 'near x' => ($r - $x).abs <= $s * 0.500001, 'multiple' => ($r / $s - ($r / $s).round).abs < 1e-6, '=~=' => $s != 1e-5 || 123.456789.round(1e-5) =~= 123.45679e0) };
my @big = (^60).map({ FatRat.new((rnd(2) ?? 1 !! -1) * (2 * rnd-bits(60 + rnd(200)) + 1), 2 ** (1 + rnd(3))) }).List;
law 'the rounders are exact for Rats and FatRats of any size', (FatRat.new(1234567890123456789012345678903, 2), FatRat.new(2 ** 67, 2 ** 66 + 1), FatRat.new(12, 10), |@big).List, -> $f { my $low = $f.numerator div $f.denominator; my $high = $low + 1; my $half = (2 * $f.numerator + $f.denominator) div (2 * $f.denominator);
    so ($f, Rat.new($f.numerator, $f.denominator)).map({ .floor === $low && .ceiling === $high && .round === $half && .truncate === ($f < 0 ?? $high !! $low) && .Int === .truncate }).all };

law 'the subs of a Num are its methods',          (|@nums, 1.5e0, -0.5e0, 0.5e0).List, -> $x { same(floor($x), $x.floor) && same(ceiling($x), $x.ceiling) && same(round($x), $x.round) && same(truncate($x), $x.truncate) };
law 'round(x, s) is the nearest multiple of s, for a number, a string, and a list or hash by its size', ((1.23456, 0.00001), (1.23456, 0.0001), (1.23456, 0.001), (1.23456, 0.01), (1.23456, 0.1), ('123.12', 0.01), ([<foo bar baz>], 1), ({ :1foo, :2bar, :3baz }, 1), ([<a b c d>], 3), (123.456789, 1), (123.456789, 5), (123.456789, 1/100)).list, -> $x, $s { my $v = $x ~~ Str ?? $x.Rat !! $x ~~ Rat ?? $x !! $x.elems; my ($n, $d) = (2 * $v / $s + 1).Rat.nude; my $want = ($n div (2 * $d)) * $s;
    ('sub' => equal(round($x, $s), $want), 'method' => equal($x.round($s), $want)) };
law 'Rats that add up to a whole number round to it, all four ways', (|((2, 1, 2),), |triples-of((-9 .. 9).list, (-50 .. 50).list, (2 .. 30).list)).List, -> $n, $k, $d { my $x = $k / $d + ($n * $d - $k) / $d; ('floor' => same($x.floor, $n), 'ceiling' => same($x.ceiling, $n), 'round' => same($x.round, $n), 'truncate' => same($x.truncate, $n)) };

done-laws;
