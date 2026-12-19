# Laws behind roast/S32-io/io-path-win.t and io-path-cygwin.t
# Only what a path says about its own string: nothing here looks at a file system.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my $W := IO::Spec::Win32;
my $cwd = 'C:\\zip\\loc';
sub win(Str() $s) { IO::Path::Win32.new($s, :CWD($cwd)) }
sub cyg(Str() $s) { IO::Path::Cygwin.new($s, :CWD</zip/loc>) }

my @names = <foo bar a b file.txt archive.tar.gz x1 file01.txt>.map(*.Str);
my @volumes = '', '', 'C:', 'A:', '\\\\server\\share', '//host/vol';
sub clean { (^(1 + rnd(4))).map({ one-of(@names) }).join('\\') }
sub some-path { my $v = one-of(@volumes); my @c = (^(1 + rnd(4))).map({ one-of((flat @names, @names, '.', '..')) });
    $v ~ (rnd(2) || $v.chars > 2 ?? one-of(('\\', '/')) !! '') ~ @c.join(one-of(('\\', '/', '\\\\', '\\'))) ~ (rnd(4) ?? '' !! one-of(('\\', '/'))) }
my @paths = flat '.', '..', '\\', '/', 'C:\\', 'A:b', 'C:foo//bar//', '\\\\server\\share\\', '//server/share/a', '/usr/////local/./bin/././perl/', (^250).map({ some-path });
my @rel = (^100).map({ clean });
my @abs = (^100).map({ one-of(('C:', 'D:')) ~ '\\' ~ clean });

# ---- Win32 ----

law 'a Win32 path keeps the string it was made from', @paths, -> $s { my $p = win($s);
    ('Str' => same-str($p.Str, $s), 'path' => same-str($p.path, $s) && $p.path ~~ Str, 'type' => $p ~~ IO::Path && $p.SPEC === IO::Spec::Win32) };
law 'volume, dirname and basename are those of IO::Spec::Win32.split', @paths, -> $s { my $p = win($s); my $parts = $W.split($s);
    ('volume' => same-str($p.volume, $parts.volume), 'dirname' => same-str($p.dirname, $parts.dirname), 'basename' => same-str($p.basename, $parts.basename),
     'parts' => same-str($p.parts<volume>, $p.volume) && same-str($p.parts<dirname>, $p.dirname) && same-str($p.parts<basename>, $p.basename)) };
law 'the parts of a clean path under a drive, a share or neither', triples-of(('', 'C:', 'z:', '\\\\server\\share', '//host/vol'), @rel, @names), -> $v, $d, $f {
    my $p = win("$v\\$d\\$f");
    ('volume' => same-str($p.volume, $v), 'dirname' => same-str($p.dirname, "\\$d"), 'basename' => same-str($p.basename, $f),
     'drive-relative' => $v.chars != 2 || (same-str(win("$v$d\\$f").volume, $v) && same-str(win("$v$d\\$f").dirname, $d) && same-str(win("$v$f").dirname, '.'))) };
law 'absolute or relative as IO::Spec::Win32 says', @paths, -> $s { my $p = win($s); $p.is-absolute === $W.is-absolute($s) && $p.is-relative === !$W.is-absolute($s) };
law 'a rooted path is absolute with or without a drive, a drive alone is not', pairs-of(('', 'C:', 'A:'), @rel), -> $v, $s {
    ('backslash' => win("$v\\$s").is-absolute, 'slash' => win("$v/$s").is-absolute, 'unrooted' => win("$v$s").is-relative,
     'share' => win("\\\\server\\share\\$s").is-absolute && win("//server/share/$s").is-absolute) };
law 'cleanup is IO::Spec::Win32.canonpath',       @paths, -> $s { my $c = win($s).cleanup;
    same-str($c.Str, $W.canonpath($s)) && $c ~~ IO::Path::Win32 && same-str($c.cleanup.Str, $c.Str) };
law 'absolute is rel2abs from the path\'s own CWD or the base given, relative is abs2rel of it', pairs-of(@paths, @abs), -> $s, $base { my $p = win($s);
    ('own' => same-str($p.absolute, $W.rel2abs($s, $cwd)), 'given' => same-str($p.absolute($base), $W.rel2abs($s, $base)),
     'relative' => same-str($p.relative($base), $W.abs2rel($p.absolute, $base))) };
law 'relative undoes absolute, and absolute undoes relative', pairs-of(@rel, @abs), -> $s, $base {
    ('relative' => same-str(win(win($s).absolute($base)).relative($base), $s), 'slashes' => same-str(win(win($s).absolute($base.subst('\\', '/', :g))).relative($base), $s),
     'absolute' => same-str(win(win("$base\\$s").relative($base)).absolute($base), "$base\\$s")) };
law 'the parent of a clean path is the path without its last name', triples-of(('', 'C:', 'A:'), @rel, @names), -> $v, $d, $f {
    ('rooted' => same-str(win("$v\\$d\\$f").parent.Str, "$v\\$d"), 'top' => same-str(win("$v\\$f").parent.Str, "$v\\"), 'root' => same-str(win("$v\\").parent.Str, "$v\\"),
     'relative' => $v ne '' || (same-str(win("$d\\$f").parent.Str, $d) && same-str(win($f).parent.Str, '.')), 'slashes' => $v ne '' || same-str(win("$d/$f").parent.Str, $d)) };
