# Laws behind roast/S32-io/io-path.t, io-path-unix.t, io-path-subclasses.t and null-char.t
# Only what an IO::Path says about its own string: nothing here looks at a file system.
# The paths are IO::Path::Unix with a :CWD of their own, so the answers are the same everywhere.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my $U := IO::Spec::Unix;
my $cwd = '/zip/loc';
sub path(Str() $s, :$CWD = $cwd) { IO::Path::Unix.new($s, :$CWD) }

# Whether the code throws, or returns a Failure of, the given exception type.
sub dies-with($type, &code) {
    my $ok = False;
    { my $r = code(); if $r ~~ Failure { $ok = $r.exception ~~ $type; $r.defined } ; CATCH { default { $ok = $_ ~~ $type } } }
    $ok
}

my @names = <foo bar a b file.txt archive.tar.gz .hidden x1 été file01.txt>.map(*.Str);
my @parts = flat @names, @names, '.', '..';
sub some-path { (rnd(3) ?? '' !! one-of(('/', '//'))) ~ (^(1 + rnd(4))).map({ one-of(@parts) }).join(one-of(('/', '/', '/', '//'))) ~ (rnd(4) ?? '' !! '/') }
my @paths = flat '.', '..', '/', '//', './', '../', 'a/', '/a', '/.', '/..', 'a/..', './a', 'a/.', 'foo//bar//', '/usr/////local/./bin/././perl/', '-a',
    (^250).map({ some-path }), '/foo/bar.txt', 'c:\\';
sub clean-rel { (^(1 + rnd(4))).map({ one-of(@names) }).join('/') }
my @rel = (^120).map({ clean-rel });
my @abs = (^120).map({ '/' ~ clean-rel });
my @clean = flat @rel, @abs;

# ---- the path is its string ----

law 'a path keeps the string it was made from',   @paths, -> $s { my $p = path($s);
    ('Str' => same-str($p.Str, $s), 'path' => same-str($p.path, $s), '~' => same-str(~$p, $s), 'path is a Str' => $p.path ~~ Str, 'IO' => $p.IO === $p) };
law 'Str.IO and IO::Path.new make a path of the string', @paths, -> $s {
    ('IO' => same-str($s.IO.Str, $s) && $s.IO ~~ IO::Path, 'new' => same-str(IO::Path.new($s).Str, $s),
     'CWD' => same-str(path($s).CWD, $cwd), 'SPEC' => path($s).SPEC === IO::Spec::Unix) };
law 'the IO() coercion type makes a path of a string', @paths.head(40), -> $s { my IO() $p = $s; same-str($p.Str, $s) && $p ~~ IO::Path && same-str(IO()($s).Str, $s) };
law 'no path is made from the empty string, or one with a NUL in it', @names, -> $n {
    ('empty' => dies-with(Exception, { IO::Path::Unix.new('') }), 'no argument' => dies-with(Exception, { IO::Path::Unix.new }),
     'NUL inside' => dies-with(X::IO::Null, { IO::Path::Unix.new("$n\0$n") }), 'NUL first' => dies-with(X::IO::Null, { IO::Path.new("\0$n") }),
     'NUL last' => dies-with(X::IO::Null, { "$n\0".IO }), 'child' => dies-with(X::IO::Null, { path($n).child("a\0b") }), 'add' => dies-with(X::IO::Null, { path($n).add("\0") })) };

# ---- its parts ----

law 'volume, dirname and basename are those of IO::Spec.split', @paths, -> $s { my $p = path($s); my $parts = $U.split($s);
    ('volume' => same-str($p.volume, ''), 'dirname' => same-str($p.dirname, $parts.dirname), 'basename' => same-str($p.basename, $parts.basename)) };
law 'parts holds volume, dirname and basename',   @paths, -> $s { my $p = path($s); my $parts = $p.parts;
    ('Associative' => $parts ~~ Associative, 'volume' => same-str($parts<volume>, $p.volume), 'dirname' => same-str($parts<dirname>, $p.dirname),
     'basename' => same-str($parts<basename>, $p.basename)) };
law 'the parts of a clean path: what is before the last slash, and what follows it', pairs-of(@clean, @names), -> $d, $f { my $p = path("$d/$f");
    ('dirname' => same-str($p.dirname, $d), 'basename' => same-str($p.basename, $f), 'one name' => same-str(path($f).dirname, '.') && same-str(path($f).basename, $f),
     'slashes at the end' => same-str(path("$d/$f//").basename, $f) && same-str(path("$d//$f//").dirname, $d)) };
