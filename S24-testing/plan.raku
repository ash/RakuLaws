# Laws behind roast/S24-testing/3-output.t, 6-done_testing.t, 7-bail_out.t, 8-die_on_fail.t,
# 11-plan-skip-all.t, 11-plan-skip-all-subtests.t, 12-subtest-todo.t and 15-done-testing.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $dir = $*TMPDIR.add("laws-plan-$*PID"); $dir.mkdir;
sub program(Str $text, *%env) {
    my $f = $dir.add('program.raku'); $f.spurt("use Test;\n$text");
    my %all = %*ENV, %env; %all<RAKU_TEST_DIE_ON_FAIL>:delete unless %env;
    my $p = run $*EXECUTABLE, $f.Str, :out, :err, :env(%all); my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); $f.unlink;
    ($out, $p.exitcode, $err)
}
# The lines of TAP that count: results and plans, without their indentation.
sub tap($out) { $out.lines.map(*.trim).grep({ $_ ~~ /^ ['not ']? 'ok ' \d+ | ^ \d+ '..' \d+ / }).map(*.subst(/ \s+ /, ' ', :g)).List }

# A test program is a list of steps: ('ok'), ('nok'), ('todo', results), ('skip', n), ('subtest', steps, plan),
# where plan is 'right', 'none' or 'wrong'.
sub step($depth) {
    given rnd(9) {
        when * < 4 { ('ok',) }
        when 4     { ('nok',) }
        when 5     { ('todo', (^(1 + rnd(3))).map({ rnd(2) }).eager.List) }
        when 6     { ('skip', 1 + rnd(3)) }
        default    { $depth ?? ('subtest', steps($depth - 1), one-of(['right', 'none', 'right', 'wrong'])) !! ('ok',) }
    }
}
sub steps($depth) { (^(1 + rnd(5))).map({ step($depth).item }).List }
sub count($steps) { [+] 0, |$steps.map({ .[0] eq 'todo' ?? .[1].elems !! .[0] eq 'skip' ?? .[1] !! 1 }) }
sub planned($steps, $plan) { count($steps) + ($plan eq 'wrong' ?? 1 !! 0) }

sub written($steps) {
    $steps.map({ my $s = $_; given $s[0] {
        when 'ok'   { "ok 1, 'fine';\n" }
        when 'nok'  { "ok 0, 'bad';\n" }
        when 'todo' { "todo 'later', {$s[1].elems};\n" ~ $s[1].map({ "ok $_, 'maybe';\n" }).join }
        when 'skip' { "skip 'not now', {$s[1]};\n" }
        default     { "subtest 'inner' => \{\n" ~ ($s[2] eq 'none' ?? '' !! "plan {planned($s[1], $s[2])};\n") ~ written($s[1]) ~ "}\n" }
    } }).join
}
# What a program of these steps reports: its lines, and how many of its own tests failed.
sub model($steps, $plan) {
    my (@lines, $failed, $n); $failed = $n = 0;
    @lines.push("1..{planned($steps, $plan)}") if $plan ne 'none';
    for $steps.list -> $s { given $s[0] {
        when 'ok'   { @lines.push("ok {++$n} - fine") }
        when 'nok'  { @lines.push("not ok {++$n} - bad"); $failed++ }
        when 'todo' { @lines.push("{$_ ?? '' !! 'not '}ok {++$n} - maybe # TODO later") for $s[1].list }
        when 'skip' { @lines.push("ok {++$n} - # SKIP not now") for ^$s[1] }
        default     { my ($inner, $bad) = model($s[1], $s[2]); my $ok = !$bad && $s[2] ne 'wrong'; @lines.append: @$inner; @lines.push("{$ok ?? '' !! 'not '}ok {++$n} - inner"); $failed++ unless $ok }
    } }
    @lines.push("1..$n") if $plan eq 'none';
    (@lines.List, $failed)
}
my @programs = (^12).map({ (steps(2), <right none wrong>[$_ mod 3]).List }).List;
my %ran = @programs.kv.map(-> $i, $p { $i => program(($p[1] eq 'none' ?? '' !! "plan {planned($p[0], $p[1])};\n") ~ written($p[0]) ~ "print '# returned ', done-testing;\n") });
my @runs = @programs.kv.map(-> $i, $p { ($p[0], $p[1], %ran{$i}).List }).List;

