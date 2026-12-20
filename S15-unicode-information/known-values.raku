# Laws behind roast/S15-unicode-information/unimatch-general.t, uniprop.t, uniname.t and unival.t:
# what the Unicode Character Database says of a few hundred code points. The other files of this section
# compare uniprop, unimatch, uniname and unival with each other; here the values come from the database itself.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Code points by General_Category (UnicodeData.txt).
my %category =
    Cc => (0x00, 0x0A, 0x7F, 0x85), Cf => (0xAD, 0x200D, 0xE0020), Cn => (0xFDD0, 0xFFFE, 0x3FFFE, 0x6FFFE, 0xEFFFE), Co => (0xE000, 0x10FFFD), Cs => (0xD800, 0xDFFF),
    Ll => (0x61, 0xDF, 0x3D5, 0x3F5, 0x213C, 0x1D4BB, 0x1D4C5, 0x1D58F), Lm => (0x2C0, 0x2EE, 0x559, 0x2C7C, 0x2E2F, 0x16F9F), Lo => (0x3400, 0x4DB5, 0x5E4, 0xFA29, 0x1EE47, 0x1EE4D, 0x1EE4F),
    Lt => (0x1C5, 0x1FBC), Lu => (0x41, 0xC9, 0x391, 0x1D50A),
    Mc => (0x9BE, 0xAC0, 0xB47, 0xBD7, 0xD46, 0xD82, 0x1933, 0x1B3D, 0xA8B4, 0xABE4, 0x111B3, 0x116AC, 0x116B6), Me => (0x488, 0x20DD),
    Mn => (0x300, 0x5C2, 0x61A, 0x82C, 0x902, 0xA4D, 0xB62, 0xB82, 0xF35, 0xF77, 0xF80, 0x135F, 0x17B5, 0x1BE8, 0x1CF4, 0xA67C, 0xAAC1, 0x110B6, 0x111B6),
    Nd => (0x30, 0x39, 0x663, 0x1D7F6), Nl => (0x2160, 0x3007), No => (0xB2, 0x19DA, 0x2153, 0x10133), Pc => (0x5F, 0x203F), Pd => (0x2D, 0x2E3A, 0xFE63),
    Pe => (0x29, 0x27EB, 0x2984, 0x2988, 0x298E, 0x2992, 0x29FD, 0x2E29, 0x300F), Pf => (0xBB, 0x201D, 0x203A), Pi => (0xAB, 0x201C),
    Po => (0x21, 0x23, 0x3A, 0x1AA8, 0x2047, 0x3002, 0xA876, 0xA8CF, 0xA9C9, 0xFE61, 0x10A57, 0x10B3F), Ps => (0x28, 0x2995, 0x3016), Sc => (0x24, 0x20AC), Sk => (0x5E, 0xB4),
    Sm => (0x2B, 0x2190, 0x2212), So => (0xA6, 0x21A1, 0x21A2, 0x21A4, 0x21B6, 0x230C, 0x25A1, 0x25C0, 0x25E2, 0x2B45, 0x3013), Zl => (0x2028,), Zp => (0x2029,), Zs => (0x20, 0xA0, 0x3000);
my @categories = %category.keys.sort.List;
my @of-category = @categories.map(-> $g { |%category{$g}.map(-> $c { ($c, $g) }) }).List;
# A string of one character that is still that code point: not a surrogate, and not changed by NFC.
sub as-string($c) { $c ~~ 0xD800 .. 0xDFFF ?? Nil !! $c.chr.ord == $c ?? $c.chr !! Nil }
sub ways($c, $p) { my $s = as-string($c); my @w = $c.unimatch($p), unimatch($c, $p); @w.append($s.unimatch($p), unimatch($s, $p)) if $s.defined; @w }

law 'the category of a code point, and none of the other twenty-nine, by the method and the sub, for the number and for the character', @of-category, -> $c, $g { my @bad = @categories.grep(-> $h { !ways($c, $h).map({ $_ === ($h eq $g) }).all });
    ('uniprop' => same-str($c.uniprop, $g), 'unimatch' => !@bad || Mismatch.new(got => @bad, want => ($g,))) };
