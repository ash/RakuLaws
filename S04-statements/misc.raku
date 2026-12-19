# Laws behind roast/S04-statements/once.t, try.t, quietly.t, sink.t, terminator.t and no-implicit-block.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @counts = (0 .. 10).list;
my @ints   = flat small-ints(:max(12)), ints(:n(40));
my @payloads = flat @ints.head(30), 'text', '', 'two words', 2.5, 1e3, True, [1, 2], (3, 4);

# ---- once ----

law 'once runs its block the first time only: min(n, 1) runs in n iterations', @counts, -> $n {
    my $runs = 0;
    for ^$n { once { $runs++ } }
    equal($runs, min($n, 1)) };
law 'once keeps giving the value of its first run', @counts, -> $n {
    my @got;
    for ^$n { @got.push: (once $_ + 100) }
    alike(@got, [100 xx $n]) };
law 'a sub called n times runs its once one time', @counts, -> $n {
    my $runs = 0;
    my sub f { once { $runs++ }; 1 }
    f() for ^$n;
    equal($runs, min($n, 1)) };
law 'each clone of a closure has a once of its own', pairs-of(@counts, @counts, :n(80)), -> $closures, $calls {
    my $runs = 0;
    for ^$closures {
        my &c = { once { $runs++ } };
        c() for ^$calls;
    }
    equal($runs, $calls ?? $closures !! 0) };
law 'two once blocks in one loop are apart', @counts, -> $n {
    my ($a, $b) = 0, 0;
    for ^$n { once { $a++ }; once { $b++ } if $_ >= 2 }
    ('first' => equal($a, min($n, 1)), 'second' => equal($b, $n > 2 ?? 1 !! 0)) };

# ---- try ----

law 'try gives the value of a block that lives, and Nil for one that dies', @ints, -> $x {
    my $lived = try { $x + 1 };
    my $died  = try { die 'no' if True; $x + 1 };
    ('lived' => equal($lived, $x + 1), 'died' => !$died.defined) };
law 'after try, $! holds what was thrown, or nothing', @payloads, -> $p {
    try { die $p }
    my $thrown = $!;
    try { 1 }
    my $clean = $!;
    ('exception' => $thrown ~~ Exception, 'payload' => $thrown.payload eqv $p, 'clean' => !$clean.defined) };
law 'a die with a string makes an X::AdHoc with that message', words-domain(:n(60)), -> $w {
    try { die $w }
    ('type' => $! ~~ X::AdHoc, 'message' => same-str($!.message, $w), 'Str' => same-str(~$!, $w)) };
law 'try as a statement prefix does what try with a block does', @ints, -> $x {
    my $a = try $x + 1;
    my $b = try die 'no';
    my $failed = $!.defined;
    ('lives' => equal($a, $x + 1), 'dies' => !$b.defined, '$!' => $failed) };
law 'nothing in the try block runs after the die', pairs-of(@counts, @counts, :n(100)), -> $n, $k {
    my $done = 0;
    try { for ^$n { die 'stop' if $_ == $k; $done++ } }
    equal($done, min($n, $k)) };
law 'an inner try does not end the outer one', @ints, -> $x {
    my @t;
    my $r = try { @t.push: 'a'; try { die 'inner' }; @t.push: 'b'; $x };
    ('trace' => alike(@t, ['a', 'b']), 'value' => $r === $x) };
law 'try catches an exception object as it was thrown', @ints, -> $x {
    my class X::Mine is Exception { has $.n; method message { "mine $!n" } }
    try { X::Mine.new(n => $x).throw }
    ('type' => $! ~~ X::Mine, 'n' => $!.n === $x, 'message' => same-str($!.message, "mine $x")) };
law 'try with a CATCH that does not handle the exception lets it out', @ints, -> $x {
    my $inner = False;
    my $r = try { try { CATCH { when X::TypeCheck { $inner = True } }; die $x }; 'not reached' };
    ('outer' => !$r.defined, 'inner' => !$inner, 'payload' => $!.payload eqv $x) };
