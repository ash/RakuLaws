# Laws behind roast/S17-supply/comb.t, split.t, interval.t, throttle.t, minmax.t, produce.t, reduce.t, basic.t, act.t,
# Seq.t, list.t, sort.t and collate.t: limits of every kind, a scheduler of one's own, and type objects.
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent.Str;
use Test::Laws;
use Supplies;

my @lists  = int-lists(:n(40));
my @pieces = lists-of(('a', 'b', 'bc', ' ', '  ', 'a1', '2', 'b3 ', ' c', 'Ж', 'é1', '', 'aab', 'x y z'), :n(45));
my @some   = @pieces.grep(*.elems).List;
my @schedulers = ThreadPoolScheduler.new, CurrentThreadScheduler.new;

# ---- comb ----
law 'comb with a limit of Inf, * or a large number has no limit', pairs-of(@pieces, ('a', 'b', /<[ab]>/, /.**3/, 2), :n(100)), -> @p, $what { my @want = @p.join.comb($what); |(|gives(@p, *.comb($what, Inf), @want), |gives(@p, *.comb($what, *), @want), |gives(@p, *.comb($what, 1000), @want)) };
law 'comb(regex, n) is the first n of comb(regex)', triples-of(@pieces, (/<[ab]>/, /.**3/, /../, /\w\d/), (0 .. 4), :n(120)), -> @p, $r, $n { gives @p, *.comb($r, $n), @p.join.comb($r).head($n) };
law 'comb(n) for n below 1 gives the characters', pairs-of(@pieces, (1, 0, -1, -7)), -> @p, $n { gives @p, *.comb($n), @p.join.comb };
law 'comb(:!match) is comb, and comb(:match) gives the same texts', triples-of(@pieces, (/<[ab]>/, /./, /.**3/, /\d/), (1, 3, 10, Inf)), -> @p, $r, $n { my @want = @p.join.comb($r); my @cut = $n == Inf ?? @want !! @want.head($n); my @m = emitted(Supply.from-list(@p).comb($r, :match)); my @n = emitted(Supply.from-list(@p).comb($r, $n, :match));
    (|gives(@p, *.comb($r, :!match), @want), 'limit' => alike(emitted(Supply.from-list(@p).comb($r, $n, :!match)), [|@cut]), 'Match' => alike([@m.map(~*)], [|@want]), 'Match, limit' => alike([@n.map(~*)], [|@cut])) };

# ---- split ----
# :skip-empty is asked here of Roast's own words only; strings.raku has the law for any words, which Rakudo breaks.
my @source = <old dog jumpso oover the foxo>;
my @needles = ('a', 'b', ' ', /<[ab]>/, /\d/, /'b'/);
law 'split with a limit of Inf, * or "Inf" has no limit, and a string is a number', pairs-of(@some, @needles), -> @p, $s { my @want = @p.join.split($s); my &cut = -> |c { alike(emitted(Supply.from-list(@p).split($s, |c)), [|@want]) };
    ('Inf' => cut(Inf), '*' => cut(*), '"Inf"' => cut('Inf'), '1000' => cut(1000), '"1000"' => cut('1000'), ':!skip-empty' => cut(:!skip-empty)) };
law 'split with a limit below 1 gives nothing',   triples-of(@some, @needles, (0, -1, -Inf, '0', '-1', '-Inf')), -> @p, $s, $n { gives @p, *.split($s, $n), () };
law 'split with a limit, a regex and :skip-empty: the first that are not empty', (|triples-of(@some, @needles, (1 .. 5)), |(('o', /o/) X (1 .. 10)).map({ (@source, .[0], .[1]) })).List, -> @p, $s, $n { my @all = @p.join.split($s); my $other = @p.join(' ') ne @source.join(' '); (|gives(@p, *.split($s, $n), @all.head($n)), 'string' => alike(emitted(Supply.from-list(@p).split($s, ~$n)), [|@all.head($n)]), '!skip' => alike(emitted(Supply.from-list(@p).split($s, $n, :!skip-empty)), [|@all.head($n)]),
    'skip' => $other || alike(emitted(Supply.from-list(@p).split($s, $n, :skip-empty)), [|@all.grep(*.chars).head($n)]), 'skip, no limit' => $other || alike(emitted(Supply.from-list(@p).split($s, :skip-empty)), [|@all.grep(*.chars)])) };

