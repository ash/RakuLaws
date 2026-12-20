# Laws behind roast/S32-io/io-path.t, io-path-unix.t, io-path-win.t, io-path-cygwin.t, io-path-subclasses.t, io-special.t, note.t,
# other-stress.t, child-secure.t and socket-fail-invalid-values.t: what every kind of path has in common, the paths of Cygwin, paths that
# are numbers, the three standard streams, and what writes to them. One file and one small directory are made, and one process is started.
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

my $dir = $*TMPDIR.resolve.add("rakulaws-s32-kinds-$*PID"); $dir.mkdir;
sub wipe($d) { for $d.dir { .d && !.l ?? wipe($_) !! .unlink }; $d.rmdir }
END { if $dir { wipe($dir) } }

my @kinds = IO::Path, IO::Path::Unix, IO::Path::Win32, IO::Path::Cygwin, IO::Path::QNX;
my @plain = ('foo', 'bar/ber', 'a b', 'I ♥ Raku', 'x.tar.gz', '0', 'foo/../bar', '-', '-a', '--x/y').List;
sub cyg($s) { IO::Path::Cygwin.new($s) }

# Every kind
law 'a path of every kind is absolute when it begins with a slash, marks on it or not', (@kinds X @plain X ('', "\x[308]", "\x[301]\x[308]")).List, -> $K, $p, $mark { same($K.new("/$mark$p").is-absolute, True) && same($K.new($p).is-absolute, False) && same($K.new($p).is-relative, True) && same($K.new("/$mark").is-absolute, True) };
law 'absolute of a path of every kind is a string that is absolute and ends in the path, also when that begins with a dash', (@kinds X ('foo', 'bar/ber', 'a b', '-a', '-', '--x/y', '0')).List, -> $K, $p { my $a = $K.new($p, :CWD</base>).absolute; $a ~~ Str && $K.new($a).is-absolute && same-str($a.split(/<[\\/]>/).tail($p.split('/').elems).join('/'), $p) && $K.new($p).absolute ne '' };
law 'a path of every kind is written by .raku and read back by EVAL, the same path', (@kinds X (|@plain, '/foo', 'C:foo\\\\bar\\', '\\\\server\\share\\', '"q"', '{1}', '$x')).List, -> $K, $p { my $o = $K.new($p); my $b = EVAL $o.raku; $b.WHAT === $K && same-str(~$b, $p) && same-str($b.CWD, $o.CWD) };
law 'no path of any kind is made of nothing or of the empty string', @kinds, -> $K { throws-a({ $K.new }) && throws-a({ $K.new('') }) };
law 'the gist of a path of every kind holds it as written, or its absolute form when it is absolute, wherever one is', (@kinds X @plain X ('', '/')).List, -> $K, $p, $slash { my $o = $K.new("$slash$p"); my &shown = { my $*CWD = $dir; $o.is-absolute === ?$slash or die; ($o.gist, $o.absolute) }; my ($gist, $whole) = shown().list; $slash ?? $gist.contains($whole) !! $gist.contains($p) };
law 'the gist of a path is it in quotes with .IO, a lone dash too, also as the path of a handle', <- foo a/b --x>, -> $p { same-str((quietly $p.IO).gist, "\"$p\".IO") && same-str(IO::Handle.new(:path($p)).path.gist, "\"$p\".IO") };
law 'a type of path is its own IO', @kinds, -> $K { $K.IO === $K };
law 'SPEC and CWD of a path cannot be assigned', (|@plain.head(3), '/'), -> $p { throws-a({ $p.IO.SPEC = IO::Spec::Win32 }, X::Assignment::RO) && throws-a({ $p.IO.CWD = '/' }, X::Assignment::RO) };
law '.IO of a string pays no heed to :CWD or :SPEC; IO::Path.new does', ('.', 'foo', '/x'), -> $p { my $q = IO::Path.new($p, :CWD</zip>, :SPEC(IO::Spec::Win32)); same-str($p.IO(:CWD</zip>).CWD, ~$*CWD) && $p.IO(:SPEC(IO::Spec::Win32)).SPEC === $*SPEC && same-str($q.CWD, '/zip') && $q.SPEC === IO::Spec::Win32 };
law 'succ and pred count in the name only, and leave a name with nothing to count alone', (|@kinds.map(-> $K { |(($K, 'foo/file01.txt', 'file02.txt', 'file00.txt'), ($K, 'foo9/b9', 'c0', 'b8'), ($K, 'a/()', '()', '()'), ($K, 'a1/♥', '♥', '♥')) })).List, -> $K, $p, $next, $before { my $o = $K.new($p); same-str($o.succ.basename, $next) && same-str($o.pred.basename, $before) && same-str($o.succ.dirname, $o.dirname) && $o.succ.WHAT === $K && same-str(~$o, $p) };
# The parent takes the last name off as it stands: .. is a name like others, but that . and .. have those above them
my @parents = ('/', '/'), ('.', '..'), ('..', '../..'), ('../..', '../../..'), ('foo', '.'), ('../foo', '..'), ('foo/..', 'foo'), ('/foo', '/'), ('/foo/..', '/foo'), ('/foo/../bar', '/foo/..'), ('/foo/bar', '/foo'), ('a/b/..', 'a/b'), ('/..', '/');
law 'the parent takes the last name off as it stands, .. too; of a root it is the root', (@kinds X @parents).map({ (.[0], |.[1]) }).List, -> $K, $p, $up { my $sep = $K === IO::Path::Win32 ?? '\\' !! '/'; same-str((~$K.new($p).parent).trans('\\' => '/'), $up) && $K.new($p).parent.WHAT === $K };
law 'under a drive and at a share the parent stops at the root', (('C:/', 'C:/'), ('C:/foo', 'C:/'), ('C:foo', 'C:.'), ('C:/foo/..', 'C:/foo'), ('\\', '/'), ('C:\\foo\\bar', 'C:/foo')), -> $p, $up { so((IO::Path::Win32, IO::Path::Cygwin).map({ my $got = (~.new($p).parent).trans('\\' => '/'); $got eq $up || $up eq 'C:.' && $got eq 'C:' | 'C:.' }).all) };
law 'a name added to the root or to the current directory', (@kinds X <foo x.txt 0>).List, -> $K, $n { my &text = { (~$_).trans('\\' => '/') }; my &same-place = -> $o { text($o.cleanup) }; same-str(text($K.new('/').add($n)), "/$n") && same-str(same-place($K.new('.').add($n)), $n) && same-str(text($K.new('/').child($n)), "/$n") && same-str(same-place($K.new('.').child($n)), $n) };
law 'a bare share, with a slash after it or without, forward or back, is its volume and the root', (('\\\\server\\share\\', '//server/share'), ('//server/share/', '//server/share'), ('\\\\server\\share', '//server/share'), ('//server/share', '//server/share')), -> $p, $v { so((IO::Path::Win32, IO::Path::Cygwin).map({ my $o = .new($p); $o.volume.trans('\\' => '/') eq $v && $o.dirname eq '/' | '\\' && $o.basename eq '/' | '\\' && ~$o eq $p && $o.is-absolute }).all) };

