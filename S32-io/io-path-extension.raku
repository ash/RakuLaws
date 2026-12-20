# Laws behind roast/S32-io/io-path-extension.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub path(Str() $s) { IO::Path::Unix.new($s, :CWD</zip/loc>) }

# Whether the code throws, or returns a Failure of, the given exception type.
sub dies-with($type, &code) {
    my $ok = False;
    { my $r = code(); if $r ~~ Failure { $ok = $r.exception ~~ $type; $r.defined } ; CATCH { default { $ok = $_ ~~ $type } } }
    $ok
}

# A basename is a stem and 0 .. 3 extensions; it sits in a directory whose name may have dots too.
my @stems = <foo bar a x1 README>.map(*.Str);
my @exts  = <txt tar gz c BAR rakumod 7z>.map(*.Str);
# Now and then an extension that is not the last is empty: two dots in a row.
sub some-exts { my @e = (^rnd(4)).map({ rnd(8) ?? one-of(@exts) !! '' }); @e[*-1] = one-of(@exts) if @e && @e[*-1] eq ''; @e }
my @dirs  = '', 'd/', '/d.x/e/', 'a.b/', '../';
my @files = (^200).map({ (one-of(@dirs), one-of(@stems), some-exts) }).list;
# The same with a number of parts to ask for, 0 .. 4, and a new extension.
my @asked = @files.map(-> ($d, $stem, $e) { ($d, $stem, $e, rnd(5), one-of(@exts)) }).list;
sub name($stem, $e) { ($stem, |@$e).join('.') }

# ---- reading the extension ----

law 'the extension is what follows the last dot of the basename, or nothing', @files, -> $d, $stem, $e { my $p = path($d ~ name($stem, $e));
    ('extension' => same-str($p.extension, $e.elems ?? $e[*-1] !! ''), 'Str' => $p.extension ~~ Str,
     'by hand' => same-str($p.extension, $p.basename.contains('.') ?? $p.basename.split('.')[*-1] !! '')) };
law 'a dot in a directory name is not an extension', pairs-of(@stems, @exts), -> $stem, $ext { same-str(path("dir.$ext/$stem").extension, '') && same-str(path("dir.$ext/$stem.c").extension, 'c') };
law ':parts(n) gives the last n extensions, or nothing when there are fewer', (('a.b/', 'x1', ['', 'gz'], 2, '7z'), |@asked).List, -> $d, $stem, $e, $n, $new { my $p = path($d ~ name($stem, $e));
    same-str($p.extension(:parts($n)), $n <= $e.elems ?? $e[$e.elems - $n .. *].join('.') !! '') };
law 'extension() is extension(:parts(1))',        @files, -> $d, $stem, $e { my $p = path($d ~ name($stem, $e)); same-str($p.extension, $p.extension(:parts(1))) && same-str($p.extension(:parts(0)), '') };
law 'a range of parts gives as many as there are, up to its end', @asked, -> $d, $stem, $e, $n, $new { my $p = path($d ~ name($stem, $e)); my $have = $e.elems min $n;
    ('0..n' => same-str($p.extension(:parts(0 .. $n)), $e[$e.elems - $have .. *].join('.')), 'n..n' => same-str($p.extension(:parts($n .. $n)), $p.extension(:parts($n))),
     '0..*' => same-str($p.extension(:parts(0 .. *)), $e.join('.')), '^Inf' => same-str($p.extension(:parts(^Inf)), $e.join('.')),
     'n..9' => same-str($p.extension(:parts($n .. 9)), $n <= $e.elems ?? $e.join('.') !! ''),
     'n^..9' => same-str($p.extension(:parts($n ^.. 9)), $n < $e.elems ?? $e.join('.') !! ''), '0..^n' => same-str($p.extension(:parts(0 ..^ $n + 1)), $p.extension(:parts(0 .. $n)))) };
law 'the basename is its stem, a dot and the extension', @files.grep(-> ($d, $stem, $e) { $e.elems }).list, -> $d, $stem, $e { my $p = path($d ~ name($stem, $e));
    same-str($p.basename, $p.extension('').basename ~ '.' ~ $p.extension) && same-str($p.basename, $stem ~ '.' ~ $p.extension(:parts(0 .. *))) };

# ---- replacing the extension ----

law 'extension(new) replaces the last extension, or adds one where there is none', @asked, -> $d, $stem, $e, $n, $new { my $p = path($d ~ name($stem, $e)); my $q = $p.extension($new);
    my $want = name($stem, [|$e[^(($e.elems - 1) max 0)], $new]);
    ('basename' => same-str($q.basename, $want), 'dirname' => same-str($q.dirname, $p.dirname), 'path' => same-str($q.Str, $d ~ $want),
     'is :parts(0..1)' => same-str($q.Str, $p.extension($new, :parts(0 .. 1)).Str), 'type' => $q ~~ IO::Path::Unix, 'CWD kept' => same-str($q.CWD, $p.CWD)) };
law 'extension(new, :parts(n)) replaces the last n extensions, or nothing when there are fewer', @asked, -> $d, $stem, $e, $n, $new { my $p = path($d ~ name($stem, $e));
    same-str($p.extension($new, :parts($n)).Str, $n <= $e.elems ?? $d ~ name($stem, [|$e[^($e.elems - $n)], $new]) !! $p.Str) };
law 'extension("") takes the extension off',      @asked, -> $d, $stem, $e, $n, $new { my $p = path($d ~ name($stem, $e));
    ('one' => same-str($p.extension('').Str, $d ~ name($stem, [$e[^(($e.elems - 1) max 0)]])),
     'n' => same-str($p.extension('', :parts($n)).Str, $n <= $e.elems ?? $d ~ name($stem, [$e[^($e.elems - $n)]]) !! $p.Str),
     'all' => same-str($p.extension('', :parts(0 .. *)).Str, $d ~ $stem)) };
