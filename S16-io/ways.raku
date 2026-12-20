# Laws behind roast/S16-io/*.t: every way of taking lines and words, junctions and prompt with the methods that are asked, and the Supply of a handle.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $dir = $*TMPDIR.add("rakulaws-s16-iocases-$*PID"); $dir.mkdir;
END { if $dir { .unlink for $dir.dir; $dir.rmdir } }
my $file = $dir.add('file');
sub out(&code, |c) { { my $*OUT = $file.open(:w, |c); code(); $*OUT.close }; $file.slurp(:bin).decode }
sub err(&code, |c) { { my $*ERR = $file.open(:w, |c); code(); $*ERR.close }; $file.slurp(:bin).decode }
class Odd { has $.x; method gist { "[$.x]" }; method Str { 'pass' } }
class Count { has $.name; has $.n = 0; method gist { "{$!name}-gist-{$!n++}" }; method Str { " {$!name}-{$!n++}\n" } }
my @endings = "\n", "\r", ';', ":\n:", ("\n", "\r\n", "\r");
my @chomp = ((), ''), (\(:chomp), ''), (\(:!chomp), Nil);
my $text = join "\n", "word0 word1 word2 word3", " word4\tword5         \n\t\nword6", "  \c[SPACE]     word7", "\c[NO-BREAK SPACE]        word8", "\c[OGHAM SPACE MARK]  word9", "\c[EN QUAD] \c[EM QUAD] \c[EN SPACE] \c[EM SPACE] word10", "\c[THREE-PER-EM SPACE] \c[FOUR-PER-EM SPACE] \c[SIX-PER-EM SPACE] word11",
    "\c[FIGURE SPACE] \c[PUNCTUATION SPACE] \c[THIN SPACE]  word12", "\c[HAIR SPACE] \c[NARROW NO-BREAK SPACE] \c[MEDIUM MATHEMATICAL SPACE]", "\c[IDEOGRAPHIC SPACE] word13     word14 \c[IDEOGRAPHIC SPACE]", '';
my @words = (^15).map({ "word$_" });
my %take = 'loop' => -> \s { my @r; for s { @r.push: $_ }; @r.List }, 'array' => -> \s { my @r = s; @r.List }, 'slice' => -> \s { s[1, 2].List }, 'count' => -> \s { s.elems }, 'Seq' => -> \s { s ~~ Seq ?? s.eager.List !! 'no Seq' };

law 'a junction in a junction: say and note write it whole, print asks each eigenstate for its string', <sub method handle>, -> $how { my sub j { my $o = Count.new(name => 'c'); ($o, ($o,).any).all };
    my $said = out({ $how eq 'sub' ?? (say j) !! $how eq 'method' ?? j.say !! $*OUT.say(j) }); my $printed = out({ $how eq 'sub' ?? (print j) !! $how eq 'method' ?? j.print !! $*OUT.print(j) }); my $noted = $how eq 'handle' ?? $said !! err({ $how eq 'sub' ?? (note j) !! j.note });
    ('say' => $said.lines == 1 && $said.contains('c-gist-0') && $said.contains('c-gist-1'), 'note' => $noted.lines == 1 && $noted.contains('c-gist-0') && $noted.contains('c-gist-1'), 'print' => alike($printed.lines.sort.List, (' c-0', ' c-1'))) };
law 'prompt writes the string of what it is given, and leaves chomp and separator to the input', (('', ''), ('a', 'a'), (42, '42'), ([<a b c>], 'a b c'), ([<a b>, (42, (3, 5))], 'a b 42 3 5'), (Odd.new, 'pass')), -> $prompt, $text { my $in = $dir.add('in'); $in.spurt("foobar\nbarbar\nberbar"); my @got;
    my $a = do { my $*IN = $in.open; LEAVE $*IN.close; out({ @got.push: prompt($prompt) }) }; my $b = do { my $*IN = $in.open(:!chomp, :nl-in<oba>); LEAVE $*IN.close; out({ @got.push: prompt($prompt) }, :nl-out<MEOW>) }; my $c = do { my $*IN = $in.open(:nl-in<oba>); LEAVE $*IN.close; out({ @got.push: prompt() }) };
    ('written' => same-str($a, $text) && same-str($b, $text) && same-str($c, ''), 'read' => alike(@got.List, ('foobar', 'fooba', 'fo'))) };
