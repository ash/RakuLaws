# Laws behind roast/S32-io/open.t, seek.t, tell.t, out-buffering.t, io-handle.t and utf16.t: every mode a file is opened in, on a file that is there
# and one that is not; where a handle stands; what it holds back; and what is set on it.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $dir = $*TMPDIR.resolve.add("rakulaws-s32-open-$*PID"); $dir.mkdir;
sub wipe($d) { for $d.dir { .d && !.l ?? wipe($_) !! .unlink }; $d.rmdir }
END { if $dir { wipe($dir) } }
my $n = 0;
sub fresh() { $dir.add("p{ $n++ }") }
sub made($x) { my $f = fresh(); $f.spurt($x); $f }
sub failed(\f) { my $ok = f ~~ Failure; $ok = False if $ok && f.defined; $ok }

# Each mode: its adverbs, may it read, may it write, does it make a file, does it empty it, does it append, does it insist on a new one
my @modes = (({ }, 1, 0, 0, 0, 0, 0), ({ :r }, 1, 0, 0, 0, 0, 0), ({ :mode<ro> }, 1, 0, 0, 0, 0, 0), ({ :w }, 0, 1, 1, 1, 0, 0), ({ :mode<wo>, :create, :truncate }, 0, 1, 1, 1, 0, 0), ({ :a }, 0, 1, 1, 0, 1, 0), ({ :mode<wo>, :create, :append }, 0, 1, 1, 0, 1, 0),
    ({ :x }, 0, 1, 1, 0, 0, 1), ({ :mode<wo>, :create, :exclusive }, 0, 1, 1, 0, 0, 1), ({ :update }, 1, 1, 0, 0, 0, 0), ({ :mode<rw> }, 1, 1, 0, 0, 0, 0), ({ :rw }, 1, 1, 1, 0, 0, 0), ({ :mode<rw>, :create }, 1, 1, 1, 0, 0, 0),
    ({ :ra }, 1, 1, 1, 0, 1, 0), ({ :mode<rw>, :create, :append }, 1, 1, 1, 0, 1, 0), ({ :rx }, 1, 1, 1, 0, 0, 1), ({ :mode<rw>, :create, :exclusive }, 1, 1, 1, 0, 0, 1)).List;
# The five ways to open
my @ways = (('sub, string', -> $p, %o { open(~$p, |%o) }), ('sub, path', -> $p, %o { open($p, |%o) }), ('sub, handle', -> $p, %o { open(IO::Handle.new(:path($p)), |%o) }), ('path', -> $p, %o { $p.open(|%o) }), ('handle', -> $p, %o { IO::Handle.new(:path($p)).open(|%o) })).List;
my @all = (@ways X @modes).map({ (.[0], .[1]) }).List;

law 'a file that is not there: made by the modes that create, and what is written is in it; the others fail and name it', @all, -> $w, @m { my (%o, $r, $wr, $create, $t, $a, $x) := @m.list; my $p = fresh(); my \h = $w[1]($p, %o);
    $create ?? do { h.spurt('some ♥ content'); h.flush; my $in = $p.slurp; h.close; same-str($in, 'some ♥ content') } !! do { my $named = h ~~ Failure && h.exception.message.contains(~$p); failed(h) && $named && !$p.e } };
law 'a file that is there: what is written replaces it, goes after it, or goes over its beginning; a new one only is refused', (@all X ('some ♥ content', 'x', '', 'much longer than what was there before')).map({ (.[0][0], .[0][1], .[1]) }).List, -> $w, @m, $new { my (%o, $r, $wr, $create, $trunc, $append, $x) := @m.list; my $old = 'starting ♥ content'; my $p = made($old); my \h = $w[1]($p, %o);
    $x ?? do { my $named = h ~~ Failure && h.exception.message.contains(~$p); failed(h) && $named && same-str($p.slurp, $old) } !! !$wr ?? do { h.close; same-str($p.slurp, $old) } !! do { h.spurt($new); h.flush; my $in = $p.slurp(:bin); h.close; my @old = $old.encode.list; my @new = $new.encode.list; alike($in.list.List, ($trunc ?? @new !! $append ?? (|@old, |@new) !! (|@new, |@old.skip(+@new))).List) } };
