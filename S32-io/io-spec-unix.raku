# Laws behind roast/S32-io/io-spec-unix.t and io-spec-qnx.t
# Only the functions that work on path strings: nothing here touches a file system.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $U := IO::Spec::Unix;

# Paths made of names, '.', '..', single and doubled slashes, with or without a slash at each end.
my @names = <foo bar a b file.txt archive.tar.gz .hidden x1 été 0>.map(*.Str);
my @parts = flat @names, @names, '.', '..';
sub some-path { (rnd(3) ?? '' !! one-of(('/', '//'))) ~ (^(1 + rnd(4))).map({ one-of(@parts) }).join(one-of(('/', '/', '/', '//'))) ~ (rnd(4) ?? '' !! '/') }
my @paths = flat '', '.', '..', '/', '//', '///', './', '../', 'a/', '/a', '/.', '/..', '/../..', 'a/..', 'a/../..', './..', '././', 'a/./b', 'a\\\\b',
    '///../../..//./././a//b/.././c/././', (^250).map({ some-path });
# Clean ones: names only, one slash between them.
sub clean-rel { (^(1 + rnd(4))).map({ one-of(@names) }).join('/') }
my @rel = (^120).map({ clean-rel });
my @abs = flat '/', (^120).map({ '/' ~ clean-rel });
my @name-lists = lists-of(@names, :max(5)).grep(*.elems).list;

# What canonpath does, by its description: no empty and no '.' components, one slash between
# the rest, no slash at the end, and nothing above the root.
sub canon(Str $p, :$parent) {
    return '' if $p eq '';
    my $abs = $p.starts-with('/');
    my @c = $p.split('/').grep({ $_ ne '' && $_ ne '.' });
    if $parent {
        my @up;
        for @c { if $_ eq '..' && @up && @up[*-1] ne '..' { @up.pop } elsif $_ eq '..' && $abs && !@up { } else { @up.push: $_ } }
        @c = @up;
    }
    if $abs { @c.shift while @c && @c[0] eq '..' }
    $abs ?? '/' ~ @c.join('/') !! (@c.join('/') || '.')
}

# ---- canonpath ----

law 'canonpath drops empty and "." components and the slash at the end', @paths, -> $p { same-str($U.canonpath($p), canon($p)) };
law 'canonpath of a canonical path is itself',    @paths, -> $p { my $c = $U.canonpath($p); same-str($U.canonpath($c), $c) };
law 'a canonical path has no doubled slash, no "." component and no slash at the end', @paths.grep(*.chars).list, -> $p { my $c = $U.canonpath($p);
    ('doubled' => !$c.contains('//'), 'dot' => $c eq '.' || !$c.split('/').grep('.'), 'end' => $c eq '/' || !$c.ends-with('/'), 'not empty' => $c.chars > 0) };
