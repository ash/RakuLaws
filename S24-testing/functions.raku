# Laws behind roast/S24-testing/0-compile.t, 1-basic.t, 9-is_deeply.t, 10-is-approx.t, 13-cmp-ok.t, 14-like-unlike.t,
# fails-like.t and line-numbers.t
# Not covered: 2-force_todo.t (force_todo is not implemented anywhere)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# A case is a call of a function of Test, written as text, and whether it should pass. All the cases
# are run as one program; for each it gives the line "ok" or "not ok" and what the function returned.
my @cases;
sub case($group, $call, $passes) { @cases.push: ($group, $call, ?$passes, +@cases).List }

# Values as text, so that the program and this file have the same ones.
my @v = '1', '1.0', '1e0', "'1'", "'a'", "'b'", "''", '[1, 2]', '(1, 2)', "[1, '2']", '{a => 1}', '{a => 2}', '{b => 1}', 'Int', 'Str', 'Any', 'True', 'False', '0', '(1, (2, 3))', '(1, (2, 4))', 'set(1)', '1..3', '<5>', "'ab 1'", '-0.5';
my %v = @v.map({ $_ => EVAL "($_)" });
sub v { one-of(@v) }
sub is-same($a, $b) { $b.defined ?? $a.defined && $a eq $b !! !$a.defined && $a.WHAT === $b.WHAT }
for ^35 { my $a = v; my $b = rnd(2) ?? $a !! v; my $same = is-same(%v{$a}, %v{$b}); case 'is', "is $a, $b", $same; case 'isnt', "isnt $a, $b", !$same; case 'is-deeply', "is-deeply $a, $b", %v{$a} eqv %v{$b} }
for <Int Str Any> X <Int Str Any> -> ($a, $b) { case 'is', "is $a, $b", $a eq $b; case 'isnt', "isnt $a, $b", $a ne $b }     # two type objects are the same only if they are one type
for @v -> $a { case 'ok', "ok $a", %v{$a}.Bool; case 'nok', "nok $a", !%v{$a}.Bool }
my %op = '==' => &infix:<==>, '<' => &infix:«<», '>=' => &infix:«>=», 'eq' => &infix:<eq>, 'lt' => &infix:<lt>, '===' => &infix:<===>, '!=' => &infix:<!=>, 'ne' => &infix:<ne>;
my @scalar = '1', '1.0', '2', '-3', "'1'", "'10'", '1e0';
for ^35 { my $a = one-of(@scalar); my $b = one-of(@scalar); my $op = one-of(%op.keys.sort.List); my $want = %op{$op}(EVAL($a), EVAL($b));
    case 'cmp-ok', "cmp-ok $a, '$op', $b", $want; case 'cmp-ok', "cmp-ok $a, sub (\$x, \$y) \{ \$x $op \$y }, $b", $want }
my @regex = '/a/', '/\d/', '/^$/', '/^ \d+ $/', '/b|1/', '/<[xyz]>/';
my @text = "'a'", "'b'", "''", "'ab 1'", '42', "'x'", '1.5';
for @regex X @text -> ($r, $t) { my $m = ?(EVAL("$t.Str") ~~ EVAL($r)); case 'like', "like $t, $r", $m; case 'unlike', "unlike $t, $r", !$m }
my @types = <Int Cool Str Array List Mu Any Rat Hash>;
for ^30 { my $a = v; my $t = one-of(@types); my $want = %v{$a}.isa(EVAL $t); case 'isa-ok', "isa-ok $a, $t", $want; case 'isa-ok', "isa-ok $a, '$t'", $want }
for ^25 { my $a = v; my $t = one-of(<Real Positional Associative Stringy Numeric Iterable>); case 'does-ok', "does-ok $a, $t", %v{$a}.does(EVAL $t) }
for ^25 { my $a = v; my $m = one-of(<abs push elems keys nosuch uc>); case 'can-ok', "can-ok $a, '$m'", %v{$a}.^can($m) }
case 'pass', 'pass', True; case 'flunk', 'flunk', False; case 'pass', 'use-ok "Test"', True; case 'flunk', 'use-ok "No::Such::Module"', False;

# Code that lives or dies: (text, type of the exception or Nil, whether it fails instead of throwing)
my @code = ('1', Nil), ('()', Nil), ('my $x = 5; $x++', Nil), ('die "boom 5"', 'X::AdHoc'), ('die X::AdHoc.new(payload => "boom 6")', 'X::AdHoc'), ('Int.nosuch', 'X::Method::NotFound'), ('my Int $x = "a"', 'X::TypeCheck::Assignment'), ('try die 5; 1', Nil);
for @code -> ($text, $type) { case 'lives-ok', "lives-ok \{ $text }", !$type.defined; case 'dies-ok', "dies-ok \{ $text }", $type.defined;
    case 'eval-lives-ok', "eval-lives-ok q[$text]", !$type.defined; case 'eval-dies-ok', "eval-dies-ok q[$text]", $type.defined }
for '1 +', 'nosuchsub()', '$undeclared', '1 1)' -> $text { case 'eval-lives-ok', "eval-lives-ok q[$text]", False; case 'eval-dies-ok', "eval-dies-ok q[$text]", True }
for @code X ('Exception', 'X::AdHoc', 'X::Method::NotFound', 'X::TypeCheck') -> (($text, $type), $want) { my $ok = $type.defined && ::($type) ~~ ::($want);
    case 'throws-like', "throws-like \{ $text }, $want", $ok; case 'throws-like', "throws-like q[$text], $want", $ok }
