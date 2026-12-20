# Laws behind roast/S17-scheduler/at.t, in.t, every.t and basic.t: what holds of timers on the pool
# however busy the machine is. A timer may be late; it may not be early, nor run too often.
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent(2).add("S17-supply").Str;
use Test::Laws;
use Supplies;

my $pool  = $*SCHEDULER;
my $slack = .012; # a timer works in whole milliseconds, and each tick may be rounded

# Cue code that runs $n times, the given way; when each run was, how often :catch was called, and whether it came to $n.
sub ticks($n, $dies, *%how) { my $lock = Lock.new; my @at; my $caught = 0; my $end = Promise.new; my $start = now; my &note-it = { $lock.protect: { @at.push: now; try $end.keep if !$dies && @at == $n } };
    my $c = $dies ?? $pool.cue({ note-it(); die 'tick' }, |%how, :catch({ $lock.protect: { $caught++; try $end.keep if $caught == $n } })) !! $pool.cue(&note-it, |%how); await Promise.anyof($end, Promise.in(10)); $c.cancel; my ($a, $k) = $lock.protect: { ([@at], $caught) }; ($a.map(* - $start).List, $k, ?$end, $c) }
law ':every, alone, with :in or with :at, with or without :catch, goes on ticking, a death or not, and never too early', triples-of((^3).list, (True, False).list, (2, 5).list, :n(12)), -> $w, $dies, $n { my %how = $w == 0 ?? {} !! $w == 1 ?? %( in => .05 ) !! %( at => now + .05 ); my $delay = $w ?? .05 !! 0; my ($at, $caught, $all, $c) = ticks($n, $dies, :every(.02), |%how);
    ('goes on' => $all, 'runs' => +$at >= $n, 'caught' => !$dies || $caught >= $n, 'cancellation' => $c ~~ Cancellation, 'first' => $at[0] >= $delay - $slack, 'not too often' => so($at.sort.kv.map(-> $i, $t { $t >= $delay + $i * .02 - $slack - .002 * $i }).all)) };
law ':every of Inf runs once, at once, and not again', (1 .. 3).list, -> $ { my ($at, $, $all) = ticks(1, False, :every(Inf)); my $lock = Lock.new; my $n = 0; my $first = Promise.new; my $c = $pool.cue({ $lock.protect: { $n++; try $first.keep } }, :every(Inf)); in-time { await $first }; in-time { await Promise.in(.05) }; $c.cancel; $all && equal($lock.protect({ $n }), 1) };
law ':every of -Inf runs, and of NaN is refused', [1], -> $ { my ($at, $, $all) = ticks(1, False, :every(-Inf)); $all && throws-a({ $pool.cue({ ; }, :every(NaN)) }, X::Scheduler::CueInNaNSeconds) };
# The later one is cued first. Should the machine stand still just then they may change places, so one good try of four is enough;
# a scheduler that does not look at the time never has one.
sub in-order($how, $catch) { my $lock = Lock.new; my @log; my $end = Promise.new; my &say-it = -> $s { $lock.protect: { @log.push: $s; try $end.keep if @log == ($catch ?? 3 !! 2) } }; my $t = now; my &time = -> $d { $how eq 'in' ?? \(:in($d)) !! \(:at($t + $d)) };
    my @c = $pool.cue({ say-it('late') }, |time(.25)), $catch ?? $pool.cue({ say-it('early'); die 'x' }, :catch({ say-it('caught') }), |time(.02)) !! $pool.cue({ say-it('early') }, |time(.02)); my $at-once = $lock.protect: { @log.elems }; my $fast = now - $t < .015; await Promise.anyof($end, Promise.in(10)); .cancel for @c; (($at-once == 0 || !$fast), [@log]) }
law 'timers run by their times, not in the order they were cued, and :catch comes after its own run', pairs-of(<in at>, (True, False), :n(4)), -> $how, $catch { my @tries; for ^4 { @tries.push: in-order($how, $catch); last if @tries[*-1][1][*-1] eq 'late' }; my @last := @tries[*-1][1]; ('not at once' => so(@tries.map(*[0]).all), 'order' => alike(@last, [|($catch ?? <early caught> !! ('early',)), 'late'])) };
law 'what a cued block dies with goes to the uncaught handler', words-domain(:n(10)), -> $w { my $got = Promise.new; my $old = $pool.uncaught_handler; LEAVE { $pool.uncaught_handler = $old }; $pool.uncaught_handler = -> $e { try $got.keep($e) }; $pool.cue({ die "no $w" }); await Promise.anyof($got, Promise.in(10)); ?$got && same-str($got.result.message, "no $w") };
law 'a pool that has been given nothing has no load', (1, 2, 8).list, -> $n { my $s = ThreadPoolScheduler.new(max_threads => $n); $s.loads == 0 };

done-laws;
