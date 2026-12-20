# Laws behind roast/S32-io/spurt.t and slurp.t: text and bytes written and read back by sub and method, to a string and a path, with :append,
# :createonly and :enc, through a handle, and what is refused.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $dir = $*TMPDIR.resolve.add("rakulaws-s32-spurt-$*PID"); $dir.mkdir;
sub wipe($d) { for $d.dir { .d && !.l ?? wipe($_) !! .unlink }; $d.rmdir }
END { if $dir { wipe($dir) } }
my $n = 0;
sub fresh() { $dir.add("p{ $n++ }") }
sub failed(\f, $type = Exception) { my $ok = f ~~ Failure && f.exception ~~ $type; $ok = False if f ~~ Failure && f.defined; $ok }
# Texts, the encoding they are written in, and their bytes worked out from the code points.
my @texts = ('', '42', 'I ♥ Raku', "two\nlines\n", "no end\nof line", 'Bli itj nå trønder-rock', '𝄞 é', |strings(:n(30))).List;
my @latin = ('', '42', 'È', 'åæø', "caf\xE9\n", |(^15).map({ (^rnd(12)).map({ one-of((|(0x20 .. 0x7E), |(0xA1 .. 0xFF))) }).chrs }).grep({ .ords.all < 256 })).List;
sub utf8-bytes($x) { $x.ords.map({ $_ < 0x80 ?? $_ !! $_ < 0x800 ?? |(0xC0 +| $_ +> 6, 0x80 +| $_ +& 63) !! $_ < 0x10000 ?? |(0xE0 +| $_ +> 12, 0x80 +| $_ +> 6 +& 63, 0x80 +| $_ +& 63) !! |(0xF0 +| $_ +> 18, 0x80 +| $_ +> 12 +& 63, 0x80 +| $_ +> 6 +& 63, 0x80 +| $_ +& 63) }).List }
my @bytes = (Blob.new, Blob.new(200), Blob.new(0xC0, 0x01, 0xF0, 0x0D), buf8.new(0 .. 255), |(^12).map({ Blob.new((^rnd(40)).map({ rnd(256) }).eager.List) })).List;
# The four ways to say it
my @ways = (('sub, string', -> $p, $d, *%o { spurt(~$p, $d, |%o) }), ('sub, path', -> $p, $d, *%o { spurt($p, $d, |%o) }), ('method', -> $p, $d, *%o { $p.spurt($d, |%o) }), ('method of a string', -> $p, $d, *%o { (~$p).IO.spurt($d, |%o) })).List;

law 'spurt of a text is True, and slurp gives the text: its bytes are UTF-8', (@ways X @texts).map({ (.[0], .[1]) }).List, -> $w, $x { my $p = fresh(); my $ok = $w[1]($p, $x) === True; ('True' => $ok && $p.e, 'bytes' => alike($p.slurp(:bin).list.List, utf8-bytes($x)), 'text' => same-str(slurp($p), $x) && same-str(slurp(~$p), $x) && same-str($p.slurp, $x), 'Str' => slurp($p) ~~ Str && $p.slurp(:bin) ~~ Buf) };
law 'spurt of bytes writes them as they are, and slurp with :bin gives a Buf of them', (@ways X @bytes).map({ (.[0], .[1]) }).List, -> $w, $b { my $p = fresh(); $w[1]($p, $b) === True && do { my Buf $got = slurp($p, :bin); alike($got.list.List, $b.list.List) } && alike(slurp(~$p, :bin).list.List, $b.list.List) && alike($p.slurp(:bin).list.List, $b.list.List) && $p.slurp(:bin) eqv Buf[uint8].new($b.list) };
law 'with :enc both go by that encoding; read by another the bytes are the same', (@ways X @latin).map({ (.[0], .[1]) }).List, -> $w, $x { my $p = fresh(); my $ok = $w[1]($p, $x, :enc<Latin-1>) === True;
    ('bytes' => $ok && alike($p.slurp(:bin).list.List, $x.ords.List), 'slurp' => same-str(slurp($p, :enc<iso-8859-1>), $x) && same-str($p.slurp(:enc<Latin-1>), $x), 'utf8 as latin-1' => do { $w[1]($p, $x, :enc<utf8>); same-str(slurp($p, enc => 'iso-8859-1'), utf8-bytes($x).map(*.chr).join.subst("\r\n", "\n", :g)) && same-str(slurp($p, :enc<utf8>), $x) }) };
law 'a second spurt replaces all there was; with :append it goes after it', (@ways X @ways X (^12)).map({ (.[0], .[1], one-of(@texts), one-of(@texts), one-of((True, False))) }).List, -> $v, $w, $x, $y, $append { my $p = fresh(); $v[1]($p, $x); my $ok = $append ?? $w[1]($p, $y, :append) !! $w[1]($p, $y); $ok === True && alike($p.slurp(:bin).list.List, ($append ?? (|utf8-bytes($x), |utf8-bytes($y)) !! utf8-bytes($y)).List) };
law ':append of bytes and of Latin-1 text, to a file that is there or not', (@ways X @bytes.head(8) X @latin.head(6)).map({ (.[0], .[1], .[2]) }).List, -> $w, $b, $x { my $p = fresh(); $w[1]($p, $b, :append); $w[1]($p, $x, :append, :enc<Latin-1>); $w[1]($p, $b, :append); alike($p.slurp(:bin).list.List, (|$b.list, |$x.ords, |$b.list).List) };
law ':createonly makes a file that is not there, and fails for one that is, which stays', (@ways X ('yes', Blob.new(200), '')).map({ (.[0], .[1]) }).List, -> $w, $d { my $one = do { my $q = fresh(); $w[1]($q, $d, :createonly) === True && $q.e && equal($q.s, $d ~~ Str ?? $d.chars !! $d.elems) };
    my $q = fresh(); $q.spurt('Hi!'); ('made' => $one, 'refused' => failed($w[1]($q, $d, :createonly)) && ($d ~~ Blob || failed($w[1]($q, $d, :createonly, :enc<Latin-1>))), 'kept' => same-str($q.slurp, 'Hi!')) };
