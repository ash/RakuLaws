# Laws behind roast/S15-nfg/mass-roundtrip-nfc.t, mass-roundtrip-nfd.t, mass-roundtrip-nfkc.t, mass-roundtrip-nfkd.t,
# from-buf.t, from-file.t and crlf-encoding.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @bases = flat 0x20 .. 0x7E, 0xA1 .. 0x17F, 0x1E00 .. 0x1EF9, 0x3B1 .. 0x3C9, 0x410 .. 0x44F, 0x4E00 .. 0x4E20, 0xAC00 .. 0xAC40, 0xFB00 .. 0xFB06,
    0x1100 .. 0x1112, 0x1161 .. 0x1175, 0x11A8 .. 0x11C2, 0x1F600 .. 0x1F610, 0x1D11E, 0x10FFFD, 0x958 .. 0x95F, 0x0D, 0x0A;
my @marks = flat 0x300 .. 0x30C, 0x323 .. 0x327, 0x31B, 0x334, 0x340, 0x341, 0x343, 0x344, 0x5B0 .. 0x5B9, 0x93C, 0x3099, 0x200D;
my @seqs = (^400).map({ [ (^(1 + rnd(8))).map({ rnd(2) ?? one-of(@marks) !! one-of(@bases) }) ].item }).list;
sub text(@c) { Uni.new(|@c).Str }

# The four mass-roundtrip files
law 'a form of the string of a Uni is that form of the Uni', @seqs, -> @c { my $u = Uni.new(|@c); my $s = $u.Str;
    ('NFC' => alike($s.NFC.list.List, $u.NFC.list.List), 'NFD' => alike($s.NFD.list.List, $u.NFD.list.List),
     'NFKC' => alike($s.NFKC.list.List, $u.NFKC.list.List), 'NFKD' => alike($s.NFKD.list.List, $u.NFKD.list.List)) };
law 'a canonical form of a string gives that string back', @seqs, -> @c { my $s = text(@c);
    ('NFC' => same-str($s.NFC.Str, $s), 'NFD' => same-str($s.NFD.Str, $s), 'NFD.NFC' => same-str($s.NFD.NFC.Str, $s)) };
law 'ords, codes, ord and Uni.codes go by NFC', @seqs, -> @c { my $s = text(@c); my @n = Uni.new(|@c).NFC.list;
    ('ords' => alike($s.ords.List, @n.List), 'codes' => equal($s.codes, +@n), 'ord' => equal($s.ord, @n[0]), 'NFC.codes' => equal($s.NFC.codes, +@n)) };
law 'chrs undoes ords, and chrs of any code points is their string', @seqs, -> @c { my $s = text(@c);
    ('ords.chrs' => same-str($s.ords.chrs, $s), 'chrs' => same-str(@c.chrs, $s), 'sub' => same-str(chrs(@c), $s), 'chars' => equal(@c.chrs.chars, $s.chars)) };
law 'the string of a Uni is its gist and its interpolation', @seqs.head(80), -> @c { my $u = Uni.new(|@c); same-str("{$u.Str}", $u.Str) && $u.Str.WHAT === Str };

# from-buf.t: bytes of any spelling decode to the string
sub utf8-of(@c) { @c.map(-> $c { |($c < 0x80 ?? ($c,) !! $c < 0x800 ?? (0xC0 + $c +> 6, 0x80 + $c +& 63)
    !! $c < 0x10000 ?? (0xE0 + $c +> 12, 0x80 + ($c +> 6 +& 63), 0x80 + $c +& 63)
    !! (0xF0 + $c +> 18, 0x80 + ($c +> 12 +& 63), 0x80 + ($c +> 6 +& 63), 0x80 + $c +& 63)) }).List }
sub utf16-of(@c) { @c.map(-> $c { |($c < 0x10000 ?? ($c,) !! (0xD800 + ($c - 0x10000) +> 10, 0xDC00 + ($c - 0x10000) +& 1023)) }).List }
law 'UTF-8 bytes of code points in any spelling decode to their string', @seqs, -> @c { my $got = buf8.new(utf8-of(@c)).decode('utf-8');
    ('string' => same-str($got, text(@c)), 'chars' => equal($got.chars, text(@c).chars)) };
law 'UTF-16 units of code points in any spelling decode to their string', @seqs, -> @c { my $got = buf16.new(utf16-of(@c)).decode('utf-16');
    ('string' => same-str($got, text(@c)), 'chars' => equal($got.chars, text(@c).chars)) };
law 'a string encodes as its NFC code points do', @seqs, -> @c { my $s = text(@c);
    ('utf-8' => alike($s.encode('utf-8').list.List, utf8-of($s.ords)), 'utf-16' => alike($s.encode('utf-16').list.List, utf16-of($s.ords))) };
law 'decode undoes encode, characters and all', pairs-of(@seqs, <utf-8 utf-16 utf8-c8>), -> @c, $enc { my $s = text(@c); my $b = $s.encode($enc).decode($enc);
    ('string' => same-str($b, $s), 'chars' => equal($b.chars, $s.chars)) };

# crlf-encoding.t
my @plain = ascii-strings(:n(60));
law 'CR LF is two bytes in every byte encoding, and one character when read back', pairs-of(@plain, <utf-8 ascii latin-1 windows-1252>), -> $s, $enc {
    my $t = "$s\r\n$s\r\n"; my $b = $t.encode($enc);
    ('bytes' => equal($b.elems, 2 * $s.chars + 4), 'pair' => alike($b.subbuf($s.chars, 2).list.List, (0x0D, 0x0A)),
     'back' => same-str($b.decode($enc), $t), 'chars' => equal($b.decode($enc).chars, 2 * $s.chars + 2)) };

# from-file.t, and the file half of crlf-encoding.t
my $dir = $*TMPDIR.add("rakulaws-s15-nfg-$*PID"); $dir.mkdir;
my $file = $dir.add('text');
END { if $dir { .unlink for $dir.dir; $dir.rmdir } }
law 'a UTF-8 file of code points in any spelling slurps as their string', @seqs.head(120), -> @c { $file.spurt(buf8.new(utf8-of(@c)));
    # A text handle reads CR LF as \n.
    my $want = text(@c).subst("\r\n", "\n", :g); my $got = $file.slurp(:enc<utf-8>); ('string' => same-str($got, $want), 'chars' => equal($got.chars, $want.chars)) };
law 'a file written as text holds the bytes of the string', @seqs.head(120), -> @c { my $s = text(@c); $file.spurt($s);
    ('bytes' => alike($file.slurp(:bin).list.List, utf8-of($s.ords)), 'size' => equal($file.s, +utf8-of($s.ords))) };
law 'lines that end in CR LF take two bytes for it in a file', pairs-of(@plain, <utf-8 ascii latin-1 windows-1252>, :n(80)), -> $s, $enc {
    given $file.open(:w, :$enc) { .print: "$s\r\n$s\r\n"; .close }
    ('size' => equal($file.s, 2 * $s.chars + 4), 'decoded' => same-str($file.slurp(:bin).decode($enc), "$s\r\n$s\r\n"), 'lines' => alike($file.lines(:$enc).List, ($s, $s))) };

table 'utf8 bytes', @seqs.head(150), -> @c { text(@c).encode('utf-8').list.List };

done-laws;
