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

# Roast's own values, with and without a description.
for |('0, 0', '5, 5 + 1e-6', '5, 5 - 1e-6', '0, 0, 1', '5, 6, 1', '5, 10, 10').map({ $_ => True }), |('5, 6', '5, 5 + 1e-6, 1e-10', '5, 5 - 1e-6, 1e-10').map({ $_ => False }),
    |('0, 0, :rel-tol<.9>', '1e1, 1e2, :rel-tol<.9>', '1e2, 1e3, :rel-tol<.9>', '1e3, 1e4, :rel-tol<.9>', '1e3, 1e6, :rel-tol<.999>').map({ $_ => True }), '1e3, 1e6, :rel-tol<.9>' => False,
    |('0, 0, :abs-tol<9>', '1e0, 1e1, :abs-tol<9>', '1e2, 1e3, :abs-tol<900>', '1e3, 1e5, :abs-tol<99e3>', '1, 1.5, :abs-tol<1>').map({ $_ => True }), |('1e3, 1e6, :abs-tol<10>', '1, 1.5, :abs-tol<.4>').map({ $_ => False }),
    |('0, 0, :abs-tol<9>, :rel-tol<.9>', '1e0, 1e1, :abs-tol<9>, :rel-tol<.9>', '1e2, 1e3, :abs-tol<900>, :rel-tol<.9>', '1e3, 1e5, :abs-tol<99e3>, :rel-tol<.99>', '1, 1.5, :abs-tol<1>, :rel-tol<.4>').map({ $_ => True }),
    |('1, 10, :abs-tol<5>, :rel-tol<.9>', '1, 10, :abs-tol<90>, :rel-tol<.5>', '1, 10, :abs-tol<5>, :rel-tol<.5>').map({ $_ => False }),
    |('1, 2', '2, 1', '-1, -2', '-2, -1').map({ "$_, :abs-tol<1>" => True }), |('1, 2 + 1e-10', '2 + 1e-10, 1', '-1, -2 - 1e-10', '-2 - 1e-10, -1').map({ "$_, :abs-tol<1>" => False }),
    |('1, 10', '10, 1', '-1, -10').map({ "$_, :rel-tol<.9>" => True }), |('1, 10 + 1e-10', '10 + 1e-10, 1', '-1, -10 - 1e-10', '-10 - 1e-10, -1').map({ "$_, :rel-tol<.9>" => False }) -> $c { case 'is-approx', "is-approx {$c.key}", $c.value; case 'is-approx', "is-approx {$c.key}, 'test desc'", $c.value }
for ('ok', '2 + 2 == 4', True), ('ok', '2 + 2 == 5', False), ('ok', "'0' == '0'", True), ('is', '2 + 2, 4', True), ('is', '2 + 2, 5', False), ('isnt', '2 + 2, 5', True), ('isnt', '2 + 2, 4', False), ('is-deeply', '[ 1..4 ], [ 1..4 ]', True),
    ('is-deeply', "\{ a => 'b', c => 'd', nums => ['1'..'6'] }, \{ nums => ['1'..'6'], <a b c d> }", True), ('is-deeply', "hash(|('a' .. 'z')), hash(('a' .. 'z').reverse.map(-> \$a, \$b \{ |(\$b, \$a) }))", True), ('is-deeply', "\{ b => 2 }, \{ a => Str, b => 2 }", False), ('is-deeply', "\{ a => Str, b => 2 }, \{ a => Str, b => 2 }", True),
    ('isa-ok', "[1, 2, 3], 'List'", True), ('isa-ok', "[1, 2, 3], 'Hash'", False), ('isa-ok', '[1, 2, 3], Hash', False), ('isa-ok', "\{ 'one' => 1 }, 'Hash'", True), ('isa-ok', "(my class FooA \{ }).new, 'FooA'", True),
    ('like', '"Hello World", rx/\s/', True), ('like', '"HelloWorld", rx/\s/', False), ('unlike', '"HelloWorld", rx/\s/', True), ('unlike', '"Hello World", rx/\s/', False), ('like', "class \{ method Str \{ 'foo' } }, /foo/", True), ('unlike', "class \{ method Str \{ 'foo' } }, /bar/", True), ('like', '42, /42/', True), ('unlike', '42, /43/', True),
    ('cmp-ok', "'test', sub (\$a, \$b) \{ ?(\$a gt \$b) }, 'me'", True), ('cmp-ok', "'test', sub (\$a, \$b) \{ ?(\$a gt \$b) }, 'you'", False),
    ('dies-ok', '-> { die "Testing dies-ok" }', True), ('dies-ok', '-> { "Testing dies-ok" }', False), ('lives-ok', '-> { "test" }', True), ('lives-ok', '-> { die "test" }', False) -> ($f, $c, $ok) { case $f, "$f $c, 'a description'", $ok; case $f, $f ~ "($c)", $ok }
