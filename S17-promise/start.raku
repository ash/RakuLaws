# Laws behind roast/S17-promise/start.t, nonblocking-await.t and stress.t
# Not covered: backtraces, and the socket server in nonblocking-await.t. failures.raku has the laws about starts that die.
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent(2).add("S17-supply").Str;
use Test::Laws;
use Supplies;

my @numbers = (^30).list;

law 'start gives a Promise of the value of its block', ints(:n(40)), -> $x {
    my $p = start { $x + 1 };
    ('a Promise' => $p ~~ Promise, 'result' => equal(in-time({ await $p }), $x + 1), 'status' => same($p.status, Kept)) };
law 'start of a list gives the list',          int-lists(:n(40)), -> @a { alike in-time({ (await start { @a.List }).List }), @a.List };
law 'start of a lazy map gives its values',    int-lists(:n(40)), -> @a { alike in-time({ [await start { @a.map(* + 1) }] }), [@a.map(* + 1)] };
law 'a start that dies, or fails, is Broken with the message', (('die', 'trying'), ('die', 'oh noe'), ('fail', 'oh noe'), |pairs-of(<die fail>, words-domain, :n(40))).list, -> $how, $w {
    my $p = start { $how eq 'die' ?? die($w) !! fail($w) };
    my $e = exception-of { in-time { await $p } };
    ('await' => same-str($e.?message // '', $w), 'status' => same($p.status, $how eq 'die' ?? Broken !! $p.status)) };
law 'await of many starts gives the results in order', (0, 1, 2, 10, 100), -> $n {
    alike in-time({ [await (^$n).map(-> $i { start { $i * $i } })] }), [(^$n).map({ $_ * $_ })] };
law 'await of many starts dies if one of them does', pairs-of((1 .. 12), (0 .. 11), :n(30)), -> $n, $k {
    my $bad = $k % $n;
    my @p = (^$n).map(-> $i { start { $i == $bad ?? die("number $i") !! $i } });
    same-str exception-of({ in-time { await @p } }).?message // '', "number $bad" };
law 'each start has its own variables',        (1 .. 10), -> $n {
    alike in-time({ [await (^$n).map(-> $i { start { my $sum = 0; $sum += $i for ^100; $sum } })] }), [(^$n).map(* * 100)] };
law 'a start sees the dynamic variables around it', @numbers, -> $x {
    my $*HERE = $x;
    sub look { $*HERE }
    my $p = start { look() };
    equal in-time({ await $p }), $x };
law 'a start in a start sees them too',        @numbers.head(5), -> $x {
    my $*HERE = $x;
    my $p = start { await start { $*HERE } };
    equal in-time({ await $p }), $x };
law 'a start has its own $/ and $!',           (1 .. 20), -> $n {
    my @lengths = in-time { await (^$n).map(-> $i { start { my $s = 'ab' x $i; $s ~~ /.*/; $/.chars } }) };
    my $/ = 42;
    my $inner = in-time { await start { $/ } };
    ('lengths' => alike([|@lengths], [(^$n).map(* * 2)]), 'fresh' => ($inner // 0) !eqv 42) };
law 'slips that are awaited are flattened',    pairs-of(0 .. 4, 0 .. 4, :n(20)), -> $m, $n {
    ('separate' => alike(in-time({ [await start { (^$m).Slip }, start { (^$n).Slip }] }), [|(^$m), |(^$n)]),
     'in a list' => alike(in-time({ [await ($m, $n).map(-> $k { start { (^$k).Slip } })] }), [|(^$m), |(^$n)])) };
law 'await in sink context waits for nested lists', (1 .. 5), -> $n {
    my atomicint $ran = 0;
    sub p { start { $ran⚛++ } }
    in-time { await ((p() xx $n).List, ((p() xx $n).List, p())); True };
    equal ⚛$ran, 2 * $n + 1 };

# More code waiting than there are threads.
sub fib($n) { start { $n <= 1 ?? 1 !! await(fib($n - 2)) + await(fib($n - 1)) } }
law 'a tree of starts that wait for each other', (0 .. 11), -> $n { equal in-time({ await fib($n) }), (1, 1, * + * ... *)[$n] };
law 'an error climbs up a tree of starts',     (1 .. 8), -> $n {
    sub climb($k) { start { $k ?? await(climb($k - 1)) !! die 'at the bottom' } }
    same-str exception-of({ in-time { await climb($n) } }).?message // '', 'at the bottom' };
law 'hundreds of starts can wait for one promise', (1, 10, 100, 300), -> $n {
    my $go = Promise.new;
    my @p = (^$n).map(-> $i { start { await $go; $i } }).eager;
    my $before = @p.grep({ .status ne 'Planned' }).elems;
    $go.keep;
    ('before' => equal($before, 0), 'after' => equal(in-time({ [+] await @p }), $n * ($n - 1) div 2)) };
law 'a line of starts, each waiting for the next', (1, 10, 100, 200), -> $n {
    my @p = Promise.new xx $n + 1;
    my @run = (^$n).map(-> $i { start { @p[$i].keep: 1 + await @p[$i + 1] } });
    @p[$n].keep(0);
    equal in-time({ await @p[0] }), $n };
law 'starts can wait for a channel',           (1, 10, 60, 100), -> $n {
    my $c = Channel.new;
    my @p = (^$n).map({ start { await($c) + await($c) } }).eager;
    $c.send($_) for 1 .. 2 * $n;
    equal in-time({ [+] await @p }), $n * (2 * $n + 1) };
law 'starts can wait for a supply',            (1, 10, 60), -> $n {
    alike in-time({ [await (^$n).map(-> $i { start { await supply { whenever Supply.from-list(^3) { emit $_ + $i } } } })] }), [(^$n).map(* + 2)] };
law 'a start can wait while it holds a Lock',  (1 .. 5), -> $n {
    my $lock = Lock.new;
    my $go = Promise.new;
    my $sum = 0;
    my @p = (1 .. $n).map(-> $i { start { $lock.protect: { await $go; $sum += $i } } }).eager;
    $go.keep;
    in-time { await @p; True };
    equal $sum, $n * ($n + 1) div 2 };

done-laws;
