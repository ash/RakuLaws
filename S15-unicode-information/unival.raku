# Laws behind roast/S15-unicode-information/unival.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# The zero of each script's decimal digits; the other nine follow it.
my @zeros = 0x30, 0x660, 0x6F0, 0x7C0, 0x966, 0x9E6, 0xA66, 0xAE6, 0xB66, 0xBE6, 0xC66, 0xCE6, 0xD66, 0xE50, 0xED0, 0xF20, 0x1040, 0x17E0, 0x1810,
    0x1946, 0x19D0, 0x1B50, 0x1C40, 0x1C50, 0xA620, 0xA8D0, 0xA900, 0xA9D0, 0xAA50, 0xABF0, 0xFF10, 0x104A0, 0x11066, 0x1D7CE, 0x1D7D8, 0x1D7F6;
my @digits = (@zeros X (0 .. 9)).map({ .List }).list;
my @numbers = (flat 0xB2, 0xB3, 0xB9, 0xBC .. 0xBE, 0x9F4 .. 0x9F9, 0xF2A .. 0xF33, 0x1369 .. 0x137C, 0x19DA, 0x2070, 0x2074 .. 0x2079, 0x2080 .. 0x2089, 0x2150 .. 0x2189, 0x2460 .. 0x249B, 0x24EA .. 0x24FF,
    0x2776 .. 0x2793, 0x3007, 0x3021 .. 0x3029, 0x3220 .. 0x3229, 0x4E00, 0x4E07, 0x4EBF, 0x5146, 0x4EDF, 0x5343, 0x10107 .. 0x10133, 0x12400 .. 0x12431, 0x1F100 .. 0x1F10C).grep({ .uniprop('Numeric_Type') ne 'None' }).list;
my @others = (0x00 .. 0x2F, 0x3A .. 0xB1, 0x391 .. 0x3FF, 0x2190 .. 0x21FF, 0x1F600 .. 0x1F640).map({ |$_ }).list;
my @all = (|@digits.map({ $_[0] + $_[1] }), |@numbers, |@others);

law 'the n-th digit of any script is n',     @digits, -> $z, $n { ('Int' => same(($z + $n).unival, $n), 'Str' => same(($z + $n).chr.unival, $n), '+' => same(+($z + $n).chr, $n)) };
law 'unival is the property Numeric_Value',  @all, -> $c { my ($v, $p) = $c.unival, $c.uniprop('Numeric_Value'); $v != $v ?? is-nan($p.Num) !! equal($v, $p) };
law 'what is no number has the value NaN, and only that', @all, -> $c { is-nan($c.unival.Num) == ($c.uniprop('Numeric_Type') eq 'None') };
law 'a value is an Int when it is whole and a Rat when it is not', @numbers, -> $c { my $v = $c.unival; $v.WHAT === ($v.floor == $v ?? Int !! Rat) };
law 'the sub and the method agree, for a number and for its character', @all, -> $c { my $v = $c.unival;
    ('sub' => same(unival($c), $v), 'string' => $c.chr.ord != $c || same($c.chr.unival, $v), 'sub of string' => $c.chr.ord != $c || same(unival($c.chr), $v)) };
law 'every character of category N has a value', @all.grep({ .uniprop.starts-with('N') }).list, -> $c { !is-nan($c.unival.Num) };
law 'a fraction that decomposes is the quotient of its two digits', (0xBC .. 0xBE, 0x2150 .. 0x215E, 0x2189).map({ |$_ }).list, -> $c { my ($n, $d) = $c.chr.NFKD.Str.split("\x[2044]"); equal($c.unival, $n.Int / $d.Int) };
law 'a superscript, subscript, circled or fullwidth number has the value of the number in it', (0xB2, 0xB3, 0xB9, 0x2070, 0x2074 .. 0x2079, 0x2080 .. 0x2089, 0x2460 .. 0x2473, 0xFF10 .. 0xFF19).map({ |$_ }).list, -> $c { same($c.unival, $c.chr.NFKC.Str.Int) };
my %roman = I => 1, V => 5, X => 10, L => 50, C => 100, D => 500, M => 1000;
law 'a Roman numeral has the value its letters spell', (0x2160 .. 0x217F).list, -> $c { my @v = $c.chr.NFKC.Str.uc.comb.map({ %roman{$_} });
    equal($c.unival, (^@v).map({ $_ + 1 < @v && @v[$_] < @v[$_ + 1] ?? -@v[$_] !! @v[$_] }).sum) };

my @strs = (^150).map({ (^rnd(6)).map({ one-of(@all.grep(* > 0x1F).list) }).chrs }).list;
sub same-values(@a, @b) { +@a == +@b && so (^@a).map({ my ($x, $y) = @a[$_], @b[$_]; $x == $y || $x != $x && $y != $y }).all }
law 'univals gives the value of every code point, unival that of the first', @strs, -> $s {
    ('univals' => same-values($s.univals.List, $s.ords.map(*.unival).List), 'sub' => same-values(univals($s).List, $s.univals.List), 'unival' => $s ?? same($s.unival, $s.ord.unival) !! $s.unival === Nil && unival($s) === Nil) };
law 'a type object has no value',            (Int, Str), -> $t { throws-a({ unival($t) }) && throws-a({ $t.unival }) };

table 'unival', @all, -> $c { $c.unival };

done-laws;
