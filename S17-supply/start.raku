# Laws behind roast/S17-supply/start.t, throttle.t and interval.t
# Not covered: how far apart interval and throttle(n, seconds) emit, which depends on the clock; throttle(:control, :status).
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent.Str;
use Test::Laws;
use Supplies;

my @lists = int-lists(:n(40)).grep(*.elems).list;

# What the supplies or promises in a list come to, waiting at most five seconds for all of them.
sub results(@parts) {
    my @p = @parts.map({ $_ ~~ Supply ?? .Promise !! $_ });
    my $all = Promise.allof(@p);
    await Promise.anyof($all, Promise.in(5)) unless $all;
    die 'not finished within five seconds' unless $all;
    @p.map(*.result).eager.Array
}

law 'start(f) emits for each value a supply of f of it', @lists, -> @a {
    my @s = emitted(Supply.from-list(@a).start({ $_ * 10 }));
    ('supplies' => ?(@s.all ~~ Supply), 'values' => alike(results(@s), [@a.map(* * 10)])) };
law 'start(f) does not wait for the values before', (2 .. 8), -> $n {
    # The first one waits for a promise that the last one keeps.
    my $last = Promise.new;
    my @s = emitted(Supply.from-list(^$n).start({ $_ == $n - 1 ?? $last.keep !! $_ == 0 ?? await($last) !! Nil; $_ }));
    alike results(@s), [^$n] };
law 'start(f).migrate follows the newest',     @lists, -> @a {
    # Only one value, so there is nothing to race with.
    alike emitted(Supply.from-list((@a[0],)).start(* + 1).migrate), [@a[0] + 1] };
law 'throttle(n, f) runs f once for every value', pairs-of(@lists, 1 .. 4, :n(40)), -> @a, $n {
    alike results(emitted(Supply.from-list(@a).throttle($n, { $_ * 10 }))).Bag, @a.map(* * 10).Bag };
law 'throttle(n, f) runs at most n at once',   pairs-of((5 .. 25), 1 .. 4, :n(25)), -> $k, $n {
    my atomicint $running = 0;
    my atomicint $over = 0;
    my @p = emitted(Supply.from-list(^$k).throttle($n, { $over⚛++ if ++⚛$running > $n; my $x = (^200).sum; $running⚛--; $_ }));
    ('all ran' => alike(results(@p).Bag, (^$k).Bag), 'over the limit' => equal(⚛$over, 0)) };
law 'throttle(1, f) keeps the order',          @lists, -> @a { alike results(emitted(Supply.from-list(@a).throttle(1, { $_ }))), [|@a] };
law 'throttle of nothing is done',              [2], -> $n {
    alike emitted(Supply.from-list(()).throttle($n, { $_ })), [] };
law 'throttle(n, seconds) loses nothing and keeps the order', pairs-of(@lists, 1 .. 4, :n(30)), -> @a, $n {
    alike emitted(Supply.from-list(@a).throttle($n, .002)), [|@a] };
law 'interval counts from 0',                  (1 .. 12), -> $n {
    ('interval' => alike(emitted(Supply.interval(.002).head($n)), [^$n]),
     'with a delay' => alike(emitted(Supply.interval(.002, .003).head($n)), [^$n])) };
law 'each tap of an interval counts from 0',   (1 .. 5), -> $n {
    my $s = Supply.interval(.002);
    alike [emitted($s.head($n)), emitted($s.head($n))], [[^$n], [^$n]] };

done-laws;
