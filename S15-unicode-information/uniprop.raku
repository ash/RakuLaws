# Laws behind roast/S15-unicode-information/uniprop.t
# Not covered: the properties Roast marks as not yet implemented in MoarVM (Unicode_1_Name, Jamo_Short_Name, the Indic
# and paired-bracket properties, the Simple_ case mappings, Emoji_All)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Code points from all over, all of them assigned long ago; surrogates are left out, since no string can hold one.
my @ranges = 0x00 .. 0x7F, 0x80 .. 0x17F, 0x180 .. 0x24F, 0x250 .. 0x2FF, 0x300 .. 0x36F, 0x370 .. 0x3FF, 0x400 .. 0x52F, 0x5B0 .. 0x5F2, 0x600 .. 0x6FF,
    0x900 .. 0x977, 0xE01 .. 0xE5B, 0xF00 .. 0xF6C, 0x1100 .. 0x11FF, 0x1360 .. 0x137C, 0x16EE .. 0x16F0, 0x1D00 .. 0x1DBF, 0x1E00 .. 0x1EFF, 0x1F00 .. 0x1FFE, 0x2000 .. 0x206F,
    0x2070 .. 0x209C, 0x20A0 .. 0x20B9, 0x20D0 .. 0x20F0, 0x2100 .. 0x218B, 0x2190 .. 0x23FF, 0x2460 .. 0x27BF, 0x27C0 .. 0x2BFF, 0x3000 .. 0x30FF, 0x4E00 .. 0x4EFF,
    0xA640 .. 0xA69D, 0xAC00 .. 0xACFF, 0xF900 .. 0xFA6D, 0xFB00 .. 0xFB4F, 0xFE00 .. 0xFE6F, 0xFF01 .. 0xFFEE, 0x10400 .. 0x1044F, 0x1D15E .. 0x1D1DD, 0x1D400 .. 0x1D7FF, 0x1F300 .. 0x1F64F;
my @cps = (|@ranges.map({ my $r = $_; |(^20).map({ $r.min + rnd($r.elems) }) }), |(0x00 .. 0x7F)).grep({ .uniprop ne 'Cn' && $_ != 0xFEFF }).unique.eager.list;
# Those that are still themselves as a one-character string.
my @chars = @cps.grep({ .chr.ord == $_ }).list;
my @strs = (^100).map({ (^rnd(7)).map({ one-of(@chars) }).chrs }).list;
sub letter-of($c) { $c.uniprop.substr(0, 1) }

# How the properties are asked for
law 'uniprop with no property named is the General_Category', @cps, -> $c { my $g = $c.uniprop;
    ('General_Category' => same-str($c.uniprop('General_Category'), $g), 'gc' => same-str($c.uniprop('gc'), $g), 'sub' => same-str(uniprop($c), $g),
     'two letters' => ?($g ~~ /^ <[A..Z]> <[a..z]> $/)) };
my @long  = <General_Category Script Block Age Bidi_Class East_Asian_Width Line_Break Word_Break Sentence_Break Grapheme_Cluster_Break Numeric_Type Decomposition_Type>;
my @flags = <Alphabetic Uppercase Lowercase White_Space Math Dash Hex_Digit ASCII_Hex_Digit ID_Start ID_Continue Diacritic Ideographic Quotation_Mark Bidi_Mirrored Cased Case_Ignorable
    Grapheme_Extend Grapheme_Base Default_Ignorable_Code_Point Extender Soft_Dotted Terminal_Punctuation Pattern_Syntax Pattern_White_Space>;
law 'a string is asked about its first code point, with the same answer as the number', pairs-of(@chars, (|@long, |@flags)), -> $c, $p {
    ('method' => same($c.chr.uniprop($p), $c.uniprop($p)), 'sub' => same(uniprop($c.chr, $p), uniprop($c, $p)), 'longer string' => same(($c.chr ~ 'x').uniprop($p), ($c.chr ~ 'x').ord.uniprop($p))) };
law 'uniprops asks about every code point of a string', pairs-of(@strs, <General_Category Script Alphabetic>), -> $s, $p {
    ('method' => alike($s.uniprops($p).List, $s.ords.map(*.uniprop($p)).List), 'sub' => alike(uniprops($s, $p).List, $s.uniprops($p).List), 'category' => alike($s.uniprops.List, $s.ords.map(*.uniprop).List)) };
law 'a binary property is a Bool, and the others are strings', pairs-of(@cps, (0 .. 11)), -> $c, $i { $c.uniprop(@flags[$i]).WHAT === Bool && $c.uniprop(@long[$i]).WHAT === Str };
my @short = <gc General_Category sc Script blk Block age Age bc Bidi_Class ea East_Asian_Width lb Line_Break WB Word_Break SB Sentence_Break GCB Grapheme_Cluster_Break
    nt Numeric_Type dt Decomposition_Type ccc Canonical_Combining_Class na Name hst Hangul_Syllable_Type>.pairup.list;