law 'to a directory that is there, or a file in one that is not, spurt fails, and the failure is false', @ways, -> $, &do { failed(do($dir, 'x')) && failed(do($dir.add('no/such'), 'x')) && same-str((do($dir.add('no/such'), 'x') or 'ENODIR'), 'ENODIR') && !$dir.add('no').e };
law 'slurp of a file that is not there, or of a directory, dies', ('not-there', 'no/file', ''), -> $name { my $p = $name ?? $dir.add($name) !! $dir; throws-a({ slurp ~$p }) && throws-a({ $p.slurp }) && throws-a({ $p.slurp(:bin) }) && throws-a({ open($p).slurp }) && throws-a({ open($p).lines.List }) && (?$name || throws-a({ open($p).spurt('x') })) };

# Through a handle
law 'a handle spurts text in its own encoding, again and again, by method and sub', (('utf8', @texts), ('iso-8859-1', @latin)).map(-> ($e, @t) { |(^30).map({ ($e, one-of(@t), one-of(@t), one-of((:w, :a, :rw))) }) }).List, -> $enc, $x, $y, $mode { my $p = fresh(); my $fh = $p.open(|%($mode), :$enc); my $ok = $fh.spurt($x) === True && spurt($fh, $y) === True; $fh.close; $ok && same-str($p.slurp(:$enc), $p.slurp(:bin).decode($enc)) && alike($p.slurp(:bin).list.List, $enc eq 'utf8' ?? (|utf8-bytes($x), |utf8-bytes($y)).List !! (|$x.ords, |$y.ords).List) };
law 'a binary handle spurts bytes, and an append handle puts them after what is there', (@bytes X (False, True)).map({ (.[0], .[1]) }).List, -> $b, $append { my $p = fresh(); $p.spurt('old'); my $fh = $append ?? $p.open(:a, :bin) !! $p.open(:w, :bin); my $ok = $fh.spurt($b) === True && spurt($fh, $b) === True; $fh.close; $ok && alike($p.slurp(:bin).list.List, (|($append ?? 'old'.ords !! ()), |$b.list, |$b.list).List) };
law 'slurp of a handle gives the rest, as the handle is opened; with :close it is closed after', (@texts X ('sub', 'method') X (False, True)).map({ (.[0], .[1], .[2]) }).List, -> $x, $how, $close { my $p = fresh(); $p.spurt($x); my &do = $how eq 'sub' ?? &slurp !! -> $h, *%o { $h.slurp(|%o) }; my %o = $close ?? { :close } !! { }; my @open; my &ask = -> $h, *%more { my $got = do($h, |%o, |%more); @open.push: $h.opened; $h.close unless $close; $got };
    ('text' => same-str(ask($p.open), $x), ':bin' => alike(ask($p.open(:bin)).list.List, utf8-bytes($x)) && ask($p.open(:bin)) ~~ Buf, 'bytes asked of text' => $how eq 'sub' || alike(ask($p.open, :bin).list.List, utf8-bytes($x)), 'opened' => so(@open.all === !$close)) };
law 'after get or read, slurp gives what is left, as text or as bytes', (^60).map({ (one-of(@texts), one-of(@texts)) }).List, -> $l, $rest { my $line = $l.subst("\n", '', :g); my $p = fresh(); $p.spurt("$line\n$rest"); my @rest = utf8-bytes($rest);
    ('get' => do { my $h = $p.open; $h.get; my $got = $h.slurp; $h.close; same-str($got, $rest) }, 'get, :bin' => do { my $h = $p.open; $h.get; my $got = $h.slurp(:bin); $h.close; ($rest.ords[0] // 0) > 127 || alike($got.list.List, @rest.List) }, 'read' => $line eq '' || do { my $h = $p.open(:bin); $h.read(utf8-bytes($line).elems); my $got = $h.slurp(:bin); $h.close; alike($got.list.List, (10, |@rest).List) }) };
law 'a byte that is no UTF-8 goes through utf8-c8 both ways', (200, 255, 128, 0xC3), -> $b { my $p = fresh(); $p.spurt(Blob.new(65, $b, 66)); my $h = $p.open(:enc<utf8-c8>); my $got = slurp($h); $h.close; equal($got.chars, 3) && same-str($got, Blob.new(65, $b, 66).decode('utf8-c8')) && do { my $q = fresh(); $q.spurt($got, :enc<utf8-c8>); alike($q.slurp(:bin).list.List, (65, $b, 66)) } };
law 'after get, slurp(:bin) loses nothing of what is left, also when that begins with a character of several bytes', ('€5', 'é', '𝄞 x', 'Жук'), -> $rest { my $p = fresh(); $p.spurt("one\n$rest"); my $h = $p.open; $h.get; my $got = $h.slurp(:bin); $h.close; alike($got.list.List, utf8-bytes($rest).List) };

done-laws;