law 'a one-letter category, and LC for the cased letters', (@of-category X <L M N P S Z C LC>).map(-> ($t, $l) { ($t[0], $t[1], $l) }).List, -> $c, $g, $l { so ways($c, $l).map({ $_ === ($l eq 'LC' ?? $g eq any(<Lu Ll Lt>) !! $g.starts-with($l)) }).all };

# Code points that have a binary property, and some that have not (PropList.txt, DerivedCoreProperties.txt, emoji-data.txt).
my %property =
    Dash => ((0x2D, 0x2014, 0x2212), (0x61, 0x30FB, 0x5F)), Hyphen => ((0x2D, 0xAD, 0x30FB), (0x61, 0x2014)), Hex_Digit => ((0x30, 0x46, 0x66, 0xFF46), (0x662, 0x5A, 0x67)),
    Case_Ignorable => ((0x300, 0xB7, 0x27), (0x61, 0x31)), Soft_Dotted => ((0x69, 0x6A, 0x1D62, 0x1ECB), (0x6F, 0x49)), Quotation_Mark => ((0x22, 0x27, 0x201C, 0x201B, 0x301E), (0x61, 0x60)),
    Grapheme_Base => ((0x6DE, 0x61), (0x2028, 0x0A, 0x300)), Grapheme_Link => ((0xABED, 0x94D), (0x15A4, 0x61)), Extender => ((0xB7, 0xE46, 0xA60C, 0xAADD), (0x61, 0x2D)),
    IDS_Trinary_Operator => ((0x2FF2, 0x2FF3), (0x21D2, 0x2FF0)), IDS_Binary_Operator => ((0x2FF0, 0x2FFB), (0x3E3, 0x2FF2)), Default_Ignorable_Code_Point => ((0x61C, 0xAD, 0x200D), (0x113, 0x20)),
    Diacritic => ((0x5E, 0xB8, 0x2C1, 0x2E5, 0x2EC, 0x2FF, 0x483, 0x5A1, 0x5C4, 0x64B, 0x7B0, 0xE47, 0xF3E, 0x108F, 0x1B6B, 0x1B73, 0x1FFE, 0xAAC2, 0xFF70, 0x16F93, 0x1D167), (0xCA, 0x61, 0x2C)),
    Join_Control => ((0x200C, 0x200D), (0x61, 0x200B)), Deprecated => ((0x149, 0x673), (0x61, 0x148)), Ideographic => ((0x3006, 0x4E00, 0xFA70), (0x61, 0x3042)), Unified_Ideograph => ((0x4E00, 0xFA0F), (0xFA70, 0x3006)),
    Radical => ((0x2F12, 0x2E80), (0x61, 0x5341)), Bidi_Mirrored => ((0x28, 0x5D, 0xAB), (0x61, 0x2D)), Variation_Selector => ((0x180B, 0xFE0F), (0x61, 0x200D)),
    Sentence_Terminal => ((0x21, 0x2E, 0x1C3C, 0x2E2E, 0x11143), (0x61, 0x2C)), STerm => ((0x21, 0x1C3C, 0x2E2E, 0x11143), (0x61, 0x2C)), Changes_When_NFKC_Casefolded => ((0x1F121, 0x41, 0xAD), (0x61, 0x31)),
    Changes_When_Titlecased => ((0x61, 0xDF), (0x41, 0x31, 0x1C5)), Changes_When_Uppercased => ((0x61, 0x1C5), (0x41, 0x31)), Changes_When_Lowercased => ((0x41, 0x1C5), (0x61, 0x31)),
    Terminal_Punctuation => ((0x3A, 0x60C, 0x700, 0x964, 0x1361, 0x203C, 0x2047, 0xA60F, 0x10857, 0x10B3A, 0x11047), (0x41, 0x2D)), Bidi_Control => ((0x202D, 0x200E, 0x61C), (0x41, 0x200D)),
    Emoji => ((0x1F427, 0x23, 0x31, 0x1F602, 0x2B05), (0x41, 0x21)), Emoji_Modifier => ((0x1F3FB, 0x1F3FF), (0x1F427, 0x23)), Emoji_Presentation => ((0x1F602, 0x1F427), (0x2B05, 0x61, 0x23)),
    Other_Alphabetic => ((0x657, 0x8E4, 0x8FE, 0xA3E, 0xA51, 0xAC1, 0xB57, 0xBC1, 0xD44, 0xE31, 0xEB1, 0xF97, 0x103C, 0x1B36, 0x1BE7, 0x1BEA, 0x24E9, 0x2DE0, 0xA980, 0x110B2, 0x11102, 0x11127), (0x61, 0x300)),
    Other_Lowercase => ((0x2E4, 0x209C, 0x2C7C), (0x61, 0x41)), Other_Math => ((0x5E, 0x21A1, 0x25C7, 0x298F, 0x2991, 0x29FC, 0x1D6FC, 0x1D76E, 0x1D7CE, 0x1EE5F, 0x1EEAB), (0x2B, 0x61)),
    Pattern_Syntax => ((0x21, 0x3A, 0x2053, 0x21D1, 0x2321, 0x276E, 0x2770, 0x2773, 0x2774, 0x27E9, 0x2997, 0x2E06, 0x2E0E, 0x2E1B, 0x2E21, 0x300F), (0x5F, 0x61, 0x2054)), Pattern_White_Space => ((0x20, 0x0A, 0x85, 0x2028), (0xA0, 0x3000)),
    White_Space => ((0x20, 0xA0, 0x3000), (0x31, 0x200B)), Alphabetic => ((0x61, 0x5E4), (0x31, 0x2D)), ASCII_Hex_Digit => ((0x30, 0x66), (0xFF46, 0x5A));