for 'boom 5' => True, 'boom 6' => False -> (:$key, :$value) { case 'throws-like', "throws-like \{ die 'boom 5' }, X::AdHoc, message => /'$key'/", $value; case 'throws-like', "throws-like \{ die 'boom 5' }, X::AdHoc, message => '$key'", $value }
for ('sub { fail "no 5" }()', True), ('sub { fail X::AdHoc.new(payload => "x") }()', True), ('sub { die "thrown" }()', False), ('42', False), ('Nil', False) -> ($text, $ok) { case 'fails-like', "fails-like \{ $text }, X::AdHoc", $ok }
case 'fails-like', 'fails-like { sub { fail "no 5" }() }, X::Method::NotFound', False;

# is-approx, by its three rules.
my @num = 0, 1, -1, 5, 10, 0.5, 100, 1e-7, 1e3;
for ^30 { my $a = one-of(@num); my $b = one-of([$a, $a * (1 + 1/10000000), $a + 1/4, $a * 1.5, one-of(@num)]); my $d = ($a - $b).abs; my $big = max $a.abs, $b.abs;
    case 'is-approx', "is-approx {$a.raku}, {$b.raku}", $d <= ($b.abs < 1e-6 ?? 1e-5 !! $b.abs * 1e-6);
    my $t = one-of([0.25, 0.5, 1, 5]); case 'is-approx', "is-approx {$a.raku}, {$b.raku}, {$t.raku}", $d <= $t; case 'is-approx', "is-approx {$a.raku}, {$b.raku}, :abs-tol({$t.raku})", $d <= $t;
    my $r = one-of([0.1, 0.5, 0.9]); my $rel = $big == 0 || $d / $big <= $r; case 'is-approx', "is-approx {$a.raku}, {$b.raku}, :rel-tol({$r.raku})", $rel;
    case 'is-approx', "is-approx {$a.raku}, {$b.raku}, :rel-tol({$r.raku}), :abs-tol({$t.raku})", $rel && $d <= $t }

my $dir = $*TMPDIR.add("laws-test-$*PID"); $dir.mkdir;
sub program(Str $text) {
    my $f = $dir.add('program.raku'); $f.spurt($text);
    my $p = run $*EXECUTABLE, $f.Str, :out, :err; my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); $f.unlink;
    ($out, $err, $p.exitcode, $f.Str)
}
# The output and the errors go to files' worth of text: errors are thrown away here by the program itself.
# (No try around a call: it would make a fail inside throw.)
my $text = "use Test;\nsub returned(&c) \{ CATCH \{ default \{ return 'died' } }; ?c() }\n" ~ @cases.map({ "say qq[\\x[1]{.[3]}\\t] ~ returned(\{ {.[1]} });\n" }).join;
my ($output, $errors, $exit) = |program($text.subst('use Test;', 'BEGIN $*ERR = class { method print(*@) { True }; method say(*@) { True }; method flush { True } }.new; use Test;') );
my (%line, %returned);
{ my $last = ''; for $output.lines { if .starts-with("\x[1]") { my ($i, $r) = .substr(1).split("\t"); %line{$i} = $last; %returned{$i} = $r; $last = '' } elsif $_ ~~ /^ ['not ']? 'ok ' \d+ / { $last = $_ } } }

for @cases.map(*[0]).unique -> $group {
    law "$group reports ok exactly when it should, and returns that", @cases.grep(*[0] eq $group).List, -> $g, $call, $passes, $i { my $l = %line{$i} // 'nothing';
        ('line' => same-str($l.words.head($passes ?? 1 !! 2).join(' '), $passes ?? 'ok' !! 'not ok'), 'number' => equal(+($l.comb(/\d+/)[0] // -1), $i + 1), 'returns' => same-str(%returned{$i} // 'nothing', ~$passes)) };
}
law 'the exit code of a program is its number of failed tests, 254 at most', [1], -> $ { equal($exit, min 254, @cases.grep(!*[2]).elems) };

# Where a failure is reported.
my @failing = 'ok 0', 'nok 1', 'is 1, 2', 'isnt 1, 1', 'is-deeply [1], [2]', "cmp-ok 1, '>', 2", 'isa-ok 1, Str', 'is-approx 1, 2', 'lives-ok { die 5 }', 'dies-ok { 1 }', "eval-lives-ok '1 +'", "eval-dies-ok '1'", 'throws-like { 1 }, X::AdHoc', 'like "a", /b/', 'unlike "a", /a/', 'flunk "f"', 'does-ok 1, Positional', 'can-ok 1, "nosuch"';
my @placed = do { my $n = 1; @failing.map({ $n += 1 + rnd(4); ($_, +$n).List }) }.List;
my $placed-text = do { my @l = 'use Test;'; for @placed -> ($call, $n) { @l.push('') while @l < $n - 1; @l.push("$call;") }; @l.join("\n") ~ "\n" };
my ($, $said, $, $name) = |program($placed-text);
my @reported = $said.comb(/ 'at ' \S+ ' line ' \d+ /);
law 'a failing test is reported with the file and the line of its call', @placed, -> $call, $n { ('reported' => ?$said.contains("at $name line $n\n")) };
law 'in the order of the calls',                   [1], -> $ { alike(@reported.map({ +.words[*-1] }).unique.List, @placed.map(*[1]).List) };

$dir.rmdir;
done-laws;
