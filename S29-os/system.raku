# Laws behind roast/S29-os/system.t
# Not covered: the exit with a segmentation fault, and that a hundred runs in a loop do not crash
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $raku = $*EXECUTABLE.Str;
my $none = 'a-program-that-does-not-exist-here';
my $dir = $*TMPDIR.add("laws-run-$*PID"); $dir.mkdir; $dir = $dir.resolve;

law 'a Proc has the exit code, is true when that is 0, and is the code as a number', (0, 1, 42, 255), -> $n { my $p = run $raku, '-e', "exit $n";
    ('class' => $p ~~ Proc, 'exitcode' => equal($p.exitcode, $n), 'Bool' => same(?$p, $n == 0), 'Numeric' => equal(+$p, $n), 'signal' => equal($p.signal, 0), 'pid' => $p.pid ~~ Int:D) };
law 'shell does the same',                         (0, 3, 255), -> $n { my $p = shell "exit $n"; $p ~~ Proc && equal($p.exitcode, $n) && same(?$p, $n == 0) };
law 'a Proc knows its command',                    (('-e', ''), ('-e', 'exit 0', 'a b')), -> *@a { alike(run($raku, |@a).command.List, ($raku, |@a).List) };
law 'a program killed by a signal has its number, and is false', (9, 15), -> $s { my $p = run 'sh', '-c', "kill -$s \$\$"; equal($p.signal, $s) && !$p };

# Input and output: cat gives back what it gets.
my @all = strings(:n(5)); my @texts = (^10).map({ one-of(@all) }).List;
law 'what goes to :in comes back from :out through cat', @texts, -> $s { my $p = run 'cat', :in, :out; $p.in.print($s); $p.in.close; same-str($p.out.slurp(:close), $s) };
law 'with :bin as bytes',                          (^6).map({ (^rnd(400)).map({ rnd(256) }).List.item }).List, -> $l { my $p = run 'cat', :in, :out, :bin; $p.in.write(Blob.new($l.List)); $p.in.close; alike($p.out.slurp(:close).list.List, $l.List) };
law 'a Proc\'s output can be the input of the next', @texts.head(5), -> $s { my $a = run 'printf', '%s', $s, :out; my $b = run 'cat', :in($a.out), :out; same-str($b.out.slurp(:close), $s) };
law 'lines of :out are the lines written',         (0, 1, 5, 2000), -> $n { my $p = run $raku, '-e', "say \$_ for ^$n", :out; alike($p.out.lines.List, (^$n).map(*.Str).List) };
law ':out and :err keep the two streams apart, :merge has all lines of both, each stream in its order', (1, 3), -> $k { my $t = 'for ^' ~ $k ~ ' { say "o$_"; $*OUT.flush; note "e$_"; $*ERR.flush }'; my $p = run $raku, '-e', $t, :out, :err; my $m = run $raku, '-e', $t, :merge;
    ('out' => same-str($p.out.slurp(:close), (^$k).map({ "o$_\n" }).join), 'err' => same-str($p.err.slurp(:close), (^$k).map({ "e$_\n" }).join), 'merge' => do { my @l = $m.out.slurp(:close).lines; alike((@l.grep(*.starts-with('o')).List, @l.grep(*.starts-with('e')).List, +@l), ((^$k).map({ "o$_" }).List, (^$k).map({ "e$_" }).List, 2 * $k)) }) };
law 'closing any of the pipes gives the Proc',     (0, 42), -> $n { my $p = run $raku, '-e', "exit $n", :in, :out, :err; $p.in.close === $p && $p.out.close === $p && $p.err.close === $p && equal($p.exitcode, $n) };
law 'qqx gives the output and not the errors',      <woot moot>, -> $w { same-str(qqx{echo $w; echo no 2>/dev/null >&2}, "$w\n") };
law 'the encoding of the pipes is utf8 unless :enc says another', [1], -> $ { my $p = run 'printf', 'é', :out; my $q = run 'printf', '\\351', :out, :enc<latin-1>;
    ('name' => same-str($p.out.encoding, 'utf8'), 'utf8' => same-str($p.out.slurp(:close), 'é'), 'latin-1' => same-str($q.out.slurp(:close), 'é')) };

# Where and with what it runs.
law ':cwd is the directory it runs in, $*CWD otherwise', ('a', 'b c', 'é'), -> $d { my $there = $dir.add($d); $there.mkdir; my $p = run 'pwd', '-P', :out, :cwd($there); my $q = indir $there, { run 'pwd', '-P', :out }; my $s = shell 'pwd -P', :out, :cwd($there);
    my @got = ($p, $q, $s).map({ .out.slurp(:close).chomp }); $there.rmdir; ('run :cwd' => same-str(@got[0], $there.Str), '$*CWD' => same-str(@got[1], $there.Str), 'shell :cwd' => same-str(@got[2], $there.Str)) };
law ':env is its environment, %*ENV otherwise',    ('meows', "two\nlines", 'é日', ''), -> $v { my $c = 'printf "%s" "$LAWS_RUN_TEST"'; my %env = %*ENV, LAWS_RUN_TEST => $v; my $p = run 'sh', '-c', $c, :out, :%env; my $given = $p.out.slurp(:close);
    my $s = shell $c, :out, :%env; my $shell = $s.out.slurp(:close); my $own = do { temp %*ENV<LAWS_RUN_TEST> = $v; run('sh', '-c', $c, :out).out.slurp(:close) };
    ('run :env' => same-str($given, $v), 'shell :env' => same-str($shell, $v), '%*ENV' => same-str($own, $v), 'not here' => !%*ENV<LAWS_RUN_TEST>) };

# Failure.
law 'a program that does not exist gives a false Proc, not an exception', ((), ('a', 'b')), -> *@a { my $p = run $none, |@a, :err; my $s = shell "$none 2>/dev/null"; $p ~~ Proc && !$p && $p.exitcode != 0 && $s ~~ Proc && !$s && $s.exitcode != 0 };
law 'its output is empty',                         <out err merge>, -> $w { my $p = run $none, |($w => True); same-str(($w eq 'err' ?? $p.err !! $p.out).slurp(:close), '') };
law 'a failed Proc that nobody looks at throws X::Proc::Unsuccessful with its exit code', (1, 42), -> $n { my $e = exception-of({ run($raku, '-e', "exit $n"); 1 }); my $f = exception-of({ shell("exit $n"); 1 }); my $g = exception-of({ sink run($raku, '-e', "exit $n", :out).out.close; 1 });
    ('run' => $e ~~ X::Proc::Unsuccessful && $e.message.contains($n), 'shell' => $f ~~ X::Proc::Unsuccessful && $f.message.contains($n), 'out.close' => $g ~~ X::Proc::Unsuccessful) };
law 'a successful one does not',                   [1], -> $ { exception-of({ run($raku, '-e', ''); shell('exit 0'); 1 }) === Nil };

$dir.rmdir;
done-laws;
