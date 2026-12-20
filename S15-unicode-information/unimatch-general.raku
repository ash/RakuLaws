# Laws behind roast/S15-unicode-information/unimatch-general.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ranges = 0x00 .. 0x24F, 0x2B0 .. 0x36F, 0x370 .. 0x3FF, 0x400 .. 0x4FF, 0x5B0 .. 0x5F2, 0x600 .. 0x6FF, 0x900 .. 0x977, 0xE01 .. 0xE5B, 0x2000 .. 0x206F, 0x20A0 .. 0x20B9,
    0x2100 .. 0x218B, 0x2190 .. 0x23FF, 0x2460 .. 0x27BF, 0x2983 .. 0x2998, 0x3000 .. 0x30FF, 0x4E00 .. 0x4EFF, 0xAC00 .. 0xACFF, 0xFE30 .. 0xFE6B, 0xFF01 .. 0xFFEE, 0x1D400 .. 0x1D454, 0x1F300 .. 0x1F64F;
my @cps = (^500).map({ my $r = one-of(@ranges); $r.min + rnd($r.elems) }).grep({ .uniprop ne 'Cn' }).unique.eager.list;
my @chars = @cps.grep({ .chr.ord == $_ }).list;
my @categories = <Lu Ll Lt Lm Lo Mn Mc Me Nd Nl No Pc Pd Ps Pe Pi Pf Po Sm Sc Sk So Zs Zl Zp Cc Cf Co Cs Cn>;
my @flags = <Alphabetic Uppercase Lowercase White_Space Math Dash Hex_Digit Diacritic Ideographic Quotation_Mark Pattern_Syntax Pattern_White_Space Terminal_Punctuation
    Other_Alphabetic Other_Lowercase Other_Math Soft_Dotted Extender Join_Control Unified_Ideograph>;

law 'unimatch with a category is the question whether uniprop gives it', pairs-of(@cps, @categories, :n(1000)), -> $c, $g { equal($c.unimatch($g), $c.uniprop eq $g) };
law 'a code point matches its own category, and just one of the thirty', @cps, -> $c { my @m = @categories.grep({ $c.unimatch($_) }); alike(@m.List, ($c.uniprop,)) };
law 'a one-letter category matches what any of its two-letter ones does', pairs-of(@cps, <L M N P S Z C>), -> $c, $l { equal($c.unimatch($l), $c.uniprop.starts-with($l)) };
law 'LC is the cased letters Lu, Ll and Lt', @cps, -> $c { equal($c.unimatch('LC'), $c.uniprop eq any(<Lu Ll Lt>)) };
law 'unimatch with a binary property is the property', ((9425, 'Lowercase'), |pairs-of(@cps, @flags, :n(1000))).List, -> $c, $p { equal($c.unimatch($p), $c.uniprop($p)) };
law 'unimatch with a script is the question whether the Script is that one', ((2388, 'Devanagari'), |pairs-of(@cps, <Latin Greek Cyrillic Hebrew Arabic Devanagari Thai Han Hangul Hiragana Katakana>)).List, -> $c, $s {
    ('bare' => equal($c.unimatch($s), $c.uniprop('Script') eq $s), 'Script' => equal($c.unimatch($s, 'Script'), $c.uniprop('Script') eq $s), 'sc' => equal($c.unimatch($s, 'sc'), $c.uniprop('sc') eq $s)) };
law 'the sub, the method, and the character instead of its number say the same', pairs-of(@chars, (|@categories, |@flags, 'L', 'Latin')), -> $c, $p { my $want = $c.unimatch($p);
    ('sub' => same(unimatch($c, $p), $want), 'string' => same($c.chr.unimatch($p), $want), 'sub of string' => same(unimatch($c.chr, $p), $want)) };
law 'a string is asked about its first character', pairs-of(@chars, @chars), -> $c, $d { my $s = $c.chr ~ ' ' ~ $d.chr; same($s.unimatch($c.uniprop), True) };
law 'the answer is a Bool, or Nil for the empty string', ((0x41, 'Nd'), |pairs-of(@cps, (|@categories, |@flags))).list, -> $c, $p { $c.unimatch($p).WHAT === Bool && ''.unimatch($p) === Nil && unimatch('', $p) === Nil };
law 'unimatch is what a regex with the property does', @chars, -> $c { my $s = $c.chr;
    ('Lu' => equal($c.unimatch('Lu'), ?($s ~~ /<:Lu>/)), 'L' => equal($c.unimatch('L'), ?($s ~~ /<:L>/)), 'Nd' => equal($c.unimatch('Nd'), ?($s ~~ /<:Nd>/)), 'Latin' => equal($c.unimatch('Latin'), ?($s ~~ /<:Latin>/)),
     'Alphabetic' => equal($c.unimatch('Alphabetic'), ?($s ~~ /<:Alphabetic>/))) };

# Block names may be written with or without underscores and capitals
my @blocks = 'Miscellaneous_Symbols_And_Pictographs' => (0x1F300, 0x1F5FF), 'Mathematical_Alphanumeric_Symbols' => (0x1D400, 0x1D7FF), 'Mathematical_Operators' => (0x2200, 0x22FF),
    'Box_Drawing' => (0x2500, 0x257F), 'Hangul_Syllables' => (0xAC00, 0xD7AF), 'General_Punctuation' => (0x2000, 0x206F), 'Currency_Symbols' => (0x20A0, 0x20CF);
law 'a block matches the code points within it and not those just outside', @blocks, -> $b { my ($first, $last) = $b.value.List;
    my sub all-say($name, $want) { so ($want ?? ($first, $last, ($first + $last) div 2) !! ($first - 1, $last + 1)).map({ .unimatch($name) == $want && (.chr.ord != $_ || .chr.unimatch($name) === $want && unimatch(.chr, $name) === $want) }).all }
    ('in' => all-say($b.key, True), 'out' => all-say($b.key, False), 'no underscores' => all-say($b.key.subst('_', '', :g), True), 'lower case' => all-say($b.key.subst('_', '', :g).lc, True)) };
law 'nothing matches a name that is no property', pairs-of(@cps, <No_Such_Thing Latinn Lx Qq Foo>, :n(60)), -> $c, $p { same($c.unimatch($p), False) };
law 'a type object cannot be matched',       (Int, Str), -> $t { throws-a({ unimatch($t, 'Latin') }, X::Multi::NoMatch) && throws-a({ $t.unimatch('Latin') }, X::Multi::NoMatch) };
law 'noncharacters are in Cn',               (0xFDD0 .. 0xFDEF, (0 .. 16).map({ |($_ * 0x10000 + 0xFFFE, $_ * 0x10000 + 0xFFFF) })).map({ |$_ }).list, -> $c { $c.unimatch('Cn') && $c.unimatch('C') && !$c.unimatch('L') && unimatch($c.chr, 'Cn') === True && $c.chr.unimatch('Cn') === True };

table 'unimatch', pairs-of(@cps, (|@categories, |@flags, 'L', 'LC', 'Latin', 'Greek'), :n(600)), -> $c, $p { $c.unimatch($p) };

done-laws;
