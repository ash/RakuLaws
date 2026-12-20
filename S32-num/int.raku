# Laws behind roast/S32-num/int.t and rshift_pos_amount.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @i   = (|ints, 42, -42, -12, 256, 11, 8).List;
my @nz  = @i.grep(* != 0).list;
my @ii  = pairs-of(@i, @i);
my @iii = triples-of(@i, @i, @i);
my @inz = pairs-of(@i, @nz);

# The ring laws.
law 'a + b == b + a',                    @ii,  -> $a, $b { $a + $b == $b + $a };
law 'a * b == b * a',                    @ii,  -> $a, $b { $a * $b == $b * $a };
law '(a + b) + c == a + (b + c)',        @iii, -> $a, $b, $c { ($a + $b) + $c == $a + ($b + $c) };
law '(a * b) * c == a * (b * c)',        @iii, -> $a, $b, $c { ($a * $b) * $c == $a * ($b * $c) };
law 'a * (b + c) == a*b + a*c',          @iii, -> $a, $b, $c { $a * ($b + $c) == $a * $b + $a * $c };
law 'a + 0 == a, a * 1 == a, a * 0 == 0', @i,  -> $a { $a + 0 == $a && $a * 1 == $a && $a * 0 == 0 };
law 'a - b == a + -b',                   @ii,  -> $a, $b { $a - $b == $a + -$b };
law '-(-a) == a',                        @i,   -> $a { -(-$a) == $a };
law 'Int arithmetic gives an Int',       @ii,  -> $a, $b { ($a + $b) ~~ Int && ($a - $b) ~~ Int && ($a * $b) ~~ Int };
law '(a + b) - b == a',                  @ii,  -> $a, $b { ($a + $b) - $b == $a };
law '(a * b) div b == a',                @inz, -> $a, $b { ($a * $b) div $b == $a };

# Division.
law 'a == (a div b) * b + a mod b',      @inz, -> $a, $b { $a == ($a div $b) * $b + $a mod $b };
law '0 <= a mod b < b for positive b',   @inz, -> $a, $b { $b < 0 || 0 <= $a mod $b < $b };
law 'b < a mod b <= 0 for negative b',   @inz, -> $a, $b { $b > 0 || $b < $a mod $b <= 0 };
law 'a % b is a mod b',                  @inz, -> $a, $b { $a % $b === $a mod $b };
law 'a div b is floor(a / b)',           @inz, -> $a, $b { $a div $b == FatRat.new($a, $b).floor };
law 'a %% b exactly when a mod b == 0',  @inz, -> $a, $b { ($a %% $b) === ($a mod $b == 0) };
law '(a + k*b) mod b == a mod b',        triples-of(@i, @nz, @i), -> $a, $b, $k { ($a + $k * $b) mod $b == $a mod $b };

# gcd and lcm.
law 'gcd(a, b) divides both',            @ii,  -> $a, $b { my $g = $a gcd $b; $g == 0 ?? ($a == 0 && $b == 0) !! ($a %% $g && $b %% $g) };
law 'gcd(a, b) >= 0',                    @ii,  -> $a, $b { ($a gcd $b) >= 0 };
law 'gcd(a, b) == gcd(b, a)',            @ii,  -> $a, $b { ($a gcd $b) == ($b gcd $a) };
law 'gcd(a, 0) == abs(a)',               @i,   -> $a { ($a gcd 0) == $a.abs };
law 'gcd(a, b) == gcd(b, a mod b)',      @inz, -> $a, $b { ($a gcd $b) == ($b gcd ($a mod $b)) };
law 'gcd(k*a, k*b) == abs(k) * gcd(a, b)', @iii, -> $a, $b, $k { (($k * $a) gcd ($k * $b)) == $k.abs * ($a gcd $b) };
law 'gcd(a, b) * lcm(a, b) == abs(a * b)', @ii, -> $a, $b { ($a gcd $b) * ($a lcm $b) == ($a * $b).abs };
law 'lcm(a, b) is a multiple of both',   pairs-of(@nz, @nz), -> $a, $b { ($a lcm $b) %% $a && ($a lcm $b) %% $b };

