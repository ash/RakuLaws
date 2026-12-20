# Laws behind roast/S06-advanced/wrap.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ints  = flat small-ints(:max(9)), ints(:n(40));
my @lists = int-lists(:n(60));

law 'a wrapper that only says callsame or nextsame changes nothing', @ints, -> $x {
    my sub f($v) { $v * 3 + 1 }
    my sub g($v) { $v * 3 + 1 }
    &f.wrap(-> $ { callsame });
    &g.wrap(sub ($) { nextsame });
    ('callsame' => equal(f($x), $x * 3 + 1), 'nextsame' => equal(g($x), $x * 3 + 1)) };
law 'a wrapper that calls nothing replaces the sub', @ints, -> $x {
    my $ran = False;
    my sub f($v) { $ran = True; $v }
    &f.wrap(-> $v { $v - 1 });
    equal(f($x), $x - 1) && !$ran };
law 'wrappers run from the last one put on to the first', @lists, -> @l {
    my @log;
    my sub f { @log.push('f') }
    for @l.kv -> $i, $ { &f.wrap({ @log.push("in $i"); callsame; @log.push("out $i") }) }
    f();
    my @order = (^@l.elems).reverse;
    same-str(@log.join(', '), (|@order.map({ "in $_" }), 'f', |@order.reverse.map({ "out $_" })).join(', ')) };
law 'callwith changes the argument on the way in, the value on the way out', @lists, -> @l {
    my sub f($v) { $v * 10 }
    for @l -> $k { &f.wrap(-> $v { callwith($v + $k) - $k }) }
    equal(f(7), (7 + @l.sum) * 10 - @l.sum) };
law 'each wrapper closes over its own variables', @lists.grep(*.elems).list, -> @l {
    my sub f { '' }
    for @l -> $k { &f.wrap({ callsame() ~ "<$k>" }) }
    same-str(f(), @l.map({ "<$_>" }).join) };

# Wrappers put on and taken off in any order, against a plain list of those still on.
my @scripts = (^60).map({ [(^(1 + rnd(12))).map({ rnd(3) ?? -1 !! rnd(100) })].item }).eager.List;
law 'unwrap takes off that one wrapper, in whatever order', @scripts, -> @script {
    my sub f { 'f' }
    my @on;
    my $next = 0;
    my $ok = True;
    for @script -> $step {
        if $step < 0 || !@on {
            my $n = $next++;
            @on.push: $n => &f.wrap({ "$n " ~ callsame });
        }
        else { &f.unwrap(@on.splice($step % @on, 1)[0].value) }
        $ok &&= same-str(f(), (|@on.map(*.key).reverse, 'f').join(' '));
        last unless $ok;
    }
    $ok };
law 'is-wrapped says whether any wrapper is on', (0 .. 4).list, -> $n {
    my sub f { 1 }
    my $before = &f.is-wrapped;
    my @handles = (^$n).map({ &f.wrap({ callsame }) }).eager;
    my $on = &f.is-wrapped;
    &f.unwrap($_) for @handles;
    ('before' => !$before, 'on' => ?$on === ?$n, 'after' => !&f.is-wrapped) };
law 'restore on the handle is unwrap', @ints, -> $x {
    my sub f($v) { $v }
    my $h = &f.wrap(-> $v { callsame() + 1 });
    my $wrapped = f($x);
    $h.restore;
    ('wrapped' => equal($wrapped, $x + 1), 'restored' => equal(f($x), $x)) };
law 'a wrapper cannot be taken off twice', (1 .. 4).list, -> $n {
    my sub f { 1 }
    my @handles = (^$n).map({ &f.wrap({ callsame() + 1 }) }).eager;
    &f.unwrap(@handles[0]);
    throws-a({ &f.unwrap(@handles[0]) }) && equal(f(), $n) };

law 'every way to call a wrapped sub runs the wrapper', @ints, -> $x {
    my sub f($v) { $v }
    &f.wrap(-> $v { callsame() + 1 });
    my &g = &f;
    ('f()' => equal(f($x), $x + 1), '&f()' => equal(&f($x), $x + 1), 'another name' => equal(g($x), $x + 1),
     '.()' => equal(&f.($x), $x + 1), 'map' => alike((($x, $x).map(&f)).List, ($x + 1, $x + 1))) };
law 'a wrapper sees the positional and the named arguments and passes them on', pairs-of((0 .. 5).list, (0 .. 3).list, :n(40)), -> $k, $n {
    my sub f(*@p, *%n) { @p.elems ~ '/' ~ %n.keys.sort.join(',') }
    my $seen;
    &f.wrap(-> |c { $seen = c.list.elems ~ '/' ~ c.hash.keys.sort.join(','); callsame });
    my %named = (^$n).map({ "k$_" => $_ });
    my $r = f(|(1 .. $k), |%named);
    ('seen' => same-str($seen, $r), 'passed' => same-str($r, "$k/" ~ %named.keys.sort.join(','))) };
law 'a wrapped multi still chooses its candidate', @ints, -> $x {
    my multi f(Int $v) { "Int $v" }
    my multi f(Str $v) { "Str $v" }
    my $h = &f.wrap(-> $ { '(' ~ callsame() ~ ')' });
    my ($int, $str) = f($x), f(~$x);
    $h.restore;
    ('Int' => same-str($int, "(Int $x)"), 'Str' => same-str($str, "(Str $x)"), 'restored' => same-str(f($x), "Int $x")) };
law 'a wrapped candidate is wrapped for its own arguments only', @ints, -> $x {
    my multi f(Int $v) { "Int $v" }
    my multi f(Str $v) { "Str $v" }
    my $h = &f.candidates[0].wrap(-> $ { '(' ~ callsame() ~ ')' });
    my ($int, $str) = f($x), f(~$x);
    $h.restore;
    ('Int' => same-str($int, "(Int $x)"), 'Str' => same-str($str, "Str $x"), 'restored' => same-str(f($x), "Int $x")) };
law 'a wrapped method is wrapped for every object of the class', @ints, -> $x {
    my class C { has $.v; method twice { $!v * 2 } }
    my $before = C.new(v => $x);
    my $h = C.^find_method('twice').wrap(method { callsame() + 1 });
    my $wrapped = ($before.twice, C.new(v => $x + 1).twice);
    $h.restore;
    ('wrapped' => alike($wrapped, ($x * 2 + 1, ($x + 1) * 2 + 1)), 'restored' => equal($before.twice, $x * 2)) };
law 'a wrapped accessor still gives its container', @ints, -> $x {
    my class C { has $.v is rw }
    C.^find_method('v').wrap(sub ($obj, |) is rw { callsame });
    my $o = C.new(v => 0);
    $o.v = $x;
    equal($o.v, $x) };
law 'an exception goes out through every wrapper, and the wrappers stay', (0 .. 4).list, -> $n {
    my sub f { die 'inside' }
    my $left = 0;
    for ^$n { &f.wrap({ LEAVE $left++; callsame }) }
    my $message = exception-of({ f() }).message;
    ('message' => same-str($message, 'inside'), 'every wrapper was left' => equal($left, $n), 'still wrapped' => do { $left = 0; try f(); equal($left, $n) }) };

law 'a sub wrapped in a try block is wrapped after it, with temp before the wrap or without', <yyy x 5>, -> $w { my sub f { 'xxx' }; my sub g { 'xxx' }; my $was = f() ~ g(); try { &f.wrap({ $w }) }; try { temp &g.wrap({ $w }) }; ('before' => $was eq 'xxxxxx', 'wrap' => same-str(f(), $w), 'temp' => same-str(g(), $w)) };

done-laws;
