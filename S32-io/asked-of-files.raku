# Laws behind roast/S32-io: copy.t, io-path.t, io-path-symlink.t, io-spec-win.t, move.t, rename.t, slurp.t, tell.t: what is asked of a path and of a handle
# in the words of those tests: tests of a file by ~~, one path asked again and again, unlink by name, lines of a handle, tell of one that reads.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $dir = $*TMPDIR.resolve.add("rakulaws-s32-asked-$*PID"); $dir.mkdir;
sub wipe($d) { for $d.dir { .d && !.l ?? wipe($_) !! .unlink }; $d.rmdir }
END { if $dir { wipe($dir) } }
my $n = 0;
sub fresh() { $dir.add("p{ $n++ }") }
sub made($x) { my $f = fresh(); $f.spurt($x); $f }

# ---- tests of a file by smartmatch ----

# How it is made, and then: is it there, is it a link, is it a directory, is it a file.
my @things = ('nothing', { fresh() }, False, False, False, False), ('a file', { made('foo') }, True, False, False, True), ('an empty file', { made('') }, True, False, False, True), ('a directory', { my $d = fresh(); $d.mkdir; $d }, True, False, True, False),
    ('a symlink', { my $t = made('foo'); my $l = fresh(); $t.symlink($l); $l }, True, True, False, True), ('a relative symlink', { my $t = made('foo'); my $l = fresh(); symlink($t.basename.IO, $l, :!absolute); $l }, True, True, False, True),
    ('a symlink to nothing', { my $l = fresh(); symlink(fresh(), $l); $l }, False, True, False, False), ('a relative one to nothing', { my $l = fresh(); fresh().basename.IO.symlink($l, :!absolute); $l }, False, True, False, False), ('a symlink to a directory', { my $t = fresh(); $t.mkdir; my $l = fresh(); $t.symlink($l); $l }, True, True, True, False), ('a hard link', { my $t = made('foo'); my $l = fresh(); link($t, $l); $l }, True, False, False, True);
law 'a path matches :e, :l, :d and :f, each alone, denied, and joined by &, as what it is; the answer is a Bool', @things, -> $, &made, $e, $l, $d, $f { my $p = made();
    ('e' => ($p ~~ :e) === $e && ($p ~~ :!e) === !$e, 'l' => ($p ~~ :l) === $l && ($p ~~ :!l) === !$l, 'd' => ($p ~~ :d) === $d, 'f' => ($p ~~ :f) === $f, 'e & l' => ($p ~~ :e & :l) === ($e && $l), 'e & !l' => ($p ~~ :e & :!l) === ($e && !$l), '!e & l' => ($p ~~ :!e & :l) === (!$e && $l), 'd & !f' => ($p ~~ :d & :!f) === ($d && !$f), 'e & f & !d' => ($p ~~ :e & :f & :!d) === ($e && $f && !$d), 'reads' => (!$f || $p.s == 0 || same-str($p.slurp, 'foo'))) };
law 'the same path, and another of the same name, asked again and again tell what is there now', ('test', '', "♥\n" x 100), -> $x { my $p = fresh(); my $q = (~$p).IO; my @e = $p.e, $q.e; my $size = $x.encode.elems;
    my $w = (~$p).IO.spurt($x); @e.append: $p.e, $q.e; my @s = $p.s, $q.s; $q.spurt('more', :append); @s.append: $p.s, $q.s; $q.unlink; @e.append: $p.e, $q.e; $p.mkdir; @e.append: $p.e, $q.e; my $d = $p.d && !$p.f; $p.rmdir; @e.append: $p.e, $q.e; ('there' => alike(@e, [False, False, True, True, False, False, True, True, False, False]), 'size' => alike(@s, [$size, $size, $size + 4, $size + 4]), 'directory' => $d) };

# ---- unlink, by name or by path ----

my @ways = ('sub, string', -> $p { unlink(~$p) }), ('sub, path', -> $p { unlink($p) }), ('method', -> $p { $p.unlink }), ('method of a string', -> $p { (~$p).IO.unlink });
law 'unlink takes away a file, empty, full or a link, gives what is true, and touches no other', (@ways X ('', 'foo', 'x' x 5000, Any)).map({ (|.[0], .[1]) }).List, -> $, &do, $x { my $other = made('other'); my $p = $x.defined ?? made($x) !! do { my $l = fresh(); $other.symlink($l); $l }; my $was = $p.e; my $r = do($p); ('was there' => $was, 'true' => ?$r, 'gone' => $p.e === False && $p.l.so === False, 'the other' => same-str($other.slurp, 'other')) };
law 'unlink as a sub takes many names, and gives each that it took', (1, 2, 5), -> $k { my @p = (^$k).map({ made("f$_") }); my @got = unlink(@p.map(~*)); my @more = (^$k).map({ made("g$_") }); my @by = unlink(|@more); ('names' => alike(@got.map(~*).sort.List, @p.map(~*).sort.List), 'arguments' => equal(+@by, $k), 'gone' => !(|@p, |@more).grep(*.e)) };

