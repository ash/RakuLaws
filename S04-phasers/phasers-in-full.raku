# Laws behind roast/S04-phasers/in-eval.t, begin.t, end.t, exit-in-check.t, enter-leave.t, in-loop.t, first.t, next.t
# and pre-post.t: what a phaser sees, where it may stand, and what leaving a block by each way fires.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @counts = (0 .. 5).list;
my @lists  = int-lists(:n(60));
my @words  = words-domain(:n(20));
my @calls  = (@counts.head(4) X @counts.head(4)).map(*.List.item).List;

# ---- phasers of code made at run time ----

law 'once in a closure made by EVAL runs at its first call, and a clone has a once of its own', @calls, -> $t { my ($n, $m) = $t.list; my $h = ''; my $handle;
    EVAL '$handle = { $h ~= "1"; once { $h ~= "F" }; $h ~= "2" }'; my $made = $h; $handle() for ^$n; my $ran = $h; $h = ''; my $clone = $handle.clone; my $cloned = $h; $clone() for ^$m; my $again = $h;
    my sub want($k) { $k ?? '1F2' ~ '12' x ($k - 1) !! '' }; ('EVAL' => same-str($made, ''), 'calls' => same-str($ran, want($n)), 'clone' => same-str($cloned, ''), 'its calls' => same-str($again, want($m))) };
law 'an END in a closure made by EVAL fires once, when the program ends, however often the closure was called', @counts.head(4).List, -> $n { my $p = run $*EXECUTABLE, '-e', 'use MONKEY-SEE-NO-EVAL; my $h = ""; my $handle; EVAL q[$handle = { $h ~= "1"; END { $h ~= "E"; print "[$h]" }; $h ~= "2" }]; print "<$h>"; $handle() for ^' ~ $n ~ '; print "($h)"; EVAL q[my $x = 3; END { $h = $x * $x; print "{$h}" }]; print ":"', :out, :err;
    my $out = $p.out.slurp(:close); $p.err.slurp(:close); same-str($out, '<>(' ~ '12' x $n ~ '):9[9E]') };
law 'an END sees the lexicals around it, those of a BEGIN too, with their last values', @counts.head(3).List, -> $n { my $p = run $*EXECUTABLE, '-e', "\{ my \$a = 42; END \{ print \"a\$a\" \} \}; \{ BEGIN \{ my \$b = 43 + $n; END \{ print \"b\$b\" \} \} \}; my \$c = 1; \$c = $n; \{ END print \"c\$c\" \}; exit", :out, :err;
    my $out = $p.out.slurp(:close); $p.err.slurp(:close); same-str($out, "c{$n}b{43 + $n}a42") };
law 'exit in a CHECK: the ENDs fire, no INIT and no ordinary code has run', ('CHECK', 'BEGIN').list, -> $kind { my $p = run $*EXECUTABLE, '-e', 'my $set; END { print $set.defined ?? "set" !! "unset" }; INIT { print "init" }; $set = 1; print "main"; ' ~ $kind ~ ' { print "now "; exit }; print "more"', :out, :err;
    my $out = $p.out.slurp(:close); $p.err.slurp(:close); same-str($out, 'now unset') };

# ---- BEGIN ----

my @begins =
    ('my $v; BEGIN { $v = N }; $v', { $_ }), ('our $o; BEGIN { $o = N }; $o', { $_ }), ('my @a; BEGIN { @a = N }; @a.elems + @a[0]', * + 1), ('my %h; BEGIN { %h<a> = N }; %h<a>', { $_ }), ('my $code; BEGIN { $code = sub ($x) { $x + N } }; $code(1)', * + 1),
    ('class Held { method v { N } }; my $c; BEGIN { $c = Held }; $c === Held ?? $c.new.v !! "other"', { $_ }), ('sub twice($x) { 2 * $x }; my $v; BEGIN { $v = twice(N) }; $v', * * 2), ('BEGIN { try N }', { $_ }), ('my $v = BEGIN try { die "x"; N }; $v.defined ?? 0 !! N', { $_ }), ('my $v; BEGIN { $v = do { try N } // 0 }; $v', { $_ });
my @begun = @begins.kv.map(-> $i, ($code, &want) { my $n = 10 + $i + rnd(80); ($code.subst(/<<N>>/, $n, :g), want($n)) }).List;
law 'what a BEGIN has set, is there when the program runs: in a variable, an array, a class, a sub, with a sub called and a try', @begun, -> $code, $want { equal(EVAL($code), $want) };
law 'a variable bound in a BEGIN is bound when the program runs', small-ints(:max(5)), -> $n { equal(EVAL("my \$v; BEGIN \{ \$v := $n \}; \$v"), $n) };