law 'lines with each line end, chomped and not: one by one, the rest, slices, the last and their number', (@endings X @chomp).map({ .[0], |.[1] }).list, -> $eol, $how, $end { my @text = <zero one two three four>; $file.spurt(@text.join($eol[0])); my $e = $end // $eol[0]; my \how = $how ~~ Capture ?? $how !! \();
    my $h = $file.open(:nl-in($eol), |how); my $first; for $h.lines -> $l { $first = $l; last }; my @rest = $h.lines; my $open = $h.opened; $h.close; my $g = $file.open(:nl-in($eol), |how); my @two = $g.lines[1, 2]; my $last = $g.lines[* - 1]; $g.close; my @p = $file.lines(:nl-in($eol), |how)[1, 2, * - 1];
    ('first' => same-str($first, "zero$e"), 'rest' => same-str(($first, |@rest).join, @text.join($e)), 'open' => $open, 'slice' => same-str(@two.join, "one{$e}two$e"), 'last' => same-str($last, 'four'), 'path' => alike(@p.List, ("one$e", "two$e", 'four')), 'path last' => same-str($file.lines(:nl-in($eol), |how)[* - 1], 'four'), 'elems' => equal($file.lines(:nl-in($eol), |how).elems, 5)) };
law 'a slice of lines that were asked to close the handle closes it', (1, 2), -> $n { $file.spurt("foo\nbar\nber"); my ($a, $b) = $file.open, $file.open; my @x = $a.lines(2, :close)[^2]; my @y = lines($b, 2, :close)[^2]; my $shut = !$a.opened && !$b.opened; ('values' => alike(@x.List, <foo bar>) && alike(@y.List, <foo bar>), 'closed' => $shut) };
law 'a handle at its end can be asked for lines again and again', (1, 1500), -> $n { $file.spurt("foo\nbar\nber\nmeow\nRaku"); my $h = $file.open; my @l; for ^$n { @l.append: $h.lines; @l.append: $h.lines(2) }; my $open = $h.opened; $h.close; alike(@l.List, <foo bar ber meow Raku>) && $open };
law 'the lines of a process, all of them, with a Whatever or thrown away', (0, 3), -> $n { my $p = run($*EXECUTABLE, '-e', ".say for ^$n", :out); my @l = $p.out.lines(*); my $q = run($*EXECUTABLE, '-e', ".say for ^$n", :out); my $e = exception-of({ $q.out.lines.sink }); alike(@l.List, (^$n).map(~*).List) && !$e.defined };
law 'words by every way of taking them, with a limit and with :close', (<sub method> X %take.keys.sort X (Inf, 2) X (True, False)).list, -> ($form, $way, $limit, $close) { $file.spurt($text); my $h = $file.open; my @n = $limit == Inf ?? () !! (2,); my @want = @words.head($limit); my $got = %take{$way}($form eq 'sub' ?? words($h, |@n, :$close) !! $h.words(|@n, :$close)); my $open = $h.opened; $h.close;
    ('words' => $way eq 'count' ?? equal($got, +@want) !! $way eq 'slice' ?? alike($got.map({ $_ // Any }).List, $limit == 2 ?? ('word1', Any) !! ('word1', 'word2')) !! alike($got, @want.List), 'handle' => same($open, !$close || ($way eq 'slice' && $limit == Inf))) };
law 'words of a path by every way of taking them', (%take.keys.sort X (Inf, 3)).list, -> ($way, $limit) { $file.spurt($text); my @n = $limit == Inf ?? () !! (3,); my @want = @words.head($limit); my $got = %take{$way}($file.words(|@n)); $way eq 'count' ?? equal($got, +@want) !! alike($got, $way eq 'slice' ?? ('word1', 'word2') !! @want.List) };
law 'comb and split give a Seq', ((/\w/,), (/\w/, 2)), -> @a { $file.spurt('abc'); my $h = $file.open; my $want = @a == 1 ?? <a b c> !! <a b>; my $s = $h.comb(|@a, :close); my $p = $file.comb(|@a); ($s.WHAT === Seq && $p.WHAT === Seq) && alike($s.List, $want) && alike($p.List, $want) };
law 'the Supply of a handle: none for the type object, and the same on each scheduler', (ThreadPoolScheduler, CurrentThreadScheduler), -> \type { $file.spurt('abcde'); my sub got(|c) { my $*SCHEDULER = type.new; my $h = $file.open(|c); my @g; my $done = Promise.new; $h.Supply(:size(1)).tap({ @g.push: $_ }, done => { $done.keep }); await Promise.anyof($done, Promise.in(5)) unless $done; $h.close; @g.List };
    ('type object' => throws-a({ IO::Handle.Supply(1000) }), 'characters' => alike(got(), <a b c d e>), 'bytes' => alike(got(:bin).map({ $_ ~~ Blob ?? .list.List !! 'no bytes' }).List, 'abcde'.ords.map({ ($_,) }).List)) };
class Mute is IO::Handle { method opened { True }; method print(|) { die 'print' }; method print-nl(|) { die 'print-nl' }; method say(|) { die 'say' }; method put(|) { die 'put' }; method printf(|) { die 'printf' }; method write(|) { die 'write' } }
law 'prompt with nothing to say does not touch $*OUT', ('foobar', 'x', ''), -> $s { my $in = $dir.add('in'); $in.spurt("$s\nbarbar"); my $*IN = $in.open; LEAVE $*IN.close; my $*OUT = Mute.new; my $got = prompt(); same-str($got, $s) };

done-laws;
