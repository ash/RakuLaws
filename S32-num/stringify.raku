# Laws behind roast/S32-num/stringify.t and stress.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @nums = finite-nums(:n(400));

# A Num survives being written and read back, bit for bit.
law 'x.raku.Num is x',                      @nums, -> $x { $x.raku.Num === $x };
law 'x.raku.EVAL is x',                     @nums, -> $x { EVAL($x.raku) === $x };
law 'x.Str.Num is x',                       @nums, -> $x { $x.Str.Num === $x };
law 'reading back four times changes nothing', @nums, -> $x { $x.raku.Num.raku.Num.raku.Num.raku.Num === $x };
law 'Num.raku always has an exponent',      @nums, -> $x { $x.raku.contains('e') };
law 'Num.Str is Num.gist',                  @nums, -> $x { $x.Str eq $x.gist };
law 'a Num prints with at most 17 significant digits', @nums, -> $x {
    $x.Str.subst(/e.*/, '').comb(/\d/).join.subst(/^0+/, '').chars <= 17 };
law 'Inf, -Inf and NaN print as themselves', [Inf, -Inf, NaN], -> $x { same $x.Str.Num, $x };

# A generated literal means the same thing however it is read.
my @literals = (^200).map({
    my @d = (^20).map({ rnd(10) });
    @d.splice(rnd(20), 0, '.');
    @d.join ~ 'e' ~ (rnd(633) - 324)
}).list;
law 'a parsed literal equals Str.Num',      @literals, -> $s { EVAL($s) == $s.Num };
law 'a parsed literal equals val()',        @literals, -> $s { EVAL($s) == val($s) };
law 'Str.Num is +Str',                      @literals, -> $s { same $s.Num, +$s };

# The other numeric types.
law 'Int: n.Str.Int is n',                  ints, -> $n { $n.Str.Int === $n };
law 'Int: Str, gist and raku are the same', ints, -> $n { $n.Str eq $n.gist && $n.Str eq $n.raku };
law 'Rat: x.raku.EVAL is x',                rats, -> $x { EVAL($x.raku) === $x };
law 'Rat: Str is gist',                     rats, -> $x { $x.Str eq $x.gist };
law 'Rat: x.Str read back is within rounding of x', rats, -> $x { near $x.Str.Num, $x.Num, :tol(1e-5) };
law 'Complex: z.raku.EVAL is z',            (|complexes, 1+3i, 1+0i, 3i, 0+3i, 1+Inf\i, <1180591620717411303424.0e0+1180591620717409992704e0i>).List, -> $z { EVAL($z.raku) == $z };
law 'Complex: Str is gist',                 complexes, -> $z { $z.Str eq $z.gist };
law 'Complex: Str is the two parts and an i', complexes, -> $z {
    $z.Str eq $z.re.Str ~ ($z.im < 0 || is-neg-zero($z.im) ?? '' !! '+') ~ $z.im.Str ~ 'i' };
law 'Complex: z.Str.Complex is z',          complexes, -> $z { $z.Str.Complex == $z };

table 'num-str',     @nums, -> $x { $x.Str };
table 'num-raku',    @nums, -> $x { $x.raku };
table 'num-from-str', @literals, -> $s { $s.Num };
table 'complex-str', (flat complexes, Complex.new(Inf, 3), Complex.new(0, Inf), Complex.new(-Inf, 3), Complex.new(0, -Inf),
    Complex.new(NaN, 3), Complex.new(0, NaN), Complex.new(-0e0, -0e0), Complex.new(1e100, 1e-100)), -> $z { $z.Str };
table 'complex-raku', complexes, -> $z { $z.raku };
table 'num-fmt', pairs-of(@nums.grep(*.abs < 1e20), ('%d', '%.3f', '%e', '%g', '%10.2f', '%-8.1e', '%+.0f', '%x', '%s'), :n(300)),
    -> $x, $f { $x.fmt($f) };
table 'int-fmt', pairs-of(ints, ('%d', '%5d', '%-5d|', '%05d', '%+d', '%x', '%X', '%o', '%b', '%e', '%.2f', '%s', '%c'), :n(300)),
    -> $n, $f { $n.fmt($f) };
table 'rat-fmt', pairs-of(rats, ('%d', '%.3f', '%e', '%g', '%s', '%.0f', '%.20f'), :n(300)), -> $x, $f { $x.fmt($f) };

done-laws;
