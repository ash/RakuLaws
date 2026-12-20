# Laws behind roast/S04-statements/gather.t, try.t, return.t, do.t, redo.t and terminator.t:
# what is taken from a gather as it is, try as a value, and control statements with nothing around them to control.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @lists = int-lists(:n(80));
my @ints  = small-ints(:max(12));

# ---- gather ----

law 'a list or an array that is taken stays one item; .flat of the Seq takes the lists apart', pairs-of(@lists, @lists), -> $l, $m { my @arrays = gather { take [$l.list]; take [$m.list] }; my \c := (gather for $l.list { take $_, $_ * 10 }).list;
    ('arrays' => alike(@arrays, [[$l.list], [$m.list]]), 'elems' => equal(c.elems, $l.elems), 'lists' => alike(c.List, $l.map({ ($_, $_ * 10) }).List), 'flat' => alike(c.flat.List, $l.map({ |($_, $_ * 10) }).List), 'flat gather' => alike([flat gather { take $l.join(',').split(',', :skip-empty) }], [$l.map(~*)])) };
law 'take gives its value where it stands: several values are one list', @ints, -> $x { my (@y, @z); my @x = gather for 1 .. 2 { my ($y) := \(take $_, $_ * $x); @y.push: $y; my $z = take $x; @z.push: $z };
    ('taken' => alike(@x, [$(1, $x), $x, $(2, 2 * $x), $x]), 'given' => alike(@y, [$(1, $x), $(2, 2 * $x)]), 'one value' => alike(@z, [$x, $x])) };
law 'gather takes from a while, a three-part loop, until and repeat under a condition', (0 .. 15).list, -> $n { my @while = gather { my $v = 1; while $v <= $n { take $v if $v %% 2; $v++ } }; my \three := gather { loop (my $v = 1; $v <= $n; $v++) { take $v if $v %% 2 } }; my @until = gather { my $v = 1; until $v > $n { take $v if $v %% 2; $v++ } }; my @repeat = gather { my $v = 0; repeat { take $v if $v && $v %% 2 } while ++$v <= $n };
    my @want = (1 .. $n).grep(* %% 2); alike(@while, @want) && alike([three.list], @want) && alike(@until, @want) && alike(@repeat, @want) };
