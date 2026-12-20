# Laws behind roast/S29-context/die.t, exit.t, exit-in-if.t and sleep.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @texts = flat 'foo', '-foo-', "Only this\n", 'die or fail without parameters', strings(:n(80));   # the first are Roast's
law 'die with a text throws an X::AdHoc with that message, left in $!', @texts, -> $s { my $after = False; try { die $s; $after = True }; my $e = $!;
    ('class' => $e.WHAT === X::AdHoc, 'message' => same-str($e.message, $s), 'string' => same-str("$e", $s), 'payload' => $e.payload === $s, 'cut off' => !$after) };
law 'die with several arguments joins them',       pairs-of(@texts, @texts, :n(50)), -> $a, $b { try die $a, 5, $b; same-str($!.message, $a ~ '5' ~ $b) };
law 'any value can be thrown, and is the payload', (5, 1.5, (1, 2), [3], Date.new(2026, 12, 19), { a => 1 }), -> $v { try die $v; $!.WHAT === X::AdHoc && $!.payload eqv $v };
class Mine is Exception { has $.n; method message { "mine $!n" } }
law 'an exception object is thrown itself',        (1 .. 20), -> $n { my $x = Mine.new(:$n); try die $x; my $e = $!; $e === $x && same-str(~$e, "mine $n") };
law 'a try that ends well leaves $! undefined and gives its value', (1 .. 20), -> $n { my $v = try { $n }; $v === $n && !$!.defined };
law 'a try that dies gives Nil',                   @texts.head(30), -> $s { my $v = try { die $s; 1 }; $v === Nil || !$v.defined };
law 'an assignment whose right side dies does not happen', @texts.head(30), -> $s { my $x = $s; try { $x = die 'no' }; same-str($x, $s) };
law 'die without arguments throws what is in $!',  @texts.grep(*.chars).head(30).List, -> $s { my $m; { try { die $s }; my $outer = $!; try { $! = $outer; die }; $m = ~$! }; same-str($m, $s) };
law 'die goes through any depth of calls',         (0 .. 30), -> $n { my sub down($k) { $k ?? down($k - 1) !! die "at $n" }; try down($n); same-str(~$!, "at $n") };
# What runs code for many values stops at the first that dies.
my @runners = ('map', -> &f, @l { eager map(&f, @l) }), ('grep', -> &f, @l { eager grep(&f, @l) }), ('sort', -> &f, @l { eager @l.sort({ f($_) }) }), ('first', -> &f, @l { @l.first({ f($_); False }) }),
    ('for', -> &f, @l { for @l { f($_) }; 1 }), ('reduce', -> &f, @l { @l.reduce(-> $a, $b { f($b) }) }), ('reduce as a sub', -> &f, @l { reduce -> $a, $b { f($b) }, @l }), ('sort as a sub', -> &f, @l { eager sort(&f, @l) }), ('gather', -> &f, @l { eager gather for @l { take f($_) } }), ('while', -> &f, @l { my $i = 0; while $i < @l { f(@l[$i++]) }; 1 });
law 'die inside map, grep, sort, for and the others comes out, after that many calls', (@runners X (1 .. 10)).map({ (.[0], .[1]) }).grep({ .[1] > 1 || !.[0][0].starts-with('reduce') }).List, -> $r, $k { my $calls = 0; my $e = exception-of({ $r[1](-> $x { $calls++; die "at $x" if $x == $k; True }, (1 .. 10).List) });
    ('thrown' => $e.defined && same-str(~$e, "at $k"), 'calls' => equal($calls, $r[0].starts-with('reduce') ?? $k - 1 !! $k)) };

# Whole programs.
sub ran($text) { my $p = run $*EXECUTABLE, '-e', $text, :out, :err; my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); ($out, $err, $p.exitcode) }
law 'a program that dies keeps its output, says why on standard error and exits with 1', ('say "hello"; die "why\n"', 'say "hello"; sub f { die "why" }; f', 'say "hello"; (1, 2).map({ die "why" }).eager'), -> $t { my ($out, $err, $exit) = |ran($t); same-str($out, "hello\n") && $err.contains('why') && equal($exit, 1) };
law 'exit n ends the program there with n modulo 256, through try, blocks and subs, and runs END', ((0, 'exit 0'), (5, 'exit 5'), (44, 'try { exit 300 }'), (255, 'if 1 { exit 255 }'), (7, 'sub f { for ^3 { exit 7 } }; f'), (0, 'exit'), (5, 'try { exit 5 }')), -> $n, $t {
    alike(ran("say 3; END say 'end'; $t; say 5").List, ("3\nend\n", '', $n)) };
