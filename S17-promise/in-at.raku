# Laws behind roast/S17-promise/in.t and at.t
# Not covered: that a timer is not late, which depends on the load.
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent(2).add("S17-supply").Str;
use Test::Laws;
use Supplies;

# now and the timer may read different clocks, so a timer may seem a little early.
my $slack = .005;

law 'in(t) is kept with True, and not before t', (.01, .02, .03, .05, .08), -> $t {
    my $start = now;
    my $p = Promise.in($t);
    my $result = in-time { await $p };
    ('time' => now - $start >= $t - $slack, 'result' => same($result, True), 'status' => same($p.status, Kept)) };
law 'at(t) is kept with True, and not before t', (.01, .02, .03, .05, .08), -> $t {
    my $start = now;
    my $p = Promise.at($start + $t);
    my $result = in-time { await $p };
    ('time' => now - $start >= $t - $slack, 'result' => same($result, True)) };
law 'a far timer is still Planned',            (60, 3600), -> $t { ('in' => same(Promise.in($t).status, Planned), 'at' => same(Promise.at(now + $t).status, Planned)) };
law 'a time that has passed is kept at once',  (0, -.5, -1, -1000), -> $t {
    ('in' => same(in-time({ await Promise.in($t) }), True), 'at' => same(in-time({ await Promise.at(now + $t) }), True),
     'then' => same(in-time({ await Promise.in($t).then({ 'ran' }) }), 'ran')) };
law 'then runs after the time',                (.01, .02, .03), -> $t {
    my $start = now;
    in-time({ await Promise.in($t).then({ now }) }) - $start >= $t - $slack };
law 'many timers can be waited for together',  (10, 100), -> $n {
    equal in-time({ (await (^$n).map({ start { await Promise.in(.001 * ($_ % 20)); 1 } })).sum }), $n };

done-laws;
