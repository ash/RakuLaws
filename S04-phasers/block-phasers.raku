# Laws behind roast/S04-phasers/enter-leave.t, keep-undo.t and pre-post.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @counts = (0 .. 8).list;
my @ints   = flat small-ints(:max(12)), ints(:n(40));
my @exits  = <end return die fail next last>;
my @values = 0, 1, -1, '', 'x', False, True, 0.0, [], (), Int, Str, Any, Nil, Num;

# Leaves a block in one of six ways, recording what fired. The block is the body of a
# one-item loop inside a sub, so that every way out is possible.
sub leave-by($kind, @t) {
    my sub run {
        for 1 {
            ENTER @t.push('E');
            LEAVE @t.push('V');
            KEEP  @t.push('K');
            UNDO  @t.push('U');
            @t.push('b');
            return 1     if $kind eq 'return';
            die 'out'    if $kind eq 'die';
            fail 'soft'  if $kind eq 'fail';
            next         if $kind eq 'next';
            last         if $kind eq 'last';
            @t.push('end');
        }
        1
    }
    { my $r = run(); $r.defined; CATCH { default { } } }
}

# ---- ENTER, LEAVE ----

law 'ENTER fires before the body and LEAVE after it, each time the block runs', @counts, -> $n {
    my @t;
    my sub f($i) { LEAVE @t.push(')'); ENTER @t.push('('); @t.push($i) }
    f($_) for ^$n;
    alike(@t, [(^$n).map({ |('(', $_, ')') })]) };
law 'k ENTERs fire in the order written, k LEAVEs in the reverse order', (0 .. 7).list, -> $k {
    my $source = 'my @t; { ' ~ (1 .. $k).map({ "ENTER \@t.push('E$_'); LEAVE \@t.push('V$_'); " }).join ~ "\@t.push('b'); 1 }; \@t";
    my @t = EVAL $source;
    alike(@t, [|(1 .. $k).map({ "E$_" }), 'b', |(reverse 1 .. $k).map({ "V$_" })]) };
law 'LEAVE fires once however the block is left', @exits, -> $kind {
    my @t;
    leave-by($kind, @t);
    ('ENTER' => equal(+@t.grep('E'), 1), 'LEAVE' => equal(+@t.grep('V'), 1), 'first' => same-str(@t[0], 'E'),
     'body' => same-str(@t[1], 'b'), 'rest of body' => equal(+@t.grep('end'), $kind eq 'end' ?? 1 !! 0)) };
law 'the LEAVE of an inner block fires before that of the block around it', @counts, -> $depth {
    my @t;
    my sub nest($d) { ENTER @t.push("E$d"); LEAVE @t.push("V$d"); nest($d - 1) if $d > 0; 1 }
    nest($depth);
    alike(@t, [|(reverse 0 .. $depth).map({ "E$_" }), |(0 .. $depth).map({ "V$_" })]) };
law 'LEAVE fires when an exception passes through each of d blocks', @counts, -> $depth {
    my @t;
    my sub nest($d) { LEAVE @t.push("V$d"); $d > 0 ?? nest($d - 1) !! die 'bottom' }
    try nest($depth);
    alike(@t, [(0 .. $depth).map({ "V$_" })]) && $!.message eq 'bottom' };
law 'LEAVE fires at an explicit return, and the value still comes back', @ints, -> $x {
    my $left = 0;
    my sub f($v) { LEAVE $left++; return $v * 2 if $v > 0; return -$v }
    my $r = f($x);
    ('value' => equal($r, $x > 0 ?? $x * 2 !! -$x), 'LEAVE' => equal($left, 1)) };
law 'ENTER has a value: that of its block', @ints, -> $x {
    my sub f($v) { ENTER { $v + 1 } }
    my $got = do { my $e = ENTER { $x * 2 }; $e };
    ('sub' => equal(f($x), $x + 1), 'block' => equal($got, $x * 2)) };
law 'a die in ENTER leaves the body out but still fires LEAVE', @ints.head(20), -> $x {
    my @t;
    try { ENTER { @t.push('['); die $x }; LEAVE @t.push(']'); @t.push('body') }
    alike(@t, ['[', ']']) && $!.payload eqv $x };
law 'a die in one ENTER stops the ENTERs after it', (1 .. 6).list, -> $k {
    my @t;
    my $source = 'try { ' ~ (1 .. 6).map({ "ENTER \{ \@t.push($_); die 'e' if $_ == $k \}; " }).join ~ ' 1 }';
    EVAL $source;
    alike(@t, [1 .. $k]) };
law 'a die in one LEAVE does not stop the other LEAVEs, and is thrown after them', (1 .. 6).list, -> $k {
    my @t;
    my $source = 'try { ' ~ (1 .. 6).map({ "LEAVE \{ \@t.push($_); die 'leave $_' if $_ == $k \}; " }).join ~ ' 1 }';
    EVAL $source;
    alike(@t, [reverse 1 .. 6]) && same-str($!.message, "leave $k") };
law 'two LEAVEs that die give one X::PhaserExceptions holding both', @ints.head(20), -> $x {
    my sub f { LEAVE die "first $x"; LEAVE die "second $x"; 1 }
    try f();
    ('type' => $! ~~ X::PhaserExceptions, 'messages' => alike([$!.exceptions.map(*.message)], ["second $x", "first $x"])) };

