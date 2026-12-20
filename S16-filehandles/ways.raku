# Laws behind roast/S16-filehandles/*.t: the subs lines, get and open, directories, single characters in an encoding, modes and tests of files.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $dir = $*TMPDIR.add("rakulaws-s16-fhcases-$*PID"); $dir.mkdir;
END { if $dir { .unlink for $dir.dir; $dir.rmdir } }
my $file = $dir.add('file');
sub with-handle(&code, |c) { my $fh = $file.open(|c); LEAVE $fh.close; code($fh) }
sub f($) { 8 }

law 'the sub lines with all for a limit, the sub get, and get after lines(3)', (<a b c d>, ('Hello World', 'Foo Bar Baz', 'The End', '... Its not over yet!')), -> @l { $file.spurt(@l.map({ "$_\n" }).join);
    ('Whatever' => with-handle({ alike(lines($_, *).List, @l.List) }), 'Inf' => with-handle({ alike(lines($_, Inf).List, @l.List) }), 'three' => with-handle({ my @x = lines($_, 3); alike(@x.List, @l.head(3).List) }), 'then get' => with-handle({ my @x = .lines(3); @x.push: .get; alike(@x.List, @l.List) }), 'get' => with-handle({ same-str(get($_), @l[0]) && same-str(get($_), @l[1]) })) };
law 'open gives a handle in every mode, and close is true', (\(:r), \(:w), \(:a), \(:rw), \(:bin), \(:w, :bin), \(:r, :w), \(:nl-in("\r"), :!chomp), \(:nl-in(";"), :chomp), \(:nl-in(["\n", "\r\n", "\r"]))), -> $mode { $file.spurt('x'); my $fh = open($file.Str, |$mode); my $is = $fh ~~ IO::Handle && $fh.defined; my $t = $fh.t; my $c = $fh.close; ('handle' => $is, 'close' => $c === True, 'no terminal' => $t === False) };
law 'the sub open makes the file it is to write', (\(:w), \(:a)), -> $mode { my $f = $dir.add('made'); $f.unlink if $f.e; open($f.Str, |$mode).close; my $there = $f.e && $f.s == 0; my $gone = unlink($f.Str); $there && ?$gone && !$f.e };
law 'reading bytes or a line of a directory fails', <read get slurp lines>, -> $m { throws-a({ my $fh = open($dir.Str); my $x = $m eq 'read' ?? $fh.read(42) !! $m eq 'lines' ?? $fh.lines.eager !! $fh."$m"(); $fh.close; $x }) };
law 'every character of latin-1 and windows-1252 goes through a handle that is set to it', (('iso-8859-1', (0x20 .. 0xFF).list), ('windows-1252', (|(0x20 .. 0x7E), |(0xA0 .. 0xFF), 0x20AC, 0x201A, 0x192, 0x201E, 0x2026, 0x2020, 0x2021, 0x2C6, 0x2030, 0x160, 0x2039, 0x152, 0x17D))), -> $enc, @c { my $s = @c.map(*.chr).join; { my $fh = $file.open(:w); $fh.encoding($enc); $fh.print($s); $fh.close }
    my $got = with-handle({ .encoding($enc); my $x = ''; for ^@c -> $ { $x ~= .getc }; $x }); ('bytes' => equal($file.s, +@c) && ($enc ne 'iso-8859-1' || alike($file.slurp(:bin).list.List, @c.List)), 'back' => same-str($got, $s)) };
law 'read gives a buf8, also without a number', ((), (4,), (2,)), -> @n { $file.spurt('foo'); my $b = with-handle({ .read(|@n) }); $b ~~ Blob && $b.defined && alike($b.list.List, 'foo'.encode.list.head(@n ?? @n[0] !! 3).List) && $b eqv buf8.new('foo'.encode.list.head(@n ?? @n[0] !! 3)) };
law 'a string is no path: ~~ :d on it dies', ('t', '.', '/'), -> $s { throws-a({ $s ~~ :d }) };
law '-f(...) is minus f(...), no file test', ($*PROGRAM, 'x', 1), -> $x { equal(-f($x), -8) && equal(- f($x), -8) && equal(f($x), 8) };
law 'chmod gives the very file back for each mode, and unlink says it is done', (0o000, 0o700, 0o777, 0o600), -> $m { my $f = $dir.add('moded').Str; open($f, :w).close; my @r = chmod $m, $f; my $mode = $f.IO.mode; my $u = unlink $f; ('given back' => @r == 1 && same-str(@r[0].Str, $f), 'mode' => same-str(~$mode, $m.fmt('%04o')), 'gone' => ?$u && $f.IO ~~ :!e) };
law 'the running program and its executable are files that can be read, the executable run too', (1,), -> $ { $*PROGRAM.IO ~~ :f && $*PROGRAM.IO ~~ :e && $*PROGRAM.IO ~~ :r && $*PROGRAM.IO.s > 42 && $*PROGRAM.IO !~~ :d && $*EXECUTABLE.IO ~~ :x };

done-laws;
