# Laws behind roast/S06-multi/redispatch.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints = flat small-ints(:max(9)), ints(:n(30));

# Candidates on one line of types, declared in any order, each passing on in one of four ways.
# An Int goes through all that are declared, from the narrowest to the widest.
my @line  = 'Any $x', 'Numeric $x', 'Real $x', 'Int $x', 'Int $x where * > 0';
my @kinds = <callsame nextsame callwith nextwith>;
sub shuffled(@a) { my @b = @a; my @out; @out.push(@b.splice(rnd(+@b), 1)[0]) while @b; @out }
my @programs = (^40).map({ shuffled((^5).grep({ rnd(4) })).map({ ($_, one-of(@kinds)) }).eager.List.item }).grep(*.elems).eager.List;
sub body($i, $kind, $last) {
    '@log.push("' ~ $i ~ ' $x"); ' ~ ($last ?? '$x' !! do given $kind {
        when 'callsame' { 'my $r = callsame; @log.push("back ' ~ $i ~ '"); $r' }
        when 'nextsame' { 'nextsame; @log.push("never")' }
        when 'callwith' { 'my $r = callwith($x + 1); @log.push("back ' ~ $i ~ '"); $r' }
        when 'nextwith' { 'nextwith($x + 1); @log.push("never")' }
    })
}
law 'redispatch goes from the narrowest candidate to the widest', @programs, -> @p {
    my $widest = @p.map(*[0]).min;
    my &run = EVAL 'my @log; my proto f($) {*}; ' ~ @p.map(-> ($i, $kind) { "my multi f(@line[$i]) \{ { body($i, $kind, $i == $widest) } \}; " }).join
        ~ '-> $x { @log = (); my $r = f($x); ($r, @log.join(", ")) }';
    my (@in, @back);
    my $x = 5;
    for @p.sort(-*[0]) -> ($i, $kind) {
        @in.push("$i $x");
        next if $i == $widest;
        @back.unshift("back $i") if $kind.starts-with('call');
        $x++ if $kind.ends-with('with');
    }
    my ($r, $log) = run(5);
    ('result' => equal($r, $x), 'order' => same-str($log, (|@in, |@back).join(', '))) };

law 'callwith redispatches on the place in the line, not on the new value', @ints, -> $x {
    my multi f($v)     { "Any $v" }
    my multi f(Int $v) { 'Int ' ~ callwith($v + 1) }
    same-str(f($x), "Int Any {$x + 1}") };
law 'samewith starts again from the first candidate', @ints, -> $x {
    my multi f(Int $v) { 'Int ' ~ samewith(~$v) }
    my multi f(Str $v) { "Str $v" }
    my class C { multi method m(Int $v) { 'Int ' ~ samewith(~$v) }; multi method m(Str $v) { "Str $v" } }
    ('sub' => same-str(f($x), "Int Str $x"), 'method on the type' => same-str(C.m($x), "Int Str $x"), 'method on an object' => same-str(C.new.m($x), "Int Str $x")) };
law 'samewith is recursion without the name', (0 .. 25).list, -> $n {
    my multi fact($k)  { $k ?? $k * samewith($k - 1) !! 1 }
    my multi inner($k) { { $k ?? $k * samewith($k - 1) !! 1 }() }
    equal(fact($n), [*] 1 .. $n) && equal(inner($n), [*] 1 .. $n) };
law 'nextsame in the last candidate gives Nil, callsame too and goes on', @ints.head(25), -> $x {
    my $after = 0;
    my multi f($) { nextsame; $after++ }
    my multi g($) { my $r = callsame; $after++; $r }
    ('nextsame' => f($x) === Nil, 'callsame' => !g($x).defined, 'went on' => equal($after, 1)) };
law 'nextcallee is the next candidate, to be called with anything', @ints, -> $x {
    my multi f($v)     { "Any $v" }
    my multi f(Int $v) { my &next = nextcallee; 'Int ' ~ next("<$v>") }
    same-str(f($x), "Int Any <$x>") };
law 'callsame after the parameter was changed still passes what came in', @ints, -> $x {
    my multi f($v)             { $v }
    my multi f(Int $v is copy) { $v = 0; callsame }
    equal(f($x), $x) };

# Candidates by where clause: all those that match take part, in the order declared.
law 'redispatch passes the where candidates that do not match', (0 .. 60).list, -> $n {
    my @log;
    my multi f(Int $ where * %% 2) { @log.push(2); nextsame }
    my multi f(Int $ where * %% 3) { @log.push(3); nextsame }
    my multi f(Int $ where * %% 5) { @log.push(5); nextsame }
    my multi f(Int $)              { @log.push('Int') }
    f($n);
    same-str(@log.join(' '), (|(2, 3, 5).grep($n %% *), 'Int').join(' ')) };

law 'outside of a routine there is nothing to go on to: the exception is in $!', (<callsame nextsame callwith(1) nextwith(1)> X ('try { CALL }; $!', '{ try { CALL }; $! }()', 'my $e; for 1 { try { CALL }; $e = $! }; $e')).map(*.List).List, -> $call, $program {
    my $e = EVAL $program.subst('CALL', $call);
    $e ~~ X::NoDispatcher || Mismatch.new(got => $e.^name, want => 'X::NoDispatcher') };

done-laws;