law 'a binary property: True where the database lists it and False elsewhere, by uniprop and by unimatch', %property.sort(*.key).map(-> $p { |(|($p.value[0] X True), |($p.value[1] X False)).map(-> ($c, $b) { ($p.key, $c, $b) }) }).List, -> $p, $c, $want {
    ('uniprop' => $c.uniprop($p) === $want, 'sub' => uniprop($c, $p) === $want, 'string' => !as-string($c).defined || $c.chr.uniprop($p) === $want, 'unimatch' => so ways($c, $p).map(* === $want).all) };

# Properties with named values; where the database has a short and a long name for the value, either will do.
my @named =
    (0x61, 'Script', 'Latin'), (0x3B1, 'Script', 'Greek'), (0x5E4, 'Script', 'Hebrew'), (0x4E00, 'Script', 'Han'), (0x1000, 'Script', 'Myanmar'), (0x20, 'Script', 'Common'), (0x300, 'Script', 'Inherited'),
    (0x61, 'Block', 'Basic Latin'), (0x378, 'Block', 'Greek and Coptic'), (0x10FFFF, 'Block', 'Supplementary Private Use Area-B'), (0x5D0, 'Block', 'Hebrew'), (0x20AC, 'Block', 'Currency Symbols'),
    (0x61, 'Age', '1.1'), (0x20AC, 'Age', '2.1'), (0x1F600, 'Age', '6.1'), (0x1F98B, 'Age', '9.0'),
    (0x61, 'Name', 'LATIN SMALL LETTER A'), (0xFB00, 'Name', 'LATIN SMALL LIGATURE FF'),
    (0x202A, 'Bidi_Class', 'LRE'), (0x61, 'Bidi_Class', 'L'), (0x5D0, 'Bidi_Class', 'R'), (0x627, 'Bidi_Class', 'AL'), (0x31, 'Bidi_Class', 'EN'),
    (0xFB1F, 'Word_Break', 'Hebrew_Letter'), (0x61, 'Word_Break', 'ALetter'), (0x31, 'Word_Break', 'Numeric'), (0x0A, 'Word_Break', 'LF'),
    (0x0A, 'Line_Break', 'LF'), (0x200D, 'Line_Break', 'ZWJ'), (0x103D, 'Line_Break', 'SA'), (0xFFFF, 'Line_Break', 'XX'), (0x61, 'Line_Break', 'AL'), (0x31, 'Line_Break', 'NU'), (0x20, 'Line_Break', 'SP'),
    (0x2189, 'East_Asian_Width', 'A', 'Ambiguous'), (0x5D, 'East_Asian_Width', 'Na', 'Narrow'), (0x4E00, 'East_Asian_Width', 'W', 'Wide'), (0xFF21, 'East_Asian_Width', 'F', 'Fullwidth'), (0x5D0, 'East_Asian_Width', 'N', 'Neutral'),
    (0x718, 'Joining_Group', 'SYRIAC WAW'), (0x6B5, 'Joining_Type', 'D'), (0x627, 'Joining_Type', 'R'), (0x61, 'Joining_Type', 'U'),
    (0x2E, 'Sentence_Break', 'ATerm'), (0x61, 'Sentence_Break', 'Lower'), (0x41, 'Sentence_Break', 'Upper'), (0x61, 'ISO_Comment', ''), (0x5D0, 'ISO_Comment', ''),
    (0xB2, 'Numeric_Type', 'Digit'), (0x2460, 'Numeric_Type', 'Digit'), (0x31, 'Numeric_Type', 'Decimal'), (0xBD, 'Numeric_Type', 'Numeric'), (0x61, 'Numeric_Type', 'None');