law 'a mode that reads gives what is there', @all.grep({ .[1][1] && !.[1][6] }).List, -> $w, @m { my $p = made('starting ♥ content'); my $h = $w[1]($p, @m[0]); my $got = $h.slurp; $h.close; same-str($got, 'starting ♥ content') };
law 'one that reads and writes writes after a seek to the end, and reads back what it wrote after a seek to the beginning', @all.grep({ .[1][1] && .[1][2] }).List, -> $w, @m { my $p = fresh(); $p.spurt('old ♥ ') unless @m[6] ; $p.spurt('') if !@m[6] && !$p.e; my $h = $w[1]($p, @m[0]); $h.seek(0, SeekFromEnd); $h.spurt('new ♥'); $h.seek(0, SeekFromBeginning); my $got = $h.slurp(:close); same-str($got, @m[6] ?? 'new ♥' !! 'old ♥ new ♥') && same-str($p.slurp, $got) };
law 'a handle that only writes does not read, and one that only reads does not write', @all.grep({ .[1][1] != .[1][2] }).List, -> $w, @m { my $p = fresh(); $p.spurt('abc') unless @m[6]; my $h = $w[1]($p, @m[0]); my $ok = @m[1] ?? throws-a({ $h.print('x'); $h.flush }) !! throws-a({ $h.slurp }); { $h.close; CATCH { default { } } }; $ok };

# Where a handle stands, in bytes
my $letters = ('a' .. 'z').join ~ '0123';
my @froms = SeekFromBeginning, SeekFromCurrent, SeekFromEnd;
# Some seeks and reads in a row, up to the first seek that is refused: [how much, from where] or a number of bytes to read. The place is kept beside.
law 'seeks and reads in a row: tell is where they lead, and read gives the bytes from there', (^200).map({ [(^(1 + rnd(6))).map({ rnd(3) ?? [rnd(45) - 12, one-of(@froms)] !! 1 + rnd(11) })] }).List, -> @steps { my $p = made($letters); my @wrong; for (True, False) -> $bin { my $h = $bin ?? $p.open(:bin) !! $p.open; my $at = 0;
    for @steps -> $s { if $s ~~ Int { my $got = $h.read($s); my $want = $letters.substr($at min 30, $s); @wrong.push("read $s at $at") unless $got.decode eq $want && $got ~~ Buf; $at += $want.chars }
        else { my $to = $s[1] === SeekFromBeginning ?? $s[0] !! $s[1] === SeekFromCurrent ?? $at + $s[0] !! 30 + $s[0]; if $to < 0 { @wrong.push("seek to $to") unless throws-a({ $h.seek($s[0], $s[1]) }); last } else { $h.seek($s[0], $s[1]); $at = $to } }
        @wrong.push("tell {$h.tell} for $at") unless $h.tell == $at }; $h.close }; alike(@wrong, []) };