# Shifts and bits.
my @shift = pairs-of(@i, (0 .. 200));
law 'a +< n == a * 2**n',                @shift, -> $a, $n { $a +< $n == $a * 2 ** $n };
law 'a +> n == a div 2**n',              @shift, -> $a, $n { $a +> $n == $a div 2 ** $n };
law 'a +> n == a div 2**n for -300..300 and 0..9', ((-300 .. 300) X (0 .. 9)).map(*.list).list, -> $a, $n { $a +> $n == $a div 2 ** $n };
law '(a +< n) +> n == a',                @shift, -> $a, $n { ($a +< $n) +> $n == $a };
law 'a +< -n == a +> n',                 pairs-of(@i, (0 .. 70)), -> $a, $n { $a +< -$n == $a +> $n };
law '(a +& b) + (a +| b) == a + b',      @ii,  -> $a, $b { ($a +& $b) + ($a +| $b) == $a + $b };
law 'a +^ b == (a +| b) - (a +& b)',     @ii,  -> $a, $b { ($a +^ $b) == ($a +| $b) - ($a +& $b) };
law '+^a == -a - 1',                     @i,   -> $a { +^$a == -$a - 1 };
law 'a +& a == a, a +| 0 == a, a +^ a == 0', @i, -> $a { ($a +& $a) == $a && ($a +| 0) == $a && ($a +^ $a) == 0 };
law '+^(a +& b) == +^a +| +^b',          @ii,  -> $a, $b { +^($a +& $b) == (+^$a +| +^$b) };
law 'a +& (b +| c) == (a +& b) +| (a +& c)', @iii, -> $a, $b, $c { ($a +& ($b +| $c)) == (($a +& $b) +| ($a +& $c)) };
law 'bit operators commute',             @ii,  -> $a, $b { ($a +& $b) == ($b +& $a) && ($a +| $b) == ($b +| $a) && ($a +^ $b) == ($b +^ $a) };
law '2**msb <= n < 2**(msb+1)',          (|positives, 1, 2, 256, 0b01011, 0b00010).List, -> $n { 2 ** $n.msb <= $n < 2 ** ($n.msb + 1) && same(msb($n), $n.msb) };
law 'lsb is the number of trailing zero bits', @nz.map(*.abs).list, -> $n { $n %% 2 ** $n.lsb && !($n %% 2 ** ($n.lsb + 1)) && same(lsb($n), $n.lsb) };

# Order.
law 'exactly one of <, ==, > holds',     @ii,  -> $a, $b { ($a < $b) + ($a == $b) + ($a > $b) == 1 };
law 'a < b exactly when a - b < 0',      @ii,  -> $a, $b { ($a < $b) == ($a - $b < 0) };
law 'a <=> b is the sign of a - b',      @ii,  -> $a, $b { ($a <=> $b) == ($a - $b).sign };
law 'cmp agrees with <=>',               @ii,  -> $a, $b { ($a cmp $b) === ($a <=> $b) };
law 'max + min == a + b',                @ii,  -> $a, $b { ($a max $b) + ($a min $b) == $a + $b };
law 'a == b exactly when a === b',       @ii,  -> $a, $b { ($a == $b) === ($a === $b) };

