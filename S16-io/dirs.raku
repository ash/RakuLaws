# Laws behind roast/S16-io/cwd.t, home.t and tmpdir.t
# Not covered: $*HOME made of HOMEDRIVE and HOMEPATH, which is for Windows
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

my $dir = $*TMPDIR.add("rakulaws-s16-dirs-$*PID"); $dir.mkdir;
sub wipe($d) { for $d.dir { .d && !.l ?? wipe($_) !! .unlink }; $d.rmdir }
END { if $dir { wipe($dir) } }
my @names = words-domain(:n(15)).unique(:as(&fc)).list;

law '$*CWD, $*HOME and $*TMPDIR are absolute paths of directories', (1,), -> $ { my %d = CWD => $*CWD, HOME => $*HOME, TMPDIR => $*TMPDIR;
    (|%d.sort(*.key).map(-> $p { $p.key => $p.value ~~ IO::Path && $p.value.is-absolute && $p.value.d && same-str((EVAL $p.value.raku).Str, $p.value.Str) && $p.value.gist.contains($p.value.Str.subst(/'/' $/, '')) })) };
law 'all three can be set for a scope, and are what they were after it', @names, -> $n { my @before = ($*CWD, $*HOME, $*TMPDIR).map(*.Str); my @in;
    { temp $*CWD = "/$n".IO; temp $*HOME = "/$n/h".IO; temp $*TMPDIR = "/$n/t".IO; @in = ($*CWD, $*HOME, $*TMPDIR).map(*.Str) }
    ('within' => alike(@in.List, ("/$n", "/$n/h", "/$n/t")), 'after' => alike(($*CWD, $*HOME, $*TMPDIR).map(*.Str).List, @before.List)) };
law 'a relative path goes by the $*CWD it was made under', @names, -> $n { my $d = $dir.add($n); $d.mkdir; my $p; { my $*CWD = $d; 'f'.IO.spurt("in $n"); $p = 'f'.IO }
    ('there' => same-str($d.add('f').slurp, "in $n"), 'kept' => same-str($p.absolute, $d.add('f').absolute) && same-str($p.slurp, "in $n")) };
law 'indir runs a block with $*CWD there, gives its value, and comes back', @names, -> $n { my $d = $dir.add("i$n"); $d.mkdir; my $before = $*CWD.Str; my $got = indir($d, { $*CWD.Str ~ '|' ~ 7 });
    ('value' => same-str($got, "{$d.Str}|7"), 'back' => same-str($*CWD.Str, $before)) };
law 'indir to nowhere fails, and the block is not run', @names.head(6), -> $n { my $ran = False; throws-a({ indir($dir.add("no$n"), { $ran = True }) }) && !$ran };
law 'every IO::Spec has a tmpdir that is a path', (IO::Spec::Unix, IO::Spec::Win32, IO::Spec::Cygwin, IO::Spec::QNX), -> $s { $s.tmpdir ~~ IO::Path };
sub told($code, %env) { my $p = run($*EXECUTABLE, '-e', $code, :out, :err, :env(%env)); my $o = $p.out.slurp(:close); $p.err.slurp(:close); $o }
law 'a program takes $*HOME from HOME, and has none without it', (True, False), -> $set { my $h = $dir.add('home'); $h.mkdir; my %env = %*ENV; %env<HOME>:delete; %env<HOME> = $h.Str if $set;
    same-str(told('print $*HOME // "none"', %env), $set ?? $h.Str !! 'none') };
law 'a program takes $*TMPDIR from TMPDIR', @names.head(2), -> $n { my $t = $dir.add("tmp$n"); $t.mkdir; my %env = %*ENV; %env<TMPDIR> = $t.Str; same-str(told('print $*TMPDIR', %env), $t.Str) };

done-laws;