law 'a seek to before the beginning throws, from anywhere; one past the end does not, and nothing is read there', ((-1, SeekFromBeginning), (-300, SeekFromBeginning), (-3000, SeekFromCurrent), (-300, SeekFromEnd), (300, SeekFromBeginning), (1000, SeekFromCurrent), (300, SeekFromEnd)), -> $by, $from { my $h = made($letters).open; my $ok = $by < 0 ?? throws-a({ $h.seek($by, $from) }) !! do { $h.seek($by, $from); $h.tell == $by + ($from === SeekFromEnd ?? 30 !! 0) && $h.read(5) eqv Buf[uint8].new }; $h.close; $ok };
law 'tell of a handle that writes is the bytes written so far, and after a seek the place sought', (({ :w }, { :w, :bin }, { :a }, { :rw }, { :x }) X ('I ♥ Raku', 'abc', '𝄞é')).map({ (.[0], .[1]) }).List, -> %o, $x { my $h = fresh().open(|%o); my $b = $x.encode; my @at = $h.tell; for ^2 { %o<bin> ?? $h.write($b) !! $h.print($x); @at.push: $h.tell }; $h.seek(2, SeekFromBeginning); @at.push: $h.tell; $h.close; alike(@at, [0, +$b, 2 * $b, 2]) };
law 'after slurp tell is the size, and a seek takes it back', ('I ♥ Raku', 'abc', "é\n𝄞"), -> $x { my $h = made($x).open; my $first = $h.tell; $h.slurp; my $end = $h.tell; $h.seek(2, SeekFromBeginning); my $two = $h.tell; $h.close; alike(($first, $end, $two), (0, $x.encode.elems, 2)) };

# What is held back. A buffer of so many bytes: what would run over it sends out what it holds, and a text longer than it goes out itself.
law 'out-buffer holds what is printed until it would run over, or flush, or close, or another size', (^150).map({ (one-of(({ :w }, { :rw }, { :a })), one-of((10, 50)), [(^(1 + rnd(7))).map({ one-of((rnd(9) + 1, 15, 60, 4, 'flush', 5, 1000)) })]) }).List, -> %o, $size is copy, @steps { my $p = made(''); my $h = $p.open(:out-buffer($size), |%o); $h.print(''); my ($out, $held) = 0, 0; my @wrong;
    for @steps.kv -> $i, $s { if $s ~~ Str { $h.flush; $out += $held; $held = 0 } elsif $s == 1000 { $h.out-buffer = 1000; $size = 1000; $out += $held; $held = 0 } elsif $held + $s == $size { next } else { $h.print('x' x $s); if $held + $s > $size { $out += $held; $held = 0 }; if $s > $size { $out += $s } else { $held += $s } }
        @wrong.push("$i: {$p.s} for $out") unless $p.s == $out }; $h.close; @wrong.push('closed') unless $p.s == $out + $held; alike(@wrong, []) };
law 'flush sends out what is written, and of a handle that is not open it fails', (1, 5, 100), -> $k { my $p = fresh(); my $h = $p.open(:w); $h.print('foo' x $k); $h.flush; my $one = $p.slurp eq 'foo' x $k; $h.print('bar'); $h.flush; my $two = $p.slurp eq 'foo' x $k ~ 'bar'; $h.close; my \f = IO::Handle.new.flush; my $no = f ~~ Failure && f.exception ~~ X::IO::Flush; $one && $two && $no && failed(f) };

# What is set on a handle
law 'path, IO and Str of a handle are those it was made with, of a string or a path', (<foo a/b /x/y.txt - foo.bar>.List X (True, False)).List, -> $name, $path { my $h = IO::Handle.new(:path($path ?? $name.IO !! $name)); ('path' => $h.path ~~ IO::Path && same-str(~$h.path, ~$name), 'IO' => $h.IO ~~ IO::Path && same-str(~$h.IO, ~$name), 'Str' => $h.Str ~~ Str && same-str($h.Str, ~$name)) };
law 'chomp, nl-in, nl-out and encoding given to open are what the handle says, whatever it was made with', ((True, 'a', 'x', 'iso-8859-1'), (False, ['a', 'b'], 'meow', 'utf8'), (True, "\r\n", "\r\n", 'ascii'), (False, ['♥'], '', 'utf8-c8')), -> $chomp, $in, $out, $enc { my $p = made(''); my %o = :$chomp, :nl-in($in), :nl-out($out), :$enc; my @h = $p.open(|%o), IO::Handle.new(:path($p), :chomp(!$chomp), :nl-in<zz>, :nl-out<zz>).open(|%o), open($p, :a, |%o);
    my $ok = @h.map({ alike((.chomp, .nl-in, .nl-out, .encoding), ($chomp, $in, $out, $enc)) }).all; .close for @h; so $ok };
