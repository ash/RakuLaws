# Laws behind roast/S32-str/encode.t, utf8-c8.t, gb2312-encode-decode.t, gb18030-encode-decode.t, shiftjis-encode-decode.t,
# windows-1251-windows-1252-encode-decode.t, Collation.t and uniparse.t: the bytes of the code pages from their published tables,
# replacements, bytes that cannot be decoded, names that are aliases, and the levels of a collation.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub blob(*@b) { Blob.new(|@b.flat) }
my @s = strings(:n(60));

# Tables of code point and bytes
my %gb2312 = 24196 => (215, 175), 29983 => (201, 250), 26195 => (207, 254), 26790 => (195, 206), 36855 => (195, 212), 34676 => (186, 251), 34678 => (181, 251), 65292 => (163, 172), 26395 => (205, 251), 24093 => (181, 219), 26149 => (180, 186), 24515 => (208, 196), 25176 => (205, 208), 26460 => (182, 197), 40515 => (190, 233), 12290 => (161, 163);
my %gb18030 = |%gb2312, 27988 => (228, 177), 38451 => (209, 244), 27743 => (189, 173), 22836 => (205, 183), 22812 => (210, 185), 10 => (10,), 175 => (129, 48, 133, 52), 426 => (129, 48, 156, 48), 51981 => (131, 51, 246, 52), 36684 => (222, 71), 55172 => (131, 54, 187, 53), 54 => (54,), 100 => (100,), 55107 => (131, 54, 181, 48);
# The upper halves of the two Windows code pages, from 0x80, as Unicode publishes them; -1 is a byte with no character.
my @cp1252 = |(0x20AC, -1, 0x201A, 0x192, 0x201E, 0x2026, 0x2020, 0x2021, 0x2C6, 0x2030, 0x160, 0x2039, 0x152, -1, 0x17D, -1, -1, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2013, 0x2014, 0x2DC, 0x2122, 0x161, 0x203A, 0x153, -1, 0x17E, 0x178), |(0xA0 .. 0xFF);
my @cp1251 = |(0x402, 0x403, 0x201A, 0x453, 0x201E, 0x2026, 0x2020, 0x2021, 0x20AC, 0x2030, 0x409, 0x2039, 0x40A, 0x40C, 0x40B, 0x40F, 0x452, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2013, 0x2014, -1, 0x2122, 0x459, 0x203A, 0x45A, 0x45C, 0x45B, 0x45F),
    |(0xA0, 0x40E, 0x45E, 0x408, 0xA4, 0x490, 0xA6, 0xA7, 0x401, 0xA9, 0x404, 0xAB, 0xAC, 0xAD, 0xAE, 0x407, 0xB0, 0xB1, 0x406, 0x456, 0x491, 0xB5, 0xB6, 0xB7, 0x451, 0x2116, 0x454, 0xBB, 0x458, 0x405, 0x455, 0x457), |(0x410 .. 0x44F);
my %pages = 'windows-1252' => @cp1252, 'windows-1251' => @cp1251;
law 'windows-1252 and windows-1251: each byte above 0x7F is the character the published table gives', (<windows-1252 windows-1251> X (0x80 .. 0xFF)).List, -> $enc, $b { my $cp = %pages{$enc}[$b - 0x80];
    $cp < 0 || equal(blob($b).decode($enc).ord, $cp) && alike($cp.chr.encode($enc).list.List, ($b,)) };
law 'a text of any bytes of a Windows code page, decoded and encoded by the table', (^120).map({ my $enc = one-of(<windows-1252 windows-1251>); my @b = (^(1 + rnd(20))).map({ rnd(256) }).grep({ $_ < 0x80 || %pages{$enc}[$_ - 0x80] > 0 }).grep(* != 13).eager.List; ($enc, @b.item) }), -> $enc, @b { my @cp = @b.map({ $_ < 0x80 ?? $_ !! %pages{$enc}[$_ - 0x80] });
    ('decode' => alike(blob(@b).decode($enc).ords.List, @cp.List), 'encode' => alike(chrs(|@cp).encode($enc).list.List, @b.List)) };
