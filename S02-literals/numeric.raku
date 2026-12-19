# Laws behind roast/S02-literals/numeric.t and underscores.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints = ints(:n(80));
my @nat  = naturals(:n(80));
my @rats = rats(:n(80));
my @nums = finite-nums(:n(80));

# Underscores between some of the digits of a run of digits.
sub underscored(Str $digits) {
    $digits.comb.kv.map(-> $i, $c { $i > 0 && rnd(3) == 0 ?? "_$c" !! $c }).join
}
# n / 10 ** k written as a decimal: at least one digit on each side of the point.
sub decimal(Int $n, Int $k) {
    my $s = $n.abs.Str; $s = '0' x ($k + 1 - $s.chars) ~ $s if $s.chars <= $k;
    ($n < 0 ?? '-' !! '') ~ $s.substr(0, *-$k) ~ '.' ~ $s.substr(*-$k)
}
my @decimals = pairs-of(ints(:n(80)).grep(*.abs < 10 ** 17), (1 .. 12).list, :n(250));
my @sci      = pairs-of(naturals(:n(80)).grep(* < 10 ** 17), (-300 .. 290).list, :n(250));

# ---- integers ----
law 'the digits of an Int EVAL to that Int',          @ints, -> $n { same(EVAL(~$n), $n) };
law 'an Int literal is an Int whatever its size',     @nat,  -> $n { EVAL(~$n) ~~ Int && EVAL(~$n) !~~ Rat | Num };
law 'underscores between digits do not change an Int literal', @nat, -> $n { same(EVAL(underscored ~$n), $n) };
law 'Int.raku EVALs back to the Int',                 @ints, -> $n { same($n.raku.EVAL, $n) };
law 'a string of digits numifies to the literal',     @ints, -> $n { same(+(~$n), EVAL(~$n)) };

# ---- decimals are Rats ----
law 'a decimal literal is the Rat n / 10 ** places',  @decimals, -> $n, $k { same(EVAL(decimal $n, $k), $n / 10 ** $k) };
law 'a decimal literal is a Rat, not a Num',          @decimals, -> $n, $k { EVAL(decimal $n, $k) ~~ Rat };
law 'underscores do not change a decimal literal',    @decimals, -> $n, $k {
    my ($i, $f) = decimal($n.abs, $k).split('.'); same(EVAL(underscored($i) ~ '.' ~ underscored($f)), $n.abs / 10 ** $k) };
law 'trailing zeros do not change a decimal literal', @decimals, -> $n, $k { same(EVAL(decimal($n, $k) ~ '00'), $n / 10 ** $k) };
law 'a decimal string numifies to the literal',       @decimals, -> $n, $k { same(+decimal($n, $k), EVAL(decimal $n, $k)) };
law 'Rat.raku EVALs back to the Rat',                 @rats, -> $r { same($r.raku.EVAL, $r) };
law '<n/d> is the Rat n/d',                           pairs-of(@ints.grep(*.abs < 2 ** 60), positives(:n(60)).grep(* < 2 ** 60), :n(250)), -> $n, $d {
    ('value' => same(EVAL("<$n/$d>"), $n / $d), 'no spaces' => same(EVAL("<$n/$d>"), Rat.new($n, $d))) };
law '.5 without a leading digit is the same as 0.5',  (1 .. 200).list, -> $n { same(EVAL(".$n"), EVAL("0.$n")) };

# ---- exponents are Nums ----
law 'a literal with an exponent is a Num',            @sci, -> $m, $e { EVAL("{$m}e{$e}") ~~ Num };
law 'a literal with an exponent is the Num the string numifies to', @sci, -> $m, $e { same(EVAL("{$m}e{$e}"), +"{$m}e{$e}") };
law 'e and E are the same',                           @sci, -> $m, $e { same(EVAL("{$m}E{$e}"), EVAL("{$m}e{$e}")) };
law 'an explicit + in the exponent changes nothing',  @sci.grep(-> ($m, $e) { $e >= 0 }).list, -> $m, $e { same(EVAL("{$m}e+{$e}"), EVAL("{$m}e{$e}")) };
law 'm e k with small m and k is exactly m * 10 ** k', pairs-of((0 .. 999).list, (0 .. 12).list, :n(250)), -> $m, $e {
    same(EVAL("{$m}e{$e}"), ($m * 10 ** $e).Num) };
law 'a decimal mantissa: 1.5e3 is the Num of the Rat', pairs-of((0 .. 9999).list, (0 .. 9).list, :n(250)), -> $m, $e {
    same(EVAL("{decimal $m, 2}e{$e}"), ($m * 10 ** $e / 100).Num) };
law 'underscores do not change a Num literal',        @sci, -> $m, $e {
    same(EVAL(underscored(~$m) ~ 'e' ~ ($e < 0 ?? '-' !! '') ~ underscored(~$e.abs)), EVAL("{$m}e{$e}")) };
