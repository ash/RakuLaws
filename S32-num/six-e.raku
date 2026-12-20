# Laws behind the tests of roast/S32-num/log.t, sqrt.t and sign.t that ask for the answers of language version 6.e:
# the logarithm and the square root of a negative number are Complex, and a Complex has a sign.
use v6.e.PREVIEW;
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Sizes: Roast's own (1, Inf), whole numbers, powers, fractions and Nums of every size.
my @size = flat 1, 2, 4, 8, 10, 100, 2.25, 0.1, 1/3, 1e0, 1e-5, 1e300, positives(:n(60)), rats(:n(80)).map(*.abs).grep(* > 0), finite-nums(:n(60)).map(*.abs).grep(* > 0);
my @with-inf = |@size, Inf;
my @base = 2, 3, 10, 0.5, 2.5e0, e;

# log |x| on the real axis, and pi (over the log of the base) on the imaginary one
sub turned($z, $re, $im) { ('a Complex' => $z ~~ Complex, 're' => $re == Inf ?? $z.re === Inf !! near($z.re, $re), 'im' => near($z.im, $im)) }
law 'log of -x is log x + πi, as a sub and as a method',     @with-inf, -> $x {
    (|turned(log(-$x), log($x), pi), 'method' => (-$x).log === log(-$x)) };
law 'log10 of -x is log10 x + πi / log 10',                  @with-inf, -> $x {
    (|turned(log10(-$x), log10($x), pi / log(10)), 'method' => (-$x).log10 === log10(-$x)) };
law 'log2 of -x is log2 x + πi / log 2',                     @with-inf, -> $x {
    (|turned(log2(-$x), log2($x), pi / log(2)), 'method' => (-$x).log2 === log2(-$x)) };
law 'log of -x to a base is (log x + πi) / log base',        (@size X @base).list, -> ($x, $b) { turned(log(-$x, $b), log($x, $b), pi / log($b)) };
law 'e to the log of -x is -x',                              @size.grep(1e-9 < * < 1e9).list, -> $x { my $z = exp(log(-$x)); near($z.re / $x, -1) && $z.im.abs < 1e-6 * $x };
# A table: the written form of the two infinite ones.
law 'log(-Inf) and log10(-Inf) as they are written',         [1], -> $ {
    ('log' => same-str(~log(-Inf), 'Inf+3.141592653589793i'), 'log10' => same-str(~log10(-Inf), 'Inf+1.3643763538418412i')) };

law 'sqrt of -x is i times sqrt x, as a sub and as a method', @with-inf, -> $x { my $z = sqrt(-$x);
    ('a Complex' => $z ~~ Complex, 're' => $z.re == 0, 'im' => $z.im === sqrt($x).Num, 'method' => (-$x).sqrt === $z) };
law 'sqrt of a negative square is the root times i',          (1 .. 60).list, -> $n { sqrt(-($n * $n)) == $n * i && sqrt(-1) === i };
law 'the root of -x squared is -x',                           @size, -> $x { my $z = sqrt(-$x) ** 2; near($z.re / $x, -1) && $z.im.abs <= 1e-9 * $x };
law 'from zero on, log and sqrt stay real',                   @size, -> $x {
    ('sqrt' => sqrt($x) ~~ Num, 'log' => log($x) ~~ Num, 'zero' => sqrt(0) == 0 && sqrt(-0e0) ~~ Num && log(0) === -Inf, 'NaN' => is-nan(sqrt(NaN)) && is-nan(log(NaN)) && is-nan(log10(NaN))) };

my @z = |((3+4i), (-3+4i), (5-12i), 1i, -2i, (7+0i)), |complexes(:n(150)).grep({ .re.abs < 1e100 && .im.abs < 1e100 && .abs > 1e-100 });
law 'the sign of a Complex is the number over its size',      @z, -> $z { my $s = sign($z);
    ('a Complex' => $s ~~ Complex, 'value' => near($s.re, $z.re / $z.abs) && near($s.im, $z.im / $z.abs), 'size' => near($s.abs, 1), 'method' => $z.sign === $s) };
law 'the sign of 3+4i is 0.6+0.8i and that of 0i is 0i',      [1], -> $ { sign(3+4i) === 0.6+0.8i && sign(0i) === 0+0i };

done-laws;