law 'the parent of "." is "..", of ".." one more ".."', (1 .. 5).list, -> $n {
    same-str(win('.').parent.Str, '..') && same-str(win(('..' xx $n).join('\\')).parent.Str, ('..' xx $n + 1).join('\\')) };
law 'parent(n) is parent taken n times',          pairs-of(@paths, (0 .. 5)), -> $s, $n { my $p = win($s); my $q = $p; $q = $q.parent for ^$n;
    same-str($p.parent($n).Str, $q.Str) && alike($p.parent($n), $q) };
law 'add puts a backslash and the new part after the path', triples-of(('', 'C:'), @rel, @names), -> $v, $s, $c { my $p = win("$v\\$s");
    ('add' => same-str($p.add($c).Str, "$v\\$s\\$c"), 'child' => same-str($p.child($c).Str, "$v\\$s\\$c"), 'root' => same-str(win("$v\\").add($c).Str, "$v\\$c"),
     'dot' => same-str(win('.').add($c).Str, $c), 'basename' => same-str($p.add($c).basename, $c), 'parent' => same-str($p.add($c).parent.Str, "$v\\$s")) };
law 'sibling keeps volume and directory and changes the basename', pairs-of(@paths, @names), -> $s, $n { my $p = win($s); my $q = $p.sibling($n);
    ('basename' => same-str($q.basename, $n), 'volume' => same-str($q.volume, $p.volume), 'join' => same-str($q.Str, $W.join($p.volume, $p.dirname, $n))) };
law 'succ and pred change the basename only',     triples-of(('', 'C:', 'C:\\dir.x'), @rel, <file01.txt b9 azz foo.txt x1>), -> $v, $d, $f { my $p = win("$v\\$d\\$f");
    ('succ' => same-str($p.succ.Str, "$v\\$d\\{$f.succ}"), 'pred' => same-str($p.pred.Str, "$v\\$d\\{$f.pred}"),
     'volume' => same-str($p.succ.volume, $p.volume), 'dirname' => same-str($p.succ.dirname, $p.dirname)) };
law '.raku.EVAL gives the Win32 path back',       @paths, -> $s { my $p = win($s); my $back = EVAL $p.raku;
    alike($back, $p) && same-str($back.path, $s) && same-str($back.CWD, $cwd) && $back.WHAT === IO::Path::Win32 };
law 'no Win32 path is made from the empty string', [1], -> $ {
    my $none = try { IO::Path::Win32.new; 1 }; my $empty = try { IO::Path::Win32.new(''); 1 }; !$none.defined && !$empty.defined };
law 'a Win32 path matches the same place written with the other slash', pairs-of(@abs, @rel), -> $base, $s {
    ('slashes' => (win("$base\\$s") ~~ win("$base\\$s".subst('\\', '/', :g))) === True, 'relative' => (win($s) ~~ win("$cwd\\$s")) === True,
     'another' => (win("$base\\$s") ~~ win("$base\\$s\\x")) === False) };

# ---- Cygwin ----

my @unixy = (^150).map({ (rnd(3) ?? '' !! '/') ~ (^(1 + rnd(4))).map({ one-of((flat @names, '.', '..')) }).join(one-of(('/', '//'))) ~ (rnd(4) ?? '' !! '/') });
law 'a Cygwin path with forward slashes has the parts of the Unix path', @unixy, -> $s { my $c = cyg($s); my $u = IO::Path::Unix.new($s, :CWD</zip/loc>);
    ('volume' => same-str($c.volume, ''), 'dirname' => same-str($c.dirname, $u.dirname), 'basename' => same-str($c.basename, $u.basename),
     'is-absolute' => $c.is-absolute === $u.is-absolute, 'cleanup' => same-str($c.cleanup.Str, $u.cleanup.Str), 'parent' => same-str($c.parent.Str, $u.parent.Str),
     'absolute' => same-str($c.absolute, $u.absolute), 'Str' => same-str($c.Str, $s), 'SPEC' => $c.SPEC === IO::Spec::Cygwin) };
law 'a Cygwin path under a drive has the drive for its volume', pairs-of(('C:', 'a:'), @rel), -> $v, $s { my $p = cyg("$v\\$s\\x");
    ('volume' => same-str($p.volume, $v), 'basename' => same-str($p.basename, 'x'), 'is-absolute' => $p.is-absolute,
     'cleanup has slashes' => same-str($p.cleanup.Str, IO::Spec::Cygwin.canonpath("$v\\$s\\x")) && !$p.cleanup.Str.contains('\\')) };
law 'a Cygwin path adds, and takes parents and siblings, with forward slashes', pairs-of(@unixy.grep({ !.contains('.') }), @names), -> $s, $c { my $p = cyg("/$s".subst(/'/'+/, '/', :g).subst(/'/'$/, ''));
    same-str($p.add($c).Str, "{$p.Str}/$c") && same-str($p.add($c).parent.Str, $p.Str) && same-str($p.add($c).sibling('q').Str, "{$p.Str}/q") };

table 'win32 path parent',  @paths.head(60), -> $s { win($s).parent.Str };
table 'win32 path sibling', @paths.head(60), -> $s { win($s).sibling('s').Str };
table 'win32 path add',     @paths.head(60), -> $s { win($s).add('c\\d').Str };
table 'win32 path absolute', @paths.head(60), -> $s { win($s).absolute };
table 'cygwin path parts',  @paths.head(60), -> $s { my $p = cyg($s); ($p.volume, $p.dirname, $p.basename).join('|') };

done-laws;
