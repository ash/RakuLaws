# Laws behind roast/S04-phasers/first.t, next.t, last.t and in-loop.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @counts = (0 .. 8).list;
my @lists  = int-lists;
my @nk     = pairs-of(@counts, (0 .. 10).list, :n(150));     # n iterations, leaving in iteration k (if k < n)

# What a loop of n iterations that says `last` at the start of iteration k must record:
# F once before everything, E on entering a body, bI in the body, N after a body that ends
# or says next, L once when the loop is over.
sub model($n, $k) {
    my @t;
    my $i = 0;
    while $i < $n {
        @t.push: 'F' if $i == 0;
        @t.push: 'E';
        if $i == $k { @t.push: 'L'; return @t }
        @t.push: "b$i";
        @t.push: 'N';
        $i = $i + 1;
    }
    @t.push: 'L' if $n > 0;
    @t
}

law 'FIRST fires once, NEXT once an iteration, LAST once: for', @counts, -> $n {
    my ($f, $x, $l) = 0, 0, 0;
    for ^$n { FIRST $f++; NEXT $x++; LAST $l++ }
    ('FIRST' => equal($f, min($n, 1)), 'NEXT' => equal($x, $n), 'LAST' => equal($l, min($n, 1))) };
law 'FIRST fires once, NEXT once an iteration, LAST once: while, until and loop', @counts, -> $n {
    my ($f, $x, $l) = 0, 0, 0;
    my $i = 0;
    while $i < $n  { FIRST $f++; NEXT $x++; LAST $l++; $i++ }
    $i = 0;
    until $i >= $n { FIRST $f++; NEXT $x++; LAST $l++; $i++ }
    loop (my $j = 0; $j < $n; $j++) { FIRST $f++; NEXT $x++; LAST $l++ }
    ('FIRST' => equal($f, 3 * min($n, 1)), 'NEXT' => equal($x, 3 * $n), 'LAST' => equal($l, 3 * min($n, 1))) };
law 'the trace of FIRST, ENTER, the body, NEXT and LAST in a for, with last in iteration k', @nk, -> $n, $k {
    my @t;
    for ^$n { FIRST @t.push('F'); ENTER @t.push('E'); NEXT @t.push('N'); LAST @t.push('L'); last if $_ == $k; @t.push("b$_") }
    alike(@t, model($n, $k)) };
law 'the same trace in a while', @nk, -> $n, $k {
    my @t;
    my $i = 0;
    while $i < $n { FIRST @t.push('F'); ENTER @t.push('E'); NEXT @t.push('N'); LAST @t.push('L'); last if $i == $k; @t.push("b$i"); $i++ }
    alike(@t, model($n, $k)) };
law 'the same trace in a three-part loop', @nk, -> $n, $k {
    my @t;
    loop (my $i = 0; $i < $n; $i++) { FIRST @t.push('F'); ENTER @t.push('E'); NEXT @t.push('N'); LAST @t.push('L'); last if $i == $k; @t.push("b$i") }
    alike(@t, model($n, $k)) };
law 'the phasers may stand anywhere in the body', @nk, -> $n, $k {
    my (@top, @bottom);
    for ^$n { FIRST @top.push('F'); ENTER @top.push('E'); NEXT @top.push('N'); LAST @top.push('L'); last if $_ == $k; @top.push("b$_") }
    for ^$n { last if $_ == $k; @bottom.push("b$_"); LAST @bottom.push('L'); NEXT @bottom.push('N'); ENTER @bottom.push('E'); FIRST @bottom.push('F') }
    alike(@top, @bottom) };
law 'NEXT fires when the body says next, and not when it says last', @nk, -> $n, $k {
    my ($next, $last) = 0, 0;
    for ^$n { NEXT $next++; next }
    for ^$n { NEXT $last++; last if $_ == $k }
    ('next' => equal($next, $n), 'last' => equal($last, min($n, $k))) };
law 'an exception fires neither NEXT nor LAST', @nk.grep({ .[1] < .[0] }).list, -> $n, $k {
    my ($next, $last) = 0, 0;
    try { for ^$n { NEXT $next++; LAST $last++; die 'out' if $_ == $k } }
    ('NEXT' => equal($next, $k), 'LAST' => equal($last, 0)) };
law 'FIRST, NEXT and LAST see the item of their iteration', @lists, -> @l {
    my (@first, @next, @last);
    for @l { FIRST @first.push($_); NEXT @next.push($_); LAST @last.push($_) }
    ('FIRST' => alike(@first, [@l.head(1)]), 'NEXT' => alike(@next, [@l]), 'LAST' => alike(@last, [@l.tail(1)])) };
