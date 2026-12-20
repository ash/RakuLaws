# Laws behind roast/S32-io/chdir.t, chdir-process.t, indir.t, dir.t, mkdir_rmdir.t and null-char.t: changing the directory under every mode and
# every check, indir in all its forms, what dir gives, directories that cannot be made or removed, and names with a NUL.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $dir = $*TMPDIR.resolve.add("rakulaws-s32-chdir-$*PID"); $dir.mkdir;
sub wipe($d) { $d.chmod(0o700); for $d.dir { .d && !.l ?? wipe($_) !! .unlink }; $d.rmdir }
END { if $dir { wipe($dir) } }
my $root = +$*USER == 0;
my $start = $dir.add('start'); $start.mkdir;
# Ten modes, a directory and a file of each.
my @modes = 0o777, 0o666, 0o555, 0o444, 0o333, 0o222, 0o111, 0o000, 0o700, 0o500;
my %dirs = @modes.map({ my $d = $dir.add("d-{.base(8)}"); $d.mkdir; $d.chmod($_); $_ => $d });
my %files = @modes.map({ my $f = $dir.add("f-{.base(8)}"); $f.spurt(''); $f.chmod($_); $_ => $f });
my @checks = ({ }, { :r }, { :w }, { :x }, { :r, :w }, { :r, :x }, { :w, :x }, { :r, :w, :x }, { :d }, { :d, :r }, { :d, :r, :w, :x }).List;
# The owner goes by the owner's bits.
sub allowed($m, %c) { (!%c<r> || ?($m +& 0o400)) && (!%c<w> || ?($m +& 0o200)) && (!%c<x> || ?($m +& 0o100)) }
sub failed(\f) { my $ok = f ~~ Failure && f.exception ~~ X::IO::Chdir; $ok = False if f ~~ Failure && f.defined; $ok }
# Three ways to say where: a path, its string, and the way there from the current directory.
sub ways($p) { ($p, $p.Str, ('../' ~ $p.basename).IO).List }

law 'chdir with any checks goes to a directory whose mode allows them, and otherwise fails and stays', ($root ?? () !! (@modes X @checks).List), -> $m, %c { my @wrong; my $*CWD = $start;
    for ways(%dirs{$m}) -> $to { $*CWD = $start; my \got = chdir($to, |%c); my $ok = allowed($m, %c) ?? got === $*CWD && $*CWD.resolve.Str eq %dirs{$m}.Str !! failed(got) && $*CWD === $start; @wrong.push: $to.raku unless $ok }; alike(@wrong, []) };
law 'indir with any checks runs its block there and gives its value, or fails without running it; the directory outside is as it was', ($root ?? () !! (@modes X @checks).List), -> $m, %c { my @wrong; my $*CWD = $start;
    for ways(%dirs{$m}) -> $to { $*CWD = $start; my $ran = 0; my $in; my \got = indir($to, |%c, { $ran++; $in = $*CWD.resolve.Str; $*CWD = '/elsewhere'.IO; 42 }); my $ok = allowed($m, %c) ?? got === 42 && $ran == 1 && $in eq %dirs{$m}.Str !! failed(got) && $ran == 0; @wrong.push: $to.raku unless $ok && $*CWD === $start }; alike(@wrong, []) };
law 'with :!d both go to anything that is there, a file of any mode too', @modes, -> $m { my $f = %files{$m}; my $*CWD = $start; my $in; my \got = indir($f, :!d, { $in = $*CWD.Str; 42 }); my $one = got === 42 && $in eq $f.Str && $*CWD === $start; my \gone = chdir($f, :!d); $one && gone === $*CWD && $*CWD.Str eq $f.Str };
law 'without it they refuse a file, and a path that is not there', (|%files.values.map({ .self }).sort(*.Str), $dir.add('not-there'), $dir.add('not/there')).List, -> $p { my $*CWD = $start; my $ran = 0; failed(chdir($p)) && failed(chdir($p.Str)) && failed(indir($p, { $ran++ })) && $ran == 0 && $*CWD === $start };

# A small tree
my $tree = $dir.add('tree'); $tree.add('one/two/three').mkdir; $tree.add('one/pass1').spurt('pass1'); $tree.add('one/two/pass2').spurt('pass2');
law 'chdir there by an absolute path, back by .., and there again by name, true each time', <one one/two one/two/three>, -> $sub { my $*CWD = $tree; my $n = $sub.split('/').elems; my @said; my @was;
    @said.push: ?chdir("$tree/$sub"); @was.push: $*CWD.resolve.Str; @said.push: ?chdir(('..' xx $n).join('/')); @was.push: $*CWD.resolve.Str; @said.push: ?chdir($sub); @was.push: $*CWD.resolve.Str;
    ('true' => alike(@said, [True, True, True]), 'where' => alike(@was, ["$tree/$sub", ~$tree, "$tree/$sub"])) };
