# Laws behind roast/S32-num/complex.t, complex-logarithms.t, polar.t, unpolar.t and roots.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# With the numbers of the Roast files: of complex.t, complex-logarithms.t, log.t and polar.t.
my @polar = (1+0i, 1+1i, 0+1i, -1+1i, -1+0i, -1-1i, 0-1i, 1-1i, 4+0i, 2+5i, 0+9i, -3+2i, -9+0i, -4-7i, 0-6i, 7-6i, 9.375+0i, 4.302+8.304i, 0+2.631i, -4.175+6.180i, -8.087+0i, -9.191-4.810i, 0-0.763i, 9.927-5.192i).List;
my @z  = (|complexes, |@polar, 2+3i, 5-4i, 1+2i, 1.2+1i, 42.5+72.7i, 1.5-72.7i, -2-3i, -10+0i, -exp(1) + 0i, (1+1i) / sqrt(2)).List;
my @nz = @z.grep(*.abs > 1e-3).list;
my @zz = pairs-of(@z, @z);

law 'z == Complex.new(z.re, z.im)',        @z, -> $z { $z == Complex.new($z.re, $z.im) };
law 'z.reals is (z.re, z.im)',             @z, -> $z { $z.reals eqv ($z.re, $z.im) };
law 're and im are Nums',                  @z, -> $z { $z.re ~~ Num && $z.im ~~ Num };
law 'z == z.re + z.im * i',                @z, -> $z { $z == $z.re + $z.im * i };
law 'i * i == -1',                         [1], -> $ { i * i == -1 };
law 'conj flips the imaginary part',       @z, -> $z { $z.conj == Complex.new($z.re, -$z.im) };
law 'conj twice is the identity',          @z, -> $z { $z.conj.conj == $z };
law 'z * conj(z) is abs(z)**2',            @z, -> $z { near $z * $z.conj, $z.abs ** 2 };
law '-z negates both parts',               @z, -> $z { -$z == Complex.new(-$z.re, -$z.im) };
law 'z - z == 0',                          @z, -> $z { $z - $z == 0 };
law 'z + 0 == z and z * 1 == z',           @z, -> $z { $z + 0 == $z && $z * 1 == $z };
law 'a + b == b + a',                      @zz, -> $a, $b { $a + $b == $b + $a };
law 'a * b == b * a',                      @zz, -> $a, $b { $a * $b == $b * $a };
law '(a+b)+c is a+(b+c)',                  triples-of(@z, @z, @z), -> $a, $b, $c { near ($a + $b) + $c, $a + ($b + $c) };
law 'a*(b+c) is a*b + a*c',                triples-of(@z, @z, @z), -> $a, $b, $c { near $a * ($b + $c), $a * $b + $a * $c, :tol(1e-7) };
law 'z / z is 1',                          @nz, -> $z { near $z / $z, 1 };
law '(a*b) / b is a',                      pairs-of(@z, @nz), -> $a, $b { near ($a * $b) / $b, $a, :tol(1e-7) };
law 'abs(a*b) is abs(a) * abs(b)',         @zz, -> $a, $b { near ($a * $b).abs, $a.abs * $b.abs };
law 'abs(a+b) <= abs(a) + abs(b)',         @zz, -> $a, $b { ($a + $b).abs <= ($a.abs + $b.abs) * (1 + 1e-12) };
law 'conj(a*b) is conj(a) * conj(b)',      @zz, -> $a, $b { near ($a * $b).conj, $a.conj * $b.conj };
law 'z ** 2 is z * z',                     @z, -> $z { near $z ** 2, $z * $z, :tol(1e-7) };
law 'z ** -1 is 1 / z',                    @nz, -> $z { near $z ** -1, 1 / $z, :tol(1e-7) };
law 'a real plus 0i equals the real',      (flat ints(:n(40)).grep(*.abs < 2 ** 50), small-rats, tame-nums), -> $x { $x + 0i == $x };
law 'z.Complex is z',                      @z, -> $z { $z.Complex === $z };

# Logarithms.
law 'exp(log(z)) is z',                    @nz, -> $z { near exp(log($z)), $z, :tol(1e-7) };
law 'log(z) is log(abs(z)) + i * angle',   @nz, -> $z { my $want = Complex.new(log($z.abs), atan2($z.im, $z.re)); near(log($z), $want) && near($z.log, $want) };
law 'log(z, b) is log(z) / log(b)',        pairs-of(@nz, (2, 10, 0.5)), -> $z, $b { near log($z, $b), log($z) / log($b), :tol(1e-7) };
law 'log10(z) is log(z) / log(10)',        @nz, -> $z { near(log10($z), log($z) / log(10), :tol(1e-9)) && near($z.log10, log($z) / log(10), :tol(1e-9)) && log10($z) ~~ Complex };