law 'extension(new, :parts(0)) adds an extension', @asked, -> $d, $stem, $e, $n, $new { my $p = path($d ~ name($stem, $e));
    same-str($p.extension($new, :parts(0)).Str, "{$p.Str}.$new") && same-str($p.extension('', :parts(0)).Str, $p.Str) && same-str($p.extension($new, :parts(0)).extension, $new) };
law 'the extension put on is the extension read back', @asked.grep(-> ($d, $stem, $e, $n, $new) { $e.elems }).list, -> $d, $stem, $e, $n, $new { my $p = path($d ~ name($stem, $e));
    ('read back' => same-str($p.extension($new).extension, $new), 'put back' => same-str($p.extension($new).extension($e[*-1]).Str, $p.Str),
     'off and on' => ($e.elems > 1 && $e[*-2] eq '') || same-str($p.extension('').extension($e[*-1], :parts(0)).Str, $p.Str), 'its own' => same-str($p.extension($p.extension).Str, $p.Str),
     'two parts' => same-str($p.extension("$new.$new", :parts(0 .. *)).extension(:parts(2)), "$new.$new")) };
law 'a range of parts replaces as many as there are, up to its end', @asked, -> $d, $stem, $e, $n, $new { my $p = path($d ~ name($stem, $e)); my $have = $e.elems min $n;
    ('0..n' => same-str($p.extension($new, :parts(0 .. $n)).Str, $d ~ name($stem, [|$e[^($e.elems - $have)], $new])),
     '0..*' => same-str($p.extension($new, :parts(0 .. *)).Str, "$d$stem.$new"),
     'n..n' => same-str($p.extension($new, :parts($n .. $n)).Str, $p.extension($new, :parts($n)).Str)) };
law ':joiner goes between the name and the new extension in place of the dot', triples-of(@asked, ('_', '', '-', "\c[BLACK HEART SUIT]\c[ROMAN NUMERAL TEN]"), (0 .. 3)), -> $f, $joiner, $k { my ($d, $stem, $e, $n, $new) = |$f;
    my $p = path($d ~ name($stem, $e)); my $kept = $d ~ name($stem, [$e[^(($e.elems - $k) max 0)]]);
    ('joined' => same-str($p.extension($new, :parts($k), :$joiner).Str, $k <= $e.elems ?? $kept ~ $joiner ~ $new !! $p.Str),
     'empty extension' => same-str($p.extension('', :parts($k), :$joiner).Str, $k <= $e.elems ?? $kept ~ $joiner !! $p.Str),
     'the dot is the default' => same-str($p.extension($new, :parts($k), :joiner<.>).Str, $p.extension($new, :parts($k)).Str)) };
law 'replacing leaves the path it was called on alone', @asked, -> $d, $stem, $e, $n, $new { my $p = path($d ~ name($stem, $e)); my $before = $p.Str;
    $p.extension($new); $p.extension(''); $p.extension($new, :parts($n)); same-str($p.Str, $before) };

# ---- names that are all extension, or nearly ----

law 'a name that starts with a dot: what follows the last dot is still its extension', pairs-of(@exts, @exts), -> $x, $y {
    ('one' => same-str(path(".$x").extension, $x), 'two' => same-str(path(".$x.$y").extension, $y), 'both' => same-str(path(".$x.$y").extension(:parts(2)), "$x.$y"),
     'three asked' => same-str(path(".$x.$y").extension(:parts(3)), ''), 'replace' => same-str(path(".$x.$y").extension('BAR').Str, ".$x.BAR"),
     'take all off' => same-str(path(".$x.$y").extension('', :parts(2)).Str, '.')) };
law 'a name that ends with a dot has an empty extension, and a new one goes after that dot', @stems, -> $stem {
    same-str(path("$stem.").extension, '') && same-str(path("$stem.").extension('txt').Str, "$stem.txt") && same-str(path("$stem.").extension('txt', :parts(0)).Str, "$stem.txt") };
law 'IO::Spec::Unix.extension reads a string the same way', @files, -> $d, $stem, $e { same-str(IO::Spec::Unix.extension(name($stem, $e)), path(name($stem, $e)).extension) };
law 'more parts than any name has: nothing to read, nothing replaced', pairs-of(@files, (2 ** 64 - 1, 2 ** 65, 1000)), -> $f, $n { my ($d, $stem, $e) = |$f; my $p = path($d ~ name($stem, $e));
    same-str($p.extension(:parts($n)), '') && same-str($p.extension('doc', :parts($n)).Str, $p.Str) };
law 'a range of parts that is not of numbers is refused', [1], -> $ {
    dies-with(Exception, { path('foo.txt').extension(:parts('a' .. 'z')) }) && dies-with(Exception, { path('foo.txt').extension(:parts(5 .. NaN)) }) };

table 'extension',         ('', '.', '..', 'a.', '.a', 'a..b', 'a.b.', '...', 'a/.b', 'a.b/c', '.a.b', 'a. b', 'a.b c', "a.b\n").map({ $_ eq '' ?? '.' !! $_ }), -> $s { path($s).extension };
table 'extension replaced', ('.', '..', 'a.', '.a', 'a..b', 'a.b.', '...', 'a/.b', 'a.b/c', '.a.b'), -> $s { path($s).extension('X').Str };
table 'extension parts',    pairs-of(('a.b.c', '.a.b', 'a..b', 'a.b.', 'abc'), (0, 1, 2, 3, 0 .. 1, 1 .. 2, 2 .. *, 0 ^.. 2)), -> $s, $parts { path($s).extension(:$parts) };

done-laws;