# Cygwin: the volume, the directory, the names after it, the slash at the end
my @cyg = (('', 'C:', 'a:', '//server/share', '\\\\server\\share') X ('', '/', '\\') X (('a',), ('foo', 'bar'), ('x', '..', 'y.txt')) X ('/', '\\', '\\\\') X ('', '\\')).grep({ (.[0].chars < 3 || .[1] ne '') }).List;
law 'a Cygwin path: the volume, the directory and the name with forward slashes, and the string as given', @cyg, -> $v, $root, @l, $sep, $end { my $s = $v ~ $root ~ @l.join($sep) ~ $end; my $p = cyg($s); my $one = $p.dirname.subst(/'/'+/, '/', :g);
    ('volume' => same-str($p.volume, $v.trans('\\' => '/')), 'dirname' => same-str($one, (($root ?? '/' !! '') ~ @l.head(*-1).join('/')) || '.'), 'basename' => same-str($p.basename, @l.tail), 'Str' => same-str(~$p, $s), 'absolute' => same($p.is-absolute, $root ne '') && same($p.is-relative, $root eq ''), 'path' => $p.path ~~ Str) };
law 'a Cygwin path put under a base and taken from it again', (('foo/bar', 'foo\\bar', 'x', 'a/b/c') X ('/usr', '/foo', '\\foo', '/a/b')).List, -> $p, $base { my $want = $base.trans('\\' => '/') ~ '/' ~ $p.trans('\\' => '/'); same-str(cyg($p).absolute($base), $want) && same-str(cyg($want).relative($base), $p.trans('\\' => '/')) && same-str(cyg($p).absolute, IO::Spec::Cygwin.canonpath("$*CWD/$p")) && same-str(cyg(cyg($p).absolute).relative, $p.trans('\\' => '/')) };