law 'a path made from its parts is the path',     @clean, -> $s { my $p = path($s);
    my $q = IO::Path::Unix.new(:basename($p.basename), :dirname($p.dirname), :CWD($cwd));
    same-str($q.cleanup.Str, $p.cleanup.Str) && same-str(IO::Path::Unix.new(:basename($p.basename)).Str, $p.basename) };

# ---- absolute and relative ----

law 'a path is absolute when it starts with a slash, and relative otherwise', @paths, -> $s { my $p = path($s);
    $p.is-absolute === $s.starts-with('/') && $p.is-relative === !$s.starts-with('/') };
law 'a combining mark on the slash does not hide it', ("\x[308]", "\x[301]").list, -> $mark { path("/$mark").is-absolute === True };
law 'absolute is IO::Spec.rel2abs from the path\'s own CWD, or from the base given', pairs-of(@paths, @abs), -> $s, $base { my $p = path($s);
    ('own' => same-str($p.absolute, $U.rel2abs($s, $cwd)), 'given' => same-str($p.absolute($base), $U.rel2abs($s, $base)), 'Str' => $p.absolute ~~ Str,
     'is absolute' => $p.absolute.starts-with('/')) };
law 'relative is IO::Spec.abs2rel of the absolute path', pairs-of(@paths, @abs), -> $s, $base { my $p = path($s);
    ('given' => same-str($p.relative($base), $U.abs2rel($p.absolute, $base)), 'Str' => $p.relative($base) ~~ Str) };
law 'relative undoes absolute, and absolute undoes relative', pairs-of(@rel, @abs), -> $s, $base {
    ('relative' => same-str(path(path($s).absolute($base)).relative($base), $s),
     'absolute' => same-str(path(path("$base/$s").relative($base)).absolute($base), "$base/$s")) };
law 'with no base, absolute and relative go by $*CWD for a path made under it', @rel, -> $s { my $*SPEC = IO::Spec::Unix; my $*CWD = IO::Path::Unix.new('/zip/loc', :CWD</>);
    my $p = IO::Path::Unix.new($s);
    ('absolute' => same-str($p.absolute, "/zip/loc/$s"), 'relative' => same-str($p.absolute.IO.relative, $s), 'unchanged' => same-str($p.relative, $s)) };
law 'a path that starts with a dash has an absolute form', @names, -> $n { same-str(path("-$n").absolute, "$cwd/-$n") };
law 'cleanup is IO::Spec.canonpath, and gives a path', @paths, -> $s { my $c = path($s).cleanup;
    ('canonpath' => same-str($c.Str, $U.canonpath($s)), 'path' => $c ~~ IO::Path::Unix, 'again' => same-str($c.cleanup.Str, $c.Str), 'CWD kept' => same-str($c.CWD, $cwd)) };

# ---- up and down ----

law 'the parent of a clean path is its dirname',  pairs-of(@clean, @names), -> $d, $f {
    ('parent' => same-str(path("$d/$f").parent.Str, $d), 'one name' => same-str(path($f).parent.Str, '.'), 'under root' => same-str(path("/$f").parent.Str, '/'),
     'type' => path("$d/$f").parent ~~ IO::Path::Unix) };
law 'the parent of the root is the root; of "." it is ".."; of ".." one more ".."', (1 .. 6).list, -> $n {
    ('root' => same-str(path('/').parent($n).Str, '/'), 'dot' => same-str(path('.').parent.Str, '..'),
     'dots' => same-str(path(('..' xx $n).join('/')).parent.Str, ('..' xx $n + 1).join('/'))) };
law 'parent(n) is parent taken n times',          pairs-of(@paths, (0 .. 6)), -> $s, $n { my $p = path($s); my $q = $p; $q = $q.parent for ^$n;
    ('same' => same-str($p.parent($n).Str, $q.Str), 'eqv' => alike($p.parent($n), $q), 'zero' => alike($p.parent(0), $p)) };
law 'a negative number of parents is refused',    pairs-of(@paths, (1 .. 3)), -> $s, $n { dies-with(Exception, { path($s).parent(-$n) }) };
law 'add puts one slash and the new part after the path', pairs-of(@clean, @rel), -> $s, $c { my $p = path($s);
    ('add' => same-str($p.add($c).Str, "$s/$c"), 'slash at the end' => same-str(path("$s/").add($c).Str, "$s/$c"), 'root' => same-str(path('/').add($c).Str, "/$c"),
     'dot' => same-str(path('.').add($c).Str, $c), 'type' => $p.add($c) ~~ IO::Path::Unix, 'CWD kept' => same-str($p.add($c).CWD, $cwd)) };