law 'they see a pointy parameter too', @lists, -> @l {
    my (@first, @next, @last);
    for @l -> $x { FIRST { @first.push($x) }; NEXT { @next.push($x) }; LAST { @last.push($x) } }
    ('FIRST' => alike(@first, [@l.head(1)]), 'NEXT' => alike(@next, [@l]), 'LAST' => alike(@last, [@l.tail(1)])) };
law 'an inner loop has its FIRST and LAST once for each time it is entered', pairs-of(@counts, @counts, :n(100)), -> $outer, $inner {
    my ($f, $x, $l) = 0, 0, 0;
    for ^$outer { for ^$inner { FIRST $f++; NEXT $x++; LAST $l++ } }
    ('FIRST' => equal($f, $outer * min($inner, 1)), 'NEXT' => equal($x, $outer * $inner), 'LAST' => equal($l, $outer * min($inner, 1))) };
law 'a loop in a sub called m times fires FIRST m times', pairs-of(@counts, @counts, :n(100)), -> $calls, $n {
    my $f = 0;
    my sub run { for ^$n { FIRST $f++ } }
    run() for ^$calls;
    equal($f, $calls * min($n, 1)) };
law 'in a bare loop that ends by last, FIRST and LAST fire once', (1 .. 30).list, -> $n {
    my ($f, $l, $c) = 0, 0, 0;
    loop { FIRST $f++; LAST $l++; last if ++$c == $n }
    ('FIRST' => equal($f, 1), 'LAST' => equal($l, 1), 'runs' => equal($c, $n)) };
law 'several FIRST fire in the order written, several NEXT in the reverse order', @counts, -> $n {
    my @t;
    for ^$n { FIRST @t.push('F1'); NEXT @t.push('N1'); FIRST @t.push('F2'); NEXT @t.push('N2'); FIRST @t.push('F3') }
    alike(@t, $n ?? ['F1', 'F2', 'F3', |(|<N2 N1> xx $n)] !! []) };
law 'several LAST fire in the reverse order (in-loop.t)', @counts.grep(* > 0).list, -> $n {
    my @t;
    for ^$n { LAST @t.push('L1'); LAST @t.push('L2') }
    alike(@t, ['L2', 'L1']) };
law 'NEXT fires before LEAVE, and LAST after it (in-loop.t)', @counts.grep(* > 0).list, -> $n {
    my @t;
    for ^$n { NEXT @t.push('N'); LEAVE @t.push('V'); LAST @t.push('L') }
    alike(@t, [|(|<N V> xx $n), 'L']) };
law 'LAST fires after the LEAVE of the iteration that said last', @nk.grep({ .[1] < .[0] }).list, -> $n, $k {
    my @t;
    for ^$n { LEAVE @t.push('V'); LAST @t.push('L'); last if $_ == $k }
    alike(@t, [|('V' xx $k + 1), 'L']) };
law 'ENTER and LEAVE fire once an iteration, however the iteration ends', @nk, -> $n, $k {
    my ($e, $v) = 0, 0;
    for ^$n { ENTER $e++; LEAVE $v++; next if $_ < $k; last }
    my $want = min($n, $k + 1);
    ('ENTER' => equal($e, $want), 'LEAVE' => equal($v, $want)) };
law 'a phaser gives its loop no value: the value of the for is that of its bodies', @lists, -> @l {
    my @got = do for @l { FIRST 'f'; NEXT 'n'; LAST 'l'; $_ * 2 };
    alike(@got, [@l.map(* * 2)]) };

# Where nothing above decides: how each way of leaving is traced, for implementations to compare.
table 'loop trace', (flat (<next last die return redo> X (0 .. 3) X (0 .. 3)).map({ $_.List.item })), -> $t {
    my ($kind, $n, $k) = $t.list;
    my @t;
    my $redone = False;
    my sub run {
        for ^$n {
            FIRST @t.push('F'); ENTER @t.push('E'); NEXT @t.push('N'); LAST @t.push('L'); LEAVE @t.push('V');
            KEEP @t.push('K'); UNDO @t.push('U');
            if $_ == $k {
                next         if $kind eq 'next';
                last         if $kind eq 'last';
                die 'out'    if $kind eq 'die';
                return       if $kind eq 'return';
                if $kind eq 'redo' && !$redone { $redone = True; redo }
            }
            @t.push("b$_");
        }
    }
    try run();
    @t.join(' ') };

done-laws;
