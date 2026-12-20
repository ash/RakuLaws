# Laws behind roast/S16-filehandles/chmod.t, mode.t, filestat.t, filetest.t, mkdir_rmdir.t and unlink.t
# Not covered: the :M, :C and :A tests, which Roast skips for Rakudo, and that .accessed moves, which a file system may turn off
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $dir = $*TMPDIR.add("rakulaws-s16-files-$*PID"); $dir.mkdir;
sub wipe($d) { for $d.dir { .d && !.l ?? wipe($_) !! .unlink }; $d.rmdir }
END { if $dir { wipe($dir) } }
my $file = $dir.add('file');
my @texts = strings(:n(50));
my $root = +$*USER == 0;

# Permissions
my @modes = (|(0o000, 0o111, 0o222, 0o333, 0o444, 0o555, 0o666, 0o777, 0o700, 0o600), |(^80).map({ rnd(512) })).list;
law 'mode is what chmod set, as four octal digits', @modes, -> $m { $file.chmod(0o600) if $file.e; $file.spurt('x'); $file.chmod($m); my $got = $file.mode;
    ('string' => same-str(~$got, $m.fmt('%04o')), 'number' => equal(+$got, $m), 'back' => do { $file.chmod(0o600); $file.chmod($got); same-str(~$file.mode, ~$got) }) };
sub by-the-owner($m) { $file.chmod(0o600) if $file.e; $file.spurt('x'); $file.chmod($m); my ($r, $w, $x) = ?($m +& 0o400), ?($m +& 0o200), ?($m +& 0o100);
    ('r' => same($file.r, $r), 'w' => same($file.w, $w), 'x' => same($file.x, $x), 'rw' => same($file.rw, $r && $w), 'rwx' => same($file.rwx, $r && $w && $x),
     '~~ :r' => same($file ~~ :r, $r), '~~ :w' => same($file ~~ :w, $w), '~~ :x' => same($file ~~ :x, $x), '~~ :!r' => same($file ~~ :!r, !$r), '~~ :rw' => same($file ~~ :rw, $r && $w), '~~ :rwx' => same($file ~~ :rwx, $r && $w && $x)) }
# Some modes let the group or the others do what the owner may not. The owner of a file goes by the owner's bits alone.
sub others-may-more($m) { ?((($m +| $m +> 3) +& 0o007) +& (7 - ($m +> 6))) }
law 'r, w and x follow the bits of the owner', ($root ?? () !! @modes.grep({ !others-may-more($_) })).list, -> $m { by-the-owner($m) };
law 'also where the mode lets the group or the others do more than the owner', ($root ?? () !! @modes.grep({ others-may-more($_) })).list, -> $m { by-the-owner($m) };
law 'a file that may not be read does not open, one that may not be written is not', ($root ?? () !! (0o000, 0o200, 0o400, 0o600, 0o333, 0o555).list), -> $m { $file.chmod(0o600) if $file.e; $file.spurt('abc'); $file.chmod($m);
    my ($read, $write) = !exception-of({ $file.slurp }).defined, !exception-of({ $file.open(:a).close }).defined; $file.chmod(0o600);
    ('read' => equal($read, ?($m +& 0o400)), 'write' => equal($write, ?($m +& 0o200))) };
law 'the sub chmod gives back the files it changed', (1 .. 5).list, -> $n { my @f = (1 .. $n).map({ my $f = $dir.add("m$_"); $f.spurt(''); $f });
    my @done = chmod 0o640, |@f; my $ok = so @f.map({ ~.mode eq '0640' }).all; .unlink for @f; $ok && alike(@done.map(*.Str).List, @f.map(*.Str).List) };

# What kind of thing a path is
law 'a file exists, is a file, and is no directory', @texts, -> $s { $file.chmod(0o600) if $file.e; $file.spurt($s); my $bytes = $s.encode.bytes;
    ('e' => $file.e === True, 'f' => $file.f === True, 'd' => $file.d === False, 'l' => $file.l === False, 's' => same($file.s, $bytes), 'z' => same($file.z, $bytes == 0),
     '~~ :e' => ?($file ~~ :e), '~~ :f' => ?($file ~~ :f), '~~ :!d' => ?($file ~~ :!d), '~~ :z' => ?($file ~~ :z) == ($bytes == 0), '~~ :s' => ?($file ~~ :s) == ($bytes > 0)) };
law 'a directory exists, is a directory, and is no file', (1 .. 5).list, -> $n { my $d = $dir.add("d$n"); $d.mkdir;
    my @r = ('e' => $d.e === True, 'd' => $d.d === True, 'f' => $d.f === False, '~~ :d' => ?($d ~~ :d), '~~ :!f' => ?($d ~~ :!f), 'r' => $d.r, 'x' => $d.x, 'z' => $d.z === !$d.s,
        'every test with ~~' => so((:e, :d, :r, :w, :x, :!f, :!l).map({ ?($d ~~ $_) }).all) && ($d ~~ :z) === !$d.s); $d.rmdir; @r };
