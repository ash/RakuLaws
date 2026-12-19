# Laws behind roast/S06-advanced/dispatching.t and callsame.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints = flat small-ints(:max(9)), ints(:n(30));

# A chain of classes, the most derived first. Each has a method m of one kind, or none;
# the last one always has a method, which ends the chain.
my @kinds  = <none stop callsame nextsame callwith nextwith callsame nextsame>;
my @chains = (^30).map({ [|(^(1 + rnd(5))).map({ one-of(@kinds) }), 'stop'].item }).eager.List;

sub body(Str $kind) {
    given $kind {
        when 'stop'     { '$x' }
        when 'callsame' { 'my $r = callsame; @log.push("back in " ~ ::?CLASS.^name); $r + 1' }
        when 'nextsame' { 'nextsame; @log.push("never")' }
        when 'callwith' { 'my $r = callwith($x + 10); @log.push("back in " ~ ::?CLASS.^name); $r + 1' }
        when 'nextwith' { 'nextwith($x + 10); @log.push("never")' }
    }
}
sub class-chain(@kinds) {
    my $code = 'my @log; ';
    for @kinds.kv.reverse -> $kind, $i {
        $code ~= "my class C$i" ~ ($i < @kinds.end ?? " is C{$i + 1}" !! '') ~ ' { '
            ~ ($kind eq 'none' ?? '' !! 'method m($x) { @log.push(::?CLASS.^name ~ " " ~ $x); ' ~ body($kind) ~ ' }') ~ ' }; ';
    }
    EVAL $code ~ '-> $x { @log = (); my $r = C0.new.m($x); ($r, @log.join(", ")) }'
}
# What the chain does, worked out without any dispatch: the result and the log.
sub walk(@kinds, $i, $x, @log) {
    my $kind = @kinds[$i];
    return walk(@kinds, $i + 1, $x, @log) if $kind eq 'none';
    @log.push("C$i $x");
    my $next = $kind.ends-with('with') ?? $x + 10 !! $x;
    return $x if $kind eq 'stop';
    my $r = walk(@kinds, $i + 1, $next, @log);
    return $r if $kind.starts-with('next');
    @log.push("back in C$i");
    $r + 1
}

law 'callsame, nextsame, callwith and nextwith walk up the classes', @chains, -> @c {
    my &run = class-chain(@c);
    my @log;
    my $want = walk(@c, 0, 5, @log);
    my ($got, $trace) = run(5);
    ('result' => equal($got, $want), 'order' => same-str($trace, @log.join(', ')), 'a second call does the same' => same-str(run(5)[1], $trace)) };

my class Base         { method m($x) { $x * 2 }; method args(|c) { c.list.elems ~ ' ' ~ c.hash.keys.sort.join(',') } }
my class Sub is Base  { multi method m(Int $v) { nextsame }; multi method m(Str $v) { nextwith $v.Int }; method args(|c) { callsame } }
my class Star is Base { method args($a, :$n) { callwith($a, $a, :n($n), :more) } }
law 'a multi method passes on to the only method of the parent class', @ints, -> $x {
    ('nextsame' => equal(Sub.new.m($x), $x * 2), 'nextwith' => equal(Sub.new.m(~$x), $x * 2)) };
law 'callsame passes named arguments on, callwith only what it is given', pairs-of((0 .. 5).list, (0 .. 3).list, :n(40)), -> $k, $n {
    my %named = (^$n).map({ "k$_" => $_ });
    ('callsame' => same-str(Sub.new.args(|(1 .. $k), |%named), "$k " ~ %named.keys.sort.join(',')),
     'callwith' => same-str(Star.new.args($k, :n($n)), '2 more,n')) };

# nextcallee gives the code that callsame would run, or nothing at the end of the chain.
my class N0         { method m($x) { my &next = nextcallee; $x + (&next.defined ?? 1000 !! 1) } }
my class N1 is N0   { method m($x) { my &next = nextcallee; next(self, $x) * 2 } }
law 'nextcallee is the next method, and undefined after the last one', @ints, -> $x {
    ('last' => equal(N0.new.m($x), $x + 1), 'next' => equal(N1.new.m($x), ($x + 1) * 2)) };

law 'calling the parent method by its full name is the same as callsame', @ints, -> $x {
    my class P { method m($v) { $v + 1 } }
    my class Q is P { method m($v) { callsame() * 3 } }
    my class R is P { method m($v) { self.P::m($v) * 3 } }
    equal(Q.new.m($x), R.new.m($x)) && equal(Q.new.P::m($x), $x + 1) };

# The same walk when one method is wrapped, and after the wrapper is taken off.
my @log;
my class A      { method m { @log.push('A') } }
my class B is A { method m { @log.push('B'); nextsame } }
my class C is B { method m { @log.push('C'); nextsame } }
law 'a wrapper stands just before the method it wraps', (0 .. 2).list, -> $k {
    my @classes = C, B, A;
    @log = ();
    my &target = @classes[$k].^find_method('m', :local, :no_fallback);
    my $handle = &target.wrap(method (|) { @log.push('wrapper'); nextsame });
    C.new.m;
    my $wrapped = @log.join(' ');
    @log = ();
    &target.unwrap($handle);
    C.new.m;
    my @want = <C B A>;
    @want.splice($k, 0, 'wrapper');
    ('wrapped' => same-str($wrapped, @want.join(' ')), 'unwrapped' => same-str(@log.join(' '), 'C B A')) };
my class MA { method m($) { @log.push('A') } }
my class MB is MA {
    proto method m($) {*}
    multi method m(Int $) { @log.push('Int'); nextsame }
    multi method m(Any $) { @log.push('Any'); nextsame }
}
law 'a wrapped candidate of a multi method keeps the rest of the chain', <Int Any>, -> $which {
    @log = ();
    my &cand = MB.^lookup('m').candidates.first({ .signature.params[1].type.^name eq $which });
    my $handle = &cand.wrap(-> | { @log.push('wrapper'); callsame });
    MB.new.m(42);
    my $wrapped = @log.join(' ');
    $handle.restore;
    @log = ();
    MB.new.m(42);
    ('wrapped' => same-str($wrapped, $which eq 'Int' ?? 'wrapper Int Any A' !! 'Int wrapper Any A'), 'restored' => same-str(@log.join(' '), 'Int Any A')) };

law 'callsame and its kind need a dispatcher', <callsame nextsame callwith(1) nextwith(1)>, -> $call {
    ('in a sub' => throws-a({ EVAL 'sub f($n) { ' ~ $call ~ ' }; f(1)' }, X::NoDispatcher),
     'in no routine' => throws-a({ EVAL '{ ' ~ $call ~ ' }()' }, X::NoDispatcher)) };

done-laws;
