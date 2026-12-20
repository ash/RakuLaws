# Laws behind roast/S28-named-variables/cwd.t, init-instant.t and slangs.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $home = $*CWD;
my $dir = $*TMPDIR.add("laws-vars-$*PID"); $dir.mkdir; $dir = $dir.resolve;
my @subdirs = 'a', 'b c', 'é', 'a/deep';
$dir.add($_).mkdir for @subdirs;

# $*CWD
law '$*CWD is the absolute path of a directory',  [1], -> $ { $*CWD ~~ IO::Path && $*CWD.is-absolute && $*CWD.d };
law 'indir runs a block with $*CWD changed, and gives back what the block gives', @subdirs, -> $d { my $there = $dir.add($d); my $got = indir($there, { $*CWD.Str });
    ('inside' => same-str($got, $there.Str), 'after' => same-str(~$*CWD, ~$home)) };
law 'relative paths are taken from $*CWD',        @subdirs, -> $d { indir($dir, { $d.IO.d && same-str($d.IO.absolute, $dir.add($d).Str) }) };
law 'indir puts $*CWD back when the block dies',  @subdirs, -> $d { try indir($dir.add($d), { die 'out' }); same-str(~$*CWD, ~$home) };
law 'indirs nest',                                pairs-of(@subdirs, @subdirs, :n(12)), -> $a, $b { my @seen; indir($dir.add($a), { @seen.push(~$*CWD); indir($dir.add($b), { @seen.push(~$*CWD) }); @seen.push(~$*CWD) });
    alike(@seen, [$dir.add($a).Str, $dir.add($b).Str, $dir.add($a).Str]) };
law 'chdir changes $*CWD, and back',              @subdirs, -> $d { my $r = chdir($dir.add($d)); my $now = ~$*CWD; chdir($home); same-str($now, $dir.add($d).Str) && ?$r && same-str(~$*CWD, ~$home) };
law 'chdir and indir to nowhere fail and change nothing', <nowhere a/nowhere>, -> $d { my $e = exception-of({ chdir($dir.add($d)) }); my $f = exception-of({ indir($dir.add($d), { 1 }) });
    ('chdir' => $e ~~ X::IO::Chdir, 'indir' => $f ~~ X::IO::Chdir, 'unchanged' => same-str(~$*CWD, ~$home)) };
law '&*chdir also changes the directory of the process', @subdirs.head(1), -> $d { &*chdir($dir.add($d)); my $p = run($*EXECUTABLE, '-e', 'print $*CWD', :out); my $o = $p.out.slurp(:close); &*chdir($home); same-str($o, $dir.add($d).Str) };
$dir.add($_).rmdir for @subdirs.reverse; $dir.rmdir;

# $*INIT-INSTANT and the others
my $init = INIT now;
law 'the program started before now',             (^20).list, -> $ { $*INIT-INSTANT <= now && $*INIT-INSTANT <= $init + 1 && $*INIT-INSTANT ~~ Instant };
law '$*INIT-INSTANT does not move',               (^20).list, -> $ { $*INIT-INSTANT === $*INIT-INSTANT };
law 'every named variable is there, of its type', (('$*PID', $*PID, Int), ('$*PROGRAM', $*PROGRAM, IO::Path), ('$*PROGRAM-NAME', $*PROGRAM-NAME, Str), ('$*EXECUTABLE', $*EXECUTABLE, IO::Path), ('$*CWD', $*CWD, IO::Path), ('$*HOME', $*HOME, IO::Path),
    ('$*TMPDIR', $*TMPDIR, IO::Path), ('$*KERNEL', $*KERNEL, Kernel), ('$*DISTRO', $*DISTRO, Distro), ('$*VM', $*VM, VM), ('$*RAKU', $*RAKU, Raku), ('$*TZ', $*TZ, Int), ('$*SCHEDULER', $*SCHEDULER, Scheduler), ('$*THREAD', $*THREAD, Thread),
    ('$*SPEC', $*SPEC, IO::Spec), ('$*TOLERANCE', $*TOLERANCE, Numeric), ('$*COLLATION', $*COLLATION, Collation), ('$*REPO', $*REPO, CompUnit::Repository), ('$*EXECUTABLE-NAME', $*EXECUTABLE-NAME, Str)), -> $name, $v, \T { ('type' => $v ~~ T, 'defined' => $v.defined || T === IO::Spec) };
law '$*PROGRAM is the path of $*PROGRAM-NAME',    [1], -> $ { same-str($*PROGRAM.Str, $*PROGRAM-NAME) && $*PROGRAM.f && $*EXECUTABLE.f };
law 'assigning to one inside a block with temp or my does not last', (1 .. 20).list, -> $n { my $t = $*TZ; { temp $*TZ = $n * 60; $*TZ == $n * 60 or return False; }; { my $*TZ = $n; $*TZ == $n or return False }; equal($*TZ, $t) };
law '$~MAIN, $~Quote and $~Regex are defined',    ($~MAIN, $~Quote, $~Regex), -> $s { $s.defined };

law '$*INIT-INSTANT is about the time of the INIT phase', (5 * (%*ENV<ROAST_TIMING_SCALE> // 1),), -> $seconds { ('not long before' => $init - $*INIT-INSTANT < $seconds, 'not long after' => $*INIT-INSTANT - $init < $seconds, 'defined' => $*INIT-INSTANT.defined && $*INIT-INSTANT.WHAT === Instant) };

done-laws;