law 'Num.raku EVALs back to the Num',                 @nums, -> $x { same($x.raku.EVAL, $x) };
law 'Num.Str numifies back to the same value',        @nums, -> $x { same((+(~$x)).Num, $x) || (is-neg-zero($x) && +(~$x) == 0) };
law 'Inf, -Inf and NaN are terms and round-trip through .raku', (Inf, -Inf, NaN), -> $x {
    ('raku' => same($x.raku.EVAL, $x), 'Num' => $x ~~ Num, 'Str' => same((+(~$x)).Num, $x)) };
law '∞ is Inf', [1], -> $ { same(∞, Inf) && same(-∞, -Inf) };

# ---- complex ----
my @parts = (^150).map({ ((rnd(2001) - 1000) / 8, (rnd(2001) - 1000) / 8) }).list;
law 'a number followed by i is imaginary',            @parts, -> $re, $im { same(EVAL("{$im.abs}i"), Complex.new(0, $im.abs)) };
law '<re+imi> is the Complex with those parts',       @parts, -> $re, $im {
    same(EVAL("<{$re}{$im < 0 ?? '-' !! '+'}{$im.abs}i>"), Complex.new($re, $im)) };
law 're + imi as an expression is the same Complex',  @parts, -> $re, $im {
    same(EVAL("$re {$im < 0 ?? '-' !! '+'} {$im.abs}i"), Complex.new($re, $im)) };
law 'Complex.raku EVALs back to the Complex',         complexes(:n(80)), -> $z { same($z.raku.EVAL, $z) };

# ---- the type of a literal follows its form ----
law 'digits: Int; with a point: Rat; with an exponent: Num; with i: Complex', (0 .. 150).list, -> $n {
    ('Int' => EVAL("$n") ~~ Int, 'Rat' => EVAL("$n.0") ~~ Rat, 'Num' => EVAL("{$n}e0") ~~ Num, 'Complex' => EVAL("{$n}i") ~~ Complex,
     'equal' => EVAL("$n") == EVAL("$n.0") == EVAL("{$n}e0")) };
law 'a method call on a literal: 5.abs is not 5.0',   (1 .. 100).list, -> $n {
    ('abs' => same(EVAL("$n.abs"), $n), 'succ' => same(EVAL("$n.succ"), $n + 1), 'Str' => EVAL("$n.Str") eq ~$n) };

# ---- what is not a number (underscores.t) ----
my @bad = pairs-of((1 .. 999).list, (1 .. 999).list, :n(60));
law 'two underscores in a row are an error',          @bad, -> $a, $b { !(try EVAL("{$a}__{$b}")).defined };
law 'a trailing underscore is an error',              @bad, -> $a, $b { !(try EVAL("{$a}_")).defined };
law 'an underscore next to the decimal point is an error', @bad, -> $a, $b {
    ('before' => !(try EVAL("{$a}_.{$b}")).defined, 'after' => !(try EVAL("{$a}._{$b}")).defined) };
law 'an underscore next to the e is an error',        @bad, -> $a, $b {
    ('before' => !(try EVAL("{$a}_e{$b % 20}")).defined, 'after' => !(try EVAL("{$a}e_{$b % 20}")).defined,
     'before E' => !(try EVAL("{$a}_E{$b % 20}")).defined, 'after E' => !(try EVAL("{$a}E_{$b % 20}")).defined) };
law 'a point must be followed by a digit: 42.e3 and 42., are errors', @bad, -> $a, $b {
    ('e' => !(try EVAL("{$a}.e{$b % 20}")).defined, ',' => !(try EVAL("($a., 1)")).defined) };

table 'numeric-literals', ('1_000', '1__0', '0x_ff', '0b102', '0o8', '0d0_9', '1e', '1e+', '1.e1', '.5e1', '1_0.0_1e0_1', '1e400', '1e-400',
    '-0e0', '0e0', '-0', '1.0000000000000000000000001', '0.1e0 + 0.2e0', '3.0e0', '1e0i', '<1/0>', '<0/0>', '< 1/2 >', '<1 / 2>', '<3/6>', '<-1/-2>',
    '<1+2i>', '<1 + 2i>', '1/3', '1 / 3', '0.1 + 0.2', '1e3.raku', '100e0.raku', '1e21.raku', '1e-5.raku', '(1/3).raku', '(1/3).Num.raku',
    '0x1p3', '1e1_0', '١٢٣', '１２３', '４２.５', '½', '⅓ + ⅙', '௰', '1.5.raku', '<2/4>.raku', '1.50.raku', '3.raku', '∞', 'Inf.raku', 'NaN.raku', '(-Inf).raku'),
    -> $s { EVAL $s };

done-laws;