law 'a path goes by the directory it was made under, for chdir and indir', (('one', 'pass1'), ('one/two', 'pass2')), -> $sub, $file { my $to = IO::Path.new('.', :CWD($tree.add($sub))); my $*CWD = $tree; my $in = indir($to, { ?dir.grep(*.basename eq $file) }); chdir($to); $in && ?dir.grep(*.basename eq $file) };
law '&*chdir sets $*CWD and gives it; to nowhere it fails and leaves it', ($tree, $tree.add('one'), $start), -> $to { my $was = $*CWD; my $ok; { temp $*CWD; my \got = &*chdir($to); $ok = got.Str eq $to.Str && $*CWD.Str eq $to.Str; my $here = $*CWD; my \no = &*chdir($dir.add('nowhere')); $ok &&= failed(no) && $*CWD === $here }; &*chdir($was); $ok };
law 'indirs nest, an inner one relative to the outer', (('one', 'two', 'three'), ('one', 'two/three'), ('.', 'one/two', 'three')), -> *@way { my $*CWD = $tree; my &go = -> @w { @w ?? indir(@w[0], { go(@w[1 .. *]) }) !! $*CWD.resolve.Str }; same-str(go(@way), "$tree/one/two/three") && $*CWD === $tree };
law 'inside indir $*CWD is absolute, for a relative name too', (('one', 'one/two', 'one/..', '.', "$tree/one") X (False, True)).List, -> $to, $path { my $*CWD = $tree; same(indir(($path ?? $to.IO !! $to), { $*CWD.is-absolute }), True) };

# dir
my $full = $dir.add('full'); $full.mkdir; $full.add($_).spurt("in $_") for <b.txt .hidden t foo>; $full.add('meow/foos').mkdir; $full.add('meow/foos/pass').spurt('deep');
law 'dir gives IO::Paths of what is there, relative for a relative directory, absolute for an absolute one, that can be read', (('.', False), ('../full', False), ("$full", True), ("$full/", True), ('../full/../full', False)), -> $d, $abs { my $*CWD = $full; my @d = $d.IO.dir; my @s = dir($d);
    ('names' => alike(@d.map(*.basename).sort.List, <.hidden b.txt foo meow t>), 'sub' => alike(@s.map(*.Str).sort.List, @d.map(*.Str).sort.List), 'IO::Path' => so(@d.all ~~ IO::Path), 'absolute' => so(@d.map(*.is-absolute).all === $abs), 'read' => so(@d.grep(!*.d).map({ .slurp eq "in {.basename}" }).all), 'found' => alike(@d.map(*.resolve.Str).sort.List, <.hidden b.txt foo meow t>.map({ "$full/$_" }).List)) };
law 'dir() is the current directory', ($full, $tree, $dir), -> $d { my $*CWD = $d; my @d = dir(); ?@d && alike(@d.map(*.absolute.IO.resolve.Str).sort.List, $d.dir.map(*.Str).sort.List) && alike(dir().map(*.basename).sort.List, '.'.IO.dir.map(*.basename).sort.List) };
law 'the dirname of what dir gives is the directory it was asked for', ('full', 'full/meow', '/', 'tree/one'), -> $d { my $*CWD = $dir; my @d = dir($d); so(@d.map({ .dirname eq $d }).all) && ($d ne '/' || so(@d.map(*.starts-with('/')).all)) };
law 'a :test chooses among all the names, . and .. too; without one those two are left out', (('all', True), ('not t', none('.', '..', 't')), ('regex', /t/), ('code', { .chars == 1 }), ('one', 'foo')), -> $name, $test { my $*CWD = $full; my @all = <. .. .hidden b.txt foo meow t>; alike(dir(:$test).map(*.basename).sort.List, @all.grep({ $name eq 'all' || so $_ ~~ $test }).List) && alike('.'.IO.dir(:$test).map(*.basename).sort.List, dir(:$test).map(*.basename).sort.List) && !dir.map(*.basename).grep('.' | '..') };
law 'a path keeps the directory it was made under: its dir can be read from anywhere', (('meow', 'foos'), ('.', 'meow')), -> $d, $n { my $*CWD = $start; my @d = IO::Path.new($d, :CWD(~$full)).dir.grep(*.basename eq $n); equal(+@d, 1) && alike(@d[0].dir.map(*.basename).List, $n eq 'foos' ?? ('pass',) !! ('foos',)) && alike($full.add($d).dir.grep(*.basename eq $n)[0].dir.map(*.basename).List, @d[0].dir.map(*.basename).List) };

# Directories that cannot be made or removed, and names that cannot be
law 'mkdir fails where a file is, and leaves it', <f1 f2>, -> $n { my $f = $dir.add($n); $f.spurt('hello'); my \got = $f.mkdir; my $ok = got ~~ Failure && got.exception ~~ X::IO::Mkdir && !got.defined; my \again = mkdir($f); $ok && again ~~ Failure && again.exception ~~ X::IO::Mkdir && !again.defined && same-str($f.slurp, 'hello') };
law 'rmdir fails for a directory that is gone, or is not empty', <gone full>, -> $n { my $d = $dir.add($n); my \got = $d.rmdir; my $ok = got ~~ Failure && got.exception ~~ X::IO::Rmdir && !got.defined; $ok && $d.e === ($n eq 'full') };
law 'a name with a NUL in it is refused everywhere', ("\0", "foo\0bar", "foo\0", "\0bar", "a/\0/b").List, -> $n { ('spurt' => throws-a({ spurt $n, 'foo' }, X::IO::Null), 'slurp' => throws-a({ slurp $n }, X::IO::Null), 'chdir' => throws-a({ chdir $n }, X::IO::Null), 'open' => throws-a({ open $n }, X::IO::Null),
    'IO' => throws-a({ $n.IO }, X::IO::Null), 'new' => throws-a({ IO::Path.new: $n }, X::IO::Null), 'child' => throws-a({ $*CWD.child: $n }, X::IO::Null), 'add' => throws-a({ $*CWD.add: $n }, X::IO::Null)) };

done-laws;
