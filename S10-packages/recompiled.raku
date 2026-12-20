# Laws behind roast/S10-packages/precompilation.t: modules loaded a second time, and after their files changed
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my $dir = $*TMPDIR.add("laws-S10-recompiled-$*PID");
sub file($name, $text) { my $f = $dir.add($name); $f.parent.mkdir; $f.spurt("$text\n") }
my %files =
    'PreStr.rakumod' => 'unit class PreStr; sub buggy-str is export { "“: {‘’}\n\r" ~ "\n\r”" }', 'PreOld.rakumod' => 'class PreOld { method a() is DEPRECATED<b> { } }',
    'PreConf/Role.rakumod' => 'role PreConf::Role { }', 'PreConf/Class1.rakumod' => 'use PreConf::Role; class PreConf::Class1 does PreConf::Role { }', 'PreConf/Class2.rakumod' => 'use PreConf::Role; class PreConf::Class2 does PreConf::Role { }', 'PreConf/Conflict.rakumod' => 'use PreConf::Class1; use PreConf::Class2; sub f(PreConf::Class1 $x) { }',
    'PreChain/One.rakumod' => 'class PreChain::One { }; need PreChain::Two;', 'PreChain/Two.rakumod' => 'need PreChain::Three; class PreChain::Two { }', 'PreChain/Three.rakumod' => 'class PreChain::Three { }',
    'PreNeeded.rakumod' => 'class PreNeeded { method version() { 0 } }', 'PreUser1.rakumod' => 'need PreNeeded; class PreUser1 { method version-of-needed() { PreNeeded.version } }', 'PreUser2.rakumod' => 'need PreNeeded; class PreUser2 { }',
    'PreConst.rakumod' => 'constant $bar is export = "VALUE 0";', 'PreReads.rakumod' => 'use PreConst; sub var is export { $bar }';
file(.key, .value) for %files;

sub ran(*@args) { my $p = run $*EXECUTABLE, '-I', $dir.Str, |@args, :out, :err; my $o = $p.out.slurp(:close); my $e = $p.err.slurp(:close); ($p.exitcode, $o, $e) }
sub gives($name, @cases) { law $name, @cases, -> $program, $want { my ($status, $out, $err) = ran('-e', $program).list; ('status' => $status == 0, 'output' => same-str($out, $want), 'no word' => same-str($err, '')) } }

gives 'what a module made the first time it makes the second time: strings and roles', (1, 2).map({ |(('use PreStr; use PreConf::Conflict; say buggy-str().ords.join(" ")', "8220 58 32 10 13 10 13 8221\n"),) }).List;
law 'a deprecated method in a module works and is reported, each time', (1, 2), -> $ { my ($status, $out, $err) = ran('-e', 'use PreOld; print PreOld.a()').list; ('status' => $status == 0, 'output' => same-str($out, ''), 'report' => $err.contains('deprecated')) };

# A file that changes after it was compiled.
law 'a changed file is compiled again, and so are those that need it', <1 2>, -> $i { file('PreNeeded.rakumod', "class PreNeeded \{ method version() \{ $i \} \}"); file('PreConst.rakumod', "constant \$bar is export = 'VALUE $i';");
    my ($status, $out, $err) = ran('-M', 'PreUser1', '-M', 'PreUser2', '-M', 'PreReads', '-e', 'say PreUser1.version-of-needed; say var(); MY::.keys.grep({ .contains("PreNeeded") or .contains("PreUser") }).sort.map({ say($_) }).sink').list;
    ('status' => $status == 0, 'output' => same-str($out, "$i\nVALUE $i\nPreUser1\nPreUser2\n"), 'no word' => same-str($err, '')) };
law 'a file written again with the same text does no harm, and its names are there', (1, 2), -> $ { file("PreChain/$_.rakumod", %files{"PreChain/$_.rakumod"}) for <Two Three>;
    my ($status, $out, $) = ran('-e', 'my @*MODULES; my $u = $*REPO.need(CompUnit::DependencySpecification.new(:short-name<PreChain::One>)); print $u.handle.globalish-package<PreChain>.WHO<One Two Three>:exists').list; ('status' => $status == 0, 'output' => same-str($out, 'True True True')) };

sub clear($d) { for $d.dir { .d ?? clear($_) !! .unlink }; $d.rmdir }
clear($dir);
done-laws;
