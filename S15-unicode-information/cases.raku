# Laws behind roast/S15-unicode-information/uniprop.t, uniname.t, unival.t and unimatch-general.t: the characters and values of Roast itself
# that known-values.raku leaves out, and the properties that Rakudo does not know (Roast marks those tests todo for it).
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub as-string($c) { $c ~~ 0xD800 .. 0xDFFF | * > 0x10FFFF ?? Nil !! $c.chr.ord == $c ?? $c.chr !! Nil }
sub all-ways($c, $p, $want) { ('method' => $c.uniprop($p) === $want, 'sub' => uniprop($c, $p) === $want, 'string' => !as-string($c).defined || $c.chr.uniprop($p) === $want && uniprop($c.chr, $p) === $want) }

my @categories = 'A'.ord => 'Lu', 'a'.ord => 'Ll', 0x1C5 => 'Lt', 0x02B0 => 'Lm', 0x05D0 => 'Lo', 0x0610 => 'Mn', 0x1ABE => 'Me', 0x1B04 => 'Mc', 0x1B50 => 'Nd', 0x2160 => 'Nl', 0x2189 => 'No', 0x3000 => 'Zs', 0x2028 => 'Zl', 0x2029 => 'Zp',
    0x0000 => 'Cc', 0x00AD => 'Cf', 0xE000 => 'Co', 0xD800 => 'Cs', 0xFE31 => 'Pd', 0xFE35 => 'Ps', 0xFE36 => 'Pe', 0xFE4D => 'Pc', 0xFE45 => 'Po', 0xFF0B => 'Sm', 0xFFE0 => 'Sc', 0xFFE3 => 'Sk', 0xFFE4 => 'So', 0x00AB => 'Pi', 0x00BB => 'Pf', 0x00B6 => 'Po', 0xFFFF => 'Cn', 0xFFFE => 'Cn', 0x378 => 'Cn';
law 'uniprop without a property is the General_Category', @categories.map({ (.key, .value) }).List, -> $c, $g { ('nothing named' => $c.uniprop === $g && uniprop($c) === $g, 'string' => !as-string($c).defined || $c.chr.uniprop === $g, 'General_Category' => $c.uniprop('General_Category') === $g, 'unimatch' => $c.unimatch($g) === True) };

my %flags = Alphabetic => ('a', '0'), Math => ('+', 'a'), Uppercase => ('A', 'a'), Lowercase => ('a', 'A'), ASCII_Hex_Digit => ('a0', '٢'), Hex_Digit => ('a0', '٢Z'), Grapheme_Extend => ("\x1D16E", 'a'), ID_Start => ('Ϳ', "\x334"), ID_Continue => ("\xD7A3", "\xD7A4"),
    White_Space => (' ', 'a1'), space => (' ', '1'), Bidi_Mirrored => ('(', 'a'), Cased => ('a', '0'), Changes_When_Casefolded => ('A', 'a'), Changes_When_Lowercased => ('A', 'a'), Changes_When_Uppercased => ('a', 'A'),
    Changes_When_Titlecased => ('a', 'A'), Changes_When_Casemapped => ('ⓐ', '☕');
law 'a binary property of a character is the very True or False', (|%flags.sort(*.key).map(-> $p { |(|$p.value[0].ords.map({ ($p.key, $_, True) }), |$p.value[1].ords.map({ ($p.key, $_, False) })) }), ('Full_Composition_Exclusion', 0x343, True), ('Full_Composition_Exclusion', 0x958, True), ('Full_Composition_Exclusion', 0x61, False)).List, -> $p, $c, $want { all-ways($c, $p, $want) };