# Characters of four bytes in gb18030 are encoded here only in one long text: Rakudo writes past the end of its buffer when one comes late
# in a short text, and may crash. They are decoded in any.
law 'gb2312 and gb18030: texts of characters whose bytes are known', (|(^200).map({ my $enc = one-of(<gb2312 gb18030>); my @k = ($enc eq 'gb2312' ?? %gb2312 !! %gb18030).keys.sort({ .Int }); ($enc, [(^(1 + rnd(8))).map({ one-of(@k).Int })]) }), ('gb18030', [27988, 38451, 27743, 22836, 22812, 10, 175, 426, 51981, 36684, 55172, 54, 100, 55107])).List, -> $enc, @cp { my %t := $enc eq 'gb2312' ?? %gb2312 !! %gb18030; my @b = @cp.map({ |%t{$_} });
    ('encode' => so(@cp != 14 && @cp.grep({ %t{$_}.elems == 4 })) || alike(chrs(|@cp).encode($enc).list.List, @b.List), 'decode' => alike(blob(@b).decode($enc).ords.List, @cp.List)) };
law 'windows-932 round-trips each character of its first rows, from U+3000 on, in two bytes', (0x3000, 0x3001, 0x3002, 0xFF0C, 0xFF0E, 0x30FB, |(0x3041 .. 0x3093), |(0x30A1 .. 0x30F6), |(0x391 .. 0x3A9).grep(* != 0x3A2), |(0x410 .. 0x44F)), -> $c { my $b = $c.chr.encode('windows-932'); equal($b.elems, 2) && equal($b.decode('windows-932').ord, $c) };
law 'hiragana in windows-932 are 82 9F and on', (0x3041 .. 0x3093), -> $c { alike($c.chr.encode('windows-932').list.List, (0x82, 0x9F + $c - 0x3041)) };

# Replacements
law 'a character the encoding does not have: refused, or replaced by ? or by the text given, which may be empty', (('å', 'ascii'), ('☃', 'latin-1'), ('☃', 'windows-1252'), ('日', 'ascii'), ('Ж', 'windows-1252'), ('𝄞', 'latin-1')), -> $c, $enc { my &there = { .decode($enc) };
    ('refused' => throws-a({ $c.encode($enc) }) && throws-a({ "a{$c}b".encode($enc) }), '?' => same-str(there("a{$c}b".encode($enc, :replacement)), 'a?b') && same-str(there($c.encode($enc, :replacement)), '?'), 'empty' => same-str(there($c.encode($enc, :replacement(''))), '') && same-str(there("a{$c}b".encode($enc, :replacement(''))), 'ab'), 'text' => same-str(there("$c$c".encode($enc, :replacement('XXX'))), 'XXXXXX')) };
law 'gb18030 replaces what it does not have by a text, which may itself be of two-byte characters', (('ABCD', "\x[2222]"), ("(\x[672A]\x[77E5]\x[5B57]\x[7B26]!)", "\x[2222]"), ('', "\x[2222]")), -> $r, $c { my $text = "\x[76FC]\x[671B]\x[7740]"; my $b = $text.encode('gb18030', :replacement($r)); same-str($b.decode('gb18030'), $text) && same-str("{$text}abc".encode('gb18030', :replacement($r)).decode('gb18030'), "{$text}abc") };
law 'a byte that windows-932 cannot decode is refused, or replaced, also after CR and before any text', triples-of(('', "\r", 'a', "\n", 'xy'), ('hello', "\nhello", '?'), ('', 'abc', "\n", 'z')), -> $before, $r, $after { my $b = blob(|$before.encode('windows-932').list, 0xA0, |$after.encode('windows-932').list);
    ('replaced' => same-str($b.decode('windows-932', :replacement($r)), $before ~ $r ~ $after), 'refused' => throws-a({ $b.decode('windows-932') })) };
law 'a first byte with no second one is refused by the two-byte encodings', (('windows-932', 0x93), ('windows-932', 0x82), ('gb2312', 0xD7), ('gb18030', 0xD7), ('gb18030', 0x81)), -> $enc, $b { throws-a({ blob($b).decode($enc) }) && throws-a({ blob(0x41, $b).decode($enc) }) };