# ---- leaving a loop ----

law 'last in a FIRST ends the loop before its body runs, in any kind of loop', @counts.grep(* > 0).List, -> $n { my @t; for ^$n { FIRST { @t.push: 'for'; last }; @t.push: 'body' }; my $i = 0; while $i < $n { FIRST { @t.push: 'while'; last }; $i++; @t.push: 'body' }; loop (my $j = 0; $j < $n; $j++) { FIRST { @t.push: 'loop'; last }; @t.push: 'body' }; alike(@t, ['for', 'while', 'loop']) };
law 'last in a NEXT ends the loop after the iteration in which it is said, also when next brought it there', (@counts X @counts).map(*.List.item).List, -> $t { my ($n, $k) = $t.list; my (@for, @next, @while, @loop, @repeat); for ^$n { @for.push: $_; NEXT { last if $_ == $k } }; for ^$n { @next.push: $_; next; @next.push: 'oops'; NEXT { last if $_ == $k } }; my $i = 0; while $i < $n { @while.push: $i; NEXT { last if $i == $k; $i++ } }; loop (my $j = 0; $j < $n; $j++) { @loop.push: $j; NEXT { last if $j == $k } };
    my @want = ^min($n, $k + 1); ('for' => alike(@for, @want), 'for with next' => alike(@next, @want), 'while' => alike(@while, @want), 'loop' => alike(@loop, @want)) };
law 'NEXT does not fire when the body is left by return, by last or by an exception', (@counts X @counts).map(*.List.item).List, -> $t { my ($n, $k) = $t.list; my (@return, @last, @die); my sub f { for ^$n { NEXT { @return.push: $_ }; return 'r' if $_ == $k }; 'end' }; my $r = f(); for ^$n { NEXT { @last.push: $_ }; last if $_ == $k }; try { for ^$n { NEXT { @die.push: $_ }; die 'x' if $_ == $k } };
    my @want = ^min($n, $k); ('return' => alike(@return, @want), 'last' => alike(@last, @want), 'die' => alike(@die, @want), 'value' => same-str($r, $k < $n ?? 'r' !! 'end')) };
law 'FIRST and LAST of a loop that is the last statement of a sub fire once, its value wanted or not', (1, 2, 7, 100).list, -> $n { my @got; for ^2 -> $wanted { my ($a, $b, $c) = 0, 0, 0; my sub bare { loop { FIRST $a++; LAST $b++; last if ++$c == $n } }; my sub valued { do loop { FIRST $a++; LAST $b++; last if ++$c == $n } }; if $wanted { my @x = valued() } else { bare() }; @got.push: "$a $b $c" }; my ($a, $b, $c) = 0, 0, 0; sub { loop { FIRST $a++; LAST $b++; last if ++$c == $n } }(); @got.push: "$a $b $c"; alike(@got, ["1 1 $n" xx 3]) };

# What a loop over 1 .. n with two phasers of each kind records: FIRST and ENTER in order, NEXT, LEAVE and LAST in reverse.
sub trace($n, $stop, $skip) { my @t; my $last = min($n, $stop + 1); for 1 .. $last -> $i { @t.append: <F1 F2>.map(* ~ $i) if $i == 1; @t.append: <E1 E2>.map(* ~ $i); if $i <= $stop { @t.push: "a$i"; @t.push: "b$i" if $i % $skip; @t.append: <N2 N1>.map(* ~ $i) }; @t.append: <V2 V1>.map(* ~ $i); @t.append: <L2 L1>.map(* ~ $i) if $i == $last }; @t }
sub traced($n, $stop, $skip) { my @t; for 1 .. $n -> $i { last if $i > $stop; @t.push: "a$i"; ENTER { @t.push: "E1$i" }; LAST { @t.push: "L1$i" }; FIRST { @t.push: "F1$i" }; LEAVE { @t.push: "V1$i" }; next if $i %% $skip; @t.push: "b$i"; LAST { @t.push: "L2$i" }; NEXT { @t.push: "N1$i" }; FIRST { @t.push: "F2$i" }; LEAVE { @t.push: "V2$i" }; ENTER { @t.push: "E2$i" }; NEXT { @t.push: "N2$i" } }; @t }
my @traces = triples-of((0 .. 5).list, (0 .. 5).list, (2, 3).list, :n(30)).map({ (trace(|$_.list), traced(|$_.list)).item }).List;
law 'two phasers of each kind in a for with next and last fire in this order, NEXT before LEAVE', @traces, -> $want, $got { alike($got, $want) };
sub without($kind, @t) { @t.grep(*.substr(0, 1) ne $kind).map({ .starts-with('L') ?? 'L' ~ .substr(2) !! $_ }).List }
law 'the same but for the order of NEXT and LEAVE and that of two LASTs', @traces, -> $want, $got { ('NEXT aside' => alike(without('N', $got), without('N', $want)), 'LEAVE aside' => alike(without('V', $got), without('V', $want))) };

