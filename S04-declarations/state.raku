# Laws behind roast/S04-declarations/state.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @counts = (0 .. 10).list;
my @ints   = flat small-ints(:max(9)), ints(:n(30));
my @nk     = pairs-of(@counts, @counts, :n(120));

law 'a state variable in a closure called n times counts to n', @counts, -> $n {
    my &c = { state $calls = 0; ++$calls };
    my @got = (^$n).map({ c() });
    alike(@got, [1 .. $n]) };
law 'the initializer of a state variable runs once, at the first call', pairs-of(@counts, @ints), -> $n, $x {
    my $inits = 0;
    my &c = { state $v = do { $inits++; $x }; $v };
    my @got = (^$n).map({ c() });
    ('inits' => equal($inits, min($n, 1)), 'values' => alike(@got, [$x xx $n])) };
law 'each closure made from the same code has a state of its own', @nk, -> $closures, $calls {
    my @subs = (^$closures).map({ -> { state $n = 0; ++$n } });
    my @last = @subs.map(-> &c { my $r = 0; $r = c() for ^$calls; $r });
    alike(@last, [$calls xx $closures]) };
law 'a state variable of a named sub lasts from call to call', @counts, -> $n {
    my sub counter { state $n = 10; $n++ }
    alike([(^$n).map({ counter() })], [(^$n).map(* + 10)]) };
law 'a state variable in a loop body lasts through the loop, and is new when the loop is entered again', @nk, -> $outer, $inner {
    my @got;
    for ^$outer {
        my $last = 0;
        for ^$inner { state $s = 0; $s++; $last = $s }
        @got.push: $last;
    }
    alike(@got, [$inner xx $outer]) };
law 'state arrays and hashes keep what was put in them', @counts, -> $n {
    my &a = -> $v { state @seen; @seen.push: $v; @seen.elems };
    my &h = -> $v { state %seen; %seen{$v % 3}++; %seen.elems };
    my @sizes = (^$n).map({ a($_) });
    my $keys = 0;
    $keys = h($_) for ^$n;
    ('array' => alike(@sizes, [1 .. $n]), 'hash' => equal($keys, min($n, 3))) };
law 'the anonymous state variable $ counts the times its place was reached', @counts, -> $n {
    my @post = (^$n).map({ $++ });
    my @pre  = (^$n).map({ ++$ });
    my @two  = (^$n).map({ ($++, $++).sum });
    ('$++' => alike(@post, [^$n]), '++$' => alike(@pre, [1 .. $n]), 'two apart' => alike(@two, [(^$n).map(* * 2)])) };
law 'the anonymous state array @ gathers', @counts, -> $n {
    my &c = -> $v { (@).push($v).elems };
    my $size = 0;
    $size = c($_) for ^$n;
    equal($size, $n) };
law 'recursive calls share one state variable', @counts, -> $depth {
    my sub rec($d) { state $calls = 0; $calls++; rec($d - 1) if $d > 0; $calls }
    equal(rec($depth), $depth + 1) };
law 'a state variable without an initializer starts undefined', @counts, -> $n {
    my &c = { state $v; my $was = $v.defined; $v = 1; $was };
    my @got = (^$n).map({ c() });
    alike(@got, [(^$n).map(* > 0)]) };
law 'several state variables declared together are initialized once', @counts, -> $n {
    my &c = { state ($a, $b) = (1, 10); $a++; $b++; $a + $b };
    alike([(^$n).map({ c() })], [(^$n).map({ 13 + 2 * $_ })]) };
law 'a state variable is one container: what is stored through it from outside is there at the next call', @ints, -> $x {
    my sub held() is rw { state $v = 0; $v }
    my $first = held();
    held() = $x;
    ('first' => equal($first, 0), 'next' => held() === $x) };
law 'state and my differ: my is new in every call', @counts, -> $n {
    my &s = { state $v = 0; $v++ };
    my &m = { my    $v = 0; $v++ };
    ('state' => alike([(^$n).map({ s() })], [^$n]), 'my' => alike([(^$n).map({ m() })], [0 xx $n])) };
law 'state //= initializes once as well', @counts, -> $n {
    my $inits = 0;
    my &c = { state $v //= do { $inits++; 5 }; $v };
    c() for ^$n;
    equal($inits, min($n, 1)) };

use MONKEY-SEE-NO-EVAL;
my @pairs = pairs-of(@ints, @counts);
law 'a state variable in parentheses that is then assigned is assigned at every call', @pairs, -> $x, $n { my @bar = $x, 2, 3;
    my &a = { (state @foo) = @bar; my $was = @foo.join('|'); @foo[0]++; $was }; my &s = { (state $v) = $x; $v++; $v };
    ('array' => alike([(^$n).map({ a() })], ["$x|2|3" xx $n]), 'scalar' => alike([(^$n).map({ s() })], [$x + 1 xx $n])) };
law 'and it is one variable for the closures made after it', @pairs, -> $x, $n { my &gen = { (state $v) = $x; -> { $v++ } }; my $a = gen(); $a() for ^$n; my $went = $a(); my $b = gen()(); ('went on' => equal($went, $x + $n), 'set again' => equal($b, $x)) };
law 'state $a = state $b = value gives each its own variable', @pairs, -> $x, $n { my sub step { state $up = state $down = $x; $up++; $down--; (+$up, +$down) }; my @got = (^$n).map({ step() }); alike(@got, [(1 .. $n).map({ ($x + $_, $x - $_) })]) };
law 'an anonymous state variable with an initializer is initialized once', @pairs, -> $x, $n { my $next = $x; my sub foo { state $ = $next++ }; my @got = (^$n).map({ foo() }); ('values' => alike(@got, [$x xx $n]), 'worked out' => equal($next, $x + min($n, 1))) };
law 'a recursive sub remembers what it worked out in a state array, also one held by a scalar', (2 .. 40).list, -> $n { my ($runs, $runs2) = 0, 0;
    my sub fib(Int $k) { $runs++; state @seen = 0, 1, 1; @seen[$k] //= fib($k - 1) + fib($k - 2) }; my sub fib2(Int $k) { $runs2++; state $seen = [0, 1, 1]; $seen[$k] //= fib2($k - 1) + fib2($k - 2) }
    my ($a, $b) = 0, 1; ($a, $b) = $b, $a + $b for ^$n; my $first = fib($n); my $calls = $runs;
    ('array' => equal($first, $a), 'in a scalar' => equal(fib2($n), $a), 'each number once' => equal($calls, max(1, 2 * ($n - 2) + 1)) && equal($runs2, $calls), 'known the next time' => equal(fib($n), $a) && equal($runs, $calls + 1)) };
law 'state or my declared twice in one scope is the one variable', (<state my> X @ints.head(6)).map(*.List.item).list, -> $t { my ($d, $x) = $t.list; my $got = quietly EVAL "$d \$x; \$x = $x; my \$y := \$x; $d \$x; (\$x, \$y =:= \$x)"; equal($got[0], $x) && $got[1] };

done-laws;