# Conversions.
law 'n.Str.Int is n',                    @i,   -> $n { $n.Str.Int === $n };
law '+n.Str is n',                       @i,   -> $n { +$n.Str === $n };
law 'n.raku.EVAL is n',                  @i,   -> $n { EVAL($n.raku) === $n };
law 'Int(n.Str) is n',                   @i,   -> $n { Int($n.Str) === $n };
law 'n.Str has only digits and a minus sign', @i, -> $n { so $n.Str ~~ /^ '-'? <[0..9]>+ $/ };
law 'n.Int is n',                        @i,   -> $n { $n.Int === $n };
law 'n.Rat == n and n.FatRat == n',      @i.grep(*.abs < 2 ** 62).list, -> $n { $n.Rat == $n && $n.FatRat == $n };
law 'n.Num.Int is n below 2**53',        @i.grep(*.abs < 2 ** 53).list, -> $n { $n.Num.Int === $n };
law 'n.Num is close to n',               @i,   -> $n { near $n.Num, $n };
law 'n.Bool is n != 0',                  @i,   -> $n { $n.Bool === ($n != 0) };
law 'succ and pred add and take away 1', @i,   -> $n { $n.succ === $n + 1 && $n.pred === $n - 1 };
law 'n.chars is the length of n.Str',    @i,   -> $n { $n.chars == $n.Str.chars };
law 'the number of digits of n is floor(log10) + 1 below 10**15', (^200).map({ 1 + rnd(10 ** 15) }).list, -> $n {
    $n.Str.chars == $n.log10.floor + 1 || $n.Str.chars == ($n + 1).log10.floor + 1 };
law 'n.is-int? n ~~ Int and n.narrow is n', @i, -> $n { $n ~~ Int && $n.narrow === $n };
law 'a numeric string converts where an Int is expected', @ii, -> $a, $b { ~$a + ~$b == $a + $b };
law 'hex, octal and binary literals in a string', naturals, -> $n {
    +('0x' ~ $n.base(16)) == $n && +('0o' ~ $n.base(8)) == $n && +('0b' ~ $n.base(2)) == $n };
law 'underscores between digits are ignored', (^100).map({ 1000 + rnd(10 ** 12) }).list, -> $n {
    +$n.Str.flip.comb(3).join('_').flip == $n };

table 'int-div',  pairs-of((-12 .. 12), (-4 .. 4), :n(200)), -> $a, $b { $a div $b };
table 'int-mod',  pairs-of((-12 .. 12), (-4 .. 4), :n(200)), -> $a, $b { $a % $b };
table 'int-slash', pairs-of(@i, @i, :n(300)), -> $a, $b { $a / $b };
table 'int-coerce', ('12', ' 12 ', '1_000', '1__0', '0x1F', '0b101', '0o17', '12abc', '', '1e3', '1.5', '-0', '+7', '−7', '٤٢', '１２', 'Inf', 'NaN', '1/2', '0d99'),
    -> $s { $s.Int };
table 'int-from-num', (flat finite-nums, Inf, -Inf, NaN), -> $x { $x.Int };
table 'int-shift-negative', pairs-of((-9 .. 9), (-70 .. 70), :n(200)), -> $a, $n { ($a +< $n, $a +> $n).join(' ') }, :format({ $_ });

# The bits as two's complement has them: of a negative number, the highest set bit is its sign bit.
law 'msb and lsb of a number of either sign, counted bit by bit', (|(-300 .. 300), |ints(:n(60)), -32768, 2 ** 100, -(2 ** 100), -(2 ** 100) - 1).List, -> $n { my ($high, $low) = Nil, Nil;
    if $n { my $left = $n < 0 ?? -$n - 1 !! $n; my $count = 0; while $left { $count++; $left = $left div 2 }; $high = $n < 0 ?? $count !! $count - 1; $low = 0; my $m = $n.abs; while $m %% 2 { $low++; $m = $m div 2 } }
    ('msb' => ($n.msb // -1) == ($high // -1) && (msb($n) // -1) == ($high // -1), 'lsb' => ($n.lsb // -1) == ($low // -1) && (lsb($n) // -1) == ($low // -1), 'zero' => $n != 0 || $n.msb === Nil && $n.lsb === Nil) };
law 'a range X+> a range is every shift, row after row', ((300, 9), (7, 3), (2, 70)).list, -> $m, $n { my @got = (-$m .. $m) X+> (0 .. $n); my @want = (-$m .. $m).map(-> $a { |(0 .. $n).map({ $a div 2 ** $_ }) }); ('count' => equal(+@got, (2 * $m + 1) * ($n + 1)), 'values' => alike(@got.List, @want.List)) };

done-laws;
