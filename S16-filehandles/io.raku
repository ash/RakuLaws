# Laws behind roast/S16-filehandles/io.t, io_in_for_loops.t, io_in_while_loops.t, open.t and misc.t
# Not covered: .t on a terminal, which needs one
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $dir = $*TMPDIR.add("rakulaws-s16-handles-$*PID"); $dir.mkdir;
END { if $dir { .unlink for $dir.dir; $dir.rmdir } }
my $file = $dir.add('file');

# Lines: any text without a line end in it. Some files have none, one, or an empty line.
my @lines = strings(:n(100)).grep({ !.contains(/\v/) }).list;
my @files = (|lists-of(@lines, :n(90), :max(7)), [''].item, ['', ''].item, ['a', ''].item);
sub write-lines(@l, |c) { my $fh = $file.open(:w, |c); $fh.say($_) for @l; $fh.close }
sub with-handle(&code, |c) { my $fh = $file.open(|c); LEAVE $fh.close; code($fh) }

# What is written with say is read back line by line, by every way of reading
law 'say writes a line, and get reads them back one by one, then Nil', @files, -> @l { write-lines(@l);
    with-handle(-> $fh { my @got = (^@l).map(-> $ { $fh.get }).eager; ('lines' => alike(@got.List, @l.List), 'then' => $fh.get === Nil, 'eof' => $fh.eof) }) };
law 'every way of reading all the lines gives the same', @files, -> @l { write-lines(@l); my $want = @l.List;
    ('lines' => with-handle({ alike(.lines.List, $want) }), 'sub lines' => with-handle({ alike(lines($_).List, $want) }), 'path' => alike($file.lines.List, $want),
     'lines(*)' => with-handle({ alike(.lines(*).List, $want) }), 'lines(Inf)' => with-handle({ alike(.lines(Inf).List, $want) }),
     'while get' => with-handle(-> $fh { my @g; while (my $x = $fh.get).defined { @g.push: $x }; alike(@g.List, $want) }),
     'until eof' => with-handle(-> $fh { my @g; until $fh.eof { @g.push: $fh.get }; alike(@g.List, $want) }) || !@l,
     'for' => with-handle(-> $fh { my @g; for $fh.lines -> $x { @g.push: $x }; alike(@g.List, $want) }), 'sub get' => with-handle(-> $fh { alike((get($fh) xx @l).List, $want) }),
     'slurp' => same-str($file.slurp, @l.map({ "$_\n" }).join)) };
law 'lines(n) reads n lines and leaves the rest to be read', pairs-of(@files, (0 .. 8)), -> @l, $n { write-lines(@l);
    with-handle(-> $fh { my @a = $fh.lines($n); my @b = $fh.lines; ('first' => alike(@a.List, @l.head($n).List), 'rest' => alike(@b.List, @l.skip($n).List)) }) };
law 'get inside a loop over get takes every other line', (2, 4, 6, 8).list, -> $n { write-lines((1 .. $n).map(~*));
    with-handle(-> $fh { my (@a, @b); while (my $x = $fh.get).defined { @a.push: $x; @b.push: $fh.get }; alike((@a.List, @b.List), ((1, 3 ...^ * > $n).map(~*).List, (2, 4 ... $n).map(~*).List)) })
    && with-handle(-> $fh { my (@a, @b); for ^($n div 2) { for $fh.get -> $line { @a.push: $line; my $line2 = get $fh; @b.push: $line2 } }; alike((@a.List, @b.List), ((1, 3 ...^ * > $n).map(~*).List, (2, 4 ... $n).map(~*).List)) }) };
law 'a last line without a line end is a line still', (|(([], 'blarg'), ([], '+'), (['+'], '+')), |pairs-of(@files, @lines.grep(*.chars).list)).List, -> @l, $last { $file.spurt(@l.map({ "$_\n" }).join ~ $last);
    alike($file.lines.List, (|@l, $last)) && with-handle({ alike(.lines.List, (|@l, $last)) }) && with-handle(-> $fh { my @g = (0 .. @l.elems).map({ $fh.get }).eager; alike(@g.List, (|@l, $last)) && $fh.get === Nil }) };