# Polar form.
law 'polar gives (abs, angle)',            @nz, -> $z { my ($r, $t) = $z.polar; near($r, $z.abs) && near($t, atan2($z.im, $z.re)) };
law 'the angle is in (-pi, pi]',           @nz, -> $z { -pi < $z.polar[1] <= pi };
law 'unpolar undoes polar',                @nz, -> $z { near unpolar(|$z.polar), $z, :tol(1e-7) };
law 'r.unpolar(t) is unpolar(r, t)',       pairs-of(tame-nums, tame-nums), -> $r, $t { near $r.unpolar($t), unpolar($r, $t) };
law 'r.unpolar(t) has absolute value r',   pairs-of(tame-nums, tame-nums), -> $r, $t { near $r.unpolar($t).abs, $r };
law 'cis(t) is 1.unpolar(t)',              (|tame-nums, |(1 .. 20)).List, -> $t { near cis($t), 1.unpolar($t) };
law 'cis(t) is cos(t) + i * sin(t)',       (|tame-nums, 0, |(1/2, 1, 3/2).map(* * 312689/99532), |(1 .. 20)).List, -> $t { near cis($t), cos($t) + i * sin($t) };
law 'cis(a+b) is cis(a) * cis(b)',         pairs-of(tame-nums.grep(* < 100), tame-nums.grep(* < 100)), -> $a, $b { near cis($a + $b), cis($a) * cis($b), :tol(1e-7) };
law 't.cis is cis(t) for Int, Rat and Num', (1 .. 20).list, -> $t { near($t.cis, cis($t)) && near($t.Rat.cis, cis($t)) && near($t.Num.cis, cis($t)) };

# Roots.
my @zn = pairs-of(@nz, (1 .. 8));
law 'roots(z, n) has n elements',          @zn, -> $z, $n { roots($z, $n).elems == $n };
law 'each root to the power n is z',       @zn, -> $z, $n { so roots($z, $n).map({ near $_ ** $n, $z, :tol(1e-6) }).all };
law 'the roots all have the same size',    @zn, -> $z, $n { so roots($z, $n).map({ near .abs, $z.abs ** (1 / $n), :tol(1e-7) }).all };
law 'the roots are all different',         @zn, -> $z, $n {
    my @r = roots($z, $n); !(@r X @r).first(-> ($a, $b) { $a !=== $b && ($a - $b).abs < 1e-9 * $z.abs ** (1 / $n) }).defined };
law 'z.roots(n) is roots(z, n)',           @zn, -> $z, $n { $z.roots($n) eqv roots($z, $n) };
law 'the roots of a real are found too',   pairs-of((-50 .. 50).grep(* != 0), (1 .. 6)), -> $x, $n {
    so roots($x, $n).map({ near $_ ** $n, $x, :tol(1e-6) }).all };

table 'complex-abs',   @z, -> $z { $z.abs }, :format(&rounded);
table 'complex-polar', @z, -> $z { $z.polar.map(&rounded).join(' ') }, :format({ $_ });
table 'complex-sqrt',  @z, -> $z { sqrt($z) }, :format(&rounded);
table 'complex-log',   @z, -> $z { log($z) },  :format(&rounded);
table 'complex-pow',   pairs-of(@z, (flat @z, 0, 2, -1, 0.5)), -> $a, $b { $a ** $b }, :format(&rounded);
table 'complex-div',   pairs-of(@z, (flat @z, 0, 0e0)), -> $a, $b { $a / $b }, :format(&rounded);
table 'complex-rounders', @z, -> $z { ($z.floor, $z.ceiling, $z.round, $z.truncate).map(&rounded).join(' ') }, :format({ $_ });
table 'roots-special', ((0, 1), (0, 0), (1, 0), (-1, 2), (8, 3), (Inf, 2), (NaN, 2), (1, -1), (16, 4)),
    -> $x, $n { roots($x, $n).map(&rounded).join(' ') }, :format({ $_ });

law 'r.unpolar(t) is r cos(t) + i r sin(t), for an Int, Rat, Num or FatRat r, as method and sub', ((1 .. 10).list X (|(0, 1/4, 1/2, 3/4, 1).map(* * 312689/99532), pi/4, pi/2, |(1 .. 10).map(* * pi / 5))).map(*.List).List, -> $r, $t { my $want = Complex.new($r * cos($t), $r * sin($t)); my $size = (1e0 * $r * $r).sqrt;
    (|($r, $r.Rat, $r.Num, $r.FatRat).map({ .^name => near(.unpolar($t), $want) && near(unpolar($_, $t), $want) && near(.unpolar($t).abs, $size) })) };

done-laws;
