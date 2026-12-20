# Laws behind roast/S16-io/lines.t, basic-open.t, newline.t and bom.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

my $dir = $*TMPDIR.add("rakulaws-s16-lines-$*PID"); $dir.mkdir;
END { if $dir { .unlink for $dir.dir; $dir.rmdir } }
my $file = $dir.add('file');
sub with-handle(&code, |c) { my $fh = $file.open(|c); LEAVE $fh.close; code($fh) }

# Pieces hold none of the characters a separator here is made of.
my @pieces = strings(:n(80)).grep({ !.contains(/<[\v;:+]>/) }).list;
my @seps = "\n", "\r", ';', '::', ":\n:", '+;+';
my @cases = (^250).map({ my $sep = one-of(@seps); ([ (^(1 + rnd(7))).map({ one-of(@pieces) }) ].item, $sep) }).list;
# What a reader sees of pieces joined by a separator: a last empty piece is no line.
sub seen(@p) { @p[*-1] eq '' ?? @p.head(*-1).List !! @p.List }

law 'nl-in says where lines end, and chomp takes the end off', @cases, -> @p, $sep { $file.spurt(@p.join($sep)); my $want = seen(@p);
    ('handle' => with-handle({ alike(.lines.List, $want) }, :nl-in($sep)), 'path' => alike($file.lines(:nl-in($sep)).List, $want), ':chomp' => with-handle({ alike(.lines.List, $want) }, :nl-in($sep), :chomp),
     'elems' => equal($file.lines(:nl-in($sep)).elems, +$want), 'get' => with-handle({ my $l = .get; $want ?? same-str($l, $want[0]) !! !$l.defined }, :nl-in($sep)),
     'set later' => with-handle({ .nl-in = $sep; alike(.lines.List, $want) })) };
law 'with :!chomp the lines joined are the file', @cases, -> @p, $sep { $file.spurt(@p.join($sep)); my @l = $file.lines(:nl-in($sep), :!chomp);
    ('join' => same-str(@l.join, @p.join($sep)), 'number' => equal(+@l, +seen(@p)), 'ends' => so @l.head(*-1).map({ .ends-with($sep) }).all) };
law 'nl-in may be several separators, whichever comes first', (^150).map({ my @p = (^(1 + rnd(6))).map({ one-of(@pieces) }); (@p.item, [ (^@p).map({ one-of(("\n", ';', '::')) }) ].item) }).list, -> @p, @ends {
    $file.spurt((^@p).map({ @p[$_] ~ @ends[$_] }).join); alike($file.lines(:nl-in("\n", ';', '::')).List, @p.List) };
law 'LF and CR LF both end a line when nothing is said', pairs-of(lists-of(@pieces, :n(60), :max(6)), lists-of(["\n", "\r\n"], :n(40), :max(6)).grep(*.elems).list), -> @p, @ends {
    $file.spurt((^@p).map({ @p[$_] ~ @ends[$_ % @ends] }).join); alike($file.lines.List, @p.List) };
law 'the lines of a file are the lines of its text', strings(:n(120)), -> $s { $file.spurt($s); alike($file.lines.List, $s.split(/\r\n | \n/).List.&{ $_[*-1] eq '' ?? .head(*-1).List !! $_ }) };
law 'nl-out ends what say and put write, and a reader with that nl-in gets it back', pairs-of(@pieces, @seps), -> $s, $sep { given $file.open(:w, :nl-out($sep)) { .say($s); .put($s); .print($s); .print-nl; .close }
    ('bytes' => same-str($file.slurp, "$s$sep" x 3), 'lines' => alike($file.lines(:nl-in($sep)).List, ($s, $s, $s))) };

law 'a text handle reads CR LF as \n, while the bytes of the file stay', strings(:n(60)), -> $s { my $t = "$s\r\n$s\r\n"; $file.spurt($t); my $want = $t.subst("\r\n", "\n", :g);
    ('slurp' => same-str($file.slurp, $want), 'handle' => with-handle({ same-str(.slurp, $want) }), 'lines' => same-str($file.lines(:!chomp).join, $want), 'bytes' => same-str($file.slurp(:bin).decode, $t)) };
