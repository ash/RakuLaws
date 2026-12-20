# Laws behind roast/S04-statements/{leave,do,goto}.t, S04-phasers/enter-leave.t, S04-blocks-and-statements/pointy.t:
# leave and its invocants, next, last and redo in a do block, which is a loop of one round, and goto.
# Everything runs in a program of its own, as these statements can take the caller, the laws, with them.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# one process for a list of texts: what each of them gives, or "died"
my sub answers(*@texts) {
    my $p = run $*EXECUTABLE, '-e', 'use MONKEY-SEE-NO-EVAL; sub one($t) { my $r = "nothing"; try { $r = (EVAL $t).raku; CATCH { default { $r = "died" } } }; $r }; say one(@*ARGS[0]);' ~ (1 ..^ @texts).map({ "say one(\@*ARGS[$_]);" }).join, |@texts, :out, :err;
    $p.err.slurp(:close); $p.out.slurp(:close).lines.List
}
my @values = 42, 0, 'a text', -3;
my @with-value = 'my $bare = { &?BLOCK.leave(V); 23 }; $bare()', 'my $bare = { &?BLOCK.leave: V; 23 }; $bare()', 'my $bare = { leave &?BLOCK: V; 23 }; $bare()', 'my $bare = { leave V; 23 }; $bare()', 'my $bare = { leave(V); 23 }; $bare()',
    'my $sub = sub () { &?ROUTINE.leave(V); return 23 }; $sub()',
    'my $outer; $outer = sub () { my $inner = sub () { my $most = sub () { leave $outer: V; return 23 }; $most(); return 22 }; $inner(); return 21 }; $outer()',
    'my $sub = sub () { my $bare = { leave Sub: V; 23 }; my $r = $bare(); return 1000 }; $sub()', 'my $sub = sub () { my $bare = { Sub.leave(V); 23 }; my $r = $bare(); return 1000 }; $sub()',
    'my $sub = sub () { LABEL: for 1..10 -> $n { for "a".."b" -> $a { LABEL.leave(V); "$a,$n" } } }; $sub()';
law 'leave ends what it is called on, with the value it is given: the block, the routine, any sub around it, a loop', @with-value, -> $t { alike(answers(@values.map({ $t.subst('V', .raku) })), @values.map(*.raku).List) };
law 'and nothing more: what is around the block goes on', ('my $bare = { leave V; 23 }; my $r = $bare(); return ($r, 1)', 'my $bare = { Block.leave: V; return 23 }; my $r = $bare(); return ($r, 1)', 'my $r = do LABEL: { LABEL.leave(V); 5 }; return ($r, 1)'), -> $t { alike(answers(@values.map({ 'my $sub = sub () { ' ~ $t.subst('V', .raku) ~ ' }; $sub()' })), @values.map({ ($_, 1).raku }).List) };
my @forms = 'leave; 23', '21 + leave() + 23', '&?BLOCK.leave; 23', '21 + &?BLOCK.leave() + 23', 'leave &?BLOCK: ; 23', '21 + (leave &?BLOCK:) + 23';
law 'without a value it leaves nothing in a list', @forms, -> $f { alike(answers("my \@bare = [41, do \{ $f }, 43 ]; \@bare.List"), ((41, 43).raku,)) };
law 'with several it leaves them all', ('leave 42, 43; 23', '21 + leave(42, 43) + 23', '21 + &?BLOCK.leave(42, 43) + 23', 'leave &?BLOCK: 42, 43; 23', '21 + (leave &?BLOCK: 42, 43) + 23'), -> $f { alike(answers("my \@bare = [41, do \{ $f }, 44 ]; \@bare.List"), ((41, 42, 43, 44).raku,)) };
law 'a loop too', [1], -> $ { alike(answers('my $sub = sub () { LABEL: for 1..10 -> $n { for "a".."b" -> $a { LABEL.leave(42, 43); "$a,$n" } } }; [$sub()].List'), ((42, 43).raku,)) };
law 'the LEAVE phasers run', (0, 5), -> $n { alike(answers('my $a = N; { leave; $a = 100; LEAVE { $a++ } }; $a'.subst('N', $n)), (($n + 1).raku,)) };

law 'next and last end a do block, which then has no value', (<next last> X ('my $i = 0; my $r = do { $i++; W; $i-- }; ($i, $r.elems)', 'my $i = 0; my $r; A: $r = do { $i++; W; $i-- }; ($i, $r.elems)', 'my $i = 0; my @r = ((do { $i++; W; $i-- }), $i); (@r[1], @r[0].elems)')).map(*.List).List, -> $w, $t { alike(answers($t.subst('W', $w)), ((1, 0).raku,)) };
law 'so they do by its label', <next last>, -> $w { alike(answers('my $i = 0; A: do { $i++; W A; $i-- }; $i'.subst('W', $w)), (1.raku,)) };
law 'redo begins the block again', (1 .. 5).list, -> $n { alike(answers('my $i = 0; do { $i++; redo if $i < N; $i-- }; $i'.subst('N', $n), 'my $i = 0; A: do { $i++; redo A until $i == N; $i-- }; $i'.subst('N', $n)), (($n - 1).raku xx 2).List) };
law 'and so a pointy block that is called, until last dies in it', (1, 2, 5, 10), -> $n { alike(answers('my $n = 1; my $s = -> { last if $n == N; $n++; redo if $n < N; last }; my $died = !(try { $s(); 1 }); ($died, $n)'.subst('N', $n, :g)), ((True, $n).raku,)) };

my sub printed($text) { my $p = run $*EXECUTABLE, '-e', $text, :out, :err; $p.err.slurp(:close); $p.out.slurp(:close).lines.List }
law 'goto goes to a label further down, given by its name or by a text', ('SKIP5', '"SKIP5"', '"SK" ~ "IP5"'), -> $to { alike(printed("our \$x = 1; goto $to; \$x = 0; SKIP5: say \$x; say 'end'"), ('1', 'end')) };
law '&sub.nextwith goes to another sub in place of this one: the caller it sees is the caller of this one', (0 .. 3).list, -> $n { my $down = "\n" x $n; alike(printed("sub foo \{ \&moose.nextwith(); say 'not here' }\nsub moose \{ callframe(1).line }\n{$down}say moose();\nsay foo();"), (~($n + 3), ~($n + 4))) };

done-laws;