law 'a path to nothing matches no test, and its size and time are failures', <nothing nothing.t no/such/dir>, -> $name { my $p = $dir.add($name);
    ('e' => $p.e === False, '~~' => so (:e, :d, :f, :r, :w, :x, :l, :s, :z).map({ !($p ~~ $_) && $p !~~ $_ }).all, '~~ :!e' => ?($p ~~ :!e),
     'fail' => so <s z modified mode>.map({ throws-a({ $p."$_"() }, X::IO::DoesNotExist) }).all) };
law 'a symbolic link is a link to what it names, also when that is gone', (1 .. 4).list, -> $n { my ($t, $l) = $dir.add("t$n"), $dir.add("l$n"); $t.spurt('x' x $n); $t.symlink($l);
    my @r = 'l' => $l.l === True, 'target is none' => $t.l === False, 'reads' => same-str($l.slurp, 'x' x $n), 'size' => equal($l.s, $n); $t.unlink;
    @r.push: 'broken' => $l.l === True && !$l.e; $l.unlink; @r };
law 'a hard link is the same file under two names', (1 .. 4).list, -> $n { my ($t, $l) = $dir.add("t$n"), $dir.add("h$n"); $t.spurt('old'); $t.link($l); $l.spurt("new$n"); my $seen = $t.slurp; $t.unlink; my $left = $l.slurp; $l.unlink;
    ('shared' => same-str($seen, "new$n"), 'outlives' => same-str($left, "new$n")) };

# Times
law 'the times of a file are Instants, from no earlier than its making', @texts.head(15), -> $s { my $before = now - 2; $file.unlink if $file.e; $file.spurt($s);
    so <modified accessed changed>.map({ my $t = $file."$_"(); $t ~~ Instant && $before < $t < now + 2 }).all };
law 'chmod does not touch modified, and reading does not either', (0o600, 0o644, 0o700).list, -> $m { $file.spurt('x'); my $t = $file.modified; $file.chmod($m); $file.slurp; equal($file.modified, $t) && $file.changed >= $t };
law 'what is written later is not older',    (1 .. 5).list, -> $n { my ($a, $b) = $dir.add("a$n"), $dir.add("b$n"); $a.spurt('x'); $b.spurt('x'); my $first = $a.modified <= $b.modified; $a.spurt('y', :append); my $ok = $first && $a.modified >= $b.modified; .unlink for $a, $b; $ok };

# Directories and unlink
law 'mkdir makes a directory and those above it, and rmdir takes away an empty one only', (1 .. 5).list, -> $depth { my $top = $dir.add('top'); my $deep = ($top, *.add('sub') ... *)[$depth];
    my $made = $deep.mkdir; my $full = $top.rmdir; my $kept = $top.d; $full.so if $full ~~ Failure; my $p = $deep; my @gone; for ^$depth { @gone.push: ?$p.rmdir && !$p.e; $p = $p.parent }
    my $last = ?$top.rmdir;
    ('made' => ?$made, 'not empty' => !$full, 'kept' => $kept, 'empty ones' => so @gone.all, 'last' => $last && !$top.e) };
law 'the subs mkdir, rmdir and unlink do it too', (1 .. 4).list, -> $n { my $d = $dir.add("e$n"); my $f = $d.add('f'); my $made = mkdir($d.Str); $f.spurt('x');
    my @r = 'mkdir' => ?$made && $d.d, 'rmdir of a full one' => !rmdir($d.Str) && $d.d, 'unlink' => ?unlink($f.Str) && !$f.e, 'rmdir' => ?rmdir($d.Str) && !$d.e;
    my $root = $dir.add("r$n").Str; my $green = "$root/green"; my &there = { $_.IO ~~ :e && $_.IO ~~ :d }; my @steps;
    @steps.push: $root.IO !~~ :e; @steps.push: ?mkdir($root) && there($root); @steps.push: ?mkdir($green) && there($green); @steps.push: !rmdir($root) && there($root) && there($green);
    @steps.push: ?rmdir($green) && $green.IO !~~ :e && there($root); @steps.push: ?rmdir($root) && $root.IO !~~ :e;
    @r.push: 'a directory in a directory' => alike(@steps.List, (True xx 6).List); @r };
law 'dir lists what was made, and nothing else', (0 .. 6).list, -> $n { my $d = $dir.add('listed'); $d.mkdir; my @names = (^$n).map({ "f$_" }); $d.add($_).spurt('') for @names; my @got = $d.dir.map(*.basename).sort; wipe($d); alike(@got.List, @names.List) };
law 'unlink takes a file away, and what it held cannot be read again', @texts.head(20), -> $s { $file.spurt($s); my $r = $file.unlink; ('true' => ?$r, 'gone' => !$file.e, 'read' => throws-a({ $file.slurp })) };
law 'a file can be copied, and moved, with all it holds', @texts.head(30), -> $s { my ($c, $m) = $dir.add('copy'), $dir.add('moved'); $file.spurt($s); $file.copy($c); my @r = 'copy' => same-str($c.slurp, $s) && $file.e; $c.rename($m);
    @r.push: 'rename' => same-str($m.slurp, $s) && !$c.e; $m.unlink; $file.unlink; @r };

law 'the times of a file are close to the clock of its making', @texts.head(15), -> $s { my $before = time - 2; $file.unlink if $file.e; $file.spurt($s); my $after = time + 2;
    <modified accessed changed>.map({ my $t = $file."$_"(); $_ => $t ~~ Instant && $before < $t < $after }).List };

done-laws;
