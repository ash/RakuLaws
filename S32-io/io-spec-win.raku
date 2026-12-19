# Laws behind roast/S32-io/io-spec-win.t and io-spec-cygwin.t
# Only the functions that work on path strings: nothing here touches a file system.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $W := IO::Spec::Win32;
my $C := IO::Spec::Cygwin;
my $U := IO::Spec::Unix;

my @names = <foo bar a b file.txt archive.tar.gz x1 Program_Files 0>.map(*.Str);
my @volumes = '', '', 'C:', 'c:', 'Z:', '\\\\server\\share', '//host/vol';
sub clean { (^(1 + rnd(4))).map({ one-of(@names) }).join('\\') }
# Paths under a drive or a share or neither, absolute or not, with either slash, single or doubled.
sub some-path { my $v = one-of(@volumes); my @c = (^(1 + rnd(4))).map({ one-of((flat @names, @names, '.', '..')) });
    $v ~ (rnd(2) || $v.chars > 2 ?? one-of(('\\', '/')) !! '') ~ @c.join(one-of(('\\', '/', '\\\\', '\\'))) ~ (rnd(4) ?? '' !! one-of(('\\', '/'))) }
my @paths = flat 'a:', 'A:f', 'A:/', 'C:\\', '\\', '/', '.', '..', 'C:..', '////', '//', '/.', '\\../temp\\', 'd1/../foo', (^250).map({ some-path });
my @rel = (^100).map({ clean });
my @abs = (^100).map({ one-of(('C:', 'D:')) ~ '\\' ~ clean });
my @name-lists = lists-of(@names, :max(5)).grep(*.elems).list;

# ---- canonpath ----

law 'canonpath of a canonical path is itself',    @paths, -> $p { my $c = $W.canonpath($p); same-str($W.canonpath($c), $c) };
law 'canonpath(:parent) of its result is itself', @paths, -> $p { my $c = $W.canonpath($p, :parent); same-str($W.canonpath($c, :parent), $c) };
law 'a canonical path has backslashes only, none doubled after the front, no "." component', @paths, -> $p { my $c = $W.canonpath($p);
    ('forward' => !$c.contains('/'), 'doubled' => !$c.substr(1).contains('\\\\'), 'dot' => $c eq '.' || !$c.split('\\').grep('.')) };
law 'canonpath does not tell the two slashes apart', @paths, -> $p {
    same-str($W.canonpath($p.subst('/', '\\', :g)), $W.canonpath($p)) && same-str($W.canonpath($p.subst('\\', '/', :g)), $W.canonpath($p)) };
law 'canonpath writes the drive letter in upper case and leaves a clean path alone', pairs-of(('a' .. 'e'), @rel), -> $d, $p {
    ('drive' => same-str($W.canonpath("$d:\\$p"), "{$d.uc}:\\$p"), 'relative on drive' => same-str($W.canonpath("$d:$p"), "{$d.uc}:$p"),
     'clean' => same-str($W.canonpath($p), $p), 'rooted' => same-str($W.canonpath("\\$p"), "\\$p"), 'forward' => same-str($W.canonpath($p.subst('\\', '/', :g)), $p)) };
law 'canonpath keeps a path absolute or relative', @paths, -> $p { $W.is-absolute($W.canonpath($p)) === $W.is-absolute($p) };
law 'canonpath(:parent) is canonpath where there is no ".."', @paths.grep({ !.contains('..') }).list, -> $p { same-str($W.canonpath($p, :parent), $W.canonpath($p)) };
law 'canonpath(:parent) takes out "name\\.."',    pairs-of(@rel, @names), -> $p, $n {
    same-str($W.canonpath("$p\\$n\\..", :parent), $p) && same-str($W.canonpath("C:\\$p\\$n\\..\\$n", :parent), "C:\\$p\\$n") && same-str($W.canonpath("\\..\\$p", :parent), "\\$p") };
law 'without a drive or share, canonpath is the Unix one with the slashes turned', @paths.grep({ !.contains(':') && $_ !~~ /^ <[\\/]> ** 2 / }).list, -> $p {
    same-str($W.canonpath($p), $U.canonpath($p.subst('\\', '/', :g)).subst('/', '\\', :g)) };

# ---- taking apart and putting together ----