case 'pass', "pass('This test passed')", True; case 'flunk', "flunk('This test failed')", False; case 'flunk', "use-ok('Non::Existent::Package')", False;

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
law 'a failing test is reported with the file and the line of its call', @placed, -> $call, $n { $said.contains("at $name line $n\n") };
law 'in the order of the calls',                   [1], -> $ { alike(@reported.map({ +.words[*-1] }).unique.List, @placed.map(*[1]).List) };


# Calls that the generated cases above do not have: one program, and for each call whether it passes.
my $types = 'my class Foo { has $.s; method Str { $!s }; method raku { "meowbar" }; method gist { "meowbar" } }; my enum A <a b c>; my subset Even of Int where * %% 2; my role R { }; my role G[::T] { };';
my $fail = 'sub { fail }()'; my $typed = 'sub { fail X::Syntax::Reserved.new: :instead<foo>, :pos<bar> }()';
my $typed2 = 'sub { fail X::Syntax::Reserved.new: :instead, :pos<bar> }()';
my @more =
    # the metaclass of a type
    |(('Any', 'ClassHOW'), ('Foo', 'ClassHOW'), ('Str', 'ClassHOW'), ('Numeric', 'ParametricRoleGroupHOW'), ('R', 'ParametricRoleGroupHOW'), ('A', 'EnumHOW'), ('Bool', 'EnumHOW'), ('UInt', 'SubsetHOW'), ('Even', 'SubsetHOW')).map(-> ($t, $how) { |<ClassHOW ParametricRoleGroupHOW EnumHOW SubsetHOW>.map(-> $h { ('isa-ok of a metaclass', "isa-ok $t.HOW, Metamodel::$h", $h eq $how) }) }),
    # cmp-ok with any operator
    |(("Mu, '=:=', Mu", True), ("Mu, '=:=', Any", False), ("Int, '=:=', Int", True), ("5, '%%', 5", True), ("5, '%%', 2", False), ("'ab', '~~', /b/", True), ("'ab', '~~', Int", False), ("Foo.new, '~~', Foo", True), ("'foo', '~~', Foo.new(:s<z>)", False), ("(1, 2), 'eqv', (1, 2)", True), ("(1, 2), 'eqv', [1, 2]", False), ("2, '(elem)', (1, 2)", True), ("3, '(elem)', (1, 2)", False)).map(-> ($c, $ok) { ('cmp-ok with any operator', "cmp-ok $c", $ok) }),
    # like and unlike
    |(('foo', '/foo/', True), ('foo', '/bar/', False), ('a42', '/\d+/', True), ('', '/x/', False)).map(-> ($s, $r, $ok) { |(("like and unlike of an object", "like Foo.new(:s('$s')), $r", $ok), ("like and unlike of an object", "unlike Foo.new(:s('$s')), $r", !$ok)) }),
    # is-deeply of Seqs, junctions and type objects
    |(('(1, 2).Seq', '(1, 2).Seq', True), ('(1, 2).Seq', '(1, 3).Seq', False), ('().Seq', '().Seq', True), ('().Seq', '(1,).Seq', False), ('any(1, 2, 3)', 'none(4, 5, 6)', True), ('any(1, 2)', 'none(1, 2)', False), ('2', 'none(1, 2, 3)', False), ('2', 'any(1, 2, 3)', True), ('Seq', 'Seq', True), ('Seq', '42', False), ('42', 'Seq', False), ('Int', 'Int', True), ('Int', 'Str', False), ('Foo', 'Foo', True), ('Seq', 'List', False)).map(-> ($a, $b, $ok) { ('is-deeply of Seqs, junctions and type objects', "is-deeply $a, $b", $ok) }),
    # fails-like: a failure nobody has looked at, of the type, with the attributes
    |((("\{ $fail \}, Exception", True), ("\{ $fail \}, X::AdHoc", True), ("\{ $typed \}, X::Syntax::Reserved, :instead<foo>, :pos<bar>", True), ("\{ $typed \}, X::Syntax::Reserved, :instead<foo>", True), ("\{ $typed \}, X::Syntax::Reserved, :instead<other>", False), ("\{ $typed \}, X::Syntax::Reserved, :instead<foo>, :pos<other>", False), ("\{ $typed \}, X::Syntax::Reserved, instead => *.contains('oo')", True), ("\{ $typed \}, X::Method::NotFound", False),
        ("\{ $typed2 \}, X::Syntax::Reserved, instead => * === True", True),
        ("\{ $fail.sink \}, Exception", False), ("\{ (my \$f := $fail).so; \$f \}, Exception", False), ("\{ $typed.sink \}, X::Syntax::Reserved, :instead<foo>, :pos<bar>", False), ('{ 42 }, Exception', False)).map(-> ($c, $ok) { |(('fails-like of a block', "fails-like $c", $ok), ('fails-like of a string', "fails-like " ~ $c.subst(/^ '{ ' (.*?) ' }, ' /, { 'Q[' ~ $0 ~ '], ' }), $ok)) })),
    ('fails-like of a block', "fails-like \{ 42 }, 'non-Failure return'", False), ('fails-like of a string', "fails-like '42', 'non-Failure return'", False),
    # a Bool is no matcher
    |("\{ $typed2 }", "Q[$typed2]").map(-> $c { ('a Bool as a matcher of an attribute is an X::Match::Bool', "throws-like \{ fails-like $c, X::Syntax::Reserved, :instead }, X::Match::Bool, message => *.contains('instead')", True) });
