# Laws behind roast/S32-str/encode.t, utf8-c8.t, gb2312-encode-decode.t, gb18030-encode-decode.t,
# shiftjis-encode-decode.t and windows-1251-windows-1252-encode-decode.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @s = strings;
my @a = ascii-strings;
my @latin = flat '', 'ö', 'ÀÉÎõü', 'straße', (^80).map({ (^rnd(9)).map({ (0x20 + rnd(0xE0)).chr }).grep({ .ord !~~ 0x7F .. 0x9F }).join });
my @bytes-items = [], [0], [255], [0xFE], [0xC3], [0xC3, 0xB6], [0xE2, 0x82], [0xF0, 0x9F, 0x98], [0xED, 0xA0, 0x80], [0xC0, 0x80],
    [0xE2, 0x82, 0xAC], [0xF0, 0x9D, 0x84, 0x9E], [0xF4, 0x90, 0x80, 0x80], [0xE0, 0x80, 0xAF], [65, 0xCC, 0x81];
# Half of them are text with a byte or two changed, so that most of each is UTF-8.
for ^200 {
    my @b = rnd(2) ?? (^rnd(9)).map({ rnd(3) ?? rnd(256) !! 65 + rnd(26) }) !! one-of(@s).encode.list;
    if @b && rnd(2) { @b[rnd(+@b)] = rnd(256) }
    @bytes-items.push: @b.Array.item;
}

# utf8
law 'decode undoes encode',                  @s, -> $x {
    ('default' => same-str($x.encode.decode, $x), 'utf8' => same-str($x.encode('utf8').decode('utf8'), $x),
     'utf-8' => same-str($x.encode('UTF-8').decode('utf-8'), $x)) };
law 'encode gives a utf8 Blob, of bytes',    @s, -> $x { my $b = $x.encode;
    $b ~~ utf8 && $b ~~ Blob && $b.list.all ~~ 0 .. 255 && alike($x.encode('utf8'), $b) };
law 'the number of utf8 bytes follows from the code points', @s, -> $x {
    equal($x.encode.elems, $x.ords.map({ $_ < 0x80 ?? 1 !! $_ < 0x800 ?? 2 !! $_ < 0x10000 ?? 3 !! 4 }).sum) && equal($x.encode.bytes, $x.encode.elems) };
law 'the utf8 bytes of each code point',     @s, -> $x {
    alike($x.encode.list.List, $x.ords.map({
        $_ < 0x80 ?? $_ !! $_ < 0x800 ?? (0xC0 + ($_ +> 6), 0x80 + ($_ +& 0x3F)) !!
        $_ < 0x10000 ?? (0xE0 + ($_ +> 12), 0x80 + ($_ +> 6 +& 0x3F), 0x80 + ($_ +& 0x3F)) !!
        (0xF0 + ($_ +> 18), 0x80 + ($_ +> 12 +& 0x3F), 0x80 + ($_ +> 6 +& 0x3F), 0x80 + ($_ +& 0x3F)) }).flat.List) };
law 'encoding goes through concatenation',   pairs-of(@s, @s), -> $x, $y {
    alike(($x ~ $y).encode.list.List, (|$x.encode.list, |$y.encode.list)) && alike(($x ~ $y).encode, $x.encode ~ $y.encode) };
law 'utf8 keeps the order of code points',   pairs-of(@s, @s), -> $x, $y {
    ($x.encode.list cmp $y.encode.list) === ($x.ords.List cmp $y.ords.List) };
law 'ASCII: every encoding gives the ords',  @a, -> $x {
    ('ascii' => alike($x.encode('ascii').list.List, $x.ords.List), 'utf8' => alike($x.encode('utf8').list.List, $x.ords.List),
     'latin1' => alike($x.encode('iso-8859-1').list.List, $x.ords.List), 'utf16' => alike($x.encode('utf16').list.List, $x.ords.List),
     'windows-1252' => alike($x.encode('windows-1252').list.List, $x.ords.List), 'windows-1251' => alike($x.encode('windows-1251').list.List, $x.ords.List)) };
