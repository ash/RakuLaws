# Laws behind roast/S17-promise/lock-async.t, lock-async-stress.t and lock-async-stress2.t
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent(2).add("S17-supply").Str;
use Test::Laws;
use Supplies;

sub settled($p) { await Promise.anyof($p, Promise.in(5)) unless $p; $p.status }

law 'an async lock that is not held cannot be unlocked', (0 .. 5), -> $n {
    my $lock = Lock::Async.new;
    for ^$n { await $lock.lock; $lock.unlock }
    throws-a { $lock.unlock }, X::Lock::Async::NotLocked };
law 'the first lock is kept at once, the others wait', (1 .. 10), -> $n {
    my $lock = Lock::Async.new;
    my @p = $lock.lock xx $n;
    alike [@p.map(*.status)], [Kept, |(Planned xx $n - 1)] };
law 'each unlock lets in the next in line, and no other', (1 .. 10), -> $n {
    my $lock = Lock::Async.new;
    my @p = $lock.lock xx $n;
    my @wrong;
    for 1 ..^ $n -> $i {
        $lock.unlock;
        @wrong.push: $i unless settled(@p[$i]) ~~ Kept && @p.skip($i + 1).map(*.status).all === Planned;
    }
    $lock.unlock;
    ('in turn' => alike(@wrong, []), 'free again' => same($lock.lock.status, Kept)) };
law 'protect returns the value of its code',   (1 .. 20), -> $x { equal Lock::Async.new.protect({ $x * 2 }), $x * 2 };
law 'protect releases the lock, also when its code dies', (True, False), -> $dies {
    my $lock = Lock::Async.new;
    my $e = exception-of { $lock.protect({ $dies ?? die('oops') !! 1 }) };
    ('error' => same($e.defined, $dies), 'free' => same($lock.lock.status, Kept)) };
law 'protect keeps a counter exact',           pairs-of((1 .. 8), (1, 10, 100), :n(20)), -> $threads, $k {
    my $lock = Lock::Async.new;
    my $count = 0;
    in-time { await (^$threads).map({ start { for ^$k { $lock.protect: { my $was = $count; $count = $was + 1 } } } }); True };
    equal $count, $threads * $k };
law 'lock and unlock keep a counter exact',    pairs-of((1 .. 8), (1, 10, 100), :n(20)), -> $threads, $k {
    my $lock = Lock::Async.new;
    my $count = 0;
    in-time { await (^$threads).map({ start { for ^$k { await $lock.lock; my $was = $count; $count = $was + 1; $lock.unlock } } }); True };
    equal $count, $threads * $k };
law 'only one is inside, also when it waits inside', (2 .. 8), -> $threads {
    my $lock = Lock::Async.new;
    my atomicint $inside = 0;
    my atomicint $crowded = 0;
    in-time { await (^$threads).map({ start { for ^5 { $lock.protect: { $crowded⚛++ if ++⚛$inside > 1; await start { 1 }; $inside⚛-- } } } }); True };
    equal ⚛$crowded, 0 };

done-laws;