law 'a gather over a gather from the same sub: each has its own takes, also without an end', pairs-of((1 .. 6).list, (1 .. 6).list), -> $a, $b { my sub grep-div($from, $n) { gather for $from.list { take $_ if $_ %% $n } }; my \first := grep-div((1 .. *), $a); alike([grep-div(first, $b)[^8]], [(1 .. *).grep(* %% ($a lcm $b))[^8]]) };
law '.take is take', @lists, -> $l { my @outer = gather { my @in = $l.list; 5.take; @in.take; $_.take for @in; 'x'.take }; alike(@outer, [5, [$l.list], |$l.list, 'x']) };
law 'take-rw gives the container: what is changed through the gathered list is changed in the array', pairs-of(@lists.grep(*.elems).List, (0 .. 5).list), -> $l, $i { my @a = $l.list; my $at = $i % @a; my @copy := (gather { take $_ for @a }).list; my \s := (gather { take-rw @a[$_] for @a.keys.reverse }).list; my $was = so(@a.keys.map({ s[@a.end - $_] =:= @a[$_] }).all); s[@a.end - $at] = 99;
    my $one = gather { take-rw my $ = 1 }; $one.AT-POS(0) = 42; my @grid = [1, 2], [3, 4]; my @near = eager gather for (0, 1), (1, 0), (5, 5) { take-rw @grid[.[0]][.[1]] // next }; my $kept = @near[0] =:= @grid[0][1];
    ('same' => $was, 'changed' => alike(@a, [$l.kv.map(-> $k, $v { $k == $at ?? 99 !! $v })]), 'AT-POS' => equal($one.AT-POS(0), 42), 'the values' => alike(@near.List, (2, 3)), 'take keeps the value' => alike(@copy.List, $l.kv.map(-> $k, $v { $k == $at ?? 99 !! $v }).List) || alike(@copy.List, $l.List)) };
my @grid = [$++ xx 5] xx 5;
law 'the neighbours of a cell, gathered with take-rw, are the cells themselves', (^5 X ^5).List, -> $p { my ($i, $j) = $p.list; my \near := (gather take-rw @grid[$i + .[0]][$j + .[1]] if 0 <= $i + .[0] < 5 and 0 <= $j + .[1] < 5 for (-1, -1), (0, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (0, 1), (1, 1)).list;
    my @at = (-1 .. 1 X -1 .. 1).map({ ($i + .[0], $j + .[1]) }).grep({ 0 <= .[0] < 5 && 0 <= .[1] < 5 && !(.[0] == $i && .[1] == $j) }); ('how many' => equal(near.elems, @at.elems), 'each a cell' => so(near.map(-> \c { ?@at.first({ @grid[.[0]][.[1]] =:= c }) }).all)) };

# ---- try ----

law 'a try that died is Nil, also with a CATCH; one that lives gives its value to a scalar, an array or a hash', pairs-of(@lists, (1,)), -> $l, $unused { my @a = try { $l.List }; my @one = try { 42 }; my @in = try { (42,) }; my %h = try { $l.map({ "k$_" => $_ }).List }; my %two = try { 'a', 1 }; my %sub = try { hash('a', 1) }; my %inner; try { %inner = try { a => 3 } }; my $caught := do { try { die 'foo'; CATCH { default { } } } };
    ('dies' => (try { die 'x' }) === Nil, 'with CATCH' => $caught === Nil, 'array' => alike(@a, [$l.list]), 'one value' => alike(@one, [42]) && alike(@in, [42]), 'hash' => alike(%h, %($l.map({ "k$_" => $_ }))), 'two values' => alike(%two, %(a => 1)) && alike(%sub, %(a => 1)), 'inside a try' => alike(%inner, %(a => 3))) };
law 'return in a try returns from the sub, and is no exception', @ints, -> $x { my $ran = 0; my sub f { $ran++; try { return $x }; $ran++; 'after' }; my sub g { try { return $x; CATCH { default { $ran = 100 } } }; 'after' }; equal(f(), $x) && equal(g(), $x) && equal($ran, 1) };
law 'a Failure does not get out of a try, with or without a CATCH', words-domain(:n(20)), -> $w { my $caught = 0; my sub f { fail $w }; my $a = exception-of({ try { f(); CATCH { default { $caught++ } } }; 1 }); my $b = exception-of({ try f(); try { f() }; try { +"x$w" && 1; CATCH { default { } } }; 1 }); !$a.defined && !$b.defined };

# ---- nothing to control ----

my @around = '%s', '{ %s }', 'do { %s }', 'if 1 { %s }', 'my $i = 0; { $i++; %s; $i-- }', 'given 1 { %s }', 'my &b = { %s }; b()';
law 'next, last and redo without a loop around them are X::ControlFlow, and nothing after them runs', (<next last redo> X @around).map(*.List.item).List, -> $t { my ($kind, $code) = $t.list; my $e = exception-of({ EVAL sprintf($code, $kind) });
    ($e ~~ X::ControlFlow && $e.illegal eq $kind) || Mismatch.new(got => $e.^name, want => "X::ControlFlow of $kind") };
# A return has no routine in a program of its own; here it is one program that tries them all.
my @loops = '%s', '{ %s }', 'do { %s }', 'for 1 { %s }', 'my $i = 1; while $i-- { %s }', 'my $i = 0; until $i++ { %s }', 'loop (my $i = 0; $i < 1; $i++) { %s }', 'if 1 { %s }';
law 'return without a routine around it, in any block or loop, is X::ControlFlow::Return', (1,), -> $ { my $program = @loops.map({ '{ ' ~ sprintf($_, 'return 5') ~ '; print "lived"; CATCH { default { print .^name, " " } } }' }).join("\n");
    my $p = run $*EXECUTABLE, '-e', $program, :out, :err; my $out = $p.out.slurp(:close); $p.err.slurp(:close); alike($out.words.List, ('X::ControlFlow::Return' xx @loops).List) };
law 'return in a block whose sub is over, or that was never in one, is X::ControlFlow::Return', ('sub a1 { my &x = { return }; &x }; my &y = a1; &y()', 'sub a2 { my &x = { return 1 }; &x }; sub b1(&x) { &x() }; b1(a2)', 'my $double = -> $x { return 2 * $x }; sub foo($x) { $double($x) }; foo 42').list, -> $p { throws-a({ EVAL $p }, X::ControlFlow::Return) };
law 'a list that is returned is written whole', @lists, -> $l { my sub f { return $l.List }; my sub g { return (42, $l.elems) }; same-str(~f(), $l.join(' ')) && same-str(~g(), "42 {$l.elems}") };

# ---- where a block ends a statement ----

my @sums = pairs-of((1 .. 9).list, (1 .. 9).list, :n(20));
my @ended = quietly EVAL 'my @r; my ($x, $y, $z); ' ~ @sums.map(-> ($a, $b) { "\$z = do \{ $a \}\n + $b;\n\$y = do \{ $a \} + $b;\n\$x = do \{\n$a\n\} + $b;\n\@r.push: (+\$z, +\$y, +\$x);" }).join("\n") ~ ' @r';
law 'a line that ends with the brace of a do block ends the statement; an operator on the same line goes on', (^@sums).List, -> $i { my ($a, $b) = @sums[$i].list; alike(@ended[$i], ($a, $a + $b, $a + $b)) };

done-laws;
