# Laws behind roast/S17-supply/syntax.t, syntax-nonblocking-await.t, construction-recursion.t and return-in-tap.t:
# the phasers of a whenever, await in a supply or react block, and a block whose taker has gone.
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent.Str;
use Test::Laws;
use Supplies;

my @lists = int-lists(:n(60));

# Taps a supply that ends by itself: its values, how often done and quit ran.
sub ends($s, &feed = { ; }) { my @got; my $done = 0; my $quit = 0; $s.tap: { @got.push: $_ }, done => { $done++ }, quit => { $quit++ }; feed(); (@got, $done, $quit) }

law 'a supply block with no whenever is done when its code has run through', @lists, -> @a { my ($got, $done, $quit) = ends supply { emit $_ for @a }; alike($got, [|@a]) && equal($done, 1) && equal($quit, 0) };
law 'a supply block is done when all its whenevers are, and not before', (1 .. 6).list, -> $n { my @s = Supplier.new xx $n; my $done = 0; (supply { for @s -> $s { whenever $s.Supply { emit $_ } } }).tap: { ; }, done => { $done++ }; my @seen = $done; for @s.pick(*) { .done; @seen.push: $done }; alike @seen, [|(0 xx $n), 1] };
class Mine is Exception { method message { 'mine' } }
law 'a QUIT that handles the exception makes it done; one that does not match lets it quit', triples-of((True, False), (True, False), 0 .. 4, :n(20)), -> $match, $default, $n { my $s = Supplier.new; my $handled = 0;
    my ($got, $done, $quit) = ends(supply { whenever $s.Supply { emit $_; QUIT { when Mine { $handled++ if $match; .rethrow unless $match }; when $default { $handled++ } } } }, { $s.emit: $_ for ^$n; $s.quit($match ?? Mine.new !! X::AdHoc.new(payload => 'other')) });
    my $caught = $match || $default; ('values' => alike($got, [^$n]), 'done' => equal($done, +$caught), 'quit' => equal($quit, +!$caught), 'handler' => equal($handled, +$caught)) };
law 'LAST and QUIT of a whenever that got no value emit into the supply, and see the variables around it', (^20).list, -> $x { my sub last-one($a) { supply { whenever Supply.from-list() { LAST emit $a } } }; my sub quit-one($a) { supply { whenever Supply.from-list(gather { die }) { QUIT { default { emit $a } } } } };
    ('LAST' => equal(in-time({ await last-one($x) }), $x) && equal(in-time({ await last-one($x + 1) }), $x + 1), 'QUIT' => equal(in-time({ await quit-one($x) }), $x) && equal(in-time({ await quit-one($x + 1) }), $x + 1), 'react' => in-time({ react { whenever Supply.from-list(gather { die }) { QUIT { default { } } } }; True })) };
law 'last in a whenever runs its LAST, and leaves the other whenevers running', pairs-of(1 .. 5, 1 .. 5), -> $m, $n { my $in = Supplier.new; my @log; my $up = $in.Supply.grep(* > 0); my $down = $in.Supply.grep(* < 0); my $end = Promise.new; my $s = supply { whenever $up { last if $_ > $m; @log.push: $_; LAST { @log.push: "last up" } }; whenever $down { last if -$_ > $n; @log.push: $_; LAST { @log.push: "last down" } } }; $s.tap: { ; }, done => { @log.push: 'done' };
    my @want; my ($a, $b) = False, False; for 1 .. 7 { $in.emit($_); $in.emit(-$_); if !$a { if $_ > $m { $a = True; @want.push: 'last up'; @want.push: 'done' if $b } else { @want.push: $_ } }; if !$b { if $_ > $n { $b = True; @want.push: 'last down'; @want.push: 'done' if $a } else { @want.push: -$_ } } }; alike @log, @want };