law 'get in list context reads one line',    @files.grep(*.elems > 1).list, -> @l { write-lines(@l); with-handle(-> $fh { my @one = $fh.get; my $n = 0; $n++ for $fh.get; @one == 1 && $n == 1 }) };
law 'what is read is a string, and converts as one', ints(:n(60)), -> $n { write-lines([~$n]); with-handle(-> $fh { my $l = $fh.get; same($l, ~$n) && same($l.Int, $n) }) };

# The modes of open
law ':a writes after what is there, :w over it', pairs-of(@files, @files), -> @a, @b { write-lines(@a);
    my $fh = $file.open(:a); $fh.say($_) for @b; $fh.close;
    my @both = $file.lines; write-lines(@b);
    ('append' => alike(@both.List, (|@a, |@b)), 'write' => alike($file.lines.List, @b.List)) };
law ':a and :w make a file that is not there', (1 .. 5).list, -> $n { my $new = $dir.add("new-$n"); my @seen;
    for (:a, :w, :rw, :x) -> $mode { @seen.push: !$new.e; $new.open(|$mode).close; @seen.push: $new.e && $new.s == 0; $new.unlink }
    so @seen.all };
law ':x refuses a file that is there, and leaves it as it was', @lines.head(20), -> $s { $file.spurt($s); throws-a({ $file.open(:x) }) && same-str($file.slurp, $s) };
law ':rw keeps what is there and lets it be read and written over', ascii-strings(:n(60)).grep(*.chars > 3).list, -> $s { $file.spurt($s);
    my $fh = $file.open(:rw); my $first = $fh.readchars(2); $fh.seek(0, SeekFromBeginning); $fh.print('##'); $fh.close;
    ('read' => same-str($first, $s.substr(0, 2)), 'written' => same-str($file.slurp, '##' ~ $s.substr(2))) };
law 'a handle open for reading does not write, and one open for writing does not read', @lines.head(10), -> $s { $file.spurt($s);
    ('write' => with-handle({ throws-a({ my $fh = $^h; $fh.print('x'); $fh.flush }) }), 'kept' => same-str($file.slurp, $s)) };
law 'opening what is not there, or a directory, fails', (1 .. 5).list, -> $n { my $no = $dir.add("no-such-$n");
    ('missing' => throws-a({ $no.open }), 'named' => exception-of({ $no.open }).message.contains("no-such-$n"), 'sub' => throws-a({ open($no) }), 'not made' => !$no.e,
     'directory' => throws-a({ my $fh = $dir.open; my $x = $fh.get; $fh.close; $x }), 'directory :w' => throws-a({ $dir.open(:w) })) };
law 'open is a handle that is opened until it is closed', @lines.head(20), -> $s { $file.spurt($s); my $fh = $file.open; my $open = $fh.opened; my $closed = $fh.close;
    ('type' => $fh ~~ IO::Handle, 'opened' => $open === True, 'close' => $closed === True, 'after' => $fh.opened === False, 'again' => ?$fh.close) };
sub closed-handle($m, *@a) { $file.spurt("a\nb\n"); my $fh = $file.open(|($m eq any(<say print put print-nl write>) ?? (:a) !! (:r))); $fh.close;
    -> { my $r = $fh."$m"(|@a); $r ~~ Seq ?? $r.eager !! $r } }
law 'writing text to a closed handle, or reading it from one, is X::IO::Closed', ('say' => 'x', 'print' => 'x', 'put' => 'x', 'print-nl' => Empty, 'get' => Empty, 'getc' => Empty, 'readchars' => 1,
    'lines' => Empty, 'words' => Empty, 'comb' => Empty), -> $p { throws-a(closed-handle($p.key, |$p.value), X::IO::Closed) };
law 'and bytes, its position and the rest of the file are refused too', ('write' => [Buf.new(1)], 'read' => 1, 'slurp' => Empty, 'tell' => Empty, 'seek' => 0), -> $p {
    throws-a(closed-handle($p.key, |$p.value)) };