# ---- KEEP, UNDO ----

law 'KEEP fires when the block gives a defined value, UNDO when it does not; never both', @values, -> $v {
    my ($keep, $undo) = 0, 0;
    my sub f($r) { KEEP $keep++; UNDO $undo++; return $r }
    f($v);
    ('KEEP' => equal($keep, $v.defined ?? 1 !! 0), 'UNDO' => equal($undo, $v.defined ?? 0 !! 1)) };
law 'the same holds for the last statement of a bare block', @values, -> $v {
    my ($keep, $undo) = 0, 0;
    { KEEP $keep++; UNDO $undo++; $v }
    ('KEEP' => equal($keep, $v.defined ?? 1 !! 0), 'UNDO' => equal($undo, $v.defined ?? 0 !! 1)) };
law 'die and fail fire UNDO; the other ways out of a loop body are compared in a table', <die fail>, -> $kind {
    my @t;
    leave-by($kind, @t);
    ('UNDO' => equal(+@t.grep('U'), 1), 'KEEP' => equal(+@t.grep('K'), 0), 'LEAVE' => equal(+@t.grep('V'), 1)) };
law 'KEEP and UNDO take their place among the LEAVEs, in the reverse order', @values, -> $v {
    my @t;
    my sub f($r) { LEAVE @t.push(')'); KEEP @t.push('kept'); UNDO @t.push('undone'); LEAVE @t.push('('); return $r }
    f($v);
    alike(@t, ['(', $v.defined ?? 'kept' !! 'undone', ')']) };
law 'several KEEPs or UNDOs fire in the reverse order', @values, -> $v {
    my @t;
    my sub f($r) { KEEP @t.push('K1'); KEEP @t.push('K2'); UNDO @t.push('U1'); UNDO @t.push('U2'); return $r }
    f($v);
    alike(@t, $v.defined ?? ['K2', 'K1'] !! ['U2', 'U1']) };
law 'in a loop, KEEP or UNDO is chosen for each iteration by its own value', lists-of(@values.grep({ $_ !=== Nil }).list, :n(80)), -> @l {
    my @t;
    for @l -> $v { KEEP @t.push('K'); UNDO @t.push('U'); $v }
    alike(@t, [@l.map({ .defined ?? 'K' !! 'U' })]) };

# ---- PRE, POST ----

law 'PRE is tested before the body and POST after it; a false one throws X::Phaser::PrePost', @ints, -> $x {
    my $ran = False;
    my sub f(Int $i) { PRE { $i < 5 }; POST { $i > -5 }; $ran = True; $i }
    my $r = try f($x);
    my $e = $!;
    $x >= 5   ?? ('throws' => $e ~~ X::Phaser::PrePost, 'phaser' => same-str($e.phaser, 'PRE'), 'body' => !$ran)
    !! $x <= -5 ?? ('throws' => $e ~~ X::Phaser::PrePost, 'phaser' => same-str($e.phaser, 'POST'), 'body' => $ran)
    !!            ('value' => $r === $x, 'body' => $ran) };
law 'POST has the value of the block as its topic', @ints, -> $x {
    my $seen;
    my sub f($v) { POST { $seen = $_; True }; return $v * 3 }
    f($x);
    equal($seen, $x * 3) };
law 'of several PREs or POSTs, any false one throws', pairs-of((0 .. 1).list, (0 .. 1).list, :n(20)), -> $a, $b {
    my sub pre  { PRE  { ?$a }; PRE  { ?$b }; 1 }
    my sub post { POST { ?$a }; POST { ?$b }; 1 }
    my $pre  = (try pre())  // 0;
    my $post = (try post()) // 0;
    ('PRE' => equal($pre, $a && $b ?? 1 !! 0), 'POST' => equal($post, $a && $b ?? 1 !! 0)) };
law 'PRE fires before ENTER and POST after LEAVE', @counts, -> $n {
    my @t;
    my sub f { POST { @t.push(')'); True }; LEAVE @t.push(']'); ENTER @t.push('['); PRE { @t.push('('); True }; @t.push('x') }
    f() for ^$n;
    alike(@t, [|<( [ x ] )> xx $n]) };
law 'a false PRE runs nothing else of the block', @counts, -> $n {
    my @t;
    my sub f { PRE { @t.push('pre'); False }; PRE { @t.push('pre2'); True }; ENTER @t.push('enter'); LEAVE @t.push('leave'); POST { @t.push('post'); True }; @t.push('body') }
    for ^$n { try f() }
    alike(@t, ['pre' xx $n]) };
law 'a false POST fires after the LEAVEs and stops the POSTs after it', @counts, -> $n {
    my @t;
    my sub f { POST { @t.push('z'); True }; POST { @t.push('x'); False }; LEAVE @t.push('y'); 1 }
    for ^$n { try f() }
    alike(@t, [|<y x> xx $n]) };
law 'PRE and POST without a block', (|@ints, 4, -4, 14), -> $x {
    my sub f($v) { PRE $v >= 0; POST $_ < 10; return $v }
    my $r = try f($x);
    0 <= $x < 10 ?? $r === $x !! (!$r.defined && $! ~~ X::Phaser::PrePost) };

table 'leaving a loop body', @exits, -> $kind { my @t; leave-by($kind, @t); @t.join(' ') };

done-laws;
