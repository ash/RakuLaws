# Laws behind roast/S32-num/rat.t and fatrat.t: the rationals with a zero denominator, which are
# NaN (0/0), Inf (n/0) and -Inf (-n/0), and what can and cannot be done with them.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Each with the sign of its numerator, and made in every way there is to make one.
my @literal = (<0/0>, <2/0>, <5/0>, <42/0>, <70/0>, <-2/0>, <-4/0>, <-7/0>).map({ ($_, .numerator.sign) });
my @made    = (0, 1, 2, 3, 40, 1141234123, -1, -3, -7, -42).map(-> $n { |((Rat.new($n, 0), $n.sign), (FatRat.new($n, 0), $n.sign), ($n / 0, $n.sign)) });
my @cast    = ((NaN, 0), (Inf, 1), (-Inf, -1)).map(-> ($x, $s) { |(($x.Rat, $s), ($x.FatRat, $s)) });
my @zero    = (|@literal, |@made, |@cast).map(*.List).List;
# Each with a kind: the sign of a zero-denominator one, or 'n/d' of an ordinary one.
my @plain   = (<42/1>, <0/2>, <4/5>, <-4/5>, <1/3>, 0.0).map({ |(($_, .nude.join('/')), (.FatRat, .nude.join('/'))) }).List;
my @both    = (|@zero, |@plain).List;
my @square  = (@both X @both).map(-> ($p, $q) { ($p[0], $p[1], $q[0], $q[1]) }).List;
sub ordinary($kind) { $kind ~~ Str }

law 'the numerator is reduced to its sign',       @zero, -> $x, $sign { alike($x.nude.List, ($sign, 0)) };
law 'as a Num it is NaN, Inf or -Inf',            @zero, -> $x, $sign { same($x.Num, $sign == 0 ?? NaN !! $sign * Inf) };
law 'NaN, Inf and -Inf go to Rat and FatRat and back', triples-of((NaN, Inf, -Inf, <0/0>.Num, <42/0>.Num, <-2/0>.Num).list, (Rat, FatRat).list, (1,), :n(60)), -> $x, $T, $ {
    my $r = $x."{$T.^name}"(); my $sign = $x != $x ?? 0 !! $x > 0 ?? 1 !! -1;
    ('back' => same($r.Num, $x), 'nude' => alike($r.nude.List, ($sign, 0)), 'type' => $r.WHAT === $T && $r ~~ $T, 'isNaN' => $r.isNaN === ($sign == 0), '==' => ($r == $x) === ($sign != 0)) };
law 'isNaN is true for 0/0 and nothing else',     @both, -> $x, $kind { $x.isNaN === (!ordinary($kind) && $kind == 0) };

# The three ways to compare two of them, over every pair.
law '== : 0/0 equals nothing, n/0 equals what has its sign', @square, -> $a, $ka, $b, $kb {
    my $want = ordinary($ka) || ordinary($kb) ?? $ka eq $kb !! $ka == $kb != 0;
    ('==' => ($a == $b) === $want, '!=' => ($a != $b) === !$want) };
law '=== : the same type and the same sign',      (|@square, (1/2, '1/2', 1/3, '1/3'), (1/2, '1/2', 1/2, '1/2')).List, -> $a, $ka, $b, $kb { my $same = $a.WHAT === $b.WHAT && $ka eq $kb; ($a === $b) == $same && ($a !=== $b) != $same };
law 'eqv : the same type and the same sign',      @square, -> $a, $ka, $b, $kb { ($a eqv $b) === ($a.WHAT === $b.WHAT && $ka eq $kb) };

# What works and what is refused.
law 'raku reads back as the same',                @zero, -> $x, $sign { alike(EVAL($x.raku), $x.WHAT.new($sign, 0)) };
law 'times zero gives 0/0 of the same type',      @zero, -> $x, $ { my $p = $x * 0; alike($p, $x.WHAT.new(0, 0)) };
law 'it cannot be written as a Str',              @zero, -> $x, $ { throws-a({ $x.Str }, X::Numeric::DivideByZero) && throws-a({ ~$x }, X::Numeric::DivideByZero) };
sub int-of(Int() \x) { x }
law 'it has no Int: the method, the coercer and a parameter fail', @zero, -> $x, $ {
    ('method' => throws-a({ $x.Int }, X::Numeric::DivideByZero), 'Int()' => throws-a({ Int($x) }, X::Numeric::DivideByZero), 'parameter' => throws-a({ int-of($x) }, X::Numeric::DivideByZero)) };
law 'it has no floor, ceiling or round',          @zero, -> $x, $ {
    ('floor' => throws-a({ $x.floor }, X::Numeric::DivideByZero), 'ceiling' => throws-a({ $x.ceiling }, X::Numeric::DivideByZero), 'round' => throws-a({ $x.round }, X::Numeric::DivideByZero)) };

# Truth, with the other classes of rationals too.
class Custom does Rational[Int, Int] { }
my @makers = ('Rat' => -> $n, $d { Rat.new($n, $d) }, 'FatRat' => -> $n, $d { FatRat.new($n, $d) }, 'a class of one\'s own' => -> $n, $d { Custom.new($n, $d) }, 'RatStr' => -> $n, $d { RatStr.new(Rat.new($n, $d), "$n/$d") }).List;
law 'a rational is true exactly when its numerator is not zero', (@makers X (-42, 0, 42) X (-42, -1, 0, 1, 42)).map(*.List).List, -> $make, $n, $d {
    my $x = $make.value.($n, $d); ('so' => $x.so === ($n != 0), 'Bool' => $x.Bool === ($n != 0), '!' => !$x === ($n == 0)) };
law 'the types themselves are false',             (Rat, FatRat, RatStr, Custom).list, -> $T { $T.so === False && $T.Bool === False };

# A class of rationals whose numerator is a class of one's own.
class Foo is Int { }
class Bar does Rational[Foo, Foo] { }
law 'numerator and denominator are reduced and keep their class', (|((10, 20), (2, 4), (42, 0)), |pairs-of((-42 .. 42).list, (0 .. 12).list)).List, -> $n, $d { my $x = Bar.new(Foo.new($n), Foo.new($d)); my $g = ($n gcd $d) || 1;
    ('numerator' => alike($x.numerator, Foo.new($n div $g)), 'denominator' => alike($x.denominator, Foo.new($d div $g))) };

done-laws;
