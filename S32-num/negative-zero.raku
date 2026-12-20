# Laws behind roast/S32-num/negative-zero.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $nz = -0e0;
my @pos = tame-nums;

law 'negative zero equals zero',                [$nz], -> $z { $z == 0e0 && $z == 0 && !($z < 0) && !($z > 0) };
law 'negative zero is not identical to zero',   [$nz], -> $z { $z !=== 0e0 && $z === -0e0 };
law 'negative zero compares the Same as zero',  [$nz], -> $z { ($z cmp 0e0) === Same && ($z <=> 0e0) === Same && (0e0 cmp $z) === Same };
law 'atan2 tells the zeros apart',              [$nz], -> $z { near(atan2($z, -1e0), -pi) && near(atan2(0e0, -1e0), pi) };
law 'negating zero gives negative zero',        [0e0], -> $z { is-neg-zero(-$z) && !is-neg-zero(-(-$z)) };
law 'the sign of negative zero is 0',           [$nz], -> $z { $z.sign == 0 };
law 'abs of negative zero is positive zero',    [$nz], -> $z { !is-neg-zero($z.abs) };
law 'sqrt keeps negative zero',                 [$nz], -> $z { is-neg-zero sqrt($z) };
law 'negative zero survives raku and Str',      [$nz], -> $z { is-neg-zero($z.raku.Num) && is-neg-zero($z.Str.Num) };
law 'negative zero prints with its sign',       [$nz], -> $z { $z.Str eq '-0' && $z.raku eq '-0e0' };
law 'a string with a minus sign reads as negative zero', ['-0e0', '−0e0', '-0', '−0', '-0.0e0'], -> $s { is-neg-zero($s.Num) && (!$s.contains('e') || is-neg-zero(val($s)) && is-neg-zero(val(val($s))) && val($s) ~~ NumStr) && is-neg-zero(val(<-0e0>)) && is-neg-zero(val(<−0e0>)) };
law 'an Int or Rat zero has no sign',           [1], -> $ { !is-neg-zero((-0).Num) && !is-neg-zero((-0.0).Num) };

# IEEE 754 sign rules.
law 'x * -0 is -0 for positive x, +0 for negative x', @pos, -> $x { is-neg-zero($x * $nz) && !is-neg-zero(-$x * $nz) };
law '-0 / x is -0 for positive x',              @pos, -> $x { is-neg-zero($nz / $x) && !is-neg-zero($nz / -$x) };
law '-0 + -0 is -0, -0 + 0 is +0',              [$nz], -> $z { is-neg-zero($z + $z) && !is-neg-zero($z + 0e0) && !is-neg-zero(0e0 - 0e0) };
law '-0 - 0 is -0',                             [$nz], -> $z { is-neg-zero($z - 0e0) };
law 'x + -0 is x',                              @pos, -> $x { $x + $nz === $x && -$x + $nz === -$x };
law 'a tiny negative product underflows to -0', [1e-200], -> $x { is-neg-zero(-$x * $x) && !is-neg-zero($x * $x) };
law 'min and max treat the zeros as equal',     [$nz], -> $z { ($z min 0e0) == 0 && ($z max 0e0) == 0 };

sub signed($v) { rounded($v) ~ (is-neg-zero($v) ?? ' (negative zero)' !! '') }
my %op =
    'floor' => { .floor }, 'ceiling' => { .ceiling }, 'round' => { .round }, 'truncate' => { .truncate }, 'Int' => { .Int },
    'Rat' => { .Rat }, 'narrow' => { .narrow }, 'exp' => { .exp }, 'sin' => { .sin }, 'tan' => { .tan }, 'asin' => { .asin },
    'atan' => { .atan }, 'sinh' => { .sinh }, 'cube' => { $_ ** 3 }, 'square' => { $_ ** 2 }, 'inverse' => { 1 / $_ },
    'Bool' => { .Bool }, 'Complex' => { .Complex }, 'conj' => { Complex.new($_, $_).conj }, 'fmt-f' => { .fmt('%f') },
    'fmt-e' => { .fmt('%e') }, 'fmt-g' => { .fmt('%g') }, 'fmt-d' => { .fmt('%d') }, 'gist' => { .gist }, 'Str' => { .Str },
    'raku' => { .raku }, 'round-scale' => { .round(0.1e0) }, 'mod' => { $_ % 3e0 }, 'log' => { .log }, 'succ' => { .succ },
    'times-int' => { $_ * 5 }, 'times-rat' => { $_ * 0.5 }, 'plus-int-zero' => { $_ + 0 }, 'minus' => { -$_ }, 'base' => { .base(2) };
table 'negative-zero', %op.keys.sort.list, -> $name { %op{$name}($nz) }, :format(&signed);

done-laws;
