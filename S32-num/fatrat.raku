# Laws behind roast/S32-num/fatrat.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# FatRats with numerators and denominators of any size: the laws stay exact.
my @f = pairs-of(ints, positives, :n(200)).map(-> ($n, $d) { FatRat.new($n, $d) }).list;
@f = (|@f, |((1, 3), (16, 5), (1, 2), (1, 4), (2, 3), (-15, 8), (1, 1)).map(-> ($n, $d) { FatRat.new($n, $d) })).list;
my @ff  = pairs-of(@f, @f);
my @fff = triples-of(@f, @f, @f, :n(200));
my @nz  = @f.grep(* != 0).list;

law 'numerator / denominator == x',         @f, -> $x { FatRat.new($x.numerator, $x.denominator) == $x };
law 'a FatRat is in lowest terms',          @f, -> $x { $x.numerator gcd $x.denominator == 1 && $x.denominator > 0 };
law 'FatRat.new(n, d) == FatRat.new(-n, -d)', pairs-of(ints, positives), -> $n, $d { FatRat.new($n, $d) == FatRat.new(-$n, -$d) };
law 'FatRat.new(k*n, k*d) == FatRat.new(n, d)', triples-of(ints, positives, positives), -> $n, $d, $k {
    FatRat.new($k * $n, $k * $d) == FatRat.new($n, $d) };

law 'a + b == b + a',                       @ff,  -> $a, $b { $a + $b == $b + $a };
law 'a * b == b * a',                       @ff,  -> $a, $b { $a * $b == $b * $a };
law '(a + b) + c == a + (b + c)',           @fff, -> $a, $b, $c { ($a + $b) + $c == $a + ($b + $c) };
law '(a * b) * c == a * (b * c)',           @fff, -> $a, $b, $c { ($a * $b) * $c == $a * ($b * $c) };
law 'a * (b + c) == a*b + a*c',             @fff, -> $a, $b, $c { $a * ($b + $c) == $a * $b + $a * $c };
law 'x - x == 0',                           @f,   -> $x { $x - $x == 0 };
law 'x * (1 / x) == 1',                     @nz,  -> $x { $x * (1 / $x) == 1 };
law '(a / b) * b == a',                     pairs-of(@f, @nz), -> $a, $b { ($a / $b) * $b == $a };
law 'x ** 2 == x * x',                      @f,   -> $x { $x ** 2 == $x * $x };
law 'x ** -1 == 1 / x',                     @nz,  -> $x { $x ** -1 == 1 / $x };

law 'FatRat arithmetic stays FatRat',       @ff,  -> $a, $b {
    ($a + $b) ~~ FatRat && ($a - $b) ~~ FatRat && ($a * $b) ~~ FatRat };
law 'FatRat with Int or Rat stays FatRat',  triples-of(@f, ints, small-rats), -> $a, $n, $r {
    ($a + $n) ~~ FatRat && ($a * $n) ~~ FatRat && ($a + $r) ~~ FatRat && ($r * $a) ~~ FatRat };
law 'FatRat with Num is a Num',             pairs-of(@f, tame-nums), -> $a, $x { ($a + $x) ~~ Num };
law 'FatRat ** Int is a FatRat',            pairs-of(@nz, (-4 .. 4)), -> $x, $n { ($x ** $n) ~~ FatRat };

law 'exactly one of <, ==, > holds',        @ff, -> $a, $b { ($a < $b) + ($a == $b) + ($a > $b) == 1 };
law 'a < b exactly when the cross products say so', @ff, -> $a, $b {
    ($a < $b) == ($a.numerator * $b.denominator < $b.numerator * $a.denominator) };

law 'floor(x) <= x < floor(x) + 1',         @f, -> $x { $x.floor <= $x < $x.floor + 1 };
law 'x.floor is numerator div denominator', @f, -> $x { $x.floor == $x.numerator div $x.denominator };
law 'round(x) == floor(x + 1/2)',           @f, -> $x { $x.round == ($x + 1/2).floor };
law 'x.FatRat is x',                        @f, -> $x { $x.FatRat === $x };
law 'x.raku.EVAL is x',                     (|@f, FatRat.new(1, 3), FatRat.new(16, 5), FatRat.new(-1, 7)).List, -> $x { EVAL($x.raku) eqv $x };
law 'x.abs and -x keep the type',           @f, -> $x { $x.abs ~~ FatRat && (-$x) ~~ FatRat && $x.abs == ($x < 0 ?? -$x !! $x) };
law 'Int.FatRat and Rat.FatRat are exact',  (|pairs-of(ints, small-rats), (1, 1/4), (4, 1/2), (1, 1/3)).List, -> $n, $r { $n.FatRat == $n && $r.FatRat == $r && alike($n.FatRat.nude.List, ($n, 1)) && alike($r.FatRat.nude.List, $r.nude.List) && $n.FatRat.WHAT === $r.FatRat.WHAT === FatRat };

table 'fatrat-str',  @f.head(120).list, -> $x { $x.Str };
table 'fatrat-raku', @f.head(120).list, -> $x { $x.raku };
table 'fatrat-num',  @f, -> $x { $x.Num };
table 'fatrat-int',  @f, -> $x { $x.Int };

done-laws;
