# Laws behind roast/S24-testing/3-output.t, 6-done_testing.t, 7-bail_out.t, 8-die_on_fail.t, 9-is_deeply.t,
# 11-plan-skip-all-subtests.t, 12-subtest-todo.t, 13-cmp-ok.t and 15-done-testing.t: small test programs, each a
# process of its own, with what they write to both streams and how they end.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $dir = $*TMPDIR.add("laws-programs-$*PID"); $dir.mkdir;
sub ran($text) {
    my $f = $dir.add('program.raku'); $f.spurt($text); my %env = %*ENV; %env<RAKU_TEST_DIE_ON_FAIL>:delete;
    my $p = run $*EXECUTABLE, $f.Str, :out, :err, :%env; my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); $f.unlink;
    ($out, $err, $p.exitcode)
}
# The lines that a stream has, whatever their indentation and their blanks, without what is said of a failed test.
sub lines-of($t) { $t.lines.map(*.trim.subst(/\s+/, ' ', :g)).grep({ .chars && $_ !~~ /^ '# ' [Failed | at] >> / }).List }

# [program, its lines on standard output, its exit status]
my @exact =
    ('use Test; plan 1; ok True, "Passes"; ok True, "Passes extra test"; say done-testing;', ('1..1', 'ok 1 - Passes', 'ok 2 - Passes extra test', 'False'), 255),
    ('use Test; plan 2; ok True, "Passes"; ok True, "Passes"; say done-testing;', ('1..2', 'ok 1 - Passes', 'ok 2 - Passes', 'True'), 0),
    ('use Test; plan 2; ok True, "Passes"; ok False, "Fails"; say done-testing;', ('1..2', 'ok 1 - Passes', 'not ok 2 - Fails', 'False'), 1),
    ('use Test; pass; ok 1; todo "later"; ok 0; done-testing;', ('ok 1 -', 'ok 2 -', 'not ok 3 - # TODO later', '1..3'), 0),
    ('use Test; plan 1; todo "testing output for passing todo test"; ok 1, "test passes";', ('1..1', 'ok 1 - test passes # TODO testing output for passing todo test'), 0),
    ('use Test; plan 2; ok 1, "foo\nbar"; subtest "meow" => { ok 1, "mass\nbass\nmiss\nbiss" }', ('1..2', 'ok 1 - foo', '# bar', '# Subtest: meow', 'ok 1 - mass', '# bass', '# miss', '# biss', '1..1', 'ok 2 - meow'), 0),
    ('use Test; plan 2; skip "meow # moo", 1; skip 1;', ('1..2', 'ok 1 - # SKIP meow \\# moo', 'ok 2 - # SKIP 1'), 0),
    ('use Test; ok 1, "test runs"; bail-out; done-testing', ('ok 1 - test runs', 'Bail out!'), 255),
    ('use Test; plan 2; ok 1, "test runs"; bail-out; ok 1, "no test";', ('1..2', 'ok 1 - test runs', 'Bail out!'), 255),
    ('use Test; ok 1, "test runs"; bail-out "some reason";', ('ok 1 - test runs', 'Bail out! some reason'), 255),
    ('use Test; bail-out', ('Bail out!',), 255);
law 'the whole output, and the exit status, and nothing on the error output unless a test failed or the plan is wrong', @exact, -> $text, @out, $status { my ($o, $e, $s) = |ran($text);
    ('output' => alike(lines-of($o), @out.List), 'status' => equal($s, $status), 'errors' => ?$e.chars === ($text.contains('say done-testing') && $status != 0)) };
law 'the lines of a subtest are indented, all alike', [1], -> $ { my $o = ran('use Test; plan 1; subtest "meow" => { ok 1, "mass\nbass"; ok 1 }')[0]; my @in = $o.lines.grep({ / ^ \s* ['ok 1 - mass' | '# bass' | '1..2' | 'ok 2 - ' $] / }); ('four lines' => equal(+@in, 4), 'one indent' => @in.map({ ~($_ ~~ /^ \s*/) }).unique == 1, 'an indent' => so(@in[0] ~~ /^ \s/), 'outside' => so($o.lines[*-1] eq 'ok 1 - meow')) };