law 'ASCII: every decoding of the ords gives the string', @a, -> $x { my $b = Blob.new($x.ords);
    ('ascii' => same-str($b.decode('ascii'), $x), 'utf8' => same-str($b.decode, $x), 'latin1' => same-str($b.decode('latin-1'), $x),
     'windows-1252' => same-str($b.decode('windows-1252'), $x), 'utf8-c8' => same-str($b.decode('utf8-c8'), $x)) };
law 'the name of an encoding may be in any case', @latin, -> $x {
    alike($x.encode('UTF8'), $x.encode('utf8')) && alike($x.encode('ISO-8859-1'), $x.encode('iso-8859-1')) && alike($x.encode('Latin-1'), $x.encode('latin-1')) };
law 'an encoding that does not exist throws', @a.head(20), -> $x { (try $x.encode('no-such-encoding')) === Nil && $!.defined };

# latin-1 and utf16, utf32
law 'latin-1 is one byte for each character, the code point', @latin, -> $x { my $b = $x.encode('latin-1');
    ('bytes' => alike($b.list.List, $x.ords.List), 'back' => same-str($b.decode('latin-1'), $x), 'blob8' => $b ~~ blob8) };
law 'latin-1 decodes any bytes, to those code points', @bytes-items, -> @b { my $x = Blob.new(@b).decode('latin-1');
    alike($x.ords.List, @b.List) || $x.encode('latin-1').list.List eqv @b.List };
law 'utf16 round-trips, with two code units for what is outside the BMP', @s, -> $x { my $b = $x.encode('utf16');
    ('type' => $b ~~ utf16, 'back' => same-str($b.decode, $x) && same-str($b.decode('utf16'), $x),
     'elems' => equal($b.elems, $x.ords.map({ $_ > 0xFFFF ?? 2 !! 1 }).sum),
     'units' => alike($b.list.List, $x.ords.map({ $_ > 0xFFFF ?? (0xD800 + (($_ - 0x10000) +> 10), 0xDC00 + (($_ - 0x10000) +& 0x3FF)) !! $_ }).flat.List)) };
law 'utf16le and utf16be are the code units in bytes, low or high first', @s, -> $x { my @u = $x.encode('utf16').list;
    ('le' => alike($x.encode('utf16le').list.List, @u.map({ ($_ +& 0xFF, $_ +> 8) }).flat.List),
     'be' => alike($x.encode('utf16be').list.List, @u.map({ ($_ +> 8, $_ +& 0xFF) }).flat.List),
     'back' => same-str($x.encode('utf16le').decode('utf16le'), $x) && same-str($x.encode('utf16be').decode('utf16be'), $x)) };
law 'NFC and NFD of an encoded and decoded string are those of the string', @s, -> $x {
    alike($x.encode.decode.NFD.list.List, $x.NFD.list.List) && alike($x.encode('utf16').decode.NFC.list.List, $x.NFC.list.List) };
law 'utf8 decoding normalizes: the decomposed bytes give the composed string', ('ä', 'é', 'ö', 'Å', 'ñ', 'ǖ'), -> $c {
    my $d = Blob.new($c.NFD.list.map({ |$_.chr.encode.list })).decode;
    same-str($d, $c) && equal($d.chars, 1) && alike($d.encode, $c.encode) };

# Bytes that are not UTF-8
sub valid-utf8(@b) {
    my $i = 0;
    while $i < @b {
        my $c = @b[$i];
        my ($n, $min) = $c < 0x80 ?? (0, 0) !! 0xC2 <= $c <= 0xDF ?? (1, 0x80) !! 0xE0 <= $c <= 0xEF ?? (2, 0x800) !! 0xF0 <= $c <= 0xF4 ?? (3, 0x10000) !! return False;
        return False if $i + $n >= @b.elems;
        my $cp = $n == 0 ?? $c !! $n == 1 ?? $c +& 0x1F !! $n == 2 ?? $c +& 0x0F !! $c +& 0x07;
        for 1 .. $n { my $t = @b[$i + $_]; return False unless 0x80 <= $t <= 0xBF; $cp = $cp +< 6 + ($t +& 0x3F) }
        return False if $n && $cp < $min || 0xD800 <= $cp <= 0xDFFF || $cp > 0x10FFFF;
        $i += $n + 1;
    }
    True
}
law 'utf8 decoding throws exactly on bytes that are not UTF-8', @bytes-items, -> @b {
    my $r = try Blob.new(@b).decode('utf8'); ($r.defined) == valid-utf8(@b) };