law 'and what it was made with stays when open is given none', ((True, 'foo', 'meow'), (False, 'foo', 'meow'), (False, ['2', '3'], '!'), (True, ['2', '3'], '!')), -> $chomp, $in, $out { my $x = "1foo2\nfoo3"; my $p = made($x); my $h = IO::Handle.new(:path($p), :nl-in($in), :nl-out($out), :$chomp).open(:rw); my @said = $h.nl-in, $h.nl-out, $h.chomp; my @in = $in.list; my @lines = $h.lines; $h.say('hello world'); $h.close;
    my @cut = $x.split(@in, :v); my @want = @cut.rotor(2, :partial).map(-> @p { @p[0] ~ ($chomp ?? '' !! (@p[1] // '')) }); @want.pop if $x.ends-with(any(@in)); ('said' => alike(@said, [$in, $out, $chomp]), 'lines' => alike(@lines.map(~*).List, @want.map(~*).List), 'say' => same-str($p.slurp, $x ~ 'hello world' ~ $out)) };
law ':bin of a handle stays through open: no encoding, and bytes', ('1foo2', "a\nb", ''), -> $x { my $p = made($x); my $h = IO::Handle.new(:path($p), :bin).open(:rw); my $enc = $h.encoding; my $got = $h.slurp; $h.close; $h.encoding('utf8'); my $again = $h.open(:rw); my $text = $again.slurp; $again.close; !$enc.defined && $got eqv Buf[uint8].new($x.encode) && same-str($text, $x) };
law 'nl-in assigned is what it then says, and what lines, get and words of a line go by', (('+', 'A+B+C+D'), ('♥', 'a♥b'), ([<a b>], '1a2b3'), ("\n", "x\ny"), ('42', '14224')), -> $in, $x { my $p = made($x); my $h = $p.open; my $said = ($h.nl-in = $in); my $now = $h.nl-in; my @l = $h.lines; $h.close; my $g = $p.open; $g.nl-in = $in; my $first = $g.get; $g.close; my @want = $x.split($in.list).List; alike($said, $in) && alike($now, $in) && alike(@l, [@want]) && same-str($first, @want[0]) };
law 'encoding set is what it gives and then says; bin is none', ('ascii', 'utf8', 'iso-8859-1', 'utf8-c8', 'windows-1252'), -> $enc { my $h = made('foo').open; my @said = $h.encoding($enc), $h.encoding; my \b = $h.encoding('bin'); my \now = $h.encoding; $h.close; alike(@said, [$enc, $enc]) && b === Nil && now === Nil };
law 'print-nl writes nl-out, whether from new, from open, or assigned', ("\n", '♥', "foo\n\n\nbar", 'ber', ''), -> $nl { my $p = fresh(); my &wrote = -> $h, $set { $h.nl-out = $nl if $set; my $r = $h.print-nl; $h.close; my $t = $p.slurp; $p.unlink; $r === True && $t eq $nl }; ('default' => do { my $h = $p.open(:w); $h.print-nl; $h.close; my $t = $p.slurp; $p.unlink; same-str($t, "\n") }, 'open' => wrote($p.open(:w, :nl-out($nl)), False), 'new' => wrote(IO::Handle.new(:path($p), :nl-out($nl)).open(:w), False), 'assigned' => wrote($p.open(:a, :nl-out<bar>), True)) };
law 'a handle that is closed can be closed again', ({ :w }, { :r }, { :a }, { :r, :bin }), -> %o { my $h = made('x').open(|%o); $h.close; $h.close; $h.close; same($h.opened, False) };
law 'text that the encoding cannot read dies, and the handle closes as ever', ('ascii', 'utf8'), -> $enc { my $h = made(Blob.new(0x66, 0x6F, 0xE2, 0x99, 0x6F)).open(:$enc); throws-a({ $h.slurp }) && do { $h.close; !$h.opened } };
law 'a character across the end of what is read at once is read whole', (2 ** 16 - 1, 2 ** 16 - 2, 2 ** 17 - 1, 2 ** 20 - 1, 4095), -> $k { my $p = made('a' x $k ~ '«♥' ~ "\nb"); my @l = $p.lines; equal(+@l, 2) && equal(@l[0].chars, $k + 2) && same-str(@l[0].substr($k), '«♥') && equal($p.slurp.chars, $k + 4) };
law 'a line longer than what is read at once is one line, one word, one match, one piece', (65536 + 10, 2 * 65536 + 3), -> $k { my $p = made('a' x $k); my &count = -> &ask { my $h = $p.open; my $c = +ask($h).List; $h.close; $c }; my %do = lines => { .lines }, words => { .words }, comb => { .comb(/.+/) }, comb-Int => { .comb($k) }, split => { .split(/.+/, :skip-empty) };
    so(%do.map({ my $want = .key eq 'split' ?? 0 !! 1; +.value.($p).List == $want && count(.value) == $want }).all) };

# UTF-16 in files
my @texts = ("I ♥ Raku\n", '𝄞 clef', 'plain', "two\nlines\n", '日本語').List;
sub units($x) { $x.ords.map({ $_ > 0xFFFF ?? |(0xD7C0 + ($_ +> 10), 0xDC00 + ($_ +& 0x3FF)) !! $_ }).List }
sub le(@u) { @u.map({ |($_ +& 255, $_ +> 8) }).List }
sub be(@u) { @u.map({ |($_ +> 8, $_ +& 255) }).List }
law 'utf16le and utf16be in a file: the units in that order, with no mark, read back by slurp, lines and decode', (@texts X <utf16le utf16be>).map({ (.[0], .[1]) }).List, -> $x, $enc { my $p = fresh(); $p.spurt($x, :$enc); my @want = $enc eq 'utf16le' ?? le(units($x)) !! be(units($x)); my $q = fresh(); my $h = $q.open(:w, :$enc); $h.print($x); $h.close;
    ('bytes' => alike($p.slurp(:bin).list.List, @want.List) && alike($q.slurp(:bin).list.List, @want.List) && alike($x.encode($enc).list.flatmap({ $_ }).List.elems, $x.encode($enc).list.elems), 'text' => same-str($p.slurp(:$enc), $x) && same-str($p.slurp(:bin).decode($enc), $x), 'lines' => alike($p.lines(:$enc).List, $x.lines.List), 'handle' => do { my $r = $p.open(:$enc); my $t = $r.slurp; $r.close; same-str($t, $x) }) };
law 'utf16 in a file begins with one byte order mark, also when more is appended, and the mark is no text', @texts, -> $x { my $p = fresh(); $p.spurt($x, :enc<utf16>); my $one = $p.slurp(:bin).list.List; my $h = $p.open(:a, :enc<utf16>); $h.print($x); $h.close; my $two = $p.slurp(:bin).list.List; my $q = fresh(); my $w = $q.open(:w, :enc<utf16>); $w.print($x); $w.print($x); $w.close;
    ('one' => alike($one, (0xFF, 0xFE, |le(units($x))).List) || alike($one, (0xFE, 0xFF, |be(units($x))).List), 'two' => alike($two, (|$one, |$one.skip(2)).List), 'handle' => alike($q.slurp(:bin).list.List, $two), 'text' => same-str($p.slurp(:enc<utf16>), $x ~ $x)) };
law 'utf16 is read in the order that its mark says', (@texts X (True, False)).map({ (.[0], .[1]) }).List, -> $x, $little { my $p = made(Blob.new(|($little ?? (0xFF, 0xFE, |le(units($x))) !! (0xFE, 0xFF, |be(units($x)))))); same-str($p.slurp(:enc<utf16>), $x) && alike($p.lines(:enc<utf16>).List, $x.lines.List) };

done-laws;