# How often "not ok", "Failed" and "TODO" stand in each of the two streams, for todos around and inside subtests.
my @todo = ("plan 1; todo 1; subtest 'foos' => \{ ok 0; }", (2, 2, 2), (0, 0, 0), 0), ("plan 1; todo 1; subtest 'foos' => \{ ok 1; }", (0, 0, 1), (0, 0, 0), 0), ("plan 1; todo 1; subtest 'foos' => \{ todo 1; ok 0; }", (2, 2, 2), (0, 0, 0), 0),
    ("plan 1; subtest 'foos' => \{ todo 1; ok 0; }", (1, 1, 1), (0, 0, 0), 0), ("plan 1; subtest 'foos' => \{ todo 1; ok 0; ok 0 }", (3, 1, 1), (0, 2, 0), 1), ("plan 1; todo 1; subtest 'foos' => \{ todo 1; ok 0; ok 0 }", (3, 3, 3), (0, 0, 0), 0),
    ("plan 1; todo 1; subtest 'foos' => \{ todo 1; ok 0; subtest 'bars' => \{ plan 2; ok 0; subtest 'meows' => \{ ok 0; } } }", (6, 6, 6), (0, 0, 0), 0),
    ("plan 1; todo 1; subtest 'foos' => \{ todo 1; ok 0; subtest 'bars' => \{ plan 2; todo 'bars', 2; ok 0; subtest 'meows' => \{ ok 0; todo 1; ok 1; } } }", (6, 6, 7), (0, 0, 0), 0);
law 'a todo moves what is said of failures to standard output, and marks everything in its subtest', @todo, -> $text, $out, $err, $status { my ($o, $e, $s) = |ran("use Test; $text"); my &counts = -> $t { ('not ok', 'Failed', 'TODO').map({ $t.comb($_).elems }).List };
    ('output' => alike(counts($o), $out), 'errors' => alike(counts($e), $err), 'status' => equal($s, $status)) };

# [program, what is in its output, what is in its errors, in this order, what is in neither, its status]
my $on = 'BEGIN %*ENV<RAKU_TEST_DIE_ON_FAIL> = 1; use Test;'; my $off = $on.subst('= 1', '= 0');
my @parts = ("$off plan 3; ok 1; ok 0; ok 1;", ('1..3', 'ok 1', 'not ok 2', 'ok 3'), ('ailed', 'line 1', 'ailed 1 test of 3'), 'Stopping', 1),
    ("$on plan 3; ok 1; ok 0; ok 1;", ('1..3', 'ok 1', 'not ok 2'), ('ailed', 'line 1', 'RAKU_TEST_DIE_ON_FAIL', 'lanned 3 tests, but ran 2', 'ailed 1 test of 2'), 'ok 3', 255),
    ("$on plan 2; todo 'foo'; ok 0; ok 1, 'test-ok'", ('not ok 1', 'test-ok'), (), 'Stopping', 0),
    ("$on plan 1; is 'x', 'test-ok'", ('not ok 1',), ('test-ok',), 'ok 2', 255),
    ("$on plan 1; todo 'foo'; subtest 'bar', \{ plan 2; ok 0; subtest 'ber', \{ ok 0 } };", ('not ok 1 - bar',), (), 'Stopping', 0),
    ("$on plan 2; subtest 'bar', \{ ok 0 }; ok 1", ('not ok 1',), ('ailed', 'RAKU_TEST_DIE_ON_FAIL'), 'ok 2', 255),
    ('use Test; plan skip-all => "why"; plan 1; flunk "never";', ('1..0', 'why'), (), 'never', 0), ('use Test; plan 1; subtest "one" => sub { plan skip-all => "why"; plan 1; flunk "never" }', ('1..0', 'ok 1 - one'), (), 'never', 0),
    ('use Test; plan 1; subtest "one" => { plan 2; subtest "two" => sub { plan skip-all => "why"; plan 1; flunk "never" }; ok 1, "outside" }', ('1..0', 'ok 1 - two', 'ok 2 - outside', 'ok 1 - one'), (), 'never', 0),
    ('use Test; plan 1; subtest "foo" => { plan skip-all => "fail" }', (), ('Sub',), 'ok 2', *.so),
    ('use Test; plan 1; subtest "x" => sub { plan 1; subtest "foo" => { plan skip-all => "fail" } }', (), ('Sub',), 'ok 2', *.so),
    ("use Test; cmp-ok 'foo', '~~', class \{ method raku \{ 'meowbar' }; method gist \{ 'meowbar' }; method Str \{ die 'test failed' } }.new", ('not ok 1',), ('meowbar',), 'test failed', *.so),
    ('use Test; my Str $str; is-deeply {b=>2}, {a=>$str, b=>2}, "should not work"', ('not ok 1 - should not work',), ("Failed test 'should not work'",), 'ok 2', *.so),
    ('use Test; my Str $str; is-deeply {a=>$str, b=>2}, {a=>$str, b=>2}, "should work"', ('ok 1 - should work',), (), 'not ok', 0),
    ('use Test; eval-lives-ok q[foo<bar], "expected eval fail"', ('not ok 1 - expected eval fail',), ('Error:',), 'ok 2', *.so),
    |(('(1, 2).Seq', '(1, 3).Seq'), ('(1, 2).Seq', '[1, 3]'), ('[1, 2]', '(1, 3).Seq')).map(-> ($a, $b) { ("use Test; is-deeply $a, $b", ('not ok 1',), ('1', '3'), 'Seq.new()', 1) }),
    ('use Test; is-deeply 2, none(1, 2, 3)', ('not ok 1',), ('none',), 'ok 2', 1), |('Seq, 42', '42, Seq').map({ ("use Test; is-deeply $_", ('not ok 1',), ('42',), 'ok 2', 1) });
