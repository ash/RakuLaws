# Laws behind roast/S32-encoding/encoder.t, decoder.t and registry.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @strings = strings.grep({ !.contains("\r") }).list;
my @ascii   = flat 'foo', ascii-strings;
# Characters every single-byte encoding here has, and some only Latin-1 has.
my @latin1  = flat '', 'a', 'foo', 'foo£', 'café', 'ÀÉÎõü', 'straße', (^80).map({ (^rnd(10)).map({ chr(one-of((0x20 .. 0x7E, 0xA0 .. 0xFF).flat)) }).join });
my @full    = <utf8 utf-8 utf16 utf-16 utf16le utf-16le utf16be utf-16be utf8-c8>;      # these can write any string
my @names   = <utf8 utf-8 UTF-8 ascii iso-8859-1 latin-1 utf16 utf-16 UTF-16 UTF16 utf16le utf-16le utf16-le utf-16-le utf16be UTF16BE
               UTF-16be utf16-be utf-16-be UTF16-BE UTF16-LE windows932 windows-932 windows-1251 windows1251 windows-1252 windows1252>;

sub round-trip($name, $s) {
    my $enc = Encoding::Registry.find($name);
    my $decoder = $enc.decoder;
    $decoder.add-bytes($enc.encoder.encode-chars($s));
    $decoder.consume-all-chars
}

# ---- the registry ----

law 'a built-in encoding is found by its name', @names, -> $name { my $enc = Encoding::Registry.find($name);
    ('type' => $enc ~~ Encoding::Builtin && $enc ~~ Encoding, 'name' => so (flat $enc.name, $enc.alternative-names).map(*.fc).any eq $name.fc,
     'works' => $enc.encoder.encode-chars('foo').elems > 0) };
law 'the case of a name does not matter',  @names, -> $name { my $enc = Encoding::Registry.find($name);
    Encoding::Registry.find($name.uc) === $enc && Encoding::Registry.find($name.lc) === $enc && Encoding::Registry.find($name.tclc) === $enc };
law 'every alternative name finds the same encoding', @names, -> $name { my $enc = Encoding::Registry.find($name);
    so (flat $enc.name, $enc.alternative-names).map({ Encoding::Registry.find($_) === $enc }).all };
law 'a name that is not registered is X::Encoding::Unknown', (|words-domain(:n(60)).map({ "no-such-$_" }), 'utf-29').list, -> $name {
    my $r = try Encoding::Registry.find($name);
    !$r.defined && $! ~~ X::Encoding::Unknown && $!.name eq $name };

# An encoding of one's own: found by all its names, and its names are then taken.
my @own = (^12).map({ "laws-enc-$_" }).list;
class OwnEncoding does Encoding {
    has $.name; has @.alt;
    method alternative-names { @!alt }
    method encoder { die 'NYI' }
    method decoder { die 'NYI' }
}
law 'a registered encoding is found by its name and its alternative names, in any case', @own, -> $name {
    my $enc = OwnEncoding.new(:$name, alt => ("{$name}-a", "{$name}-B"));
    ('register' => Encoding::Registry.register($enc) === Nil, 'name' => Encoding::Registry.find($name) === $enc, 'case' => Encoding::Registry.find($name.uc) === $enc,
     'alternative' => Encoding::Registry.find("{$name}-a") === $enc && Encoding::Registry.find("{$name}-b") === $enc && Encoding::Registry.find("{$name.uc}-A") === $enc) };
law 'a name that is taken cannot be registered again', @own, -> $name {
    my $again = try Encoding::Registry.register(OwnEncoding.new(:$name)); my $e1 = $!;
    my $alt   = try Encoding::Registry.register(OwnEncoding.new(name => "{$name}-other", alt => ("{$name}-a",))); my $e2 = $!;
    ('name' => $e1 ~~ X::Encoding::AlreadyRegistered && $e1.name eq $name, 'alternative' => $e2 ~~ X::Encoding::AlreadyRegistered && $e2.name eq "{$name}-a") };

# ---- encoders and decoders ----

law 'an encoder writes what Str.encode writes', pairs-of(@strings, @full), -> $s, $name {
    Encoding::Registry.find($name).encoder.encode-chars($s).list eqv $s.encode($name).list };
law 'decoding what was encoded gives the string back', pairs-of(@strings, @full), -> $s, $name { same-str(round-trip($name, $s), $s) };
law 'the single-byte encodings bring back the strings they can write', @latin1, -> $s {
    ('latin-1' => same-str(round-trip('latin-1', $s), $s), 'windows-1252' => same-str(round-trip('windows-1252', $s), $s),
     'one byte each' => equal(Encoding::Registry.find('iso-8859-1').encoder.encode-chars($s).elems, $s.chars),
     'latin-1 bytes' => Encoding::Registry.find('latin-1').encoder.encode-chars($s).list eqv $s.ords.List) };
law 'ASCII is one byte for each character, the same in every ASCII-compatible encoding', @ascii, -> $s {
    my @bytes = $s.ords;
    so <ascii utf8 latin-1 windows-1252 windows-1251 utf8-c8>.map({ Encoding::Registry.find($_).encoder.encode-chars($s).list eqv @bytes.List }).all
        && same-str(round-trip('ascii', $s), $s) };
