# Laws behind roast/S17-scheduler/basic.t, at.t, in.t, every.t and times.t
# Not covered: how often :every runs in a given time, the order of timers, and loads, which depend on the clock or the load; the uncaught handler of the thread pool.
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent(2).add("S17-supply").Str;
use Test::Laws;
use Supplies;

my $here = CurrentThreadScheduler.new;
my $pool = $*SCHEDULER;

law 'both schedulers are Schedulers',          ($here, $pool), -> $s { $s ~~ Scheduler };

# The current thread: everything has happened when cue returns.
law 'the current thread runs the code at once', (1 .. 20), -> $n {
    my @log;
    for ^$n -> $i { $here.cue: { @log.push: $i } }
    alike @log, [^$n] };
law ':times runs the code so many times at once', (1 .. 20), -> $n { my $ran = 0; $here.cue({ $ran++ }, :times($n)); equal $ran, $n };
law ':in and :at on the current thread wait and then run', pairs-of(<in at>, (0, .01, .02, -1), :n(12)), -> $how, $t {
    my $start = now;
    my $ran;
    $here.cue({ $ran = now }, |($how eq 'in' ?? \(:in($t)) !! \(:at($start + $t))));
    ('ran' => $ran.defined, 'not before' => ($ran // 0) - $start >= $t - .005) };
law ':catch gets what the code dies with, and only then', pairs-of(words-domain(:n(20)), (True, False), :n(30)), -> $w, $dies {
    my @caught;
    $here.cue({ die $w if $dies }, :catch({ @caught.push: .message }));
    alike @caught, [$w xx +$dies] };
law ':catch with :times goes on after a death', (1 .. 10), -> $n {
    my ($ran, $caught) = 0, 0;
    $here.cue({ $ran++; die 'x' }, :times($n), :catch({ $caught++ }));
    ('caught' => ?$caught, 'ran' => ?$ran) };
law 'the handler for what nobody catches',     words-domain(:n(20)), -> $w {
    my $s = CurrentThreadScheduler.new;
    my @caught;
    $s.uncaught_handler = -> $e { @caught.push: $e.message };
    $s.cue: { die $w };
    alike @caught, [$w] };
law 'what cue returns can be cancelled',       (\(), \(:times(2)), \(:in(0))), -> $how { my $c = $here.cue({ ; }, |$how); $c.cancel; $c.can('cancel').elems > 0 };
law 'the current thread has no load',          [1], -> $ { $here.loads == 0 };

# The thread pool: wait for a run, never for a time.
law 'the pool runs the code once',             (1 .. 10), -> $n {
    my $c = Channel.new;
    for ^$n -> $i { $pool.cue: { $c.send: $i } }
    alike in-time({ (^$n).map({ $c.receive }).eager.Bag }), (^$n).Bag };
law ':times on the pool runs the code so many times', (1 .. 12), -> $n {
    my $c = Channel.new;
    my $cancellation = $pool.cue({ $c.send: 'run' }, :times($n));
    my $runs = in-time { (^$n).map({ $c.receive }).elems };
    # Were there one run too many, it would likely be here by now.
    await Promise.in(.01);
    ('runs' => equal($runs, $n), 'no more' => $c.poll === Nil, 'a Cancellation' => $cancellation ~~ Cancellation) };
law ':in and :at on the pool do not run before the time', pairs-of(<in at>, (0, .01, .02, .04), :n(16)), -> $how, $t {
    my $start = now;
    my $ran = Promise.new;
    $pool.cue({ $ran.keep(now) }, |($how eq 'in' ?? \(:in($t)) !! \(:at($start + $t))));
    in-time({ await $ran }) - $start >= $t - .005 };
law ':every runs the code again and again until cancelled', (1 .. 8), -> $n {
    my $c = Channel.new;
    my $cancellation = $pool.cue({ $c.send: 'run' }, :every(.003));
    my $runs = in-time { (^$n).map({ $c.receive }).elems };
    $cancellation.cancel;
    equal $runs, $n };
law ':every with :times stops by itself',      (2 .. 8), -> $n {
    my $c = Channel.new;
    $pool.cue({ $c.send: 'run' }, :every(.002), :times($n));
    my $runs = in-time { (^$n).map({ $c.receive }).elems };
    await Promise.in(.015);
    ('runs' => equal($runs, $n), 'no more' => $c.poll === Nil) };
law ':every with :stop stops when told',       (1 .. 8), -> $n {
    my atomicint $runs = 0;
    my $asked = Promise.new;
    $pool.cue({ $runs⚛++ }, :every(.002), :stop({ if ⚛$runs >= $n { try $asked.keep; True } else { False } }));
    in-time { await $asked };
    await Promise.in(.01);
    equal ⚛$runs, $n };
law ':catch on the pool gets what the code dies with', pairs-of(words-domain(:n(20)), (\(), \(:in(0)), \(:times(1))), :n(20)), -> $w, $how {
    my $caught = Promise.new;
    $pool.cue({ die $w }, |$how, :catch(-> $e { $caught.keep: $e.message }));
    same-str in-time({ await $caught }), $w };
law 'a cancelled timer does not run',          (1 .. 5), -> $n {
    my atomicint $runs = 0;
    .cancel for (^$n).map({ $pool.cue({ $runs⚛++ }, :in(60)) }).eager;
    equal ⚛$runs, 0 };

law 'a time of -Inf is now',                   pairs-of(($here, $pool), <in at>, :n(8)), -> $s, $how {
    my $ran = Promise.new;
    $s.cue({ $ran.keep }, |%($how => -Inf));
    same in-time({ await $ran }), True };
law 'a time of Inf is never',                  pairs-of(($here, $pool), <in at>, :n(8)), -> $s, $how {
    my atomicint $runs = 0;
    $s.cue({ $runs⚛++ }, |%($how => Inf));
    await Promise.in(.005);
    equal ⚛$runs, 0 };
law 'a time of NaN is an error',               pairs-of(($here, $pool), <in at>, :n(8)), -> $s, $how {
    throws-a { $s.cue({ ; }, |%($how => NaN)) }, X::Scheduler::CueInNaNSeconds };
law ':in and :at exclude each other',          ($here, $pool), -> $s {
    ('in, at' => throws-a({ $s.cue({ ; }, :in(1), :at(now + 2)) }), 'every, in, at' => throws-a({ $s.cue({ ; }, :every(.1), :in(1), :at(now + 2)) }),
     'in, at, catch' => throws-a({ $s.cue({ ; }, :in(1), :at(now + 2), :catch({ ; })) }),
     'every, times, stop' => throws-a({ $s.cue({ ; }, :every(.1), :times(10), :stop({ True })) })) };
law 'the current thread refuses :every',       [1], -> $ { throws-a { $here.cue({ ; }, :every(1)) } };

done-laws;