law 'splitdir splits at every slash of either kind', @paths, -> $p { alike($W.splitdir($p).List, $p.split(/ <[\\/]> /).List) };
law 'splitpath cuts the path in three without losing anything', @paths, -> $p { my ($v, $d, $f) = $W.splitpath($p);
    ('whole' => same-str($v ~ $d ~ $f, $p), 'file has no slash' => !$f.contains('\\') && !$f.contains('/')) };
law 'catpath undoes splitpath',                   @paths, -> $p { same-str($W.catpath(|$W.splitpath($p)), $p) };
law 'splitpath finds the drive or the share',     pairs-of(('C:', 'z:', '\\\\server\\share', '//host/vol'), @rel), -> $v, $p {
    ('rooted' => same-str($W.splitpath("$v\\$p")[0], $v), 'drive-relative' => $v.chars > 2 || same-str($W.splitpath("$v$p")[0], $v),
     'none' => same-str($W.splitpath("\\$p")[0], '') && same-str($W.splitpath($p)[0], '')) };
law 'split gives a volume, a directory and a basename that join to the same place', @paths, -> $p { my $s = $W.split($p);
    same-str($W.canonpath($W.join($s.volume, $s.dirname, $s.basename)), $W.canonpath($p)) };
law 'split of a clean path',                      triples-of(('', 'C:', '\\\\server\\share'), @rel, @names), -> $v, $d, $f { my $s = $W.split("$v\\$d\\$f");
    ('volume' => same-str($s.volume, $v), 'dirname' => same-str($s.dirname, "\\$d"), 'basename' => same-str($s.basename, $f),
     'join' => same-str($W.join($v, "\\$d", $f), "$v\\$d\\$f")) };
law 'catdir joins with backslashes and canonicalizes', @name-lists, -> $l { my @p = @$l;
    ('catdir' => same-str($W.catdir(|@p), @p.join('\\')), 'rooted' => same-str($W.catdir('', |@p), '\\' ~ @p.join('\\')),
     'empty at the end' => same-str($W.catdir(|@p, ''), @p.join('\\')), 'catfile' => same-str($W.catfile(|@p), @p.join('\\')),
     'forward' => same-str($W.catdir(@p.join('/')), @p.join('\\')), 'drive' => same-str($W.catdir('C:\\', |@p), 'C:\\' ~ @p.join('\\'))) };
law 'catdir of nothing is the empty string',      [1], -> $ { $W.catdir() eq '' && $W.catdir('') eq '\\' };
law 'basename is what follows the last slash of either kind', @paths, -> $p { same-str($W.basename($p), $p.split(/ <[\\/]> /)[*-1]) };

# ---- absolute and relative ----

law 'a path is absolute when a slash follows its drive, or it starts with a slash', triples-of(('', 'C:', 'z:'), ('', '\\', '/'), @rel), -> $v, $slash, $p {
    $W.is-absolute("$v$slash$p") === ($slash ne '') };
law 'a share is absolute, a drive alone is not',  @rel, -> $p {
    $W.is-absolute("\\\\server\\share\\$p") && $W.is-absolute('\\\\server\\share') && !$W.is-absolute('C:') && !$W.is-absolute($p) && !$W.is-absolute('.') };
law 'a combining mark on the slash does not hide it', ("\x[308]", "\x[301]").list, -> $mark { $W.is-absolute("/$mark") === True && $W.is-absolute("\\$mark") === True };
law 'rel2abs puts a relative path under the base and canonicalizes an absolute one', pairs-of(@rel, @abs), -> $p, $base {
    ('relative' => same-str($W.rel2abs($p, $base), "$base\\$p"), 'absolute' => same-str($W.rel2abs("D:\\$p", $base), "D:\\$p"),
     'again' => same-str($W.rel2abs($W.rel2abs($p, $base), $base), "$base\\$p"), 'is absolute' => $W.is-absolute($W.rel2abs($p, $base))) };
law 'abs2rel undoes rel2abs',                     pairs-of(@rel, @abs), -> $p, $base { same-str($W.abs2rel($W.rel2abs($p, $base), $base), $p) };
law 'abs2rel of a path from itself is "."',       @abs, -> $p { same-str($W.abs2rel($p, $p), '.') };
law 'abs2rel from below climbs once for each directory', pairs-of(@abs, @rel), -> $p, $below {
    same-str($W.abs2rel($p, "$p\\$below"), ('..' xx $below.split('\\').elems).join('\\')) };
