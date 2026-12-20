# Laws behind roast/S17-supply/*.t: supplies that are fed while they are tapped, and what is refused and when
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent.Str;
use Test::Laws;
use Supplies;

my &from = -> |c { Supply.from-list(|c) };
my @schedulers = 'pool' => $*SCHEDULER, 'current thread' => CurrentThreadScheduler.new;
# The same parts asked with each scheduler.
sub on-both(&parts) { @schedulers.map(-> $p { my $*SCHEDULER = $p.value; |parts().map({ "{.key} on the {$p.key}" => .value }).eager }).List }

# ---- refused, and when ----
my %empty = 'Supply.new' => { Supply.new }, 'Supplier.new.Supply' => { Supplier.new.Supply }, 'from-list' => { from(1 .. 3) };
law 'what must be code is refused at the call, before any tap', (<min max minmax produce reduce> X %empty.keys.sort).List, -> $m, $of { throws-a { %empty{$of}()."$m"(23) } };
law 'a count that is a word is refused: by the bare Supply.new at the call, by others when tapped', (<head tail> X ('foo', 'x1')).List, -> $m, $w { ('at the call' => throws-a({ Supply.new."$m"($w) }), 'tapped' => throws-a({ emitted from(1 .. 3)."$m"($w) })) };
law 'a word as the count of skip is X::Str::Numeric, also out of a react', ('foo', 'x1', 'ten'), -> $w { ('react' => throws-a({ react { whenever (^42).Supply.skip($w) { ; } } }, X::Str::Numeric), 'tap' => throws-a({ emitted (^42).Supply.skip($w) }, X::Str::Numeric)) };
law 'merge, zip and zip-latest name themselves when given what is no supply', <merge zip zip-latest>, -> $m { on-both { my $e = exception-of { Supply."$m"(42) }; ('type' => $e ~~ X::Supply::Combinator, 'combinator' => same-str($e.?combinator // '', $m)) } };
law 'rotor wants to be told a size',           [5], -> $n { throws-a { from(1 .. $n).rotor } };

# ---- the same object ----
law 'what has nothing to do gives back the very supply', <merge zip zip-latest delayed stable Supply>, -> $m { on-both {
    my @s = from(1 .. 10), Supply.on-demand(-> \s { s.emit($_) for 1 .. 10; s.done }), Supplier.new.Supply;
    @s.kv.map(-> $i, $s { "supply $i" => (($m eq 'delayed' | 'stable') ?? $s."$m"(0) !! $m eq 'Supply' ?? $s.Supply !! Supply."$m"($s)) === $s }).eager } };

# ---- classes and categories, tapped when all is over ----
my %by is default(0) = 11 => 1, 12 => 1, 13 => 1;
my @by = |(0 xx 10), |(1 xx 10);
my %into is default(()) = 11 => (0, 1), 12 => (0, 1), 13 => (0, 1);
my @into = |(() xx 10), |($(0, 1) xx 10);
my %mappers = 'classify, code' => { $_ div 10 }, 'classify, hash' => %by, 'classify, array' => @by, 'categorize, code' => { $_ div 10 }, 'categorize, hash' => %by, 'categorize, array' => @by,
    'categorize into several, code' => { $_ div 10 ?? (0, 1) !! () }, 'categorize into several, hash' => %into, 'categorize into several, array' => @into;
law 'classify and categorize: each class is a live supply that keeps its values for a late tap, and is done', %mappers.keys.sort.List, -> $name { on-both {
    my $s = Supplier.new; my $c = $s.Supply."{$name.words[0].subst(',')}"(%mappers{$name}); my (@keys, @supplies);
    my $tap = $c.tap: { @keys.push: .key; @supplies.push: .value };
    $s.emit($_) for 1, 2, 3, 11, 12, 13; $s.done;
    my @got = @supplies.map(-> $sub { my @in; my $done = 0; my $t = $sub.tap: { @in.push: $_ }, done => { $done++ }; (@in, $done, $t ~~ Tap && $sub.live) }).eager;
    my @want = $name.contains('several') ?? ([11, 12, 13], [11, 12, 13]) !! ([1, 2, 3], [11, 12, 13]);
    ('a Supply' => $c ~~ Supply, 'a Tap' => $tap.isa(Tap), 'keys' => alike(@keys, [0, 1]), 'values' => alike(@got.map(*[0]).List, @want.List), 'done' => alike(@got.map(*[1]).List, (1, 1)), 'live, and a Tap' => so(@got.map(*[2]).all)) } };

# ---- taps that come and go ----
law 'taps of a flat supply that come and go each see the parts of what was emitted in their time', (1 .. 4), -> $n { on-both {
    my $s = Supplier.new; my $f = $s.Supply.flat; my (@a, @b); my &pair-of = -> $i { [($i * 2 + 1 .. $i * 2 + $n).list] };
    my $t1 = $f.tap: { @a.push: $_ }; $s.emit: pair-of(0); my @early = @a;
    my $t2 = $f.tap: { @b.push: $_ }; $s.emit: pair-of(1); my $mid = (@a.elems, @b.elems);
    $t1.close; $s.emit: pair-of(2); $t2.close; $s.emit: pair-of(3);
    ('first' => alike(@early, [|pair-of(0)]), 'counts' => alike($mid, (2 * $n, $n)), 'one' => alike(@a, [|pair-of(0), |pair-of(1)]), 'two' => alike(@b, [|pair-of(1), |pair-of(2)])) } };
law 'migrate outlives a supply that is done, and refuses what is no supply when it comes', (1 .. 3), -> $n { on-both {
    my $master = Supplier.new; my $m = $master.Supply.migrate; my @seen; my $tap = $m.tap: { @seen.push: $_ };
    my @s = Supplier.new xx 3; $master.emit(@s[0].Supply); @s[0].emit(42 + $_) for ^$n; my @first = @seen;
    $master.emit(@s[1].Supply); @s[0].emit('no'); @s[1].emit(666 + $_) for ^$n; my @second = @seen; @s[1].done; $master.emit(@s[2].Supply); @s[2].emit(7);
    ('a Supply' => $m ~~ Supply, 'a Tap' => $tap.isa(Tap), 'first' => alike(@first, [(42 ..^ 42 + $n).list]), 'second' => alike(@second, [|(42 ..^ 42 + $n), |(666 ..^ 666 + $n)]), 'after done' => alike(@seen, [|@second, 7]), 'refused' => throws-a({ $master.emit(23) }, X::Supply::Migrate::Needs)) } };
law 'a value for head(n), then its done, and only then the Promise of it is kept', (1 .. 4), -> $n { my $c = Channel.new; my $f = Supplier.new; my $s = $f.Supply.head($n); $s.tap: -> $ { $c.send: 'value' }, done => { $c.send: 'done' }; my $p = $s.Promise; my $feeding = start { $f.emit($_) for ^($n + 3); $f.done }; in-time { await $p, $feeding }; $c.send('kept'); $c.close; alike $c.list.List, (|('value' xx $n), 'done', 'kept') };
law 'a react that feeds its own head(n) ends by itself', (1 .. 4), -> $n { my $s = Supplier.new; my int $seen = 0; in-time { react { whenever $s.Supply.head($n) { ++$seen }; $s.emit($_) for ^($n + 2) } }; equal $seen, $n };
law 'the Channel of a supply: a Channel, its values while they come, and closed by done', (1 .. 4), -> $n { on-both { my $s = Supplier.new; my $c = $s.Supply.Channel; my @got; for ^$n { $s.emit: 42 + $_; @got.push: $c.receive }; $s.emit('x'); $s.emit('y'); my $two = ($c.receive, $c.receive); my $open = !$c.closed; $s.done; ('type' => $c.isa(Channel), 'each' => alike(@got, [(42 ..^ 42 + $n).list]), 'two' => alike($two, ('x', 'y')), 'open' => $open, 'closed' => so($c.closed)) } };
law 'a Channel read by another thread gets everything, and a quit breaks the thread that reads it', (1, 4, 10), -> $n { my $s = Supplier.new; my $c = $s.Supply.Channel; my $reading = start { (^$n).map({ $c.receive }).eager.List }; $s.emit($_) for ^$n; my $r = Supplier.new; my $d = $r.Supply.Channel; my $p = start { for @$d { ; } }; $r.emit($_) for ^$n; $r.quit(X::AdHoc.new(:payload('le supply quit'))); my $got = in-time { await $reading }; await Promise.anyof(Promise.allof($p), Promise.in(10)); ('all' => alike($got, (^$n).List), 'broken' => same($p.status, Broken), 'cause' => same-str($p.cause.message, 'le supply quit')) };
law 'the Promise of a supply: planned through the emits, kept by done with the last value, broken by quit', (1 .. 4), -> $n { on-both { my $s = Supplier.new; my $p = $s.Supply.Promise; my @status = $p.status; for ^$n { $s.emit: 42 + $_; @status.push: $p.status }; $s.done; my $t = Supplier.new; my $q = $t.Supply.Promise; $t.quit('oops'); ('type' => $p.isa(Promise), 'before' => so(@status.map(* === Planned).all), 'kept' => same($p.status, Kept), 'result' => same($p.result, 41 + $n), 'broken' => same($q.status, Broken)) } };
law 'a Seq and a List of a supply go through for and into an array', (0 .. 5), -> $n { in-time { on-both { my $s = from(2 .. 1 + $n); my (@seq, @list); for $s.Seq { @seq.push: $_ }; for $s.list { @list.push: $_ }; my @a = $s.Seq; my @b = $s.list; my @want = (2 .. 1 + $n).list; ('for Seq' => alike(@seq, @want), 'for list' => alike(@list, @want), 'array of Seq' => alike(@a, @want), 'array of list' => alike(@b, @want), 'a Seq' => $s.Seq.isa(Seq), 'a List' => $s.list.isa(List)) } } };
law 'start: a supply for each value, those that are finished can be read while others still run', (1 .. 3), -> $n { my $master = Supplier.new; my $go = Promise.new; my $starter = $master.Supply.start({ await $go if $_ %% 2; $_ }); my (@supplies, @taps); my $seen = Channel.new; my $tap = $starter.tap: { @supplies.push: $_; @taps.push: .tap: { $seen.send: $_ } };
    $master.emit($_) for 1 .. 2 * $n; my @odd = in-time { (^$n).map({ $seen.receive }).eager }; my $none = $seen.poll === Nil; $go.keep; my @even = in-time { (^$n).map({ $seen.receive }).eager }; $master.done;
    ('a Supply' => $starter ~~ Supply, 'a Tap' => $tap.isa(Tap), 'supplies' => @supplies == 2 * $n && so(@supplies.all ~~ Supply), 'taps' => @taps == 2 * $n && so(@taps.all ~~ Tap), 'finished' => alike(@odd.Bag, (1, 3 ... 2 * $n - 1).Bag), 'not the others' => $none, 'then the others' => alike(@even.Bag, (2, 4 ... 2 * $n).Bag)) };
law 'wait returns only after the last value and done, also when the supply is tapped', (1 .. 4), -> $n { my $s = Supplier.new; my @got; $s.Supply.tap: { @got.push: $_ }; $s.Supply.tap: { @got.push: $_ }; my $about = False; my $p = start { await Promise.in(.05); $s.emit($_) for 1 .. $n; $about = True; $s.done }; my $was = in-time { $s.Supply.wait; $about }; ('Promise' => $p.isa(Promise), 'waited' => $was, 'values' => alike(@got, [(1 .. $n).map({ |($_ xx 2) })])) };
law 'a preserving Supplier fed from another thread loses nothing, and is closed once by the react that had enough', (^8), -> $ { my $closings = Channel.new; my $s = Supplier::Preserving.new; my $done = False; my $feeding = start { my $i = 0; until $done { $s.emit: ++$i } }; my $fed = $s.Supply.on-close({ $closings.send('x'); $done = True }); my @got; in-time { react { whenever $fed -> $n { @got.push: $n; done if $n >= 5 } } }; in-time { await $feeding }; $closings.close; ('values' => alike(@got, [1, 2, 3, 4, 5]), 'closed' => same-str($closings.list.join, 'x')) };

# ---- programs: what a death in a tap does to the whole of it ----
# [code, exit status is 0, what it prints, what it says on the error output]
my @programs = ('Supply.interval(.01).tap(-> { say "hi" }); sleep 5;', False, '', ''), ('my $timer = Supply.interval(.01); $timer.tap({ die "uh-oh" }); sleep 5;', False, '', 'uh-oh'),
    ('react { whenever Supply.interval: .01 { done } }; say "Did not hang"', True, 'Did not hang', '');
law 'what nobody catches in a timer ends the program, and done ends the react', @programs, -> $code, $well, $out, $err { my $p = run $*EXECUTABLE, '-e', $code, :out, :err; my ($o, $e) = $p.out.slurp(:close), $p.err.slurp(:close); ('status' => ($p.exitcode == 0) == $well && ($well || $p.exitcode == 1), 'output' => same-str($o.trim, $out), 'error' => $e.contains($err)) };
sub death($w) { die $w }
sub i-will-die($w) { supply { whenever Supply.interval(.001) { death($w) } } }
sub i-will-react($w) { react { whenever i-will-die($w) { ; } } }
law 'what a supply dies with comes out of the react that taps it as X::React::Died, and tells both places', ('goodbye!', 'farewell', 'so long'), -> $w { my $e = exception-of { i-will-react($w) }; my $g = $e.gist; ('type' => $e.does(X::React::Died), 'message' => $g.contains($w), 'where it died' => $g.contains('death'), 'where it was tapped' => $g.contains('i-will-react')) };

done-laws;