# Unicode encodings
law 'ASCII gives a blob8 of the ords, and utf8 a utf8', ascii-strings(:n(60)), -> $x { my $b = $x.encode('ASCII'); $b ~~ blob8 && alike($b, blob8.new(|$x.ords)) && $b eqv blob8.new(|$x.ords) && $x.encode ~~ utf8 };
law 'noncharacters and the last code points are encoded in utf8 and come back', (0xFFFE, 0xFFFF, 0xFDD0, 0xFDEF, 0xEFFFF, 0x1FFFE, 0x10FFFF, 0xE000, 0xF8FF), -> $c { my $x = $c.chr; my $b = $x.encode('utf-8'); same-str($b.decode, $x) && equal($b.elems, $c > 0xFFFF ?? 4 !! 3) && $b.decode.ord == $c };
law 'utf-16 by its byte order mark: either order, and the mark is no text', @s.grep(*.chars).List, -> $x { my @u = $x.encode('utf16').list; my @le = 0xFF, 0xFE, |@u.map({ |($_ +& 255, $_ +> 8) }); my @be = 0xFE, 0xFF, |@u.map({ |($_ +> 8, $_ +& 255) }); same-str(Buf.new(@le).decode('utf-16'), $x) && same-str(Buf.new(@be).decode('utf-16'), $x) };
law 'ASCII read as utf16le or utf16be is half as many characters, of two bytes each', ('bark bark bark', 'abcd', 'Hello, World', 'zz'), -> $x { my @b = $x.ords; alike($x.encode.decode('utf16le').ords.List, @b.map(-> $a, $b { $b * 256 + $a }).List) && alike($x.encode.decode('utf16be').ords.List, @b.map(-> $a, $b { $a * 256 + $b }).List) };

# utf8-c8: a byte that cannot be decoded is one character, whatever is around it.
my @bad = (0xFE, 0xFF, 0xFD, 0xFC, 0xC0, 0x80, 0xE9).List;
law 'utf8-c8: each byte that is no UTF-8 is one character, at either end and next to another', (|(([65], [0xFE, 0xFD], [90]), ([65, 66], [0xFC], []), ([0x4C], [0xE9], [0x6F, 0x6E]), ([], [0xFE], [])), |(^150).map({ ([(^rnd(4)).map({ 97 + rnd(26) })], [(^(1 + rnd(3))).map({ one-of((0xFE, 0xFF, 0xFD, 0xFC, 0xC0)) })], [(^rnd(4)).map({ 65 + rnd(26) })]) })), -> @l, @m, @r { my $x = blob(@l, @m, @r).decode('utf8-c8');
    ('chars' => equal($x.chars, @l + @m + @r), 'before' => same-str($x.substr(0, +@l), chrs(|@l)), 'after' => same-str($x.substr(@l + @m), chrs(|@r)), 'middle' => equal($x.substr(+@l, +@m).chars, +@m), 'bytes' => alike($x.encode('utf8-c8').list.List, (|@l, |@m, |@r).List)) };
my @around = (('', ''), ("\r", "\n"), ("\x[D55C]", "\x[11AF]"), ('', "\x[20E7]"), ('', "\x[200D]"), ('', "\x[E33]"), ('!', ''), ("\x[1CF6]", ''), ("\x[1FAEB]\x[200D]", "\x[200D]\x[1FACC]"), ("\x[1F1EF]", "\x[1F1F5]"), ("\x[11941]\x[11A88]", '!'), ("\x[9CD]\x[303]", "\x[1B99]"), ('a', "\x[301]")).List;
law 'and it never joins the characters beside it: no mark, no joiner, no half of a pair', (@around X @bad.grep(* > 0xF0)).map(-> ($a, $b) { (|$a, $b) }).List, -> $l, $r, $b { my $t = Buf.new($b).decode('utf8-c8'); my $n = $l.chars + 1 + $r.chars;
    ('joined' => equal(($l ~ $t ~ $r).chars, $n), 'alone' => equal($t.chars, 1), 'two' => equal(Buf.new($b, 0xE1).decode('utf8-c8').chars, 2)) };
law 'a CR and an LF with a bad byte between them are three characters', @bad, -> $b { equal(Buf.new(0x0D, $b, 0x0A).decode('utf8-c8').chars, 3) };
law 'regexes and subst see the characters beside a bad byte', pairs-of((0xFF, 0xFE, 0xFD), ('L', 'a', 'é')), -> $b, $c { my $t = Buf.new($b).decode('utf8-c8');
    ('end' => ~(($c ~ $t) ~~ /$c/) eq $c, 'both' => ~(($t ~ $c ~ $t) ~~ /$c/) eq $c, 'start' => ~(($t ~ $c) ~~ /$c/) eq $c, 'subst' => equal("$t$c$t".subst($c, $c).chars, 3) && equal("$t$c$t".subst($c, 'xy').chars, 4)) };