# ---- what a phaser sees ----

law 'the topic of NEXT, LAST, FIRST, LEAVE, PRE and UNDO in a for is the item', @lists, -> $l { my (@n, @l, @f, @v, @p, @u); for $l.list { NEXT @n.push($_) }; for $l.list { LAST @l.push($_) }; for $l.list { FIRST @f.push($_) }; for $l.list { LEAVE @v.push($_) }; for $l.list { PRE @p.push($_) }; for $l.list { UNDO @u.push($_) };
    my @all = $l.list; ('NEXT' => alike(@n, @all), 'LAST' => alike(@l, [@all.tail(1)]), 'FIRST' => alike(@f, [@all.head(1)]), 'LEAVE' => alike(@v, @all), 'PRE' => alike(@p, @all), 'UNDO' => alike(@u, @all)) };
law 'the topic of POST is the value of the block, not the item of the loop', @lists, -> $l { my @t; for $l.list { POST { @t.push($_); True }; $_ + 1000 }; my sub f($x) { POST { @t.push($_); True }; $x * 2 }; f($_) for $l.list; alike(@t, [|$l.map(* + 1000), |$l.map(* * 2)]) };
law 'the topic of KEEP is the value of the block, not the item of the loop', @lists, -> $l { my @t; for $l.list { KEEP { @t.push($_) }; $_ + 1000 }; alike(@t, [$l.map(* + 1000)]) };
law 'when an exception leaves the block, LEAVE and POST see it in $!', @words, -> $w { my ($leave, $post) = '', ''; try { LEAVE { $leave ~= $!.defined ?? $!.message !! 'none' }; die $w }; try { POST { $post ~= $!.defined ?? $!.message !! 'none'; 1 }; die $w }; same-str($leave, $w) && same-str($post, $w) };

# ---- where a phaser may stand ----

law 'ENTER and LEAVE fire once a call in a multi sub, a method, a multi method and a block, as blocks and as statements', @counts, -> $n { my %in; my %out; my multi sub m(Int $) { ENTER %in<multi>++; LEAVE { %out<multi>++ } }; my class A { method a { ENTER ++%in<method>; LEAVE ++%out<method>; 5 }; multi method b(Int $) { ENTER { %in<multi-method>++ }; LEAVE %out<multi-method> = (%out<multi-method> // 0) + 1; 6 } }; my &c = { ENTER { %in<block>++ }; LEAVE { %out<block>++ } }; for ^$n { m(1); A.a; A.new.b(2); c() };
    my %want = $n ?? <multi method multi-method block>.map(* => $n) !! (); ('ENTER' => alike(%in.pairs.sort.List, %want.pairs.sort.List), 'LEAVE' => alike(%out.pairs.sort.List, %want.pairs.sort.List)) };
law 'PRE and POST fire around a bare block, a loop body and an if, and a false one throws', (1 .. 6).list, -> $n { my $t = ''; { PRE { $t ~= '('; 1 }; POST { $t ~= ')'; 1 }; $t ~= $n }; for ^$n { PRE { $t ~= '<'; 1 }; POST { $t ~= '>'; 1 }; $t ~= $_ }; if $n { PRE { $t ~= '['; 1 }; POST { $t ~= ']'; 1 }; $t ~= 'i' };
    my $pre = exception-of({ { PRE { $n > 99 }; $t ~= 'x' } }); my $post = exception-of({ { POST { $n > 99 }; $t ~= 'y' } }); ('trace' => same-str($t, "($n)" ~ (^$n).map({ "<$_>" }).join ~ '[i]y'), 'PRE' => so($pre ~~ X::Phaser::PrePost && $pre.phaser eq 'PRE'), 'POST' => so($post ~~ X::Phaser::PrePost && $post.phaser eq 'POST')) };

done-laws;
