# Laws behind roast/S32-num/base.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @radix = (2 .. 36).list;
my @digits = flat '0' .. '9', 'A' .. 'Z';

law 'n.base(b).parse-base(b) == n',           pairs-of(ints, @radix), -> $n, $b { $n.base($b).parse-base($b) == $n };
law 'n.base(10) is n.Str',                    ints, -> $n { $n.base(10) eq $n.Str };
law '(-n).base(b) is "-" followed by n.base(b)', pairs-of(positives, @radix), -> $n, $b { (-$n).base($b) eq '-' ~ $n.base($b) };
law 'base(b) uses only the first b digits',   pairs-of(naturals, @radix), -> $n, $b {
    so $n.base($b).comb.all eq @digits[^$b].any };
law 'base(b) has no leading zero',            pairs-of(positives, @radix), -> $n, $b { !$n.base($b).starts-with('0') };
law 'b**(len-1) <= n < b**len',               pairs-of(positives, @radix), -> $n, $b {
    my $len = $n.base($b).chars; $b ** ($len - 1) <= $n < $b ** $len };
law 'base(16) agrees with sprintf %X',        naturals, -> $n { $n.base(16) eq $n.fmt('%X') };
law 'base(2) agrees with sprintf %b',         naturals, -> $n { $n.base(2) eq $n.fmt('%b') };
law 'base(8) agrees with sprintf %o',         naturals, -> $n { $n.base(8) eq $n.fmt('%o') };
law 'the radix may be a string',              pairs-of(ints, @radix), -> $n, $b { $n.base(~$b) eq $n.base($b) };
law 'the value is the sum of digit * b**place', pairs-of(naturals, @radix), -> $n, $b {
    $n.base($b).flip.comb.kv.map(-> $place, $d { @digits.first($d, :k) * $b ** $place }).sum == $n };
law 'n.base(b, 0) is n.base(b)',              pairs-of(ints, @radix), -> $n, $b { $n.base($b, 0) eq $n.base($b) };
law 'n.base(b, d) adds a point and d zeros',  triples-of(ints, @radix, (1 .. 5)), -> $n, $b, $d {
    $n.base($b, $d) eq $n.base($b) ~ '.' ~ '0' x $d };

# Rats: a terminating fraction comes back exactly.
law 'a binary fraction survives base(2)',     pairs-of((-5000 .. 5000), (0 .. 12)), -> $n, $k {
    ($n / 2 ** $k).base(2).parse-base(2) == $n / 2 ** $k };
law 'a decimal fraction in base(10) is its Str', pairs-of((-5000 .. 5000), (0 .. 4)), -> $n, $k {
    ($n / 10 ** $k).base(10) eq ($n / 10 ** $k).Str };

table 'rat-base',  triples-of(small-rats, (2, 3, 10, 16, 36), (0, 1, 3, 8)), -> $x, $b, $d { $x.base($b, $d) };
table 'rat-base-default', pairs-of(small-rats, (2, 3, 10, 16)), -> $x, $b { $x.base($b) };
table 'num-base',  pairs-of(tame-nums, (2, 10, 16)), -> $x, $b { $x.base($b) };
table 'base-bad',  ((1, 1), (1, 0), (1, 37), (1, -1), (255, 16.0), (255, 2.9)), -> $n, $b { $n.base($b) };
table 'base-repeating', pairs-of(small-rats, (2, 10, 16), :n(150)), -> $x, $b { $x.base-repeating($b) };

# The digits by hand, so that the value does not rest on parse-base.
sub by-hand($n is copy, $b) { my $sign = $n < 0 ?? '-' !! ''; $n = $n.abs; my $s = ''; repeat { $s = @digits[$n % $b] ~ $s; $n div= $b } while $n; $sign ~ $s }
my @roast = ((0, 8), (0, 2), (42, 10), (42, 16), (42, 2), (35, 36), (36, 36), (-12, 16), (121, 11)).List;
law 'n.base(b) and n.base(b, d) are the digits by hand, with the radix as an Int or a string', (|@roast, |pairs-of(ints, @radix, :n(200))).List, -> $n, $b { my $want = by-hand($n, $b);
    ('base(b)' => same-str($n.base($b), $want), 'base("b")' => same-str($n.base(~$b), $want), 'base(b, 0)' => same-str($n.base($b, 0), $want) && same-str($n.base(~$b, 0), $want), 'base(b, 3)' => same-str($n.base($b, 3), "$want.000") && same-str($n.base(~$b, 3), "$want.000")) };
law 'a number of digits beyond all measure is refused, in words about numbers of digits', (((255, 16), (1, 2), (0, 10), (-7, 36)).list X (9999999999999999999999999999999999999999999999999, 10 ** 20, 2 ** 100)).map({ (|.[0], .[1]) }).List, -> $n, $b, $d { my $e = exception-of({ $n.base($b, $d) }); $e.defined && !$e.message.contains('repeat count') };

done-laws;