# Numbers
my @numbers = ('3.5', 3.5), ('3e5', 3e5), ('3e1', 3e1), ('305', 305), ('1+1i', 1+1i), ('3+0i', 3+0i), ('-7', -7), ('0x1F', 31), ('0', 0);
law 'a path that ends in a number is that number, and each kind of number of it', (@numbers X ('.', '/a/b', 'x1')).map({ (|.[0], .[1]) }).List, -> $t, $n, $under { my $p = $under.IO.add($t); same($p.Numeric, $n) && ($n ~~ Complex && $n.im ?? so(<Rat Num Int FatRat>.map({ throws-a({ $p."$_"() }, X::Numeric::Real) }).all) !! (same($p.Rat, $n.Rat) && same($p.Num, $n.Num) && same($p.Int, $n.Int) && same($p.FatRat, $n.FatRat))) };
law 'a path that is no number fails to be one, of any kind', (<mew 1x a/b.txt> X <Numeric Rat Num Int FatRat>).List, -> $p, $m { throws-a({ $p.IO."$m"() }, X::Str::Numeric) };

# A file of one's own
law 'a file is made at an instant before now, changed not before that', (1, 2), -> $k { my $f = $dir.add("t$k"); $f.spurt('x'); my $c = $f.created; my $ok = $c ~~ Instant && $c < now && $f.modified ~~ Instant && $f.modified < now && now - $c < 1000; $f.unlink; $ok };
law 'child with :secure of what stays under its parent is the child, there or not, also by way of ..', (('foo', False), ('foo', True), ('foo/bar', True), ('foo/../bar', True)), -> $n, $made { my $p = $dir.add('sec'); $p.mkdir; $p.add('foo').mkdir if $made; my $c = $p.child($n, :secure); my $ok = same-str($c.resolve.absolute, $p.resolve.add($n.subst('foo/../', '')).absolute); wipe($p); $ok };

# The standard streams
law 'the standard streams as paths: there, no directory, file, link or program, of no size, time or mode; only the first is read', <STDIN STDOUT STDERR>, -> $n { my $s = IO::Special.new("<$n>"); my $by = ($n eq 'STDIN' ?? $*IN !! $n eq 'STDOUT' ?? $PROCESS::OUT !! $PROCESS::ERR).path;
    ('text' => so(($s, $by).map({ .IO === $_ && .Str eq "<$n>" && .what eq "<$n>" }).all), 'is' => alike(($s.e, $s.d, $s.f, $s.l, $s.x, $s.s), (True, False, False, False, False, 0)), 'times' => $s.modified === Instant && $s.accessed === Instant && $s.changed === Instant && $s.mode === Nil, 'use' => same($s.r, $n eq 'STDIN') && same($s.w, $n ne 'STDIN'), 'raku' => do { my $b = EVAL $s.raku; $b eqv $s && same-str($b.what, "<$n>") }) };
law 'note writes its arguments and a line end to $*ERR, as a sub or a method, in a try or not, and Noted when it has none', (('Noted', { note }), ('Noted', { note() }), ('a b', { note 'a b' }), ('a1', { note 'a', 1 }), ('method form', { 'method form'.note }), ('with try', { try note 'with try' }), ('(1 2)', { note [1, 2].List }), ('7', { 7.note })), -> $want, &do { my $f = $dir.add('err'); { my $*ERR = $f.open(:w); do(); $*ERR.close }; my $got = $f.slurp; $f.unlink; same-str($got, "$want\n") };
my @lengths = ((1 .. 12).map({ |((2 ** $_ - 4) max 1 .. 2 ** $_ + 2) }).unique).List;
law 'say of a line of every length around a power of two, with a character of several bytes at its end, writes it whole', (1,), -> $ { my $q = run($*EXECUTABLE, '-e', 'for @*ARGS { say "1" x .Int, "—" }', |@lengths.map(~*), :out); my $t = $q.out.slurp(:close); alike($t.lines.map({ .chars - 1, .ends-with('—'), so .chop ~~ /^1+$/ }).List, @lengths.map({ ($_, True, True) }).List) };
law 'a socket with a port or a family out of range is refused before anything is sent', ({ port => -1 }, { port => 65536 }, { port => 5018, family => -1 }, { port => 5018, family => 9999999 }), -> %o { my %f = %o<family>:exists ?? { family => %o<family> } !! {}; throws-a({ IO::Socket::INET.new(:localhost<127.0.0.1>, :listen, :localport(%o<port>), |%f) }) && do { my $s = IO::Socket::INET.new(:localhost<127.0.0.1>, :listen, :localport(0)); $s.close; True } };
# Made of a volume and a name
law 'a Win32 path made of a drive and a name that is a slash with marks has one slash in its absolute form', (('C:', 'a:') X ('/', '\\') X ("\x[308]", "\x[301]", "\x[308]\x[301]")).List, -> $v, $slash, $mark { my $a = IO::Path::Win32.new(:volume($v), :basename($slash ~ $mark)).absolute; equal($a.ords.grep(('/'.ord, '\\'.ord).any).elems, 1) && same-str($a.substr(0, 2).uc, $v.uc) && $a.ords.tail($mark.ords.elems).List eqv $mark.ords.List };

done-laws;