my @short-flags = <Alpha Alphabetic Upper Uppercase Lower Lowercase space White_Space Hex Hex_Digit AHex ASCII_Hex_Digit IDS ID_Start IDC ID_Continue Dia Diacritic Ideo Ideographic
    QMark Quotation_Mark Bidi_M Bidi_Mirrored CI Case_Ignorable Gr_Ext Grapheme_Extend Gr_Base Grapheme_Base DI Default_Ignorable_Code_Point Ext Extender SD Soft_Dotted
    Term Terminal_Punctuation STerm Sentence_Terminal Pat_Syn Pattern_Syntax Pat_WS Pattern_White_Space CWU Changes_When_Uppercased CWL Changes_When_Lowercased>.pairup.list;
law 'the short name of a property is the property', pairs-of(@cps, @short), -> $c, $p { same($c.uniprop($p.key), $c.uniprop($p.value)) };
law 'the short name of a binary property is the property', pairs-of(@cps, @short-flags, :n(600)), -> $c, $p { same($c.uniprop($p.key), $c.uniprop($p.value)) };
law 'an empty string has no properties, and a type object takes no such question', (Int, Str), -> $t {
    ''.uniprop === Nil && uniprop('') === Nil && ''.uniprops.elems == 0 && throws-a({ $t.uniprop }, X::Multi::NoMatch) && throws-a({ uniprop($t) }, X::Multi::NoMatch) };

# General_Category and the regexes
law 'a character matches its own category in a regex, and that category only', @chars, -> $c { my $g = $c.uniprop; my $s = $c.chr;
    my $other = one-category-but($g);
    ('its own' => ?($s ~~ /^<:gc($g)>$/), 'not another' => !($s ~~ /^<:gc($other)>$/)) };
sub one-category-but($g) { $g eq 'Lu' ?? 'Ll' !! 'Lu' }
law 'the category properties of a regex are the categories', @chars, -> $c { my $g = $c.uniprop; my $s = $c.chr;
    ('Lu' => ?($s ~~ /^<:Lu>$/) == ($g eq 'Lu'), 'Ll' => ?($s ~~ /^<:Ll>$/) == ($g eq 'Ll'), 'Lt' => ?($s ~~ /^<:Lt>$/) == ($g eq 'Lt'), 'Lm' => ?($s ~~ /^<:Lm>$/) == ($g eq 'Lm'),
     'Lo' => ?($s ~~ /^<:Lo>$/) == ($g eq 'Lo'), 'Mn' => ?($s ~~ /^<:Mn>$/) == ($g eq 'Mn'), 'Nd' => ?($s ~~ /^<:Nd>$/) == ($g eq 'Nd'), 'No' => ?($s ~~ /^<:No>$/) == ($g eq 'No'),
     'Pd' => ?($s ~~ /^<:Pd>$/) == ($g eq 'Pd'), 'Po' => ?($s ~~ /^<:Po>$/) == ($g eq 'Po'), 'Sm' => ?($s ~~ /^<:Sm>$/) == ($g eq 'Sm'), 'Sc' => ?($s ~~ /^<:Sc>$/) == ($g eq 'Sc'),
     'Zs' => ?($s ~~ /^<:Zs>$/) == ($g eq 'Zs'), 'Cc' => ?($s ~~ /^<:Cc>$/) == ($g eq 'Cc'), 'Cf' => ?($s ~~ /^<:Cf>$/) == ($g eq 'Cf')) };
law 'a one-letter category is the union of its two-letter ones', @chars, -> $c { my $l = letter-of($c); my $s = $c.chr;
    ('L' => ?($s ~~ /^<:L>$/) == ($l eq 'L'), 'M' => ?($s ~~ /^<:M>$/) == ($l eq 'M'), 'N' => ?($s ~~ /^<:N>$/) == ($l eq 'N'), 'P' => ?($s ~~ /^<:P>$/) == ($l eq 'P'),
     'S' => ?($s ~~ /^<:S>$/) == ($l eq 'S'), 'Z' => ?($s ~~ /^<:Z>$/) == ($l eq 'Z'), 'C' => ?($s ~~ /^<:C>$/) == ($l eq 'C')) };