# Each text in turn, after the one before it.
sub in-turn($t, @texts) { my $at = 0; for @texts { with $t.index($_, $at) -> $i { $at = $i + .chars } else { return Mismatch.new(got => $t, want => $_, how => 'not there, or not in this order') } }; True }
law 'what failing programs say, and how they end', @parts, -> $text, @out, @err, $never, $status { my ($o, $e, $s) = |ran($text);
    ('output' => in-turn($o, @out), 'errors' => (@err ?? in-turn($e, @err) !! same-str($e, '')), 'not said' => !$o.contains($never) && !$e.contains($never), 'status' => so($s ~~ $status)) };

$dir.rmdir;

$dir.mkdir;
law 'ok with :todo is a test that is to be done: it may fail, and the run is good', ('', 'later'), -> $why { my $arg = $why ?? ":todo('$why')" !! ':todo(1)'; my ($o, $e, $s) = |ran("use Test; pass; ok 1; ok 0, $arg; done-testing;");
    ('output' => alike(lines-of($o).map(*.trim).List, ('ok 1 -', 'ok 2 -', "not ok 3 - # TODO $why".trim, '1..3')), 'exit' => equal($s, 0)) };
$dir.rmdir;
law 'force_todo names the tests that may fail: they are marked TODO, and the run is good', ((1, 3), (2,), (1, 2, 4), ()), -> *@todo { my $n = 5; my $p = run $*EXECUTABLE, '-e', "use Test; plan $n; force_todo({ @todo.join(', ') }); " ~ (1 .. $n).map({ $_ (elem) @todo ?? "flunk('t$_');" !! "pass('t$_');" }).join(' '), :out, :err; $p.err.slurp(:close); my @l = $p.out.slurp(:close).lines;
    ('marked' => alike(@l.grep(/^ 'not ok ' .* '# TODO'/).map({ +.comb(/\d+/)[0] }).List, @todo.List), 'the others' => alike(@l.grep(/^ 'ok '/).map({ +.comb(/\d+/)[0] }).List, (1 .. $n).grep({ $_ !(elem) @todo }).List), 'exit' => $p.exitcode == 0) };

done-laws;
