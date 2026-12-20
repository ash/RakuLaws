# Laws behind roast/S16-filehandles/io.t, filestat.t, mode.t, io_in_for_loops.t, misc.t and argfiles.t: windows-1252 and other encodings
# through one handle, what a change does to the times of a file, the mode of a new one, where a handle stands while its lines are taken,
# and the input and the files that a program is given. Some files of one's own; three processes are started.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $dir = $*TMPDIR.resolve.add("rakulaws-s16-files-$*PID"); $dir.mkdir;
END { if $dir { .unlink for $dir.dir; $dir.rmdir } }
my $n = 0;
sub made($x) { my $f = $dir.add("p{ $n++ }"); $f.spurt($x); $f }
sub fresh { $dir.add("p{ $n++ }") }

# windows-1252: the characters of the bytes from 0x80 to 0x9F, by the table of the Unicode Consortium; five bytes there stand for no
# character and are the control of the same number. Every other byte is the character of its number.
my %punctuation = 0x80 => '€', 0x82 => '‚', 0x83 => 'ƒ', 0x84 => '„', 0x85 => '…', 0x86 => '†', 0x87 => '‡', 0x88 => 'ˆ', 0x89 => '‰', 0x8A => 'Š', 0x8B => '‹', 0x8C => 'Œ', 0x8E => 'Ž', 0x91 => '‘', 0x92 => '’', 0x93 => '“', 0x94 => '”', 0x95 => '•', 0x96 => '–', 0x97 => '—', 0x98 => '˜', 0x99 => '™', 0x9A => 'š', 0x9B => '›', 0x9C => 'œ', 0x9E => 'ž', 0x9F => 'Ÿ';
my @odd = 0x81, 0x8D, 0x8F, 0x90, 0x9D;
sub char-of($b) { %punctuation{$b} // $b.chr }
my @bytes = ((0x80 .. 0x9F).List, @odd.List, (0x61, 0xA2, 0x80, 0xFF), |(^40).map({ (^(1 + rnd(12))).map({ my $b = rnd(4) ?? 0x80 + rnd(128) !! 0x20 + rnd(95); $b }).eager.List })).List;
law 'windows-1252 through a handle: each character is its byte, the five that are undefined pass', @bytes, -> *@b { my $text = @b.map(&char-of).join; my $p = fresh(); my $w = $p.open(:w); $w.encoding('windows-1252'); $w.print($text); $w.close; my $r = $p.open; $r.encoding('windows-1252'); my @got = (^@b).map({ $r.getc }); my $end = $r.getc; $r.close; my $q = $p.open(:enc<windows-1252>); my $all = $q.slurp; $q.close;
    ('written' => alike($p.slurp(:bin).list.List, @b.List), 'by character' => alike(@got.List, @b.map(&char-of).List) && !$end.defined, 'at once' => same-str($all, $text)) };
law 'the encoding can change between one piece and the next, and each piece is in its own', lists-of(('utf8', 'windows-1252', 'ISO-8859-1'), :n(40), :max(5)).grep(*.elems).List, -> @enc { my $p = fresh(); my $h = $p.open(:w); my @want; for @enc.kv -> $i, $e { $h.encoding($e); my $t = "é$i" ~ ($e eq 'windows-1252' ?? '€' !! $e eq 'utf8' ?? '♥' !! 'ÿ'); $h.print($t); @want.append: |($e eq 'utf8' ?? (0xC3, 0xA9, 48 + $i, 0xE2, 0x99, 0xA5) !! (0xE9, 48 + $i, $e eq 'windows-1252' ?? 0x80 !! 0xFF)) }; $h.close; alike($p.slurp(:bin).list.List, @want.List) };

# Times and modes
sub later { sleep .02 }
law 'writing to a file moves the times it was modified and changed; reading it moves neither', (1, 2, 3), -> $k { my $p = made('one'); my ($m, $c) = $p.modified, $p.changed; later; $p.slurp; my $read = $p.modified == $m && $p.changed == $c; later; $k == 1 ?? $p.spurt('two') !! $k == 2 ?? $p.spurt('two', :append) !! do { my $h = $p.open(:a); $h.print('x'); $h.close }; ('read' => $read, 'modified' => $p.modified > $m, 'changed' => $p.changed > $c) };
law 'chmod moves the time it was changed and not the time it was modified', (0o600, 0o644, 0o700), -> $mode { my $p = made('one'); my ($m, $c) = $p.modified, $p.changed; later; $p.chmod($mode); ('modified' => $p.modified == $m, 'changed' => $p.changed > $c, 'apart' => $p.changed > $p.modified) };
law 'a new file can be read and written by whom a new directory is open to, and run by none', (1, 2), -> $k { my $p = $k == 1 ?? made('') !! do { my $q = fresh(); $q.open(:w).close; $q }; my $d = fresh(); $d.mkdir; my $open = $d.mode.Int; $d.rmdir; equal($p.mode.Int, $open +& 0o666) };

# Where a handle stands
law 'while lines are taken one by one a handle stands after the line taken, by kv, by pairs or alone, and stays there when the loop is left', ((("ab\ncde\nf", "\n"), ("é♥\n\nx\n", "\n"), ("a\r\nbb\r\nc", "\r\n"), ("one\ntwo\n", "\n")) X (0, 1) X <kv pairs lines>).map({ (|.[0], .[1], .[2]) }).List, -> $x, $end, $stop, $how { my $p = made($x); my @l = $x.split($end); my $h = $p.open; my @tells; my @keys; my &seen = -> $i, $v { @tells.push($h.tell); @keys.push($i => $v); $i == $stop };
    if $how eq 'kv' { for $h.lines.kv -> \k, \v { last if seen(k, v) } } elsif $how eq 'pairs' { for $h.lines.pairs { last if seen(.key, .value) } } else { my $i = 0; for $h.lines { last if seen($i++, $_) } }; my $after = $h.tell; $h.close;
    my @want = (^($stop + 1)).map(-> $i { @l.head($i + 1).map({ (.encode.elems + $end.encode.elems) }).sum }); ('lines' => alike(@keys.List, (^($stop + 1)).map({ $_ => @l[$_] }).List), 'tell' => alike(@tells.List, @want.List) && equal($after, @want.tail)) };

# What a program is given
law 'the last word and the last line of the input need no line end', (('cat dog cat dog bird dog Snake', 'Hello, World!', "one\ntwo", 'x') X ('', "\n")).List, -> $t, $end { my $p = made($t ~ $end); my &with-input = -> &do { my $*IN = $p.open; my @got = do(); $*IN.close; @got.List };
    ('words' => alike(with-input({ $*IN.words }), $t.words.List), 'get' => alike(with-input({ ($*IN.get, ) }), ($t.lines[0],)), 'unique' => alike(with-input({ $*IN.words.unique }), $t.words.unique.List), 'lines' => alike(with-input({ $*IN.lines }), $t.lines.List)) };
sub told($program, *@args, :$input) { my $q = run($*EXECUTABLE, '-e', $program, |@args, :in, :out, :err); $q.in.print($input); $q.in.close; ($q.out.slurp(:close), $q.err.slurp(:close)) }
law 'a - among the arguments is the input, and a name put in @*ARGS before the first read is the file read', (('-', False), ('p', True)), -> $arg, $set { my $p = made("one\ntwo\n♥"); my $input = "foo\nbar\nbaz"; my ($out, $err) = $set ?? told('@*ARGS = $*IN.get; .say for lines()', :input("$p\nfoo\nbar")).list !! told('.say for lines()', $arg, :$input).list; same-str($out, $set ?? "one\ntwo\n♥\n" !! "foo\nbar\nbaz\n") && (!$set || same-str($err, '')) };
law 'printf of a handle writes what sprintf gives: that of $*ERR to the errors, with nothing in the output', (1,), -> $ { my ($out, $err) = told('for "%% %d %f %e %x %s", "%05d|%-4s|%s" { $*ERR.printf: $_, |(.contains("f") ?? (42, 42.1, 12e100, 16, "foo") !! (7, "ab", "♥")) }', :input('')).list; same-str($out, '') && same-str($err, '% 42 42.100000 1.200000e+101 10 foo00007|ab  |♥') };

done-laws;
