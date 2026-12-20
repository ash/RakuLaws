# Laws behind roast/S32-io/child-secure.t: .child with :secure, a path that has to be inside of its parent.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $dir = $*TMPDIR.add("laws-S32-child-$*PID"); mkdir $dir; mkdir $dir.add('foo'); $dir.add('file').spurt('x'); END { $dir.add('file').unlink; $dir.add('foo').rmdir; $dir.rmdir }
my $parent = $dir.resolve;
my sub failed(&c) { my $r = c(); my $e = $r ~~ Failure ?? $r.exception.^name !! 'no Failure'; $r.so if $r ~~ Failure; $e }
law 'a child that is there or could be made is the path, cleaned', (('foo', 'foo'), ('new', 'new'), ('foo/bar', 'foo/bar'), ('foo/../bar', 'bar'), ('file', 'file')), -> $c, $want { my $p = $parent.child($c, :secure); $p ~~ IO::Path && same-str($p.absolute, $parent.add($want).absolute) };
law 'a path that leads out of the parent is a Failure with X::IO::NotAChild', ('../foo', 'foo/../../bar', "../\x[308]", '..', 'foo/../..'), -> $c { same-str(failed({ $parent.child($c, :secure) }), 'X::IO::NotAChild') };
law 'where the path cannot be found out it is one with X::IO::Resolve', (|('not-there/bar', 'file/../x/y').map({ ('', $_) }), |('foo', '../foo').map({ ('nowhere/bar', $_) })), -> $below, $c { my $p = $below ?? $parent.add($below) !! $parent; same-str(failed({ $p.child($c, :secure) }), 'X::IO::Resolve') };

done-laws;