law 'bytes that are UTF-8 decode and encode back to themselves', @bytes-items.grep({ valid-utf8($_) }).list, -> @b {
    my $x = Blob.new(@b).decode; alike($x.encode.list.List, $x.NFC.list.map({ |$_.chr.encode.list }).List) && $x.codes <= @b.elems };

# utf8-c8: any bytes at all
law 'utf8-c8 decodes any bytes and encodes them back', @bytes-items, -> @b {
    alike(Blob.new(@b).decode('utf8-c8').encode('utf8-c8').list.List, @b.List) };
law 'utf8-c8 is utf8 on bytes that are UTF-8 in NFC', @s, -> $x {
    same-str($x.encode.decode('utf8-c8'), $x) && alike($x.encode('utf8-c8').list.List, $x.encode.list.List) };
law 'utf8-c8 keeps the ASCII around a bad byte', triples-of(@a.grep(*.chars), (0x80, 0xFE, 0xFF, 0xC0, 0xF8), @a.grep(*.chars)), -> $l, $bad, $r {
    my $x = Blob.new(|$l.ords, $bad, |$r.ords).decode('utf8-c8');
    ('chars' => equal($x.chars, $l.chars + 1 + $r.chars), 'starts' => $x.starts-with($l), 'ends' => $x.ends-with($r),
     'back' => alike($x.encode('utf8-c8').list.List, (|$l.ords, $bad, |$r.ords))) };
law 'utf8-c8 strings concatenate and still give their bytes', (|(([65, 204, 129], [110]),), |pairs-of(@bytes-items, @bytes-items)).List, -> @x, @y {
    my $s = Blob.new(@x).decode('utf8-c8') ~ 'Z' ~ Blob.new(@y).decode('utf8-c8');
    alike($s.encode('utf8-c8').list.List, (|@x, 90, |@y)) };
law 'utf8-c8 round-trips what is not in NFC',  ("e\x[301]", "D\x[307]\x[323]", "\x[212B]", "a\x[308]", "\x[1E0A]\x[323]", "\x[FB01]", "o\x[323]\x[302]"), -> $x {
    my @b = $x.ords.map({ |$_.chr.encode.list }); my @d = $x.NFD.list.map({ |$_.chr.encode.list });
    alike(Blob.new(@d).decode('utf8-c8').encode('utf8-c8').list.List, @d.List) && same-str($x.encode('utf8-c8').decode('utf8-c8'), $x) };

# The one-byte Windows code pages
my %unassigned = 'windows-1252' => (0x81, 0x8D, 0x8F, 0x90, 0x9D), 'windows-1251' => (0x98,);
law 'a Windows code page decodes every byte to one character and encodes it back', pairs-of(('windows-1252', 'windows-1251'), (0 .. 255), :n(512)), -> $enc, $b {
    my $c = Blob.new($b).decode($enc);
    ('one' => equal($c.chars, 1), 'back' => alike($c.encode($enc).list.List, ($b,)), 'ascii' => $b >= 0x80 || $c.ord == $b) };
law 'windows-1252 is latin-1 from A0 up, windows-1251 has the Cyrillic alphabet from C0', (0xA0 .. 0xFF), -> $b {
    equal(Blob.new($b).decode('windows-1252').ord, $b) && ($b < 0xC0 || equal(Blob.new($b).decode('windows-1251').ord, $b - 0xC0 + 0x410)) };
law 'strings of a code page round-trip',     (^100).map({ (^rnd(9)).map({ one-of(('a' .. 'z', 'А' .. 'я', '€', '„', '…', ' ').flat) }).join }), -> $x {
    same-str($x.encode('windows-1251').decode('windows-1251'), $x) && equal($x.encode('windows-1251').elems, $x.chars) };