law 'the results, subtests with theirs, are what the calls say', @runs, -> $steps, $plan, $r { alike(tap($r[0]), model($steps, $plan)[0]) };
law 'the exit code is the number of failed tests, or 255 when none failed but the plan is wrong', @runs, -> $steps, $plan, $r { equal($r[1], model($steps, $plan)[1] || ($plan eq 'wrong' ?? 255 !! 0)) };
law 'done-testing returns whether all is well',    @runs, -> $steps, $plan, $r { same-str($r[0].lines[*-1] // '', '# returned ' ~ ($plan ne 'wrong' && !model($steps, $plan)[1])) };
law 'a todo before a subtest makes its failure not count', @programs.head(3), -> $steps, $plan { my ($out, $exit) = |program("plan 1;\ntodo 'later';\nsubtest 'inner' => \{\n{written($steps)}ok 0, 'bad'\n}\n");
    ('exit' => equal($exit, 0), 'line' => tap($out)[*-1] eq 'not ok 1 - inner # TODO later') };

# Ending early.
law 'bail-out ends the program with 255 and no more tests', ((0, ''), (2, 'a reason'), (4, '')), -> $n, $why { my ($out, $exit) = |program("ok 1, 'fine' for ^$n;\nbail-out{$why ?? " '$why'" !! ''};\nok 1, 'never';\n");
    ('exit' => equal($exit, 255), 'tests' => equal(tap($out).elems, $n), 'says so' => same-str($out.lines[*-1], $why ?? "Bail out! $why" !! 'Bail out!')) };
law 'with RAKU_TEST_DIE_ON_FAIL the first failure that counts is the last test', ((1, 1, 0, 1), (0, 1, 1), (1, 1, 1)), -> *@l { my ($out, $exit) = |program("plan {+@l};\ntodo 'x'; ok 0, 't';\n".subst("plan {+@l}", "plan {@l + 1}") ~ @l.map({ "ok $_, 'r';\n" }).join, :RAKU_TEST_DIE_ON_FAIL(1));
    my $k = @l.first(!*, :k); ('tests' => equal(tap($out).grep(*.contains('ok ')).elems, 1 + ($k.defined ?? $k + 1 !! +@l)), 'exit' => equal($exit, $k.defined ?? 255 !! 0)) };
law 'skip-rest reports a skip for each test still planned', ((5, 2), (3, 3), (4, 0)), -> $plan, $n { my ($out, $exit) = |program("plan $plan;\nok 1, 'fine' for ^$n;\nskip-rest 'rest';\n"); alike(tap($out), ("1..$plan", |(1 .. $n).map({ "ok $_ - fine" }), |($n ^.. $plan).map({ "ok $_ - # SKIP rest" })).List) && equal($exit, 0) };
law 'plan skip-all ends the program, or the subtest, successfully', (0, 1), -> $inner { my $t = "plan skip-all => 'no'; plan 1; flunk 'never';"; my ($out, $exit) = |program($inner ?? "plan 2;\nsubtest 'inner' => sub \{ $t }\nok 1, 'fine';\n" !! $t);
    ('exit' => equal($exit, 0), 'not run' => !$out.contains('never'), 'plan' => ?($out ~~ /^^ \s* '1..0'/), 'goes on' => !$inner || ?$out.contains('ok 2 - fine')) };

# Descriptions.
my @described = "foo\nbar", "a\nb\nc", 'x # TODO y', 'x # SKIP y', '# z', 'plain', 'é日', "1\n2";
my $described = program(@described.map({ "ok 1, {.raku};\n" }).join ~ "skip 'meow # moo';\ndone-testing;\n")[0];
law 'a description of several lines goes on in comments', [1], -> $ { $described.lines.grep({ $_ !~~ /^ ['ok ' \d+ | '# ' | '1..'] / }).elems == 0 && same-str($described.lines.head(2).join("\n"), "ok 1 - foo\n# bar") };
law 'a # in a description cannot be taken for a directive', @described.pairs.grep(*.value.contains('#')).List, -> $p { my $l = $described.lines.first(*.starts-with("ok {$p.key + 1} ")) // ''; ?$l && $l !~~ / <!after \\> '#' \s* [TODO | SKIP] / };
law 'nor one in the reason of a skip',             [1], -> $ { my $l = $described.lines.first(*.contains('SKIP meow')) // ''; equal($l.comb(/ <!after \\> '#' /).elems, 1) };


# Todo and dying, with subtests.
law 'a todo before a subtest marks its line, whether it passes or not', ((1,), (1, 1), (0,), (1, 0)), -> *@l { my ($out, $exit, $err) = |program("plan 1;\ntodo 'later';\nsubtest 'foos' => \{\n{@l.map({ "ok $_, 'in';\n" }).join}\};\n"); my $bad = ?@l.grep(0);
    ('line' => same-str(tap($out)[*-1], "{$bad ?? 'not ' !! ''}ok 1 - foos # TODO later"), 'exit' => equal($exit, 0), 'nothing on stderr' => same-str($err, ''), 'inside' => equal(tap($out).grep(*.contains('in')).elems, +@l) && equal($out.comb('not ok').elems, $bad ?? 2 !! 0)) };
law 'with RAKU_TEST_DIE_ON_FAIL a failure in a subtest stops the run, unless the subtest is todo', (True, False), -> $todo { my ($out, $exit, $err) = |program("plan 2;\n{$todo ?? "todo 'foo';\n" !! ''}subtest 'bar', \{ plan 2; ok 0, 'bad'; subtest 'ber', \{ ok 0, 'worse' \} \};\nok 1, 'after';\n", :RAKU_TEST_DIE_ON_FAIL(1));
    ('exit' => equal($exit, $todo ?? 0 !! 255), 'goes on' => $out.contains('after') === $todo, 'message' => ?$err.contains('Stopping test suite') === !$todo && ?$err.contains('RAKU_TEST_DIE_ON_FAIL') === !$todo) };
$dir.rmdir;
done-laws;