# ---- making a path ----

law 'a zero of any kind makes a path of every kind of system', ((<0>, <0.0>, <0e0>, < 0/1>, < 0+0i>, 0, 0.0) X (IO::Path, IO::Path::Cygwin, IO::Path::QNX, IO::Path::Unix, IO::Path::Win32)).map({ (.[0], .[1]) }).List, -> $zero, \T { my $p = try T.new($zero); my $q = try $zero.IO; $p.defined && $p.WHAT === T && same-str($p.Str, ~$zero) && $q.defined && $q ~~ IO::Path && same-str($q.Str, ~$zero) };
law 'the CWD of a path is a Str, whether it was given as a path, as a string or not at all', ('.', 'a/b', '/c'), -> $s { my $d = $dir.add('there'); ('a path' => alike(IO::Path.new($s, :CWD($d)).CWD, ~$d), 'a string' => alike(IO::Path.new($s, :CWD(~$d)).CWD, ~$d), 'none' => do { temp $*CWD = $dir; alike(IO::Path.new($s).CWD, ~$dir) && alike($s.IO.CWD, ~$dir) }) };
my @shared = 'foo;bar;"C:/ber"""""""""""""""""""/";;;;;m♥eow', 'x;;y', ';', '', 'one';
law 'the directories of Win32 come as a Seq: ".", and then those of PATH without their quotes, or of Path when there is no PATH', (@shared X (Any, '', 'blah;blah;blah') X (True, False)).map({ (.[0], .[1], .[2]) }).List, -> $x, $path, $upper { my %was = %*ENV<PATH Path>:p; %*ENV<PATH Path>:delete; if $upper { %*ENV<PATH> = $x; %*ENV<Path> = $path with $path } else { %*ENV<Path> = $x }; my $got := IO::Spec::Win32.path; my $type = $got.WHAT === Seq; my @got = $got.List; %*ENV<PATH Path>:delete; %*ENV{.key} = .value for %was;
    my &plain = { .subst('"', '', :g).subst('\\', '/', :g).subst(/'/'+/, '/', :g) }; $type && alike(@got.map(&plain).List, ('.', |$x.split(';').map(&plain).grep(*.chars)).List) };

# ---- lines and tell of a handle that reads ----

my @texts = ('0123456789abcdefghij', 'no end', "one\n", "a\nb", "a\n\nb\n", '', "\n", "♥\n𝄞é\nz", |(^20).map({ (^(1 + rnd(5))).map({ one-of(('ab', '', '♥ x', 'line')) }).join("\n") }).eager).List;
# The lines by hand: each character goes to the line begun last; an empty one after the last line end is none.
sub lines-of($x) { my @l; my $open = False; for $x.comb -> $c { @l.push('') unless $open; $open = True; if $c eq "\n" { $open = False } else { @l[@l - 1] ~= $c } }; @l.List }
law 'lines as a sub of a handle, of one just opened by name, with and without a number', (@texts X (0, 1, 2, 7)).map({ (.[0], .[1]) }).List, -> $x, $k { my $p = made($x); my @want = lines-of($x); my @open = lines(open(~$p)); my $h = open ~$p, :r; my @few = lines($h, $k); $h.close; my $m = $p.open; my @m = $m.lines; $m.close; my $s = open ~$p, :r; my $all = $s.slurp; $s.close; ('sub' => alike(@open.List, @want.List) && equal(+@open, +@want), 'a number' => alike(@few.List, @want.head($k).List), 'method' => alike(@m.List, @want.List), 'slurp' => same-str($all, $x)) };
law 'tell of a binary handle that reads: 0 at first, then as many bytes as were read, the size after slurp, and where it is sent', (('I ♥ Raku', 'abc', '𝄞é x') X (1, 2, 3, 100)).map({ (.[0], .[1]) }).List, -> $x, $k { my $size = $x.encode.elems; my $h = made($x).open: :bin; my @t = $h.tell; $ = $h.read($k); @t.push: $h.tell; $h.slurp; @t.push: $h.tell; $h.seek: 2, SeekFromBeginning; @t.push: $h.tell; $h.seek: 0, SeekFromBeginning; @t.push: $h.tell; $ = $h.read($k); @t.push: $h.tell; $h.close; alike(@t, [0, $k min $size, $size, 2, 0, $k min $size]) };

done-laws;