law 'canonpath keeps a path absolute or relative', @paths, -> $p { $U.is-absolute($U.canonpath($p)) === $U.is-absolute($p) };
law 'canonpath leaves a clean path alone',        (flat @rel, @abs), -> $p { same-str($U.canonpath($p), $p) };
law 'canonpath(:parent) also takes out "name/.."', @paths, -> $p { same-str($U.canonpath($p, :parent), canon($p, :parent)) };
law 'canonpath(:parent) of its result is itself', @paths, -> $p { my $c = $U.canonpath($p, :parent); same-str($U.canonpath($c, :parent), $c) };
law 'after canonpath(:parent) the only ".." are at the front of a relative path', @paths, -> $p { my @c = $U.canonpath($p, :parent).split('/');
    my $lead = @c.first(* ne '..', :k) // +@c; !@c[$lead .. *].grep('..') && !($U.is-absolute($p) && @c.grep('..')) };
law 'canonpath(:parent) is canonpath where there is no ".."', @paths.grep({ !.contains('..') }).list, -> $p { same-str($U.canonpath($p, :parent), $U.canonpath($p)) };
law 'adding slashes and "." components does not change the canonical path', pairs-of(@rel, @rel), -> $p, $q {
    same-str($U.canonpath("$p//./$q/."), $U.canonpath("$p/$q")) && same-str($U.canonpath("/$p/./"), "/$p") };

# ---- taking apart and putting together ----

law 'splitdir splits at every slash',             @paths, -> $p { alike($U.splitdir($p).List, $p.split('/').List) };
law 'splitdir joined with slashes is the path',   @paths, -> $p { same-str($U.splitdir($p).join('/'), $p) };
law 'splitpath has no volume, and its directory and file are the path cut in two', @paths, -> $p { my ($v, $d, $f) = $U.splitpath($p);
    ('volume' => $v eq '', 'whole' => same-str($d ~ $f, $p), 'file has no slash' => !$f.contains('/'), 'directory' => $d eq '' || $d.ends-with('/') || $d.ends-with('/.') || $d.ends-with('/..')) };
law 'catpath undoes splitpath',                   @paths, -> $p { same-str($U.catpath(|$U.splitpath($p)), $p) };
law 'catpath ignores the volume and puts one slash between directory and file', pairs-of(@rel, @names), -> $d, $f {
    ('plain' => same-str($U.catpath('', $d, $f), "$d/$f"), 'slash' => same-str($U.catpath('', "$d/", $f), "$d/$f"), 'volume' => same-str($U.catpath('vol', $d, $f), "$d/$f"),
     'no file' => same-str($U.catpath('', $d, ''), $d), 'no directory' => same-str($U.catpath('', '', $f), $f)) };
law 'split gives a directory and a basename that join to the same place', @paths.grep(*.chars).list, -> $p { my $s = $U.split($p);
    ('volume' => $s.volume eq '', 'joined' => same-str($U.canonpath($U.join($s.volume, $s.dirname, $s.basename)), $U.canonpath($p)),
     'basename has no slash' => $s.basename eq '/' || !$s.basename.contains('/'), 'dirname not empty' => $s.dirname.chars > 0) };
law 'split of a clean path is everything before the last slash, and what follows it', pairs-of(@rel, @names), -> $d, $f {
    my $s = $U.split("$d/$f"); my $t = $U.split("/$d/$f"); my $one = $U.split($f); my $top = $U.split("/$f");
    ('relative' => $s.dirname eq $d && $s.basename eq $f, 'absolute' => $t.dirname eq "/$d" && $t.basename eq $f,
     'one name' => $one.dirname eq '.' && $one.basename eq $f, 'under root' => $top.dirname eq '/' && $top.basename eq $f,
     'slash at the end' => $U.split("$d/$f/").basename eq $f) };
law 'split can be used as a hash, a list and by method', @paths.grep(*.chars).list, -> $p { my $s = $U.split($p);
    ('hash' => $s<dirname> eq $s.dirname && $s<basename> eq $s.basename && $s<volume> eq $s.volume, 'Associative' => $s ~~ Associative,
     'slice' => alike($s.hash<volume dirname basename>.List, ($s.volume, $s.dirname, $s.basename))) };
law 'join undoes split for a clean path',         (flat @rel, @abs), -> $p { my $s = $U.split($p); same-str($U.join($s.volume, $s.dirname, $s.basename), $p) };
law 'catdir is the canonical path of the parts joined', @name-lists, -> $l { my @p = @$l;
    ('catdir' => same-str($U.catdir(|@p), @p.join('/')), 'root' => same-str($U.catdir('', |@p), '/' ~ @p.join('/')),
     'empty at the end' => same-str($U.catdir(|@p, ''), @p.join('/')), 'dots' => same-str($U.catdir('.', |@p, '.'), @p.join('/')),
     'catfile' => same-str($U.catfile(|@p), @p.join('/')), 'catfile ./' => same-str($U.catfile(|@p[^(+@p - 1)], './' ~ @p[*-1]), @p.join('/'))) };
law 'catdir of any parts is canonpath of them joined with a slash at the end', lists-of(@paths, :max(3)).grep(*.elems).list, -> $l {
    same-str($U.catdir(|@$l), $U.canonpath($l.join('/') ~ '/')) };
law 'catdir of nothing is the empty string, of the empty string the root', [1], -> $ { $U.catdir() eq '' && $U.catdir('') eq '/' && $U.catdir('/') eq '/' };
law 'basename is what follows the last slash',    @paths, -> $p { same-str($U.basename($p), $p.split('/')[*-1]) };
law 'extension is what follows the last dot, or nothing', @paths, -> $p { same-str($U.extension($p), $p.contains('.') ?? $p.split('.')[*-1] !! '') };

# A name written as <0> is an IntStr, and false: it is still a name.
law 'a part that is an allomorph is its string',  pairs-of(@rel, (<0>, <0.0>, <0e0>, <00>)), -> $d, $zero {
    ('catpath file' => same-str($U.catpath('', $d, $zero), "$d/$zero"), 'catpath directory' => same-str($U.catpath('', $zero, $d), "$zero/$d"),
     'catdir' => same-str($U.catdir($d, $zero), "$d/$zero"), 'canonpath' => same-str($U.canonpath($zero), ~$zero),
     'join' => same-str($U.join('', $d, $zero), "$d/$zero"), 'basename' => same-str($U.basename("$d/$zero"), ~$zero)) };

# ---- absolute and relative ----

law 'a path is absolute when it starts with a slash', @paths, -> $p { $U.is-absolute($p) === $p.starts-with('/') };
law 'a combining mark on the slash does not hide it', ("\x[308]", "\x[301]", "\x[308]a").list, -> $mark { $U.is-absolute("/$mark") === True };
law 'rel2abs puts a relative path under the base, and only canonicalizes an absolute one', pairs-of(@paths.grep(*.chars), @abs), -> $p, $base {
    same-str($U.rel2abs($p, $base), $p.starts-with('/') ?? $U.canonpath($p) !! $U.canonpath("$base/$p")) };
law 'rel2abs gives an absolute path, and the same one again', pairs-of(@paths.grep(*.chars), @abs), -> $p, $base { my $a = $U.rel2abs($p, $base);
    $U.is-absolute($a) && same-str($U.rel2abs($a, $base), $a) };
law 'abs2rel undoes rel2abs',                     pairs-of(@paths.grep({ .chars && !.starts-with('/') }), @abs.grep(* ne '/')), -> $p, $base {
    same-str($U.abs2rel($U.rel2abs($p, $base), $base), $U.canonpath($p)) };
law 'rel2abs undoes abs2rel, up to "name/.."',    pairs-of(@abs, @abs), -> $p, $base {
    same-str($U.canonpath($U.rel2abs($U.abs2rel($p, $base), $base), :parent), $p) };
law 'abs2rel of a path from itself is "."',       @abs, -> $p { same-str($U.abs2rel($p, $p), '.') };
law 'abs2rel of something under the base is the rest of the path', pairs-of(@abs, @rel), -> $base, $p {
    same-str($U.abs2rel($U.catdir($base, $p), $base), $p) };
law 'abs2rel from below climbs once for each directory', pairs-of(@abs, @rel), -> $p, $below {
    same-str($U.abs2rel($p, $U.catdir($p, $below)), ('..' xx $below.split('/').elems).join('/')) };
law 'abs2rel gives a relative path',              pairs-of(@abs, @abs), -> $p, $base { !$U.is-absolute($U.abs2rel($p, $base)) };
law 'abs2rel does not mind how its arguments are written', pairs-of(@abs, @abs), -> $p, $base {
    same-str($U.abs2rel("$p//./", "$base/"), $U.abs2rel($p, $base)) };

# ---- the fixed names ----

law 'curdir, updir, rootdir and devnull',         [1], -> $ {
    ('curdir' => $U.curdir eq '.', 'updir' => $U.updir eq '..', 'rootdir' => $U.rootdir eq '/', 'devnull' => $U.devnull eq '/dev/null', 'dir-sep' => $U.dir-sep eq '/') };
law 'curupdir matches every name but "." and ".."', (flat @names, '.', '..', '...', '.git', ''), -> $n { my $want = $n ne '.' && $n ne '..';
    ('smartmatch' => ($n ~~ $U.curupdir).so === $want, 'ACCEPTS' => $U.curupdir.ACCEPTS($n).so === $want, 'grep' => ($n,).grep($U.curupdir).elems == +$want) };
law 'path is the directories of PATH, an empty one read as "."', lists-of(</usr/bin /bin /usr/local/sbin /opt/x>, :n(40), :max(4)), -> $l {
    my $kept = %*ENV<PATH>; %*ENV<PATH> = $l.join(':') ~ ($l.elems ?? ':' !! ''); my @got = $U.path; %*ENV<PATH> = $kept;
    alike(@got.List, $l.elems ?? (flat @$l, '.').List !! ()) };

# ---- QNX: Unix, but two slashes at the front name a node ----

my $Q := IO::Spec::QNX;
law 'QNX canonpath is the Unix one for a path that does not start with two slashes', @paths.grep({ !.starts-with('//') }).list, -> $p {
    same-str($Q.canonpath($p), $U.canonpath($p)) && same-str($Q.canonpath($p, :parent), $U.canonpath($p, :parent)) };
law 'QNX canonpath keeps exactly two slashes at the front', pairs-of(@names, @rel), -> $node, $p {
    same-str($Q.canonpath("//$node//$p//"), "//$node/$p") && same-str($Q.canonpath("///$node/$p"), "/$node/$p") };

table 'qnx canonpath of a node', (flat @names.map({ "//$_" }), @names.map({ "//$_/" })), -> $p { $Q.canonpath($p) };
table 'unix canonpath',        @paths.head(60), -> $p { $U.canonpath($p) };
table 'unix canonpath parent', @paths.head(60), -> $p { $U.canonpath($p, :parent) };
table 'unix splitpath',        @paths.head(60), -> $p { $U.splitpath($p).join('|') };
table 'unix split',            @paths.head(60), -> $p { my $s = $U.split($p); ($s.volume, $s.dirname, $s.basename).join('|') };
table 'unix abs2rel',          pairs-of(@paths.grep(*.starts-with('/')).head(40), @abs, :n(80)), -> $p, $b { $U.abs2rel($p, $b) };

done-laws;