law 'add takes "." and ".." as they are',         pairs-of(@clean, ('.', '..', '../bar', '../../bar')), -> $s, $c {
    same-str(path($s).add($c).Str, "$s/$c") && same-str(path("$s/").add($c).Str, "$s/$c") };
law 'child of a name is add of it',               pairs-of(@clean, @names), -> $s, $c { my $p = path($s);
    ('same' => same-str($p.child($c).Str, $p.add($c).Str), 'basename' => same-str($p.child($c).basename, $c), 'parent' => same-str($p.child($c).parent.Str, $s)) };
law 'parent undoes add of a name, and adds stack', pairs-of(@clean, @rel), -> $s, $c { my $p = path($s); my @c = $c.split('/');
    ('parent' => same-str($p.add($c).parent(+@c).Str, $s), 'one by one' => same-str($p.add($c).Str, do { my $q = $p; $q = $q.add($_) for @c; $q.Str })) };
law 'sibling keeps the directory and changes the basename', pairs-of(@paths, @names), -> $s, $n { my $p = path($s); my $q = $p.sibling($n);
    ('basename' => same-str($q.basename, $n), 'dirname' => same-str($U.canonpath($q.dirname), $U.canonpath($p.dirname)),
     'join' => same-str($q.Str, $U.join('', $p.dirname, $n)), 'type' => $q ~~ IO::Path::Unix) };
law 'the sibling of a clean path is the child of its parent', pairs-of(@clean, @names), -> $s, $n { my $p = path("$s/x");
    same-str($p.sibling($n).Str, $p.parent.add($n).Str) && same-str($p.sibling($n).Str, "$s/$n") };

# ---- succ and pred ----

my @counted = pairs-of((flat @clean, '.', '..', '/', './x', '../x', 'a//b'), <file01.txt file09.txt b9 azz Zz foo.txt x1 aa9>).list;
law 'succ and pred change the basename only',     @counted, -> $d, $f { my $p = path("$d/$f");
    ('succ basename' => same-str($p.succ.basename, $f.succ), 'succ dirname' => same-str($p.succ.dirname, $p.dirname),
     'pred basename' => same-str($p.pred.basename, $f.pred), 'pred dirname' => same-str($p.pred.dirname, $p.dirname),
     'succ' => same-str($p.succ.Str, "$d/{$f.succ}"), 'pred' => same-str($p.pred.Str, "$d/{$f.pred}"), 'type' => $p.succ ~~ IO::Path::Unix) };
law 'pred undoes succ where the name does not grow', @counted.grep(-> ($d, $f) { $f.succ.chars == $f.chars }).list, -> $d, $f { my $p = path("$d/$f");
    same-str($p.succ.pred.Str, $p.Str) };
law 'a path can be counted up with ++',           @counted, -> $d, $f { my $p = path("$d/$f"); my $q = $p; $q++; $q++;
    same-str($q.Str, $p.succ.succ.Str) && same-str($p.Str, "$d/$f") };
law 'a basename with nothing to count stays as it is', pairs-of(@clean, ('()', '.', '..', '---')), -> $d, $f { my $p = path("$d/$f");
    same-str($p.succ.Str, "$d/$f") && same-str($p.pred.Str, "$d/$f") };

# ---- comparing and writing out ----

law 'two paths made alike are eqv',               @paths, -> $s { alike(path($s), path($s)) && !(path($s) eqv path($s, :CWD</other>)) && !(path($s) eqv path($s ~ 'x')) };
law '.raku.EVAL gives the path back, CWD and SPEC and all', @paths, -> $s { my $p = path($s); my $back = EVAL $p.raku;
    ('eqv' => alike($back, $p), 'path' => same-str($back.path, $p.path), 'CWD' => same-str($back.CWD, $p.CWD), 'SPEC' => $back.SPEC === $p.SPEC,
     'type' => $back.WHAT === IO::Path::Unix) };
law '.raku.EVAL gives back a path with quotes and odd characters in it', (｢a"b｣, ｢a'b｣, ｢a\b｣, 'a b', 'a$b', 'a{b}', 'I ♥ Raku', "tab\there").list, -> $s {
    my $p = path($s); alike(EVAL($p.raku), $p) };
