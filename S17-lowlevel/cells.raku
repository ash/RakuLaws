# Laws behind roast/S17-lowlevel/cas.t, cas-int.t, cas-loop.t, lock.t and thread.t: cas on elements, on
# what cannot be written and with a subset type; a condition under the pool; $*THREAD.
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent(2).add("S17-supply").Str;
use Test::Laws;
use Supplies;

my @crowds = pairs-of((1 .. 4).list, (1, 10, 300).list, :n(12));
sub crowd($threads, &code) { in-time { await (^$threads).map(-> $t { start { code($t) } }) } }
# Add $k times 1 .. 3 to a cell by way of cas, until each addition is in.
sub total($threads, $k) { $threads * (1 .. $k).map(* % 3 + 1).sum }

law 'cas on an element of a native array, of one dimension, fixed or not, and of two', (|@crowds, (4, 10000)).List, -> $threads, $k { my atomicint @one[2]; my atomicint @two[2;2]; my atomicint @free = 0, 0;
    crowd($threads, { for 1 .. $k -> $i { my int $by = $i % 3 + 1; loop { my int $o = @one[1]; last if cas(@one[1], $o, $o + $by) == $o }; loop { my int $o = @two[1;1]; last if cas(@two[1;1], $o, $o + $by) == $o }; loop { my int $o = @free[0]; last if cas(@free[0], $o, $o + $by) == $o } } });
    ('fixed' => equal(@one[1], total($threads, $k)) && @one[0] == 0, 'two dimensions' => equal(@two[1;1], total($threads, $k)) && @two[0;1] == 0, 'free' => equal(@free[0], total($threads, $k)) && @free[1] == 0) };
law 'cas of a value or with code needs something that can be written', (42, 'x', Any).list, -> $new { my $const := 5; ('value' => throws-a({ cas([].item, Any, $new) }), 'code' => throws-a({ cas([].item, { $new }) }), 'number' => throws-a({ cas($const, 5, $new) }) && $const == 5) };
my subset Little of Int where * < 20;
my class Node { has $.value }
my subset LittleNode of Node where { !.defined || .value < 20 };
law 'cas minds a subset type: a value that does not fit is refused, one that fits goes in', (0 .. 40).list, -> $n { my Little $x = 3; my LittleNode $head; my $new = Node.new(value => $n);
    $n < 20 ?? ('Int' => cas($x, 3, $n) == 3 && $x == $n, 'object' => cas($head, LittleNode, $new) === LittleNode && $head === $new && $head.value == $n) !! ('Int' => throws-a({ cas($x, 3, $n) }, X::TypeCheck::Assignment) && $x == 3, 'object' => throws-a({ cas($head, LittleNode, $new) }, X::TypeCheck::Assignment) && !$head.defined, 'even when it would not be put in' => throws-a({ cas($head, $head, $new) }, X::TypeCheck::Assignment)) };
law 'cas with code on elements of a hash: every key there, every count between 1 and all', (|pairs-of((1 .. 4).list, (1, 50, 400).list, :n(12)), (3, 10000)).List, -> $threads, $k { my %seen; %seen{^$k} = 0 xx $k; in-time { my @t = (^$threads).map: { Thread.start: { cas %seen{$_}, { .succ } for ^$k } }; .finish for @t; True }; ('keys' => alike(%seen.keys.Set, (^$k).map(~*).Set), 'values' => so(%seen.values.map({ 1 <= $_ <= $threads }).all), 'one thread' => $threads > 1 || so(%seen.values.map(* == 1).all)) };

law 'work cued on the pool, counted under a lock, is all done when the waiter wakes', (1, 2, 10, 100).list, -> $n { my $lock = Lock.new; my $cond = $lock.condition; my ($todo, $done) = 0, 0; my @in = 1 .. $n; my @out = 0 xx $n; for ^$n -> $i { $lock.protect: { $*SCHEDULER.cue: { my $r = @in[$i] * 10; $lock.protect: { @out[$i] = $r; $done++; $cond.signal if $done == $todo } }; $todo++ } };
    in-time { $lock.protect: { $cond.wait({ $done == $todo }) }; True }; my @now = $lock.protect: { [@out] }; alike(@now, [(1 .. $n).map(* * 10)]) && equal($done, $n) };

law 'Thread.start gives a Thread, and $*THREAD is one everywhere', (1 .. 10).list, -> $ { my $inside; my $t = Thread.start({ $inside = $*THREAD }); my $is = $t ~~ Thread && $t.defined; $t.finish; ('start' => $is, 'inside' => $inside ~~ Thread && $inside.id == $t.id, 'here' => $*THREAD ~~ Thread && $*THREAD.defined && $*THREAD.id != 0 && $*THREAD.id != $t.id, 'pool' => do { my $p = in-time { $*THREAD }; $p ~~ Thread && $p.id != 0 }) };

done-laws;