law 'a negated property is the complement',  @chars, -> $c { my $s = $c.chr;
    ('L' => ?($s ~~ /^<:!L>$/) != ?($s ~~ /^<:L>$/), '-' => ?($s ~~ /^<-:L>$/) != ?($s ~~ /^<:L>$/), 'Alphabetic' => ?($s ~~ /^<:!Alphabetic>$/) != ?($s ~~ /^<:Alphabetic>$/),
     '+' => ?($s ~~ /^<:L + :Nd>$/) == ?($s ~~ /^[<:L>|<:Nd>]$/), 'minus' => ?($s ~~ /^<:L - :Lu>$/) == (letter-of($c) eq 'L' && $c.uniprop ne 'Lu')) };
law 'a property in a regex is the property uniprop reads', @chars, -> $c { my $s = $c.chr;
    ('Alphabetic' => ?($s ~~ /^<:Alphabetic>$/) == $c.uniprop('Alphabetic'), 'White_Space' => ?($s ~~ /^<:White_Space>$/) == $c.uniprop('White_Space'),
     'Uppercase' => ?($s ~~ /^<:Uppercase>$/) == $c.uniprop('Uppercase'), 'Math' => ?($s ~~ /^<:Math>$/) == $c.uniprop('Math'),
     'Script<Latin>' => ?($s ~~ /^<:Script<Latin>>$/) == ($c.uniprop('Script') eq 'Latin'), 'Script<Greek>' => ?($s ~~ /^<:Script<Greek>>$/) == ($c.uniprop('Script') eq 'Greek')) };
law 'the character classes go by category',  @chars, -> $c { my $s = $c.chr; my $g = $c.uniprop; my $l = letter-of($c);
    ('\d' => ?($s ~~ /^\d$/) == ($g eq 'Nd'), '\w' => ?($s ~~ /^\w$/) == ($l eq 'L' || $g eq 'Nd' || $s eq '_'), 'alpha' => ?($s ~~ /^<alpha>$/) == ($l eq 'L' || $s eq '_'),
     'alnum' => ?($s ~~ /^<alnum>$/) == ?($s ~~ /^\w$/), 'digit' => ?($s ~~ /^<digit>$/) == ?($s ~~ /^\d$/), 'upper' => ?($s ~~ /^<upper>$/) == ($g eq 'Lu'), 'lower' => ?($s ~~ /^<lower>$/) == ($g eq 'Ll'),
     'cntrl' => ?($s ~~ /^<cntrl>$/) == ($g eq 'Cc'), 'space' => ?($s ~~ /^<space>$/) == ?($s ~~ /^\s$/), 'xdigit' => ?($s ~~ /^<xdigit>$/) == $c.uniprop('ASCII_Hex_Digit') || $c > 0x7F) };
law '\s is White_Space, made of \h and \v',   @chars, -> $c { my $s = $c.chr;
    ('\s' => ?($s ~~ /^\s$/) == $c.uniprop('White_Space'), 'either' => ?($s ~~ /^\s$/) == (?($s ~~ /^\h$/) || ?($s ~~ /^\v$/)), 'not both' => !($s ~~ /^\h$/ && $s ~~ /^\v$/),
     'capitals' => ?($s ~~ /^\S$/) != ?($s ~~ /^\s$/) && ?($s ~~ /^\D$/) != ?($s ~~ /^\d$/) && ?($s ~~ /^\W$/) != ?($s ~~ /^\w$/)) };

# Derived properties, by the derivations in DerivedCoreProperties.txt
sub has-prop($c, $p) { $c.uniprop($p) }
law 'Uppercase, Lowercase, Alphabetic and Math are a category and an Other_ property', @cps, -> $c { my $g = $c.uniprop;
    ('Uppercase' => has-prop($c, 'Uppercase') == ($g eq 'Lu' || has-prop($c, 'Other_Uppercase')), 'Lowercase' => has-prop($c, 'Lowercase') == ($g eq 'Ll' || has-prop($c, 'Other_Lowercase')),
     'Alphabetic' => has-prop($c, 'Alphabetic') == (has-prop($c, 'Uppercase') || has-prop($c, 'Lowercase') || $g eq 'Lt' | 'Lm' | 'Lo' | 'Nl' || has-prop($c, 'Other_Alphabetic')).so,
     'Math' => has-prop($c, 'Math') == ($g eq 'Sm' || has-prop($c, 'Other_Math'))) };
law 'Cased is Lowercase, Uppercase or titlecase', @cps, -> $c { $c.uniprop('Cased') == ($c.uniprop('Lowercase') || $c.uniprop('Uppercase') || $c.uniprop eq 'Lt') };
law 'ID_Start and ID_Continue by their derivation', @cps, -> $c { my $g = $c.uniprop;
    my $out = $c.uniprop('Pattern_Syntax') || $c.uniprop('Pattern_White_Space');
    my $start = (letter-of($c) eq 'L' || $g eq 'Nl' || $c.uniprop('Other_ID_Start')) && !$out;
    ('ID_Start' => $c.uniprop('ID_Start') == $start, 'ID_Continue' => $c.uniprop('ID_Continue') == (($start || $g eq 'Mn' | 'Mc' | 'Nd' | 'Pc' || $c.uniprop('Other_ID_Continue')) && !$out).so) };