law 'try turns a Failure that is used into Nil', @ints, -> $x {
    my sub f { fail 'soft' }
    my $f = f();
    my $r = try { $f + $x };
    my $message = $!.message;
    $f.so;                                   # so that it does not warn when it is collected
    !$r.defined && $message eq 'soft' };
law 'a try block is fatal: a call that fails throws there', @ints.head(5), -> $x {
    my sub f { fail "soft $x" }
    my $after = False;
    my $r = try { my $kept = f(); $after = True; 1 };
    !$r.defined && !$after && $!.message eq "soft $x" };
law 'division by zero is caught when the result is used', @ints, -> $x {
    my $q = $x div 0;
    my $r = try { $q + 1 };
    my $e = $!;
    $q.so;
    !$r.defined && $e ~~ X::Numeric::DivideByZero };

# ---- quietly ----

law 'quietly runs its block to the end and gives its value', @ints, -> $x {
    my @t;
    my $r = quietly { @t.push: 'a'; warn 'hush'; @t.push: 'b'; $x };
    ('trace' => alike(@t, ['a', 'b']), 'value' => $r === $x) };
law 'quietly stops no exception', @ints, -> $x {
    my $r = try { quietly { die $x }; 'lived' };
    !$r.defined && $!.payload eqv $x };

# ---- sink ----

law 'sink runs its statement and gives Nil', @counts, -> $n {
    my $ran = 0;
    my $r = sink { $ran++ for ^$n };
    ('ran' => equal($ran, $n), 'Nil' => !$r.defined) };
law 'a for loop whose value nobody wants still runs every body', @counts, -> $n {
    my $ran = 0;
    my sub f { for ^$n { $ran++ }; 1 }
    f();
    equal($ran, $n) };
law 'a map in sink context still runs every body', @counts, -> $n {
    my $ran = 0;
    (^$n).map({ $ran++ });
    my $after-sink = $ran;
    sink (^$n).map({ $ran++ });
    ('statement' => equal($after-sink, $n), 'sink' => equal($ran, 2 * $n)) };
law 'an unused Failure in sink context is thrown', @ints.head(5), -> $x {
    my sub f { fail "unused $x" }
    my $r = try { f(); 'lived' };
    !$r.defined && $!.message eq "unused $x" };

# ---- statement ends ----

law 'a closing brace at the end of a line ends the statement', @ints.head(25), -> $x {
    my $brace = EVAL "my \$a = do \{ $x \}\n\$a + 1";
    my $semi  = EVAL "my \$a = do \{ $x \}; \$a + 1";
    equal($brace, $x + 1) && equal($semi, $x + 1) };
law 'a closing brace followed by more on the same line does not', @ints.head(25), -> $x {
    my $r = try EVAL "my \$a = do \{ $x \} my \$b = 1; \$a";
    !$r.defined && $! ~~ X::Comp };
law 'empty statements change nothing', @ints.head(25), -> $x {
    equal(EVAL(";;my \$a = $x;;; \$a + 1;;"), $x + 1) };
law 'the last statement of a block needs no semicolon; two statements need one between', @ints.head(25), -> $x {
    my $last = EVAL "\{ my \$a = $x; \$a + 1 \}()";
    my $none = try EVAL "my \$a = $x \$a + 1";
    equal($last, $x + 1) && !$none.defined };

# ---- no implicit block ----

law 'a statement keyword takes a block, not a bare statement', <if unless while until for given with without>, -> $kw {
    my $r = try EVAL "my \$x = 1; $kw \$x \$x = 2; 3";
    !$r.defined && $! ~~ X::Comp };
law 'with a block, each of them compiles and runs', <if unless for given with without>, -> $kw {
    my $r = EVAL "my \$x = 1; my \$n = 0; $kw \$x \{ \$n++ \}; \$n";
    equal($r, $kw eq 'unless' | 'without' ?? 0 !! 1) };

done-laws;
