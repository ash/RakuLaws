# Laws at the very points of roast/S32-trig (sin.t ... cotanh.t and simple.t): the sixteen angles of
# their loops, with 0i, 1i and 2i added, and the arguments of their single tests, in each of the kinds
# a test gives them. What is right comes from the power series of exp, worked out here.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# exp by its series: of a number made small, then squared back to size.
sub by-series($z) { my $s = ($z / 1024).Complex; my $term = 1 + 0i; my $sum = 1 + 0i; for 1 .. 12 -> $n { $term = $term * $s / $n; $sum += $term }; $sum = $sum * $sum for ^10; $sum }
sub circular($z)   { my $e = by-series($z * i); (($e - 1 / $e) / 2i, ($e + 1 / $e) / 2) }
sub hyperbolic($z) { my $e = by-series($z); (($e - 1 / $e) / 2, ($e + 1 / $e) / 2) }
# Each function as a quotient of the two parts; nothing where it has none.
my @parts = (sin => -> $s, $c { $s }, cos => -> $s, $c { $c }, tan => -> $s, $c { $s / $c }, sec => -> $s, $c { 1 / $c }, cosec => -> $s, $c { 1 / $s }, cotan => -> $s, $c { $c / $s }).List;
my @over  = ('', '', 'c', 'c', 's', 's').List;              # which part stands below the line
my @subs  = (&sin, &cos, &tan, &sec, &cosec, &cotan, &sinh, &cosh, &tanh, &sech, &cosech, &cotanh).List;
my @undo  = (&asin, &acos, &atan, &asec, &acosec, &acotan, &asinh, &acosh, &atanh, &asech, &acosech, &acotanh).List;
my @names = (|@parts.map(*.key), |@parts.map(*.key ~ 'h')).List;
sub value($i, $z) { my ($s, $c) = $i < 6 ?? circular($z) !! hyperbolic($z); my $below = @over[$i % 6]; return Nil if $below eq 's' && $s.abs < 1e-5 || $below eq 'c' && $c.abs < 1e-5; @parts[$i % 6].value.($s, $c) }

my @near   = (-360, -225, -30, 0, 30, 45, 90, 135, 180, 225, 270, 315, 360, 390).map(* * pi / 180).List;
my @turns  = (-360, -225, -30, 0, 30, 45, 90, 135, 180, 225, 270, 315, 360, 390, 585, 720).map(* * pi / 180).List;
my @single = (-7.8539816, -6.8067841, -6.283185, -5.4977871, -3.9269908, -2.0943951, -1.0471976, -0.7853982, -0.5235988, 0.0, 0.5235988, 0.7853982, 1.0471976, 1.5707963, 2.3561945, 3.141593, 3.9269908, 4.7123890, 5.2359878, 5.4977871, 6.283185, 6.8067841, 8.6393798, 3.1415927, 6.2831853, 4.8758, 0.60612).List;
class NotComplex is Cool { has $.value; method Numeric { $!value } }
class DifferentReal is Real { has $.value; method Bridge { $!value.Num } }
sub close($got, $want) { ($got - $want).abs <= 1e-9 * (1 + $want.abs) }

law 'at the angles of the loops, a real argument',  (^12 X @turns).map(*.List).List, -> $i, $x { my $want = value($i, $x); !$want.defined || do { $want = $want.re; my &f = @subs[$i]; my $m = @names[$i]; ('sub' => f($x) ~~ Num && close(f($x), $want), 'method' => $x."$m"() ~~ Num && close($x."$m"(), $want)) } };
law 'at the angles of the loops with 0i, 1i and 2i added', (^12 X @turns X (0i, 1i, 2i)).map(*.List).List, -> $i, $x, $y { my $z = $x + $y; my $want = value($i, $z); !$want.defined || do { my &f = @subs[$i]; my $m = @names[$i]; ('sub' => f($z) ~~ Complex && close(f($z), $want), 'method' => $z."$m"() ~~ Complex && close($z."$m"(), $want)) } };
law 'at the arguments of the single tests, in every kind they come in', (^12 X @single).map(*.List).List, -> $i, $x { my $want = value($i, $x.Num); !$want.defined || do { $want = $want.re; my &f = @subs[$i]; my $m = @names[$i]; my sub good($v) { close(f($v), $want) && close($v."$m"(), $want) };
    ('Num' => good($x.Num), 'Rat' => good($x.Rat(1e-9)), 'FatRat' => good($x.FatRat), 'Str' => good($x.Str), 'Real class' => good(DifferentReal.new(value => $x)), 'Cool class' => good(NotComplex.new(value => $x))) } };
law 'the same arguments with 2i added, as a Complex and in a Cool class that is one', (^12 X (|@single.map(*.Num), 0e0, 0.523598775603156e0, 0.785398163404734e0)).map(*.List).List, -> $i, $x { my $z = $x + 2i; my $want = value($i, $z); !$want.defined || do { my &f = @subs[$i]; my $m = @names[$i]; my $c = NotComplex.new(value => $z); ('sub' => close(f($z), $want), 'method' => close($z."$m"(), $want), 'Cool class, sub' => close(f($c), $want), 'Cool class, method' => close($c."$m"(), $want)) } };

# The inverses: each test puts the value of the function at an angle into the inverse, and asks for the value back.
law 'the inverse of the value at each angle undoes the function', (^12 X @near).map(*.List).List, -> $i, $x { my $v = value($i, $x); $v = $v.re with $v; !$v.defined || $i == 5 && $v == 0 || do { $v = $v.sign if $i < 2 && $v.abs > 1 || $i == 3 | 4 && $v.abs < 1; $v max= 1e0 if $i == 7; $v min= 1e0 if $i == 9; my &g = @undo[$i]; my $m = 'a' ~ @names[$i]; my sub good($t) { my $r = $t; $r ~~ Num && close(value($i, $r), $v) };
    ('sub' => good(g($v)), 'method' => good($v."$m"())) } };
law 'and of that value with 0i, .5i or 2i added',  (^12 X @near X (0i, 0.5i, 2i)).map(*.List).List, -> $i, $x, $y { my $v = value($i, $x); !$v.defined || ($v + $y).abs < 1e-9 || do { my $z = $v.re + $y; my &g = @undo[$i]; my $m = 'a' ~ @names[$i]; my sub good($r) { my $back = value($i, $r); $r ~~ Complex && $back.defined && ($back - $z).abs <= 1e-6 * (1 + $z.abs) };
    ('sub' => good(g($z)), 'method' => good($z."$m"())) } };
# The single tests of the inverses: the first angle whose value is the argument, in every kind.
my @back = (^12 X (0.5235988, 0.7853982)).map(*.List).List;
law 'the inverse of the value at 30 and 45 degrees is that angle, in every kind', @back, -> $i, $x { my $v = value($i, $x).re; my $r = $v.Rat(1e-15); my &g = @undo[$i]; my $m = 'a' ~ @names[$i]; my sub good($t) { (g($t) - $x).abs < 1e-7 && ($t."$m"() - $x).abs < 1e-7 };
    ('Num' => good($v), 'Rat' => good($v.Rat(1e-9)), 'FatRat' => good($r.FatRat), 'Str' => good($v.Str), 'Real class' => good(DifferentReal.new(value => $v)), 'Cool class' => good(NotComplex.new(value => $v))) };

done-laws;