law 'a character the encoding does not have throws, or is replaced when asked', ('日', 'Ж', '𝄞', 'λ'), -> $c {
    ('ascii' => !(try "a{$c}b".encode('ascii')).defined, 'latin1' => !(try "a{$c}b".encode('latin-1')).defined,
     'replaced' => alike("a{$c}b".encode('ascii', :replacement('?')).list.List, (97, 63, 98)),
     'longer' => same-str("a{$c}b".encode('latin-1', :replacement('<?>')).decode('latin-1'), 'a<?>b')) };

# The multi-byte East Asian encodings
my @han = 24196, 29983, 26195, 26790, 36855, 34676, 34678, 65292, 26395, 24093, 26149, 24515, 25176, 26460, 40515, 12290;
my @kana = flat 0x3042 .. 0x3093, 0x30A2 .. 0x30F3, 0x65E5, 0x672C, 0x8A9E, 0x3001, 0x3002;
sub texts(@cp) { (^120).map({ (^rnd(9)).map({ rnd(3) ?? one-of(@cp).chr !! (0x20 + rnd(0x5F)).chr }).join }).eager.list }
law 'gb2312 round-trips, two bytes for a Chinese character and one for ASCII', texts(@han), -> $x { my $b = $x.encode('gb2312');
    ('back' => same-str($b.decode('gb2312'), $x), 'bytes' => equal($b.elems, $x.ords.map({ $_ < 0x80 ?? 1 !! 2 }).sum),
     'high' => so $b.list.grep(* >= 0x80).elems %% 2) };
law 'gb18030 round-trips, and agrees with gb2312 on what gb2312 has', texts(@han), -> $x {
    same-str($x.encode('gb18030').decode('gb18030'), $x) && alike($x.encode('gb18030').list.List, $x.encode('gb2312').list.List) };
law 'gb18030 round-trips Latin, Greek, Cyrillic and Japanese too', @s.grep({ .ords.all < 0x10000 }).list, -> $x { same-str($x.encode('gb18030').decode('gb18030'), $x) };
law 'windows-932 (Shift JIS) round-trips Japanese text',    texts(@kana).grep({ !.contains('\\') && !.contains('~') }).list, -> $x { my $b = $x.encode('windows-932');
    same-str($b.decode('windows-932'), $x) && equal($b.elems, $x.ords.map({ $_ < 0x80 ?? 1 !! 2 }).sum) };
law 'a character the East Asian encodings do not have is replaced when asked', triples-of(texts(@han).grep(*.chars), ('gb2312', 'windows-932'), ('?', 'ABCD', '')), -> $x, $enc, $rep {
    my $y = $x.subst(/<-[\x00..\x7F]>/, '', :g);
    same-str(("{$y}\x[2665]{$y}").encode($enc, :replacement($rep)).decode($enc), $y ~ $rep ~ $y) };
law 'encodings go through concatenation',    triples-of(texts(@han), texts(@han), ('gb2312', 'gb18030', 'utf16', 'utf8')), -> $x, $y, $enc {
    alike(($x ~ $y).encode($enc).list.List, (|$x.encode($enc).list, |$y.encode($enc).list)) };

table 'utf8',        @s.head(60), -> $x { $x.encode.list.List };
table 'decode utf8', @bytes-items, -> @b { Blob.new(@b).decode.ords.List };
table 'utf8-c8',     @bytes-items, -> @b { Blob.new(@b).decode('utf8-c8').chars };
table 'windows-1252', (0x80 .. 0x9F), -> $b { Blob.new($b).decode('windows-1252').ord };
table 'windows-1251', (0x80 .. 0xBF), -> $b { Blob.new($b).decode('windows-1251').ord };
table 'gb2312',      @han, -> $c { $c.chr.encode('gb2312').list.List };
table 'gb18030',     (flat @han, 0x80, 0xE9, 0x20AC, 0x1D11E, 0x10FFFF), -> $c { $c.chr.encode('gb18030').list.List };
table 'windows-932',    (flat @kana, 0x5C, 0x7E, 0xA5, 0x203E, 0xFF71), -> $c { $c.chr.encode('windows-932').list.List };

done-laws;