law 'a property with named values has the value of the database, as a Str', @named, -> @row { my ($c, $p, @want) = @row; my $got = $c.uniprop($p);
    ('value' => $got eq @want.any || Mismatch.new(:$got, want => @want[0]), 'Str' => $got.WHAT === Str, 'sub' => uniprop($c, $p) eq $got, 'string' => !as-string($c).defined || $c.chr.uniprop($p) eq $got) };
law 'unimatch takes a script or a block by its name, with the property named or not', @named.grep({ .[1] eq 'Script' }).List, -> @row { my ($c, $p, $v) = @row;
    ('bare' => $c.unimatch($v) === True, 'sc' => unimatch($c, $v, 'sc') === True, 'Script' => unimatch($c, $v, 'Script') === True, 'another' => unimatch($c, 'Thai', 'sc') === False) };

my @names = 0x41 => 'LATIN CAPITAL LETTER A', 0x42 => 'LATIN CAPITAL LETTER B', 0x30 => 'DIGIT ZERO', 0xB6 => 'PILCROW SIGN', 0x20 => 'SPACE', 0x2028 => 'LINE SEPARATOR', 0x928 => 'DEVANAGARI LETTER NA', 0x1F98B => 'BUTTERFLY',
    0xE9 => 'LATIN SMALL LETTER E WITH ACUTE', 0x3B1 => 'GREEK SMALL LETTER ALPHA', 0x301 => 'COMBINING ACUTE ACCENT', 0x2603 => 'SNOWMAN', 0xFB00 => 'LATIN SMALL LIGATURE FF', 0x1D50A => 'MATHEMATICAL FRAKTUR CAPITAL G', 0x3042 => 'HIRAGANA LETTER A';
law 'the name of a character', @names.map({ (.key, .value) }).List, -> $c, $name { ('method' => same-str($c.uniname, $name), 'sub' => same-str(uniname($c), $name), 'string' => same-str(uniname($c.chr), $name) && same-str($c.chr.uniname, $name)) };
law 'uninames gives the names of all the characters, uniname of a string that of its first code point', lists-of(@names.grep({ .key != 0x301 }).List, :n(60)), -> $l { my $s = $l.map(*.key).chrs;
    ('uninames' => alike($s.uninames.List, $l.map(*.value).List), 'uniname' => !$l || same-str(uniname($s), $l[0].value), 'with a mark' => same-str(uniname("\x[928]\x[93F]"), 'DEVANAGARI LETTER NA')) };

# Numeric_Value (UnicodeData.txt, Unihan)
my @values = 0x2175 => 6, 0x2187 => 50000, 0x2188 => 100000, 0xF32 => 8.5, 0x12433 => 432000, 0x4EDF => 1000, 0x5343 => 1000, 0x9621 => 1000, 0x4E07 => 10 ** 4, 0x842C => 10 ** 4, 0x5104 => 10 ** 8, 0x4EBF => 10 ** 8, 0x5146 => 10 ** 12,
    0x4E00 => 1, 0x5341 => 10, 0x767E => 100, 0x19DA => 1, 0x10133 => 90000, 0x1D7FB => 5, 0x2153 => 1/3, 0x2152 => 1/10, 0x215A => 5/6, 0xBD => 1/2, 0x1374 => 30, 0xB2 => 2, 0x30 => 0, 0x39 => 9, 0x2189 => 0;
law 'the value of a character that is a number', @values.map({ (.key, .value) }).List, -> $c, $v {
    ('method' => equal($c.unival, $v), 'sub' => equal(unival($c), $v), 'string' => equal(unival($c.chr), $v), 'type' => $c.unival.WHAT === ($v == $v.Int ?? Int !! Rat)) };

done-laws;