# What Test writes to the errors is thrown away, as above: nobody reads it, and a full pipe would stop the program.
my ($more-out, $, $) = |program("BEGIN \$*ERR = class \{ method print(*@) \{ True }; method say(*@) \{ True }; method flush \{ True } }.new; use Test;\n$types\n" ~ @more.kv.map(-> $i, $c { "$c[1], 'case';\nsay qq[\\x[1]$i];\n" }).join);
my %more-line; my %more-count; { my @seen; for $more-out.lines { if .starts-with("\x[1]") { %more-line{.substr(1)} = @seen.elems ?? @seen[*-1] !! 'nothing'; %more-count{.substr(1)} = +@seen; @seen = () } elsif $_ ~~ /^ ['not ']? 'ok ' / { @seen.push($_) } } }
my @groups = @more.map(*[0]).unique;
for @groups -> $group { my @these = (^@more).grep({ @more[$_][0] eq $group }).map(-> $i { (@more[$i][1], @more[$i][2], $i) }).List;
    law "$group: one test, ok exactly when it should be", @these, -> $call, $passes, $i { my $l = %more-line{$i} // 'nothing'; ('line' => same-str($l.words.head($passes ?? 1 !! 2).join(' '), $passes ?? 'ok' !! 'not ok'), 'one test' => equal(%more-count{$i} // 0, 1)) } }
$dir.rmdir;
done-laws;