law 'abs2rel between drives is the whole path',   pairs-of(@rel, @rel), -> $p, $q { same-str($W.abs2rel("C:\\$p", "D:\\$q"), "C:\\$p") };
law 'abs2rel does not mind the kind of slash or the case of the drive letter', pairs-of(@abs, @rel), -> $base, $p {
    same-str($W.abs2rel("$base\\$p".subst('\\', '/', :g), $base), $p) && same-str($W.abs2rel("$base\\$p", $base.substr(0, 1).lc ~ $base.substr(1)), $p) };

# ---- the fixed names ----

law 'curdir, updir, rootdir and devnull',         [1], -> $ {
    ('curdir' => $W.curdir eq '.', 'updir' => $W.updir eq '..', 'rootdir' => $W.rootdir eq '\\', 'devnull' => $W.devnull eq 'nul', 'dir-sep' => $W.dir-sep eq '\\') };
law 'path is "." and then the parts of PATH between semicolons, quotes taken off, empty ones dropped', lists-of(<foo bar C:\\ber m♥eow>, :n(40), :max(4)), -> $l {
    my $kept = %*ENV<PATH>; my $Path = %*ENV<Path>:delete; %*ENV<PATH> = $l.map({ rnd(2) ?? "\"$_\"" !! $_ }).join(one-of((';', ';;'))); my @got = $W.path;
    %*ENV<PATH> = $kept; %*ENV<Path> = $_ with $Path;
    alike(@got.List, (flat '.', @$l).List) };

# ---- Cygwin: Unix paths, with the backslashes of Windows read as slashes ----

my @unixy = (^150).map({ (rnd(3) ?? '' !! '/') ~ (^(1 + rnd(4))).map({ one-of((flat @names, '.', '..')) }).join(one-of(('/', '//'))) ~ (rnd(4) ?? '' !! '/') });
law 'Cygwin canonpath is the Unix one for a Unix path', @unixy, -> $p {
    same-str($C.canonpath($p), $U.canonpath($p)) && same-str($C.canonpath($p, :parent), $U.canonpath($p, :parent)) };
law 'Cygwin canonpath reads backslashes as slashes', @unixy, -> $p { same-str($C.canonpath($p.subst('/', '\\', :g)), $C.canonpath($p)) };
law 'Cygwin canonpath of its result is itself, and has no backslash', @paths, -> $p { my $c = $C.canonpath($p);
    same-str($C.canonpath($c), $c) && !$c.contains('\\') };
law 'Cygwin splits and joins directories as Unix does', @unixy, -> $p {
    ('splitdir' => alike($C.splitdir($p).List, $U.splitdir($p).List), 'catdir' => same-str($C.catdir(|$p.split('/')), $U.catdir(|$p.split('/'))),
     'is-absolute' => $C.is-absolute($p) === $U.is-absolute($p)) };
law 'Cygwin takes a drive path as absolute',      pairs-of(('C:', 'z:'), @rel), -> $v, $p {
    $C.is-absolute("$v\\$p") && $C.is-absolute("$v/$p") && !$C.is-absolute($p) };
law 'Cygwin catpath undoes splitpath',            @unixy, -> $p { same-str($C.catpath(|$C.splitpath($p)), $p) };

table 'win32 canonpath',        @paths.head(80), -> $p { $W.canonpath($p) };
table 'win32 canonpath parent', @paths.head(80), -> $p { $W.canonpath($p, :parent) };
table 'win32 splitpath',        @paths.head(80), -> $p { $W.splitpath($p).join('|') };
table 'win32 split',            @paths.head(80), -> $p { my $s = $W.split($p); ($s.volume, $s.dirname, $s.basename).join('|') };
table 'win32 is-absolute',      @paths.head(80), -> $p { $W.is-absolute($p) };
table 'win32 abs2rel',          pairs-of(@paths.grep({ IO::Spec::Win32.is-absolute($_) }).head(40), @abs, :n(80)), -> $p, $b { $W.abs2rel($p, $b) };
table 'cygwin canonpath',       @paths.head(80), -> $p { $C.canonpath($p) };

done-laws;