# ---- interval, on a clock turned by hand ----
class NoCancel { method cancel { } }
class HandClock does Scheduler { has @.jobs; has $.time = 0;
    method cue(&code, :$every, :$in = 0, *%other) { my %job = :&code, :due($!time + $in), :$every, :on; @!jobs.push: %job; NoCancel.new }
    method loads { 0 }
    method turn($by) { $!time += $by; for @!jobs -> %j { while %j<on> && %j<due> <= $!time { %j<code>(); if %j<every> { %j<due> += %j<every> } else { %j<on> = False } } } } }
law 'interval ticks by the scheduler it is given, from 0, after the delay', triples-of((1, 2, 0.5).list, (0, 1, 2, 2.5).list, ((4.5,), (1, 1, 1.25), (0.25, 7)).list), -> $every, $delay, @turns { my $clock = HandClock.new; my @got; my $s = $delay ?? Supply.interval($every, $delay, :scheduler($clock)) !! Supply.interval($every, :scheduler($clock)); my $tap = $s.tap: { @got.push: $_ }; my $first = @got.elems; my $t = 0; my @parts;
    for @turns -> $by { $clock.turn($by); $t += $by; my $n = $t < $delay ?? 0 !! (($t - $delay) / $every).floor + 1; @parts.push: "at $t" => alike(@got.List, (^$n).List) }; ('before the clock moves' => $first == 0, |@parts) };
law 'a tiny, zero or negative period counts from 0 all the same', (.0001, .00001, 0, -1, -100).list, -> $t { CONTROL { when CX::Warn { .resume } }; my @got; in-time { react { whenever Supply.interval($t) { @got.push: $_; done if $_ == 5 } } }; alike @got, [0 .. 5] };

# ---- throttle with a control and a status ----
law 'throttle with a limit of 0 holds everything until the control supply gives a limit', triples-of((0 .. 12).list, (1 .. 5).list, (True, False).list, :n(130)), -> $k, $n, $twice { my ($control, $status) = Supplier.new, Supplier.new; my $told = Promise.new; my %last; $status.Supply.tap: { if .<id> eq 'done' { %last = %$_; try $told.keep } };
    my atomicint $inside = 0; my atomicint $over = 0; my atomicint $ran = 0; my @seen; my $end = Promise.new;
    (1 .. $k).Supply.throttle(0, { $ran⚛++; $over⚛++ if ++⚛$inside > $n; my $x = (^200).sum; $inside⚛--; $_ * 10 }, :$control, :$status).tap: { @seen.push: .result }, done => { $end.keep };
    my $held = ⚛$ran == 0 && @seen == 0; if $k > 0 { $control.emit: "limit: 0" if $twice; $held &&= ⚛$ran == 0; $control.emit: "limit: $n" }
    await Promise.anyof(Promise.allof($end, $told), Promise.in($k ?? 10 !! 1));
    ('held' => $held, 'done' => ?$end && ?$told, 'values' => alike(@seen.Bag, (1 .. $k).map(* * 10).Bag), 'in order, one at a time' => $n > 1 || alike(@seen.List, (1 .. $k).map(* * 10).List), 'at once' => equal(⚛$over, 0), |($k == 0 ?? () !! ('allowed' => equal(%last<allowed>, $n), 'limit' => equal(%last<limit>, $n), 'emitted' => equal(%last<emitted>, $k), 'bled' => equal(%last<bled>, 0), 'buffered' => equal(%last<buffered>, 0), 'running' => equal(%last<running>, 0)))) };

