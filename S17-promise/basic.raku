# Laws behind roast/S17-promise/basic.t and single-assignment.t
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent(2).add("S17-supply").Str;
use Test::Laws;
use Supplies;

my @values = 0, 1, 42, -7, '', 'kittens', True, False, 2.5, 1e0, Any, Int, (1, 2), [3, 4], {:5a};
my @reasons = ('glass', 'OH NOES', |words-domain(:n(40))).list;

law 'a new Promise is Planned and has no cause', [1], -> $ {
    my $p = Promise.new;
    ('status' => same($p.status, Planned), 'Bool' => !$p, 'cause' => throws-a { $p.cause }, X::Promise::CauseOnlyValidOnBroken) };
law 'keep(x) makes it Kept with the result x', @values, -> \x {
    my $p = Promise.new;
    $p.keep(x);
    ('status' => same($p.status, Kept), 'Bool' => ?$p, 'result' => $p.result === x, 'await' => (await $p) eqv x,
     'cause' => throws-a { $p.cause }, X::Promise::CauseOnlyValidOnBroken) };
law 'break(text) makes it Broken with that message', @reasons, -> $w {
    my $p = Promise.new;
    $p.break($w);
    ('status' => same($p.status, Broken), 'Bool' => ?$p, 'cause' => same-str($p.cause.message, $w), 'an Exception' => $p.cause ~~ Exception,
     'result' => same-str(exception-of({ $p.result }).?message // '', $w), 'await' => same-str(exception-of({ await $p }).?message // '', $w)) };
law 'break keeps the exception it is given',   @reasons, -> $w {
    my class X::Mine is Exception { has $.message }
    my $p = Promise.new;
    $p.break(X::Mine.new(message => $w));
    ('cause' => $p.cause ~~ X::Mine, 'await' => exception-of({ await $p }) ~~ X::Mine, 'message' => same-str($p.cause.message, $w)) };
law 'keep without a value is keep(True), break without one is break("Died")', [1], -> $ {
    my ($k, $b) = Promise.new xx 2;
    $k.keep; $b.break;
    ('status' => same($k.status, Kept) && same($b.status, Broken), 'Bool' => $k.Bool === True && ?$k && $b.Bool === True, 'keep' => same($k.result, True), 'break' => same-str($b.cause.payload, 'Died'),
     'kept' => same(Promise.kept.result, True), 'broken' => same-str(Promise.broken.cause.payload, 'Died')) };
law 'Promise.kept(x) is a new Promise with keep(x)', @values, -> \x { my $p = Promise.kept(x); ('status' => same($p.status, Kept), 'result' => $p.result eqv x) };
law 'Promise.broken(x) is a new Promise with break(x)', @reasons, -> $w {
    my $p = Promise.broken($w);
    ('status' => same($p.status, Broken), 'cause' => same-str($p.cause.payload, $w)) };

# Whatever is asked of a vow after the first time, the first time stands.
law 'only the first keep or break counts',     lists-of(<keep break>, :max(6)).grep(*.elems).list, -> @do {
    my $p = Promise.new;
    my $vow = $p.vow;
    my $refused = 0;
    for @do.kv -> $i, $what { $refused++ if exception-of({ $vow."$what"("time $i") }) ~~ X::Promise::Resolved }
    ('status' => same($p.status, @do[0] eq 'keep' ?? Kept !! Broken),
     'value' => same-str($p.status ~~ Kept ?? $p.result !! $p.cause.Str, 'time 0'), 'refused' => equal($refused, @do - 1)) };
law 'the one who took the vow decides',        <keep break vow>, -> $what {
    my $p = Promise.new;
    my $vow = $p.vow;
    my $error = exception-of { $p."$what"() };
    ('refused' => $error ~~ X::Promise::Vowed, 'still planned' => same($p.status, Planned), 'the vow works' => do { $vow.keep(5); $p.result == 5 }) };
law 'a settled Promise cannot be kept or broken again', (<keep break> X <keep break>).list, -> $first, $second {
    my $p = Promise.new;
    $p."$first"('x');
    throws-a { $p."$second"('y') } };
law 'of many threads that take turns to keep it, one succeeds', (1 .. 8), -> $n {
    my $p = Promise.new;
    my $vow = $p.vow;
    my @won = in-time({ await (^$n).map(-> $i { start { (try { $vow.keep($i); True }) ?? $i !! -1 } }) }).grep(* >= 0);
    ('winners' => equal(@won.elems, 1), 'result' => equal($p.result, @won[0])) };

law 'await of a list gives the results in its order', lists-of(0 .. 20), -> @a {
    my @p = Promise.new xx @a;
    start { for @p.keys.reverse { @p[$_].keep(@a[$_]) } };
    alike in-time({ [await @p] }), [|@a] };
law 'the constructors of a subclass make the subclass', <start in at anyof allof kept broken>, -> $how {
    my class Meow is Promise { }
    my $p = do given $how {
        when 'start' { Meow.start({ 1 }) }
        when 'in'    { Meow.in(0) }
        when 'at'    { Meow.at(now) }
        when 'kept' | 'broken' { Meow."$how"(1) }
        default      { Meow."$how"(Promise.kept) }
    }
    ('itself' => $p ~~ Meow, 'then' => $p.then({ 1 }) ~~ Meow) };
law 'a Promise is not its status',             (Planned, Kept, Broken), -> $s { (Promise.new ~~ $s) === False };
law 'await wants something to wait for',       (42, 'x', 1.5), -> $x { throws-a { await $x } };

done-laws;