law 'last in the only whenever of a react runs its LAST and ends it', (0 .. 8).list, -> $n { my @log; in-time { react whenever Supply.from-list(1 .. 10) { last if $_ > $n; @log.push: $_; LAST { @log.push: "last" } } }; alike @log, [|(1 .. $n), 'last'] };
law 'a loop that emits stops when the one who takes is done', pairs-of(1 .. 8, (True, False)), -> $n, $by-react { my ($before, $after, $closed) = 0, 0, 0; my @got; my $s = supply { CLOSE { $closed++ }; loop { last if $before > 99; $before++; emit $before; $after++ } };
    if $by-react { in-time { react { whenever $s { @got.push: $_; done if $_ >= $n } } } } else { @got = in-time { emitted $s.head($n) } }; ('values' => alike(@got, [1 .. $n]), 'stops' => $before == $n || $before == $n + 1, 'after the emit' => $after == $before - 1 || $after == $before, 'closed' => equal($closed, 1)) };
law 'a loop that watches a flag set in CLOSE emits no more than was taken', (1 .. 8).list, -> $n { my @log; my $s = supply { until my $done { last if @log > 99; @log.push: 'x'; emit(++$) }; CLOSE { $done = True } }; my @got; in-time { react { whenever $s -> $x { @got.push: $x; done if $x >= $n } } }; alike(@got, [1 .. $n]) && alike(@log, ['x' xx $n]) };

# ---- await inside ----
law 'await in the body of a react or a supply block, of one thing or several', (1 .. 4).list, -> $n { my sub few { (^$n).map({ Promise.in(.002 * ($_ + 1)) }) }; my $log = 0; my $s = supply { await few(); emit 1; await |few(); emit 2 };
    ('react' => in-time({ await start react { await few(); $log++ }; True }) && $log == 1, 'in the open' => in-time({ react { await few(); $log++ }; True }) && $log == 2, 'supply' => alike(in-time({ my @g; react whenever $s { @g.push: $_ }; @g }), [1, 2])) };
law 'a whenever that awaits keeps its supply block to itself', (1 .. 12).list, -> $n { my ($one, $two) = Supplier.new xx 2; my ($in, $go, $out) = Promise.new xx 3; my @got; my $s = supply { whenever $one.Supply { $in.keep; await $go; emit "a $_" }; whenever $two.Supply { emit "the $_"; $out.keep } }; $s.tap: { @got.push: $_ };
    in-time { my $a = start { $one.emit: 'bear' }; await $in; my $b = start { $two.emit: 'wolf' }; $go.keep; await $out, $a, $b }; alike @got, ['a bear', 'the wolf'] };
law 'many reacts waiting on the pool for one supply leave the pool free', (10, 100).list, -> $n { my $s = Supplier.new; my $c = Channel.new; my atomicint $ready = 0; my $all = Promise.new; my @r = (^$n).map: { start react { whenever $s.Supply { $c.send: $_; done if $_ == 2 }; $all.keep if ++⚛$ready == $n } };
    in-time { await $all; await start { $s.emit(1) }; await start { $s.emit(2) }; await @r }; $c.close; alike $c.list.Bag, (1 => $n, 2 => $n).Bag };

# ---- tapping one supply block from another that feeds the first ----
law 'a supply block that taps another, which feeds a side channel from a start, gets through', (0 .. 4).list, -> $n { my $side = Supplier.new; my $inner = supply { whenever start { $side.emit('side') for ^$n; 'bar' } { emit $_ } }; my $heard = 0; my $outer = supply { whenever $side.Supply { $heard++ }; whenever $inner { emit 'baz' } }; my @got; my $done = Promise.new; my $got = Promise.new; my $tap;
    in-time { $tap = $outer.tap: { @got.push: $_; $got.keep }, done => { $done.keep }; await $got }; my $early = $done.status; in-time { await start { $side.done }; await $done }; ('tap' => $tap ~~ Tap, 'not done before the side channel' => same($early, Planned), 'done' => same($done.status, Kept), 'values' => alike(@got, ['baz']), 'heard' => equal($heard, $n)) };

# ---- return ----
law 'return in a quit, done or emit handler goes back to the routine that made the tap', (1, 5, 200).list, -> $n { my ($quit, $after, $done) = 0, 0, 0;
    my sub on-quit() { my $s = Supplier.new; (supply { whenever $s.Supply { die 'oh no' } }).tap: quit => { $quit++; return }; $s.emit('x'); $after++ }; on-quit() for ^$n; my sub on-value() { my $s = Supplier.new; $s.Supply.tap: { return $_ * 2 }; $s.emit(21); 0 }; ('quit' => equal($quit, $n) && $after == 0, 'value' => equal(on-value(), 42)) };

done-laws;
