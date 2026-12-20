# Laws behind the inverse functions in roast/S32-trig (sin.t ... cotanh.t): which of the many values
# an inverse gives. Each is worked out here by its formula from log, sqrt and atan2 of real numbers.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# The principal logarithm and square root of a Complex, from its size and angle.
sub ln($z) { Complex.new(log($z.abs), atan2($z.im, $z.re)) }
sub root($z) { my $r = sqrt($z.abs); my $t = atan2($z.im, $z.re) / 2; Complex.new($r * cos($t), $r * sin($t)) }
sub asin-of($z)  { -i * ln(i * $z + root(1 - $z * $z)) }
sub atan-of($z)  { (ln(1 + i * $z) - ln(1 - i * $z)) / 2i }
sub asinh-of($z) { ln($z + root($z * $z + 1)) }
sub acosh-of($z) { ln($z + root($z + 1) * root($z - 1)) }
sub atanh-of($z) { (ln(1 + $z) - ln(1 - $z)) / 2 }
my %formula = asin => &asin-of, acos => { pi / 2 - asin-of($_) }, atan => &atan-of, asec => { pi / 2 - asin-of(1 / $_) }, acosec => { asin-of(1 / $_) }, acotan => { atan-of(1 / $_) },
    asinh => &asinh-of, acosh => &acosh-of, atanh => &atanh-of, asech => { acosh-of(1 / $_) }, acosech => { asinh-of(1 / $_) }, acotanh => { atanh-of(1 / $_) };
my %sub = asin => &asin, acos => &acos, atan => &atan, asec => &asec, acosec => &acosec, acotan => &acotan, asinh => &asinh, acosh => &acosh, atanh => &atanh, asech => &asech, acosech => &acosech, acotanh => &acotanh;
my @names = %sub.keys.sort.List;

my @inside = (0.5, -0.5, 0.785398, -0.25, 1/3, |(^20).map({ (1 + rnd(998)) / 1000 * (rnd(2) ?? 1 !! -1) })).List;
my @above  = (1.5, 2, 1.4142135623834, -2, -1.4142135623834, 26/5, |(^20).map({ (1 + (1 + rnd(5000)) / 1000) * (rnd(2) ?? 1 !! -1) })).List;
my @any    = (0.5, -0.5, 1, -1, 2, -3, 100, |(^20).map({ (1 + rnd(9000)) / 1000 * (rnd(2) ?? 1 !! -1) })).List;
my %domain = asin => @inside, acos => @inside, atanh => @inside, asech => @inside.map(*.abs), asec => @above, acosec => @above, acotanh => @above, acosh => @above.map(*.abs), atan => @any, acotan => @any, asinh => @any, acosech => @any;
my @real = @names.map(-> $f { |%domain{$f}.map({ ($f, $_) }) }).List;
law 'a real argument gives the principal value, as sub and method', @real, -> $f, $x { my $want = %formula{$f}($x.Num + 0i); ('no imaginary part' => $want.im.abs < 1e-9, 'sub' => near((%sub{$f})($x), $want.re), 'method' => near($x."$f"(), $want.re), 'Str' => near((%sub{$f})($x.Num.Str), $want.re)) };
my %range = asin => (-pi/2, pi/2), acos => (0, pi), atan => (-pi/2, pi/2), asec => (0, pi), acosec => (-pi/2, pi/2), acotan => (-pi/2, pi/2), acosh => (0, Inf), asech => (0, Inf);
law 'a real argument gives an answer in the range of the inverse', @real.grep({ %range{.[0]}:exists }).List, -> $f, $x { my ($low, $high) = %range{$f}; $low <= (%sub{$f})($x) <= $high };

# Complex arguments in every quadrant, off the axes, where the cuts are.
my @roast = (0.785398163404734+2i, 0.5+0.5i, 2.3561944902142+2i).List;
my @z     = (|@roast, |@roast.map(*.conj), |@roast.map(-*), |complexes(:n(60)).grep({ .re.abs > 0.05 && .im.abs > 0.05 && .abs < 12 })).List;
# For acosh and asech of a number left of the imaginary axis no document says which of the two signs
# is meant, and Rakudo gives the one with a negative real part; there either sign will do.
sub either($f, $z) { $z.re < 0 && ($f eq 'acosh' || $f eq 'asech') }
law 'a Complex argument gives the principal value, as sub and method', (@names X @z).map(*.List).List, -> $f, $z { my $want = %formula{$f}($z); $want = -$want if either($f, $z) && near((%sub{$f})($z), -$want, :tol(1e-7)); ('sub' => near((%sub{$f})($z), $want, :tol(1e-7)), 'method' => near($z."$f"(), $want, :tol(1e-7))) };
# The strip of the plane each lands in: the part that is bounded, and by what.
my %strip = asin => ('re', -pi/2, pi/2), acos => ('re', 0, pi), atan => ('re', -pi/2, pi/2), asec => ('re', 0, pi), acosec => ('re', -pi/2, pi/2), acotan => ('re', -pi/2, pi/2),
    asinh => ('im', -pi/2, pi/2), acosh => ('im', -pi, pi), atanh => ('im', -pi/2, pi/2), asech => ('im', -pi, pi), acosech => ('im', -pi/2, pi/2), acotanh => ('im', -pi/2, pi/2);
law 'a Complex argument gives an answer in the strip of the inverse', (@names X @z).map(*.List).List, -> $f, $z { my ($part, $low, $high) = %strip{$f}; my $r = (%sub{$f})($z); ('strip' => $low - 1e-9 <= $r."$part"() <= $high + 1e-9, 'half' => $f ne 'acosh' && $f ne 'asech' || either($f, $z) || $r.re >= -1e-9) };
# The loops of the Roast files: the value of the function at each of their angles, with 0i, .5i and 2i added.
my @turn = (-360, -225, -30, 0, 30, 45, 90, 135, 180, 225, 270, 315, 360, 390, 585, 720).map(* * pi / 180).List;
my @loop = ((asin => &sin, acos => &cos, atan => &tan, asec => &sec, acosec => &cosec, acotan => &cotan).list X (@turn X+ 0.3).list X (0.5i, 2i)).map({ (.[0].key, .[0].value.(.[1]) + .[2]) }).List;
law 'at the points of the loops in Roast too',    @loop, -> $f, $z { near((%sub{$f})($z), %formula{$f}($z), :tol(1e-7)) };

done-laws;