# Names
my @aliases = 'BEL' => 0x7, 'BELL' => 0x1F514, 'NULL' => 0x0, 'BACKSPACE' => 0x8, 'LINE FEED' => 0xA, 'ESCAPE' => 0x1B, 'DELETE' => 0x7F, 'NO-BREAK SPACE' => 0xA0, 'BLACK HEART SUIT' => 0x2665, 'LATIN SMALL LETTER A' => 0x61, 'SPACE' => 0x20, 'ZWJ' => 0x200D;
law 'uniparse takes the aliases of control characters, with commas and white space anywhere', lists-of(@aliases.List, :n(80), :max(4)).grep(*.elems).map({ $_, one-of((', ', ' , ', ',  ', ',')), one-of(('', ' ', '   ')), one-of(('', ',', ', ', ' ,  ')) }).map(*.List).List, -> $l, $sep, $pad, $extra { my $want = chrs(|$l.map(*.value)); my $t = $pad ~ $l.map(*.key).join($sep) ~ $pad;
    ('sub' => same-str(uniparse($t), $want), 'method' => same-str($t.uniparse, $want), 'a comma more' => same-str(uniparse($t ~ $extra), $want) && same-str(uniparse($extra ~ $t), $want)) };

# Collation: base letters first, then marks, then case; a level that is reversed turns only itself round.
my %rank = 'a' => ('a', 0, 0), 'A' => ('a', 0, 1), 'á' => ('a', 1, 0), 'Á' => ('a', 1, 1), 'ó' => ('o', 1, 0), 'o' => ('o', 0, 0), 'O' => ('o', 0, 1), 'z' => ('z', 0, 0), 't' => ('t', 0, 0), 'ṫ' => ('t', 1, 0), '1' => ('1', 0, 0), 'b' => ('b', 0, 0), 'B' => ('b', 0, 1);
sub ordered(@l, $s, $t) { @l.sort(-> $x, $y { my ($a, $b) = %rank{$x}, %rank{$y}; ($a[0] leg $b[0]) || ($s > 0 ?? $a[1] <=> $b[1] !! $b[1] <=> $a[1]) || ($t > 0 ?? $a[2] <=> $b[2] !! $b[2] <=> $a[2]) }).List }
my @letters = (|lists-of(%rank.keys.sort.List, :n(80), :max(9)), [<a á A Á ó 1 z t ṫ>]).map({ [.unique] }).List;
law 'collate of letters: by letter, then by mark, then by case', @letters, -> @l { my $*COLLATION = Collation.new; alike(@l.collate.List, ordered(@l, 1, 1)) };
law 'with the levels of marks and case reversed, those two come the other way round', @letters, -> @l { my $*COLLATION = Collation.new; $*COLLATION.set(secondary => -1, tertiary => -1); alike(@l.collate.List, ordered(@l, -1, -1)) };
law 'ø is after o and its marks, and before the next letter', ('o', 'ó', 'ø', 't', 'ṫ', 'z').rotor(2 => -1).List, -> $p { ($p[0] coll $p[1]) === Less && ($p[1] coll $p[0]) === More };
law 'a sequence that begins with the same characters is ordered by what follows: woman facepalming before man facepalming', (("\c[woman facepalming]", "\c[man facepalming]"),), -> $w, $m { ($w coll $m) === Less && ($m coll $w) === More };
law 'with only the quaternary level reversed, coll is the order of code points backwards', pairs-of(<a A o b C c z Z>, <a A o b C c z Z>), -> $x, $y { my $*COLLATION = Collation.new; $*COLLATION.set(:primary(0), :secondary(0), :tertiary(0), :quaternary(-1)); ($x coll $y) === ($y leg $x) };
# The two that an engine is known to get wrong, on their own.
law 'windows-1251 has no accented Latin letters, so it refuses them', ('é', 'à', 'ü', 'ñ', 'Ä', 'ÿ'), -> $c { throws-a({ $c.encode('windows-1251') }) && same-str("a{$c}b".encode('windows-1251', :replacement).decode('windows-1251'), 'a?b') };
law 'an empty replacement of a byte that cannot be decoded leaves nothing', pairs-of(('', 'a', 'xy'), ('', 'abc', "\n")), -> $l, $r { same-str(blob(|$l.ords, 0xA0, |$r.ords).decode('windows-932', :replacement('')), $l ~ $r) };

done-laws;