law 'after a line is read, tell is how many bytes it and its end took', lists-of(@pieces, :n(60), :max(6)), -> @l { $file.spurt(@l.map({ "$_\n" }).join);
    with-handle(-> $fh { my @t = @l.map({ $fh.get; $fh.tell }).eager; my $n = 0; alike(@t.List, @l.map({ $n += .encode.bytes + 1; +$n }).List) }) };

# Taking some of the lines
my @some = (^60).map({ [ (^rnd(9)).map({ one-of(@pieces) }) ].item }).list;
sub put-lines(@l) { $file.spurt(@l.map({ "$_\n" }).join) }
law 'a limit takes that many lines, or all there are', pairs-of(@some, (0, 1, 2, 3, 5, 2000)), -> @l, $n { put-lines(@l); my $want = @l.head($n).List;
    ('path' => alike($file.lines($n).List, $want), 'handle' => with-handle({ alike(.lines($n).List, $want) }), 'sub' => with-handle({ alike(lines($_, $n).List, $want) })) };
law 'lines can be sliced, counted and rotored', @some, -> @l { put-lines(@l);
    ('slice' => alike($file.lines[1, 2], @l.List[1, 2]), 'last' => !@l || same-str($file.lines[*-1], @l[*-1]), 'elems' => equal($file.lines.elems, +@l), 'rotor' => alike($file.lines.rotor(3, :partial).map(*.List).List, @l.rotor(3, :partial).map(*.List).List)) };
law 'lines leaves the handle open, and with :close shuts it when they are all read', pairs-of(@some, (Inf, 2)), -> @l, $n { put-lines(@l); my ($a, $b) = $file.open, $file.open; my @a = $a.lines($n); my $open = $a.opened; $a.close; my @b = $b.lines($n, :close); my $shut = !$b.opened; $b.close;
    ('same lines' => alike(@a.List, @b.List), 'open' => $open, 'closed' => $shut) };
law 'reading lines lazily takes no more than is asked for', (3 .. 9).list, -> $n { put-lines((1 .. $n).map(~*)); with-handle(-> $fh { my @got; for $fh.lines { @got.push: $_; last if @got == 2 }; alike((|@got, $fh.get), <1 2 3>».Str.List) }) };
law 'a long line, and many lines, come back whole', (10, 1000, 4095, 4096, 65535, 65536, 70000, 200001).list, -> $n { put-lines(['é' x $n, 'x', 'b' x $n]); alike($file.lines.map(*.chars).List, ($n, 1, $n)) && do { put-lines((^($n div 10)).map(~*)); equal($file.lines.map(*.Int).sum, (^($n div 10)).sum) } };

# newline.t: the newline pragma says what "\n" is
law '"use newline" sets the bytes of \n, both ways', (':lf' => (0x0A,), ':cr' => (0x0D,), ':crlf' => (0x0D, 0x0A)), -> $p { my ($b, $back) = EVAL "use newline {$p.key}; (\"a\\nb\".encode('ascii').list.List, Buf.new(0x61, {$p.value.join(', ')}, 0x62).decode('ascii') eq \"a\\nb\")";
    ('encode' => alike($b, (0x61, |$p.value, 0x62)), 'decode' => $back) };

# bom.t
my @texts = (|strings(:n(60)), '', 'pivo').list;
law 'a byte order mark at the start of UTF-8 is taken off', @texts, -> $s { my $b = Buf.new(0xEF, 0xBB, 0xBF, |$s.encode.list); $file.spurt($b);
    ('decode' => same-str($b.decode('utf-8'), $s), 'chars' => equal($b.decode('utf-8').chars, $s.chars), 'slurp' => same-str($file.slurp, $s), 'lines' => alike($file.lines.List, $s.lines.List), 'get' => with-handle({ my $l = .get; $s ?? same-str($l, $s.lines[0] // '') !! !$l.defined }),
     'binary keeps it' => equal($file.slurp(:bin).elems, $b.elems)) };
law 'one that is not at the start stays',    @texts.head(40), -> $s { my $t = "a\x[FEFF]$s"; $file.spurt($t); same-str($file.slurp, $t) && same-str($t.encode.decode, $t) };

done-laws;