# ---- folding ----
# The smallest and the largest so far, each time one of them changes.
sub growing(@a, &key) { my ($lo, $hi, @out); for @a -> $x { if !@out { $lo = $hi = $x } elsif key($x) before key($lo) { $lo = $x } elsif key($x) after key($hi) { $hi = $x } else { next }; @out.push: ($lo<>, $hi<>) }; @out }
law 'minmax(key) emits the range so far whenever it grows', (([flat 'a' .. 'e', 'A' .. 'E'], *.uc), ([reverse(flat 'a' .. 'e', 'A' .. 'E')], *.lc), |pairs-of(lists-of(<a B c D e A b C d E>.list, :max(9), :n(60)), (*.uc, *.lc, *.ord, *.Str), :n(120))).List, -> @a, &key { gives @a, { .minmax(&key).map({ (.min, .max) }) }, growing(@a, &key) };
my @counted = lists-of((%(a => 1, b => 2), %(c => 42, b => 2), %(a => 12, e => 10), %(a => 3), %()).list, :max(6), :n(30)).grep(*.elems).List;
sub added(@h) { my %sum; for @h -> %h { %sum{.key} += .value for %h.pairs }; %sum.grep(*.value).Hash }
law 'produce and reduce with (+) count the keys of all the hashes so far', @counted, -> @h { my @p = emitted-live(@h, *.produce(&infix:<(+)>)); my @r = emitted-live(@h, *.reduce(&infix:<(+)>)); my &plain = { .hash.map({ .key => +.value }).Hash };
    ('how many' => equal(+@p, +@h) && equal(+@r, 1), 'first' => alike(plain(@p[0]), plain(@h[0])), 'produce' => so((1 ..^ @h).map(-> $i { @p[$i] ~~ Bag && plain(@p[$i]) eqv added(@h.head($i + 1)) }).all), 'reduce' => (@h == 1 || @r[0] ~~ Bag) && alike(plain(@r[0]), @h == 1 ?? plain(@h[0]) !! added(@h))) };

# ---- taps ----
law 'closing a tap gives True, and it gets no more', (0 .. 6).list, -> $n { my $s = Supplier.new; my (@a, @b); my $t1 = $s.Supply.tap: { @a.push: $_ }; my $t2 = $s.Supply.tap: { @b.push: $_ }; $s.emit($_) for ^$n; my $c1 = $t1.close; $s.emit('x'); my $c2 = $t2.close; $s.emit('y'); $c1 === True && $c2 === True && alike(@a, [^$n]) && alike(@b, [|(^$n), 'x']) };
law 'the done of act and tap runs at done and not before', pairs-of(<act tap>, 0 .. 5, :n(12)), -> $how, $n { my $s = Supplier.new; my $done = 0; my @seen; $s.Supply."$how"({ @seen.push: $done }, done => { $done++ }); my @before; for ^$n { $s.emit: $_; @before.push: $done }; $s.done; ('before' => so(@before.map(* == 0).all) && so(@seen.map(* == 0).all) && @seen == $n, 'after' => equal($done, 1)) };
law 'a type object goes through a supply as itself', (Mu, Any, Int, Nil.WHAT, Supply).list.map({ $(($_,)) }).List, -> \box { my \t = box[0]; my @same; my $s = Supplier.new; $s.Supply.tap: -> Mu \v { @same.push: v =:= t }; $s.emit(t); (supply { emit t }).tap: -> Mu \v { @same.push: v =:= t }; alike @same, [True, True] };
law 'list, Seq, sort and collate of the type itself are a list of it', [1], -> $ { ('list' => alike(Supply.list.List, (Supply,)), 'sort' => alike(Supply.sort.List, (Supply,)), 'collate' => alike(Supply.collate.List, (Supply,)), 'one' => Supply.list.elems == 1 && Supply.list[0] === Supply) };

done-laws;
