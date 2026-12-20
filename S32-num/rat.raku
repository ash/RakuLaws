# Laws behind roast/S32-num/rat.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @r  = (|rats, 1/128, 1/4, 16/5, 5/4, Rat.new(807412079564, 555), Rat.new, 3147483648/1, <9999999999999999999999/10000000000000000000000>).List;
my @s  = small-rats;
my @ss = pairs-of(@s, @s);
my @sss = triples-of(@s, @s, @s);

# What a Rat is.
law 'numerator / denominator == x',              @r, -> $x { $x.numerator / $x.denominator == $x };
law 'nude is (numerator, denominator)',          @r, -> $x { $x.nude eqv ($x.numerator, $x.denominator) };
law 'a Rat is in lowest terms',                  @r, -> $x { $x.numerator gcd $x.denominator == 1 };
law 'the denominator is positive',               @r, -> $x { $x.denominator > 0 };
law 'numerator and denominator are Ints',        @r, -> $x { $x.numerator ~~ Int && $x.denominator ~~ Int };
law 'Rat.new(n, d) == n / d',                    pairs-of((-5000 .. 5000), (1 .. 5000)), -> $n, $d { Rat.new($n, $d) == $n / $d };
law 'Rat.new(n, d) == Rat.new(-n, -d)',          pairs-of((-5000 .. 5000), (1 .. 5000)), -> $n, $d { Rat.new($n, $d) == Rat.new(-$n, -$d) };
law 'n / d is a Rat for Ints',                   (|pairs-of((-5000 .. 5000), (1 .. 5000)), (1, 4)).List, -> $n, $d { ($n / $d) ~~ Rat };
law 'n / 1 == n',                                ints(:n(60)).grep(*.abs < 2 ** 60).list, -> $n { $n / 1 == $n && ($n / 1) ~~ Rat };

# The field laws, exactly.
law 'a + b == b + a',                            @ss,  -> $a, $b { $a + $b == $b + $a };
law 'a * b == b * a',                            @ss,  -> $a, $b { $a * $b == $b * $a };
law '(a + b) + c == a + (b + c)',                @sss, -> $a, $b, $c { ($a + $b) + $c == $a + ($b + $c) };
law '(a * b) * c == a * (b * c)',                @sss, -> $a, $b, $c { ($a * $b) * $c == $a * ($b * $c) };
law 'a * (b + c) == a*b + a*c',                  @sss, -> $a, $b, $c { $a * ($b + $c) == $a * $b + $a * $c };
law 'x + 0 == x and x * 1 == x',                 @r, -> $x { $x + 0 == $x && $x * 1 == $x };
law 'x - x == 0',                                @r, -> $x { $x - $x == 0 };
law 'x * (1 / x) == 1',                          @s.grep(* != 0).list, -> $x { $x * (1 / $x) == 1 };
law 'a - b == a + -b',                           @ss, -> $a, $b { $a - $b == $a + -$b };
law 'a / b == a * (1 / b)',                      pairs-of(@s, @s.grep(* != 0)), -> $a, $b { $a / $b == $a * (1 / $b) };
law '(a / b) * b == a',                          pairs-of(@s, @s.grep(* != 0)), -> $a, $b { ($a / $b) * $b == $a };
law 'small Rat arithmetic stays Rat',            @ss, -> $a, $b { ($a + $b) ~~ Rat && ($a - $b) ~~ Rat && ($a * $b) ~~ Rat };
law 'Rat with Int stays Rat',                    pairs-of(@s, (-99 .. 99)), -> $a, $n { ($a + $n) ~~ Rat && ($a * $n) ~~ Rat };
law 'Rat with Num is a Num',                     pairs-of(@s, tame-nums), -> $a, $x { ($a + $x) ~~ Num && ($a * $x) ~~ Num };

# Order.
law 'exactly one of <, ==, > holds',             @ss, -> $a, $b { ($a < $b) + ($a == $b) + ($a > $b) == 1 };
law 'a < b exactly when the cross products say so', @ss, -> $a, $b {
    ($a < $b) == ($a.numerator * $b.denominator < $b.numerator * $a.denominator) };
law 'a <=> b is the reverse of b <=> a',         @ss, -> $a, $b { ($a <=> $b) == -($b <=> $a) };
law 'a <= b and b <= c give a <= c',             @sss, -> $a, $b, $c { !($a <= $b && $b <= $c) || $a <= $c };
law 'a < b gives a + c < b + c',                 @sss, -> $a, $b, $c { !($a < $b) || $a + $c < $b + $c };
law 'cmp agrees with <=>',                       @ss, -> $a, $b { ($a cmp $b) === ($a <=> $b) };
law 'there is a Rat between two different Rats', @ss, -> $a, $b { $a == $b || ($a min $b) < ($a + $b) / 2 < ($a max $b) };

# Conversions.
law 'x.Rat is x',                                @r, -> $x { $x.Rat === $x };
law 'x.Int is x.truncate',                       @r, -> $x { $x.Int == $x.truncate };
law 'x.floor is numerator div denominator',      @r, -> $x { $x.floor == $x.numerator div $x.denominator };
law 'x.Num is close to x',                       @r, -> $x { near $x.Num, $x };
law 'x.Num.Rat is x for small x',                @s, -> $x { $x.Num.Rat == $x };
law 'x.FatRat == x',                             @r, -> $x { $x.FatRat == $x && $x.FatRat ~~ FatRat };
law 'x.raku.EVAL is x',                          @r, -> $x { EVAL($x.raku) === $x };
law 'x.Bool is x != 0',                          @r, -> $x { $x.Bool === ($x != 0) };
law 'a decimal fraction survives Str',           pairs-of((-99999 .. 99999), (0 .. 6)), -> $n, $k {
    my $x = $n / 10 ** $k; $x.Str.Rat == $x && +$x.Str == $x };
law 'x.isNaN is False',                          @r, -> $x { $x.isNaN === False };
law '-x has the numerator negated',              @r, -> $x { (-$x).nude eqv (-$x.numerator, $x.denominator) };
law 'x.abs has the numerator made positive',     @r, -> $x { $x.abs.nude eqv ($x.numerator.abs, $x.denominator) };
law 'succ and pred add and take away 1',         @r, -> $x { $x.succ == $x + 1 && $x.pred == $x - 1 };

# Not laws: what is printed, and what happens when the denominator outgrows 64 bits.
table 'rat-str',  @r, -> $x { $x.Str };
table 'rat-raku', @r, -> $x { $x.raku };
table 'rat-gist', @r, -> $x { $x.gist };
table 'rat-overflow', pairs-of(@r, @r, :n(300)), -> $a, $b { $a * $b };
table 'rat-div-zero', ((1, 0), (0, 0), (-1, 0)), -> $n, $d { my $x = $n / $d; ($x.nude, $x.Num).join(' ') }, :format({ $_ });
table 'rat-norm', pairs-of((-40 .. 40), (-40 .. 40), :n(200)), -> $n, $d { Rat.new($n, $d).nude.join('/') }, :format({ $_ });

done-laws;
