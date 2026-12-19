# Laws behind roast/S02-names-vars/contextual.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# A plan is a call chain: at each level the callee either declares its own $*V (a number) or does not (Any).
my @plans = (^200).map({ [ (^rnd(7)).map({ rnd(2) ?? rnd(100) !! Any }) ].item }).list;
my @ints  = ints(:n(60));

sub read() { $*V }
sub walk(@plan) {
    return read() unless @plan;
    my ($step, @rest) = @plan;
    if $step.defined { my $*V = $step; walk(@rest) } else { walk(@rest) }
}
sub nearest(@plan, $outer) { @plan.grep(*.defined).tail // $outer }

law 'a dynamic variable is the one declared by the nearest caller', pairs-of(@plans, @ints, :n(200)), -> $plan, $outer {
    my $*V = $outer; equal(walk($plan.list), nearest($plan.list, $outer)) };
law 'after the call the caller has its own value again',  pairs-of(@plans, @ints, :n(200)), -> $plan, $outer {
    my $*V = $outer; walk($plan.list); $*V === $outer };
law 'methods, blocks and closures see the caller\'s dynamic variable too', @ints, -> $x {
    my class C { method m { $*V }; method !p { $*V }; method via { self!p } }
    my $*V = $x; my &closure = { $*V };
    ('method' => C.m === $x, 'private' => C.via === $x, 'closure' => closure() === $x, 'block' => (do { $*V }) === $x, 'map' => (1, 2).map({ $*V }).List eqv ($x, $x)) };
law 'a closure sees the dynamic variable of where it is called, not where it was made', pairs-of(@ints, @ints, :n(150)), -> $made, $called {
    my &f = do { my $*V = $made; sub { $*V } }; my $*V = $called; f() === $called };
law 'assigning without declaring changes the caller\'s variable', pairs-of(@ints, @ints, :n(150)), -> $x, $y {
    sub set($v) { $*V = $v }; my $*V = $x; set($y); $*V === $y };
law 'declaring in the callee leaves the caller\'s variable alone', pairs-of(@ints, @ints, :n(150)), -> $x, $y {
    sub shadow($v) { my $*V = $v; read() }; my $*V = $x; shadow($y) === $y && $*V === $x };
law 'arrays and hashes can be dynamic too',            int-lists(:n(60)), -> $l {
    sub joined() { @*A.join('|') }; sub keys-of() { %*H.keys.sort.join('|') }
    my @*A = $l.list; my %*H = $l.map({ $_ => 1 }); joined() eq $l.join('|') && keys-of() eq $l.unique.map(~*).sort.join('|') };
law 'a dynamic variable nobody declared is a Failure, and // gives a default', @ints, -> $x {
    my $r = $*NOBODY_DECLARED_THIS; my $failed = $r ~~ Failure; $r.so; $failed && ($*NOBODY_DECLARED_THIS // $x) === $x };
law 'CALLER::, DYNAMIC:: and ::() reach the same variable', @ints, -> $x {
    sub via-caller() { CALLER::<$*V> }; sub via-dynamic() { DYNAMIC::<$*V> }; sub via-name() { ::('$*V') }; sub deep() { via-dynamic() }
    my $*V = $x; via-caller() === $x && via-dynamic() === $x && via-name() === $x && deep() === $x };
law 'temp restores a dynamic variable at the end of the block', pairs-of(@ints, @ints, :n(150)), -> $x, $y {
    my $*V = $x; my $inside; { temp $*V = $y; $inside = read() }; $inside === $y && $*V === $x };
law 'a dynamic variable cannot be package-qualified',  [1], -> $ { !(try EVAL('my $*FOO::BAR = 2')).defined };

done-laws;
