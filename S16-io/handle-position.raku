# Laws behind roast/S16-io/getc.t, readchars.t, eof.t, supply.t and handles-between-threads.t
# Not covered: watch.t (file events come when the system sends them), and the parts of eof.t that need a terminal or /proc
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $dir = $*TMPDIR.add("rakulaws-s16-position-$*PID"); $dir.mkdir;
END { if $dir { .unlink for $dir.dir; $dir.rmdir } }
my $file = $dir.add('file');
my @texts = (|strings(:n(100)), "e\x[301]\x[323]x", "a♥c", "o\x[308]" x 5, "\x[1F468,200D,1F469]!", "\x[1F1E6,1F1E7]x", "TestÄÖÜ\n\n0", 'fo♥').list;
my @bytes = (^100).map({ [ (^rnd(24)).map({ rnd(256) }) ].item }).list;
sub with-handle(&code, |c) { my $fh = $file.open(|c); LEAVE $fh.close; code($fh) }

# By characters. CR LF, which a text handle reads as \n, has its laws in lines.raku.
law 'getc gives the characters one by one, then Nil', @texts, -> $s { $file.spurt($s);
    with-handle(-> $fh { my @got; while (my $c = $fh.getc).defined { @got.push: $c }; alike(@got.List, $s.comb.List) && $fh.getc === Nil && with-handle(-> $g { same-str((getc($g) // ''), $s.comb[0] // '') }) && with-handle(-> $g { my @sub; @sub.push: $_ while defined($_ = getc $g); alike(@sub.List, $s.comb.List) }) }) };
law 'readchars(n) gives n characters at a time, then the empty string', pairs-of(@texts, (1 .. 5)), -> $s, $n { $file.spurt($s);
    with-handle(-> $fh { my @got; while $fh.readchars($n) -> $c { @got.push: $c }; my $end = $fh.readchars($n); alike(@got.List, $s.comb($n).List) && same($end, '') }) };
law 'getc, readchars, get and slurp go on from one another', @texts.grep({ !.contains("\r") }).list, -> $s { my $t = "{$s}\nline\nrest $s"; $file.spurt($t);
    with-handle(-> $fh { my $a = $fh.getc; my $b = $fh.readchars(2); my $c = $fh.get; my $d = $fh.slurp; same-str("$a$b$c\n$d", $t) || $t.substr(0, 3).contains("\n") && same-str($a ~ $b ~ $c ~ "\n" ~ $d, $t) }) };
law 'readchars gives a long text whole',     (4095, 4096, 65535, 65536, 100000).list, -> $n { my $t = 'é' x $n ~ 'x'; $file.spurt($t); with-handle({ equal(.readchars($n).chars, $n) && same-str(.readchars(5), 'x') }) };
law 'no character is read from a directory', (1,), -> $ { throws-a({ my $fh = $dir.open; my $c = $fh.getc; $fh.close; $c }) && throws-a({ my $fh = $dir.open; my $c = $fh.readchars(1); $fh.close; $c }) && throws-a({ my $fh = $dir.open; my $c = $fh.readchars; $fh.close; $c }) };

# By bytes: seek and tell
law 'tell is how many bytes were read',      pairs-of(@bytes, (1 .. 12)), -> @b, $n { $file.spurt(buf8.new(@b)); with-handle(-> $fh { my $start = $fh.tell; my $got = $fh.read($n); $start == 0 && equal($fh.tell, $n min +@b) && alike($got.list.List, @b.head($n).List) }, :bin) };
law 'seek from the beginning, then read, gives the bytes from there', pairs-of(@bytes, (0 .. 24)), -> @b, $at { $file.spurt(buf8.new(@b));
    with-handle(-> $fh { $fh.read(3); $fh.seek($at, SeekFromBeginning); my $t = $fh.tell; equal($t, $at) && alike($fh.read(100).list.List, @b.skip($at).List) }, :bin) };
law 'seek from where one is, and from the end', pairs-of(@bytes.grep(*.elems > 4).list, (0 .. 4)), -> @b, $n { $file.spurt(buf8.new(@b));
    with-handle(-> $fh { $fh.read(2); $fh.seek($n - 2, SeekFromCurrent); my $x = $fh.read(1).list.List; $fh.seek(-$n, SeekFromEnd); my $t = $fh.tell; my $y = $fh.read(9).list.List;
        ('current' => alike($x, @b.skip($n).head(1).List), 'tell' => equal($t, @b - $n), 'end' => alike($y, @b.tail($n).List)) }, :bin) };
law 'seek back to the beginning reads a text again', @texts, -> $s { $file.spurt($s); with-handle(-> $fh { my $a = $fh.slurp; $fh.seek(0, SeekFromBeginning); my $b = $fh.slurp; same-str($a, $s) && same-str($b, $s) }) };
law 'after a seek past text already read, reading goes on from there', ascii-strings(:n(60)).grep(*.chars > 5).list, -> $s { $file.spurt($s); with-handle(-> $fh { $fh.getc; $fh.seek(4, SeekFromBeginning); same-str($fh.slurp, $s.substr(4)) }) };
law 'writing after a seek writes over what is there', pairs-of(@bytes.grep(*.elems > 6).list, (0 .. 4)), -> @b, $at { $file.spurt(buf8.new(@b)); given $file.open(:rw, :bin) { .seek($at, SeekFromBeginning); .write(Buf.new(1, 2)); .close }; alike($file.slurp(:bin).list.List, (|@b.head($at), 1, 2, |@b.skip($at + 2))) };

# eof
law 'eof is false while there is more to read, and true when there is not', @texts.grep(*.chars).list, -> $s { $file.spurt($s);
    with-handle(-> $fh { my $fresh = $fh.eof; my @e; for ^$s.chars { @e.push: $fh.eof; $fh.getc }; ('fresh' => $fresh === False, 'before each' => !so(@e.any), 'after all' => $fh.eof === True) }) };
law 'eof is true after slurp, lines, and a seek past the end; a seek back makes it false', (|@texts.grep(*.encode.bytes > 3), "x\r\ny", "one\r\ntwo\r\nthree", "EOF_TESTING\n\n", 'meows').list, -> $s { $file.spurt($s); my $size = $file.s;
    my sub after(&c) { with-handle(-> $fh { c($fh); $fh.eof }) }
    ('slurp' => after({ .slurp }) === True, 'lines' => after({ .lines.elems }) === True, 'lines, not used' => after({ .lines; 1 }) === True, 'past' => after({ .seek(1000, SeekFromBeginning) }) === True, 'past the end' => after({ .seek(5, SeekFromEnd) }) === True,
     'back' => after({ .seek(1000, SeekFromBeginning); .seek(1, SeekFromBeginning) }) === False, 'back after slurp' => after({ .slurp; .seek($size - 1, SeekFromBeginning) }) === False) };
law 'an empty file is at eof once something was asked of it', (1, 42).list, -> $n { $file.spurt(''); with-handle(-> $fh { $fh.read($n); $fh.eof === True }) && with-handle(-> $fh { $fh.get; $fh.eof === True }) };

# Supply
sub all-of($supply) { my $p = start { my @got; react { whenever $supply { @got.push: $_ } }; @got.List }; await Promise.anyof($p, Promise.in(5)); $p.status === Kept ?? $p.result !! Nil }
law 'the Supply of a handle gives the text in pieces of the size asked for', pairs-of(@texts, (1 .. 6), :n(60)), -> $s, $size { $file.spurt($s); with-handle({ alike(all-of(.Supply(:$size)), $s.comb($size).List) }) };
law 'and of a binary handle the bytes',      pairs-of(@bytes, (1 .. 6), :n(60)), -> @b, $size { $file.spurt(buf8.new(@b)); with-handle({ alike(all-of(.Supply(:$size)).map(*.list.List).List, @b.rotor($size, :partial).map(*.List).List) }, :bin) };

# Threads: one at a time, each awaited before the next
sub on-thread(&c) { my $p = start c(); await Promise.anyof($p, Promise.in(5)); $p.status === Kept ?? $p.result !! die "not done: {$p.status}" }
law 'a handle opened on one thread is written, read and closed on others', lists-of(words-domain(:n(30)), :n(40), :max(6)), -> @w {
    my $out = on-thread({ $file.open(:w) }); for @w -> $w { on-thread({ $out.say($w) }) }; on-thread({ $out.close });
    my $in = on-thread({ $file.open }); my @got = @w.map({ $++ %% 2 ?? $in.get !! on-thread({ $in.get }) }).eager; my $end = !@w || $in.eof; $in.close;
    ('lines' => alike(@got.List, @w.List), 'eof' => $end, 'file' => same-str($file.slurp, @w.map({ "$_\n" }).join)) };
law 'a program reads its input on another thread', (['foo', 'bar', 'baz'], ['a b', '']), -> @l { my $p = run($*EXECUTABLE, '-e', 'await start { say $*IN.get.uc for ^' ~ @l.elems ~ ' }', :in, :out); $p.in.print(@l.map({ "$_\n" }).join); $p.in.close; same-str($p.out.slurp(:close), @l.map({ "{.uc}\n" }).join) };

law 'the same for ASCII without a carriage return, the handle asked again and again', (|@texts.grep({ .encode.bytes == .chars > 3 && !.contains("\r") }), |(1 .. 12).map({ "line $_\n" x $_ }), 'a' x 900, "EOF_TESTING\n\n", 'meows').list, -> $s { $file.spurt($s); my $size = $file.s;
    my sub after(&c) { with-handle(-> $fh { c($fh); $fh.eof }) }
    ('fresh' => after({ 1 }) === False, 'slurp' => after({ .slurp }) === True, 'lines' => after({ .lines.elems }) === True, 'lines, not used' => after({ .lines; 1 }) === True, 'back after slurp' => after({ .slurp; .seek($size - 1, SeekFromBeginning) }) === False,
     'one after the other' => with-handle(-> $fh { my @e; @e.push: $fh.eof; $fh.seek(1000, SeekFromBeginning); @e.push: $fh.eof; $fh.seek(1, SeekFromBeginning); @e.push: $fh.eof; $fh.slurp; @e.push: $fh.eof; $fh.seek(1, SeekFromBeginning); @e.push: $fh.eof; $fh.seek(1000, SeekFromBeginning); @e.push: $fh.eof; alike(@e.List, (False, True, False, True, False, True)) })) };

done-laws;