my @named = ('a', 'Numeric_Type', 'None'), ('1', 'Numeric_Type', 'Decimal'), ('Ö', 'Decomposition_Type', 'Canonical'), ('a', 'Decomposition_Type', 'None'), ('ﬁ', 'Decomposition_Type', 'Compat'), ('읔', 'Hangul_Syllable_Type', 'LVT'), ('가', 'Hangul_Syllable_Type', 'LV'), ('a', 'Grapheme_Cluster_Break', 'Other'),
    ("\n", 'Grapheme_Cluster_Break', 'LF'), ("\r", 'Grapheme_Cluster_Break', 'CR'), ('a', 'Script', 'Latin'), ('(', 'Bidi_Mirroring_Glyph', ')'), ('>', 'Bidi_Mirroring_Glyph', '<'), ('ﬀ', 'Lowercase_Mapping', 'ﬀ'), ('ﬀ', 'Titlecase_Mapping', 'Ff'), ('ﬀ', 'Uppercase_Mapping', 'FF'), ('ß', 'Uppercase_Mapping', 'SS'), ('a', 'Uppercase_Mapping', 'A');
law 'a property with a named value', @named, -> $s, $p, $want { all-ways($s.ord, $p, $want) };
law 'Numeric_Value is an Int, a Rat or NaN', (('½', 1/2), ('⅓', 1/3), ('⅒', 1/10), ('1', 1), ('ↇ', 50000), ('a', NaN), ('!', NaN)), -> $s, $want { my $v = $s.uniprop('Numeric_Value'); my $u = unival($s);
    $want === NaN ?? $v === NaN && $u === NaN !! equal($v, $want) && equal($u, $want) && $v.WHAT === $want.WHAT && $u.WHAT === $want.WHAT && $s.unival.WHAT === $want.WHAT && $s.ord.unival.WHAT === $want.WHAT };
law 'the case methods on ligatures',               (('ﬀ', 'ﬀ', 'Ff', 'FF', 'ff'), ('ﬆ', 'ﬆ', 'St', 'ST', 'st'), ('ß', 'ß', 'Ss', 'SS', 'ss')), -> $s, $lc, $tc, $uc, $fc { ('lc' => same-str($s.lc, $lc), 'tc' => same-str($s.tc, $tc), 'uc' => same-str($s.uc, $uc), 'fc' => same-str($s.fc, $fc)) };
law 'uniprops of two characters, and a short name', (('Script', 'sc'), ('General_Category', 'gc'), ('Block', 'blk')), -> $p, $short { alike(("\x[1000]", "\x[100]")».uniprop($p).List, "\x[1000]\x[100]".uniprops($p).List) && alike("\x[1000]\x[100]".uniprops('Script').List, ('Myanmar', 'Latin')) && same('a'.uniprop($short), 'a'.uniprop($p)) };

# Names.
my @names = 0x30 => 'DIGIT ZERO', 0x00 => '<control-0000>', 0x80 => '<control-0080>', 0x378 => '<reserved-0378>', 0x10FFFF => '<noncharacter-10FFFF>', 0xFDD0 => '<noncharacter-FDD0>', 0x1FFFE => '<noncharacter-1FFFE>', 0xD4DB => 'HANGUL SYLLABLE PWILH', 0xAC00 => 'HANGUL SYLLABLE GA',
    0x4FFE => 'CJK UNIFIED IDEOGRAPH-4FFE', 0xE000 => '<private-use-E000>', 0xD800 => '<surrogate-D800>', -1 => '<illegal>', -5 => '<illegal>', -0x20 => '<illegal>';
law 'the name or the label of a code point',       @names.map({ (.key, .value) }).List, -> $c, $name { ('method' => same-str($c.uniname, $name), 'sub' => same-str(uniname($c), $name), 'string' => $c < 0 || !as-string($c).defined || same-str($c.chr.uniname, $name) && same-str(uniname($c.chr), $name)) };
law 'the two ways to write a name, and the empty string', (1,), -> $ { alike(uninames('AB').List, ('LATIN CAPITAL LETTER A', 'LATIN CAPITAL LETTER B')) && alike('AB'.uninames.List, ('LATIN CAPITAL LETTER A', 'LATIN CAPITAL LETTER B')) && uniname('') === Nil && ''.uniname === Nil && uninames('').elems == 0 && ''.uninames.elems == 0
    && unival('') === Nil && ''.unival === Nil && univals('').elems == 0 && ''.univals.elems == 0 && uniprop('') === Nil && ''.uniprop === Nil && ''.uniprops.elems == 0 && unimatch('', 'Nd') === Nil && ''.unimatch('Nd') === Nil };