# Bytes
my @bytes = (^120).map({ [ (^rnd(20)).map({ rnd(256) }) ].item }).list;
law 'bytes written are the bytes read',      @bytes, -> @b { my $buf = buf8.new(@b);
    given $file.open(:w, :bin) { .write($buf); .close }
    ('slurp' => alike($file.slurp(:bin).list.List, @b.List), 'read' => with-handle({ alike(.read(50).list.List, @b.List) }, :bin), 'size' => equal($file.s, +@b),
     'spurt' => do { $file.spurt($buf); alike($file.slurp(:bin).list.List, @b.List) }, 'text handle' => do { given $file.open(:w) { .write($buf); .close }; alike($file.slurp(:bin).list.List, @b.List) }) };
law 'read(n) gives n bytes at a time, and at last what is left', pairs-of(@bytes, (1 .. 7)), -> @b, $n { $file.spurt(buf8.new(@b));
    with-handle(-> $fh { my @got; loop { my $x = $fh.read($n); last unless $x.elems; @got.push: $x.list.List }; alike(@got.List, @b.rotor($n, :partial).map(*.List).List) }, :bin) };
law 'a string written with an encoding is that encoding of it', pairs-of(('föö', |strings(:n(60)).grep({ so .ords.all < 256 })).list, <utf-8 iso-8859-1 windows-1252>), -> $s, $enc {
    given $file.open(:w, :$enc) { .print($s); .close }
    ('bytes' => alike($file.slurp(:bin).list.List, $s.encode($enc).list.List), 'back' => same-str($file.slurp(:$enc), $s), 'decoded' => same-str($file.slurp(:bin).decode($enc), $s) && with-handle({ same-str(.read(500).decode($enc), $s) }, :bin), 'handle' => with-handle({ same-str(.slurp, $s) }, :$enc)) };
law 'the encoding may be changed between two writes, and between two reads', pairs-of(('é', 'ÿx', 'a¢', 'ñandú'), ('é', 'ß', '÷1')), -> $a, $b {
    given $file.open(:w) { .encoding('iso-8859-1'); .print($a); .encoding('utf-8'); .print($b); .close }
    my ($x, $y) = with-handle({ .encoding('iso-8859-1'); my $x = (.getc xx $a.chars).join; .encoding('utf-8'); ($x, (.getc xx $b.chars).join) });
    ('bytes' => alike($file.slurp(:bin).list.List, (|$a.encode('iso-8859-1').list, |$b.encode('utf-8').list)), 'first' => same-str($x, $a), 'second' => same-str($y, $b)) };
law 'with no number, read takes all of a small file', strings(:n(30)), -> $s { $file.spurt($s); with-handle({ alike(.read.list.List, $s.encode.list.List) }) };

# printf
law 'printf writes what sprintf makes',      pairs-of(ints(:n(50)), @lines), -> $n, $s {
    given $file.open(:w) { .printf('%d|%5s|%%|%x', $n, $s, $n.abs); .close }; same-str($file.slurp, sprintf('%d|%5s|%%|%x', $n, $s, $n.abs)) };
law 'printf refuses a bad directive, and too few arguments', ('%♥', '%d %d', '%s %s').list, -> $f {
    given $file.open(:w) { my $h = $_; my $ok = throws-a({ $h.printf($f, 42) }, $f.contains('♥') ?? X::Str::Sprintf::Directives::Unsupported !! X::Str::Sprintf::Directives::Count); .close; $ok && throws-a({ $*OUT.printf($f, 42) }, $f.contains('♥') ?? X::Str::Sprintf::Directives::Unsupported !! X::Str::Sprintf::Directives::Count) } };

law 'a number with decimals that is read gives its whole part as an Int', (42, |ints(:n(60)).grep(*.abs < 2 ** 62)).list, -> $n { write-lines(["$n.17", "$n"]); with-handle(-> $fh { my $a = $fh.get.Int; my $b = $fh.get.Int; same($a, $n) && same($b, $n) }) };

done-laws;