law 'an exit in END sets the code',                (3,), -> $n { equal(ran("END exit $n; say 1")[2], $n) };

# sleep: never shorter than asked; how much longer is up to the machine.
my @short = 0, 0.001, 0.005, 0.01, 1e-3, 0.02;
law 'sleep returns Nil and not before the time is up', @short, -> $s { my $t = now; my \r = sleep $s; r === Nil && now - $t >= $s - 0.001 };
law 'sleep does not wait for a negative time, and returns Nil', (-1, -0.5, -1000), -> $s { sleep($s) === Nil };
law 'sleep-timer returns the Duration that is left, 0 after sleeping', (|@short, -1, -1000, '0.001'), -> $s { my $d = sleep-timer($s); $d ~~ Duration && $d == 0 };
law 'sleep-until waits for a time to come and says so', @short.grep(* > 0.004).List, -> $s { my $t = now + $s; my $r = sleep-until($t); $r === True && now >= $t - 0.001 };
law 'and does not wait for one that is past',      (1, 5, 1000), -> $s { sleep-until(now - $s) === False && sleep-until(DateTime.now.earlier(:seconds($s))) === False };

# die in other places.
my @branches = ('if', -> $c { if $c { die "yes" } else { die "no" }; 23 }), ('unless', -> $c { unless $c { die "no" }; die "yes"; 23 }), ('?? !!', -> $c { $c ?? die("yes") !! die("no"); 23 }), ('given', -> $c { given $c { when .so { die "yes" }; default { die "no" } }; 23 }),
    ('if in for', -> $c { for 1 .. 3 { if $c { die "yes" } else { die "no" } }; 23 }), ('with', -> $c { with ($c ?? 1 !! Int) { die "yes" } else { die "no" }; 23 }), ('and or', -> $c { $c and die "yes"; $c or die "no"; 23 });
law 'die in a branch comes out of it, from the branch that was taken', pairs-of(@branches, (True, False)), -> $b, $c { my $after = False; my $v = do { try { $b[1]($c); $after = True; 23 } }; my $e = $!; ('message' => same-str($e.message, $c ?? 'yes' !! 'no'), 'ends there' => $after === False, 'value' => !$v.defined) };
my @returns = ('return die', -> $s { my sub f { return die $s }; f() }), ('return (…, die)', -> $s { my sub f { return (1, die($s)) }; f() }), ('return f(die)', -> $s { my sub g($x) { 1 }; my sub f { return g(die $s) }; f() }), ('method', -> $s { my class M { method m { return die $s } }; M.m });
law 'die in what is returned is thrown, and nothing is returned', pairs-of(@returns, @texts.grep(*.chars).head(6).List), -> $r, $s { my $after = False; my $e = exception-of({ $r[1]($s); $after = True; 1 }); ('message' => $e ~~ X::AdHoc && same-str($e.message, $s), 'ends there' => $after === False) };
law 'sleep-until a DateTime to come waits for it and says so', (0.02, 0.1), -> $s { my $t = DateTime.now.later(:seconds($s)); my $r = sleep-until($t); ('True' => $r === True, 'waited' => DateTime.now.Instant >= $t.Instant - 0.005) };

law 'a program that dies after anything has that as its output and the message on standard error, and does not end well', ((('', ''), ('say "hello"; ', "hello\n"), ('use Test; pass; ', "ok 1 - \n")) X ('first line', 'Nos morituri te salutant!', 'uh-oh')).map({ (|.[0], .[1]) }).List, -> $before, $output, $message { my ($out, $err, $exit) = |ran("{$before}die {$message.raku}; say 5"); ('output' => same-str($out, $output), 'errors' => $err.contains($message), 'exit' => $exit != 0) };

# A sleep without an end: it waits until something else ends the program.
law 'sleep takes a star, Inf and any number of seconds, and goes on until another thread ends the program', ('*', 'Inf', '9999999999999999999'), -> $s { my $p = run $*EXECUTABLE, '-e', "my \$b = \{ sleep($s) \}; print \$b ~~ Block ?? 'a block ' !! 'none '; start \{ sleep 0.4; print 'the end'; exit \}; sleep($s); print 'Fail'", :out, :err; my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close);
    ('output' => same-str($out, 'a block the end'), 'errors' => same-str($err, ''), 'exit' => equal($p.exitcode, 0)) };
law 'so it does in a thread of its own', ('*', 'Inf', '9999999999999999999'), -> $s { my $p = run $*EXECUTABLE, '-e', "my \$p = start \{ sleep($s) \}; sleep 0.4; print \$p.status; exit", :out, :err; my $out = $p.out.slurp(:close); $p.err.slurp(:close); same-str($out, 'Planned') };

done-laws;