law 'Grapheme_Extend is the marks that do not take space, and some others', @cps, -> $c { $c.uniprop('Grapheme_Extend') == ($c.uniprop eq 'Me' | 'Mn' || $c.uniprop('Other_Grapheme_Extend')).so };
law 'ASCII_Hex_Digit is Hex_Digit within ASCII', @cps, -> $c { $c.uniprop('ASCII_Hex_Digit') == ($c.uniprop('Hex_Digit') && $c < 0x80) };

# Case
law 'the case mapping properties are what uc, lc and tc do', @chars, -> $c { my $s = $c.chr;
    ('Uppercase_Mapping' => same-str($c.uniprop('Uppercase_Mapping'), $s.uc), 'Lowercase_Mapping' => same-str($c.uniprop('Lowercase_Mapping'), $s.lc), 'Titlecase_Mapping' => same-str($c.uniprop('Titlecase_Mapping'), $s.tc)) };
law 'the Changes_When_ properties say whether the case mapping of the NFD changes it', @chars, -> $c { my $d = $c.chr.NFD.Str;
    ('Uppercased' => $c.uniprop('Changes_When_Uppercased') == ($d.uc ne $d), 'Lowercased' => $c.uniprop('Changes_When_Lowercased') == ($d.lc ne $d), 'Casefolded' => $c.uniprop('Changes_When_Casefolded') == ($d.fc ne $d),
     'Casemapped' => $c.uniprop('Changes_When_Casemapped') == ($c.uniprop('Changes_When_Uppercased') || $c.uniprop('Changes_When_Lowercased') || $c.uniprop('Changes_When_Titlecased'))) };

# Other relations
law 'Numeric_Type Decimal is category Nd, and None is no Numeric_Value', @cps, -> $c { my $t = $c.uniprop('Numeric_Type');
    ('Decimal' => ($t eq 'Decimal') == ($c.uniprop eq 'Nd'), 'None' => ($t eq 'None') == is-nan($c.uniprop('Numeric_Value').Num), 'one of four' => $t eq any(<Decimal Digit Numeric None>)) };
law 'Hangul_Syllable_Type by arithmetic, and Grapheme_Cluster_Break agrees', ((^120).map({ 0xAC00 + rnd(11172) }), (^40).map({ 0x1100 + rnd(19) }), (^40).map({ 0x1161 + rnd(21) }), (^40).map({ 0x11A8 + rnd(27) })).map({ |$_ }).list, -> $c {
    my $want = $c < 0x1160 ?? 'L' !! $c < 0x11A8 ?? 'V' !! $c < 0xAC00 ?? 'T' !! ($c - 0xAC00) %% 28 ?? 'LV' !! 'LVT';
    ('hst' => same-str($c.uniprop('Hangul_Syllable_Type'), $want), 'GCB' => same-str($c.uniprop('Grapheme_Cluster_Break'), $want)) };
law 'the mirror of a mirror is the character', @cps.grep({ .uniprop('Bidi_Mirroring_Glyph') }).list, -> $c { my $m = $c.uniprop('Bidi_Mirroring_Glyph');
    ('back' => same-str($m.uniprop('Bidi_Mirroring_Glyph'), $c.chr), 'Bidi_Mirrored' => $c.uniprop('Bidi_Mirrored') && $m.uniprop('Bidi_Mirrored')) };
law 'every code point has a Block and a Script, assigned or not', (0, 0x378, 0x10FFFF, 0xFFFE, 0x40000, 0xE0080, |@cps.head(60)).list, -> $c { ?$c.uniprop('Block').chars && ?$c.uniprop('Script').chars };
law 'the code points next to each other in one block share it: a block is an interval', (^200).map({ my $b = one-of(@cps) div 16 * 16; ($b, $b + rnd(16)) }).list, -> $a, $b { same-str($a.uniprop('Block'), $b.uniprop('Block')) };
law 'a number far past the last code point does not crash uniprop', (0x110000, 0x99999999, 2 ** 31 - 1).list, -> $c { $c.uniprop.WHAT === Str };

table 'uniprop', pairs-of(@cps, (|@long, |@flags, 'Joining_Type', 'Joining_Group', 'Emoji', 'Emoji_Presentation', 'Emoji_Modifier', 'Numeric_Value'), :n(1500)), -> $c, $p { $c.uniprop($p) };

done-laws;