law 'a decoder may be fed in pieces',      triples-of(@strings, @full, (0 .. 12).list), -> $s, $name, $k {
    my $enc = Encoding::Registry.find($name);
    my $bytes = $enc.encoder.encode-chars($s);
    my $cut = $k min $bytes.elems;
    my $decoder = $enc.decoder;
    $decoder.add-bytes($bytes.subbuf(0, $cut));
    $decoder.add-bytes($bytes.subbuf($cut));
    ('chars' => same-str($decoder.consume-all-chars, $s), 'used up' => equal($decoder.bytes-available, 0)) };
law 'a decoder with :translate-nl makes CRLF one newline', pairs-of(@ascii, @ascii), -> $a, $b {
    my $decoder = Encoding::Registry.find('utf8').decoder(:translate-nl);
    $decoder.add-bytes("$a\r\n$b".encode('utf8'));
    same-str($decoder.consume-all-chars, "$a\n$b") };
law 'a decoder gives back the bytes it has not used', pairs-of(@strings, @full), -> $s, $name {
    my $enc = Encoding::Registry.find($name);
    my $bytes = $enc.encoder.encode-chars($s);
    my $decoder = $enc.decoder;
    $decoder.add-bytes($bytes);
    equal($decoder.bytes-available, $bytes.bytes) && $decoder.consume-exactly-bytes($bytes.bytes).bytes == $bytes.bytes && $decoder.bytes-available == 0 };

# ---- what an encoding cannot write ----

law 'the ASCII encoder refuses a character outside ASCII', (|@strings.grep({ .ords.grep(* > 127) }), 'foo£').list, -> $s {
    my $r = try Encoding::Registry.find('ascii').encoder.encode-chars($s);
    !$r.defined && $!.defined };
law 'with :replacement each such character becomes ?, or the replacement given', @latin1, -> $s {
    my $want = $s.comb.map({ .ord > 127 ?? '?' !! $_ }).join;
    ('default' => Encoding::Registry.find('ascii').encoder(:replacement).encode-chars($s).list eqv $want.ords.List,
     'given' => Encoding::Registry.find('ascii').encoder(:replacement('f')).encode-chars($s).list eqv $want.subst('?', 'f', :g).ords.List
                || $s.contains('?')) };

table 'encode', pairs-of(@strings.head(40), @full, :n(80)), -> $s, $name { Encoding::Registry.find($name).encoder.encode-chars($s).list.join(' ') };
table 'encodings', (flat @names, <utf32 utf-32 UTF32 utf-29 utf8-c8 UTF8-C8 gb2312 gb18030 windows-1250 iso-8859-2 koi8-r>), -> $name {
    Encoding::Registry.find($name).name };

# Bytes cut in the middle of a character, and bytes that are no UTF-8 at all.
law 'a decoder with :translate-nl takes what is cut anywhere, also in a character', (<utf8 utf8-c8> X ('I ❤ Raku!', 'foo£', "é\n日本") X (^12)).map({ (.[0], .[1], .[2]) }).List, -> $name, $s, $k { my $bytes = $s.encode($name); my $cut = $k min $bytes.elems; my $decoder = Encoding::Registry.find($name).decoder(:translate-nl); $decoder.add-bytes($bytes.subbuf(0, $cut)); $decoder.add-bytes($bytes.subbuf($cut));
    ('chars' => same-str($decoder.consume-all-chars, $s), 'used up' => equal($decoder.bytes-available, 0)) };
law 'bytes that are no UTF-8 come through a program as utf8-c8 and are the same bytes when written as it', ((102, 255, 111), (0xC3,), (128, 129, 10, 65), (60, 47, 233, 62)), -> *@l { my $file = $*TMPDIR.add("laws-c8-$*PID"); $file.spurt(Blob.new(@l)); my $p = run 'cat', $file.Str, :out, :enc<utf8-c8>; my $s = $p.out.slurp(:close); my $t = shell("cat \"$file\"", :out, :enc<utf8-c8>).out.slurp(:close); $file.unlink; ('run' => alike($s.encode('utf8-c8').list.List, @l.map(+*).List), 'shell' => alike($t.encode('utf8-c8').list.List, @l.map(+*).List), 'chars' => $s.chars > 0 && $t.chars == $s.chars) };

law 'the ASCII encoder gives a blob8 of the codes, with ? or the replacement for what is not ASCII', (|@latin1, 'foo£'), -> $s { my $ascii = Encoding::Registry.find('ascii'); my &codes = -> $for { blob8.new($s.ords.map({ $_ > 127 ?? ord($for) !! $_ })) };
    ('?' => alike($ascii.encoder(:replacement).encode-chars($s), codes('?')), 'f' => alike($ascii.encoder(:replacement('f')).encode-chars($s), codes('f')), 'plain' => so($s.ords.any > 127) || alike($ascii.encoder.encode-chars($s), codes('?'))) };

class Utf29 does Encoding { method name { 'utf-29' }; method alternative-names { ('utf29', 'prime-enc') }; method encoder { die 'NYI' }; method decoder { die 'NYI' } }
law 'Roast\'s own encoding, registered as a type object', [1], -> $ { my \answer = Encoding::Registry.register(Utf29); ('gives Nil' => answer === Nil, 'found' => so <utf-29 UtF-29 utf29 Prime-Enc prime-enc>.map({ Encoding::Registry.find($_) =:= Utf29 }).all,
    'taken' => throws-a({ Encoding::Registry.register(Utf29.new) }, X::Encoding::AlreadyRegistered)) };

done-laws;
