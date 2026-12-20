# Laws behind roast/S17-lowlevel/lock.t and semaphore.t
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent(2).add("S17-supply").Str;
use Test::Laws;
use Supplies;

my @kinds = Lock, ::('Lock::Soft');
my @crowds = triples-of(@kinds, (1 .. 8), (1, 10, 200), :n(24));
sub crowd($threads, &code) { in-time { await (^$threads).map(-> $t { start { code($t) } }) } }

law 'protect gives the value of its code',     pairs-of(@kinds, (1 .. 20), :n(20)), -> $kind, $x { equal $kind.new.protect({ $x * 2 }), $x * 2 };
law 'protect lets go of the lock, also when its code dies', (@kinds X (True, False)).list, -> $kind, $dies {
    my $lock = $kind.new;
    my $e = exception-of { $lock.protect({ die 'oops' if $dies }) };
    # Another thread can have it now.
    ('error' => same($e.defined, $dies), 'free' => same(in-time({ await start { $lock.protect({ True }) } }), True), 'free here' => same($lock.protect({ 7 }), 7)) };
law 'a thread may lock again what it has locked', pairs-of(@kinds, (1 .. 6), :n(12)), -> $kind, $n {
    my $lock = $kind.new;
    sub deep($k) { $k ?? $lock.protect({ 1 + deep($k - 1) }) !! 0 }
    my $depth = deep($n);
    ('depth' => equal($depth, $n), 'free' => same(in-time({ await start { $lock.protect({ True }) } }), True)) };
law 'protect keeps a counter exact',           @crowds, -> $kind, $threads, $k {
    my $lock = $kind.new;
    my $count = 0;
    crowd $threads, { for ^$k { $lock.protect({ my $was = $count; $count = $was + 1 }) }; True };
    equal $count, $threads * $k };
law 'lock and unlock keep a counter exact',    @crowds, -> $kind, $threads, $k {
    my $lock = $kind.new;
    my $count = 0;
    crowd $threads, { for ^$k { $lock.lock; my $was = $count; $count = $was + 1; $lock.unlock }; True };
    equal $count, $threads * $k };
law 'what is done under one protect stays together', (|@crowds, |@kinds.map({ ($_, 2, 10000) })).list, -> $kind, $threads, $k {
    my $lock = $kind.new;
    my @log;
    my $text = '';
    crowd $threads, -> $t { $lock.protect({ for ^$k { @log.push($t); $text ~= chr(97 + $t) } }); True };
    ('text' => equal($text.chars, $threads * $k) && equal($text.comb.squish.elems, $threads), 'all' => equal(@log.elems, $threads * $k), 'together' => equal(@log.squish.elems, $threads)) };
law 'a condition wakes the one who waits for it', pairs-of(@kinds, (1 .. 10), :n(20)), -> $kind, $n {
    my $lock = $kind.new;
    my $changed = $lock.condition;
    my $turn = 0;
    # Two threads that take turns, n times each.
    my @log;
    in-time {
        await (0, 1).map(-> $me { start {
            for ^$n {
                $lock.protect: {
                    $changed.wait({ $turn == $me });
                    @log.push: $me;
                    $turn = 1 - $me;
                    $changed.signal_all;
                }
            }
        } });
        True };
    alike @log, [|((0, 1).Slip xx $n)] };
law 'wait lets others have the lock',          @kinds, -> $kind {
    my $lock = $kind.new;
    my $ready = $lock.condition;
    my ($waiting, $set) = False, False;
    my $woken = in-time {
        my $p = start { $lock.protect: { $waiting = True; $ready.wait: { $set }; 'woken' } };
        until $lock.protect({ $waiting }) { }
        $lock.protect: { $set = True; $ready.signal };
        await $p };
    same-str $woken, 'woken' };
law 'a condition comes only from a lock',      [1], -> $ { throws-a { Lock::ConditionVariable.new } };

law 'a semaphore gives out its permits and no more', (0 .. 10), -> $n {
    my $s = Semaphore.new($n);
    my @got = (^($n + 3)).map({ $s.try_acquire }).eager;
    $s.release;
    ('permits' => alike(@got, [|(True xx $n), |(False xx 3)]), 'after a release' => same($s.try_acquire, True), 'and then' => same($s.try_acquire, False)) };
law 'a semaphore of one keeps a counter exact', pairs-of((1 .. 8), (1, 10, 200), :n(16)), -> $threads, $k {
    my $s = Semaphore.new(1);
    my $count = 0;
    crowd $threads, { for ^$k { $s.acquire; my $was = $count; $count = $was + 1; $s.release }; True };
    equal $count, $threads * $k };
law 'a semaphore lets in at most as many as it has permits', pairs-of((1 .. 4), (1 .. 8), :n(24)), -> $permits, $threads {
    my $s = Semaphore.new($permits);
    my atomicint $inside = 0;
    my atomicint $crowded = 0;
    crowd $threads, { for ^50 { $s.acquire; $crowded⚛++ if ++⚛$inside > $permits; $inside⚛--; $s.release }; True };
    ('crowded' => equal(⚛$crowded, 0), 'all out' => equal(⚛$inside, 0)) };
law 'acquire waits for a release',             (1 .. 10), -> $n {
    my $s = Semaphore.new(0);
    my $p = start { $s.acquire for ^$n; 'through' };
    $s.release for ^($n - 1);
    my $before = $p.status;
    $s.release;
    ('before' => same($before, Planned), 'after' => same-str(in-time({ await $p }), 'through')) };

done-laws;