law 'each of these refuses a type object',         ((Str, Int) X (&uniname, &unival, &uniprop, { $_.uniname }, { $_.unival }, { $_.uniprop }, { unimatch($_, 'Latin') }, { .unimatch('Latin') })).List, -> ($t, &f) { throws-a({ f($t) }, X::Multi::NoMatch) };
law 'a reserved character in a comment harms nothing', ('#򫳞', "#򫳞\n5", "5 #\x[378]"), -> $p { use MONKEY-SEE-NO-EVAL; !exception-of({ EVAL $p }).defined };

# What Rakudo has only in part: the properties of Roast that are marked todo there.
my @more = ('¶', 'Unicode_1_Name', 'PARAGRAPH SIGN'), ("\x0BD7", 'Indic_Positional_Category', 'Right'), ('a', 'Indic_Positional_Category', 'NA'), ('ß', 'Simple_Uppercase_Mapping', 'ß'), ('ß', 'Simple_Lowercase_Mapping', 'ß'), ('ß', 'Simple_Titlecase_Mapping', 'ß'), ('ﬆ', 'Case_Folding', 'st'), ('ᄁ', 'Jamo_Short_Name', 'GG'),
    ('(', 'Bidi_Paired_Bracket', ')'), ('(', 'Bidi_Paired_Bracket_Type', 'o'), (')', 'Bidi_Paired_Bracket_Type', 'c'), ('a', 'Bidi_Paired_Bracket_Type', 'n'), ('ᆨ', 'NFC_Quick_Check', 'Maybe'), ('都', 'NFC_Quick_Check', 'Yes'), ("\x3094", 'NFD_Quick_Check', 'No'), ('a', 'NFD_Quick_Check', 'Yes'),
    ('a', 'NFKC_Quick_Check', 'Yes'), ("\x00C0", 'NFKD_Quick_Check', 'No'), ('a', 'NFKD_Quick_Check', 'Yes'), ("\x11052", 'Indic_Syllabic_Category', 'Brahmi_Joining_Number'), ('a', 'Indic_Syllabic_Category', 'Other'), (' ', 'Canonical_Combining_Class', 'Not_Reordered'), ("\x1F3FD", 'Emoji_All', True), ('🐧', 'Emoji_All', True), ('a', 'Emoji_All', False);
my @by-number = (0x0374, 'NFC_Quick_Check', 'No'), (0x0340, 'NFKC_Quick_Check', 'No');
law 'the properties that few implementations know', (|@more.map({ (.[0].ord, .[1], .[2]) }), |@by-number).List, -> $c, $p, $want { alike($c.uniprop($p), $want) && alike(uniprop($c, $p), $want) };
law 'a character is in its block, however the name is written', ((0x1F4A9, 'Miscellaneous_Symbols_And_Pictographs'), (0x5E4, 'Hebrew'), (0x20AC, 'Currency_Symbols'), (0x2500, 'Box_Drawing')), -> $c, $b { my @ways = $b, $b.subst('_', '', :g), $b.subst('_', '', :g).lc;
    ('yes' => so(@ways.map({ $c.unimatch($_) === True && $c.chr.unimatch($_) === True && unimatch($c.chr, $_) === True && unimatch($c, $_) === True }).all), 'no' => so(@ways.map({ 'A'.unimatch($_) === False && 0x41.unimatch($_) === False }).all)) };

done-laws;