law 'the gist of a clean path is the path in quotes with .IO after it', @clean, -> $s { same-str(path($s).gist, $s.raku ~ '.IO') };
law 'a path matches a path or a string that names the same place', pairs-of(@rel, @rel), -> $s, $t { my $p = path($s);
    ('itself' => ($p ~~ path($s)) === True, 'absolute string' => ("$cwd/$s" ~~ $p) === True, 'absolute path' => ($p ~~ path("$cwd/$s")) === True,
     'written otherwise' => ($p ~~ path("./$s/")) === True, 'another' => ($p ~~ path($t)) === ($s eq $t), 'another CWD' => ($p ~~ path($s, :CWD</other>)) === False) };

# ---- a path as a number ----

law 'a path whose string is a number can be used as that number', (flat (0 .. 12), 3.5, 305, 0.25).list, -> $n { my $p = path('.').add(~$n);
    ('Numeric' => $p.Numeric == $n && $p.Numeric.WHAT === $n.WHAT, 'Int' => $p.Int === $n.Int, 'Num' => $p.Num === $n.Num, 'Rat' => $p.Rat == $n && $p.Rat ~~ Rat,
     '+' => $p + 1 == $n + 1) };
law 'a path whose string is no number fails as a number', @names.grep({ !/^\d/ }).list, -> $n { dies-with(X::Str::Numeric, { path($n).Numeric }) && dies-with(X::Str::Numeric, { path($n).Int }) };
law 'an allomorph zero makes a path',             (<0>, <0.0>, <0e0>, < 0/1>, < 0+0i>).list, -> $zero {
    ('new' => same-str(IO::Path::Unix.new($zero).Str, ~$zero), 'IO' => same-str($zero.IO.Str, ~$zero), 'add' => same-str(path('a').add($zero).Str, "a/$zero"),
     'basename' => $zero.contains('/') || same-str(path("a/$zero").basename, ~$zero)) };

# ---- the four kinds of path ----

my @kinds = (IO::Path::Unix, IO::Spec::Unix), (IO::Path::Win32, IO::Spec::Win32), (IO::Path::Cygwin, IO::Spec::Cygwin), (IO::Path::QNX, IO::Spec::QNX);
law 'each kind of path has its own SPEC, whatever it is given', @kinds, -> $kind, $spec { my $p = $kind.new('foo', :SPEC(IO::Spec::Unix));
    ('isa' => $p ~~ $kind && $p ~~ IO::Path, 'SPEC' => $p.SPEC ~~ $spec, 'default' => $kind.new('foo').SPEC ~~ $spec, 'type object IO' => $kind.IO === $kind) };
law 'every kind adds, and takes parents and siblings, alike for a path with forward slashes', pairs-of(@kinds, @rel), -> $k, $s { my ($kind, $spec) = |$k; my $p = $kind.new("/foo/$s");
    my &fwd = *.subst('\\', '/', :g);
    ('add' => same-str(fwd($p.add('bar').Str), "/foo/$s/bar"), 'parent' => same-str(fwd($p.add('bar').parent.Str), "/foo/$s"),
     'sibling' => same-str(fwd($p.sibling('bar').Str), fwd($p.parent.add('bar').Str)), 'parent(n)' => alike($p.parent(2), $p.parent.parent),
     'parts' => $p.parts<basename> eq $s.split('/')[*-1] && $p.parts<volume> eq '', 'absolute' => $p.is-absolute) };
law 'IO::Path takes the SPEC and CWD it is given, and the current ones otherwise', @rel, -> $s {
    ('SPEC given' => IO::Path.new($s, :SPEC(IO::Spec::Win32)).SPEC === IO::Spec::Win32, 'SPEC default' => IO::Path.new($s).SPEC === $*SPEC && $s.IO.SPEC === $*SPEC,
     'CWD given' => same-str(IO::Path.new($s, :CWD</x/y>).CWD, '/x/y'), 'CWD default' => same-str(IO::Path.new($s).CWD, $*CWD.Str) && same-str($s.IO.CWD, $*CWD.Str),
     'IO ignores them' => $s.IO(:SPEC(IO::Spec::Win32)).SPEC === $*SPEC) };
law 'a path from parts on Win32 is written with its volume', pairs-of(@names, @names), -> $d, $f {
    same-str(IO::Path.new(:volume<C:>, :dirname($d), :basename($f), :SPEC(IO::Spec::Win32)).Str, "C:$d\\$f") };

table 'unix path parent',  @paths.head(60), -> $s { path($s).parent.Str };
table 'unix path sibling', @paths.head(60), -> $s { path($s).sibling('s').Str };
table 'unix path add',     @paths.head(60), -> $s { path($s).add('c/d').Str };
table 'unix path succ',    @paths.head(60), -> $s { path($s).succ.Str };

done-laws;
