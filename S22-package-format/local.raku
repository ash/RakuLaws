# Laws behind roast/S22-package-format/local.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Small module trees in a directory of this process: CompUnit::Repository::FileSystem finds what is in them.
my $dir = $*TMPDIR.add("laws-cur-$*PID"); $dir.mkdir;
my @names = <LawsA LawsB LawsDeep::C LawsDeep::Er::D>;
my %code;
for 'first', 'second', 'empty' -> $d {
    $dir.add($d).mkdir;
    next if $d eq 'empty';
    for @names { my $f = $dir.add($d).add(.subst('::', '/', :g) ~ '.rakumod'); $f.parent.mkdir; $f.spurt("unit module $_; our sub where-from \{ '$d' }\n") }
}
# A module that both directories have and only one law asks for.
$dir.add($_).add('LawsBoth.rakumod').spurt("unit module LawsBoth; our sub where-from \{ '$_' }\n") for 'first', 'second';
sub repo($d) { CompUnit::Repository::FileSystem.new(:prefix($dir.add($d).Str)) }
sub spec($n) { CompUnit::DependencySpecification.new(:short-name($n)) }
my @dirs = 'first', 'second', 'empty';

law 'a repository knows its directory, and its short id is file', @dirs, -> $d { my $r = repo($d);
    ('class' => $r ~~ CompUnit::Repository::FileSystem, 'prefix is a path' => $r.prefix ~~ IO::Path, 'prefix' => same-str($r.prefix.absolute, $dir.add($d).absolute), 'short-id' => same-str($r.short-id, 'file')) };
law 'there is one repository for a directory',    (@dirs X @dirs).List, -> $a, $b { same(repo($a) === repo($b), $a eq $b) };
law 'need gives the compilation unit of a module that is there', (('first', 'second') X @names).List, -> $d, $n { my $c = repo($d).need(spec($n));
    ('class' => $c ~~ CompUnit, 'name' => same-str($c.short-name, $n), 'language' => $c.from eq 'Raku' | 'Perl6', 'again the same' => $c === repo($d).need(spec($n))) };
law 'two directories that have a module of one name each give their own', ('first', 'second'), -> $d { my $c = repo($d).need(spec('LawsBoth')); same-str($c.handle.globalish-package<LawsBoth>.WHO<&where-from>(), $d) };
law 'need of a module that is not there is an error that names it', (@dirs X <Shazbat No::Such LawsDeep::Missing>).List, -> $d, $n { my $e = exception-of({ repo($d).need(spec($n)) });
    $e ~~ X::CompUnit::UnsatisfiedDependency && $e.message.contains($n) };
law 'resolve finds the same modules and loads nothing', (@dirs X (|@names, 'Shazbat')).List, -> $d, $n { same(repo($d).resolve(spec($n)).defined, $d ne 'empty' && $n ne 'Shazbat') };
law 'nothing can be installed into it',           @dirs, -> $d { throws-a({ repo($d).install('foo') }) };
law 'a specification as a string is the name it asks for', @names, -> $n { same-str(~spec($n), $n) && same-str(spec($n).short-name, $n) && same(spec($n).version-matcher, True) && same(spec($n).auth-matcher, True) };

law 'a module read from its source is not precompiled', pairs-of(('first', 'second'), @names, :n(8)), -> $d, $n { repo($d).need(spec($n)).precompiled === False };

law 'a repository of the directory . has the path of $*CWD', @dirs, -> $d { indir $dir.add($d), { my $r = CompUnit::Repository::FileSystem.new(:prefix<.>); my $s = CompUnit::Repository::FileSystem.new(:prefix<.>); ('class' => $r ~~ CompUnit::Repository::FileSystem, 'prefix' => $r.prefix ~~ IO::Path && same-str($r.prefix.absolute, $dir.add($d).absolute), 'short-id' => same-str($r.short-id, 'file'), 'the same' => $r === $s, 'install' => throws-a({ $r.install('foo') })) } };

sub removed($d) { for $d.dir { .d ?? removed($_) !! .unlink }; $d.rmdir }
removed($dir);
done-laws;
