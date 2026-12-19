# Laws behind roast/S32-num/rounders.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Exact numbers: the laws hold with no rounding to worry about.
my @exact = flat ints, rats;

law 'floor(x) <= x < floor(x) + 1',          @exact, -> $x { $x.floor <= $x < $x.floor + 1 };
law 'ceiling(x) - 1 < x <= ceiling(x)',      @exact, -> $x { $x.ceiling - 1 < $x <= $x.ceiling };
law 'ceiling(x) == -floor(-x)',              @exact, -> $x { $x.ceiling == -(-$x).floor };
law 'truncate(x) rounds towards zero',       @exact, -> $x { $x.truncate == ($x < 0 ?? $x.ceiling !! $x.floor) };
law 'round(x) == floor(x + 1/2)',            @exact, -> $x { $x.round == ($x + 1/2).floor };
law 'round(x) is within 1/2 of x',           @exact, -> $x { ($x.round - $x).abs <= 1/2 };
law 'the four rounders return an Int',       @exact, -> $x {
    $x.floor ~~ Int && $x.ceiling ~~ Int && $x.round ~~ Int && $x.truncate ~~ Int };
law 'an Int is left alone',                  ints,   -> $n {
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
my @nums = finite-nums.grep(*.abs < 2 ** 53).list;

law 'floor(x) <= x < floor(x) + 1 (Num)',     @nums, -> $x { $x.floor <= $x < $x.floor + 1 };
law 'ceiling(x) == -floor(-x) (Num)',         @nums, -> $x { $x.ceiling == -(-$x).floor };
law 'truncate(x) rounds towards zero (Num)',  @nums, -> $x { $x.truncate == ($x < 0 ?? $x.ceiling !! $x.floor) };
law 'round(x) is within 0.5 of x (Num)',      @nums, -> $x { ($x.round - $x).abs <= 0.5e0 };
law 'a Num closer to zero than 0.5 rounds to 0', @nums.grep(*.abs < 0.5e0).list, -> $x { $x.round == 0 };
law 'a Num with no fraction rounds to itself', @nums.grep({ $_ == .floor }).list, -> $x { $x.round == $x };
law 'the four rounders return an Int (Num)',  @nums, -> $x {
    $x.floor ~~ Int && $x.ceiling ~~ Int && $x.round ~~ Int && $x.truncate ~~ Int };

# Nums too large to have a fraction are already whole.
my @huge = finite-nums.grep(*.abs >= 2 ** 53).list;
law 'a huge Num is its own floor, ceiling, round and truncate', @huge, -> $x {
    $x.floor == $x && $x.ceiling == $x && $x.round == $x && $x.truncate == $x };

law 'NaN and the infinities pass through', [NaN, Inf, -Inf], -> $x {
    same($x.floor, $x) && same($x.ceiling, $x) && same($x.round, $x) && same($x.truncate, $x) };

my @all = flat reals, NaN;
table 'floor',    @all, -> $x { $x.floor };
table 'ceiling',  @all, -> $x { $x.ceiling };
table 'round',    @all, -> $x { $x.round };
table 'truncate', @all, -> $x { $x.truncate };
table 'round-scale', pairs-of((flat small-rats, finite-nums.grep(*.abs < 1e6)), (flat @scales, 0.1e0, 0.01e0, 2, -1, 0)),
    -> $x, $s { $x.round($s) };

done-laws;
