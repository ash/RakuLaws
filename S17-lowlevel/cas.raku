# Laws behind roast/S17-lowlevel/cas.t, cas-int.t, cas-loop.t and cas-loop-int.t
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent(2).add("S17-supply").Str;
use Test::Laws;
use Supplies;

my @ints = ints.grep(*.abs < 2 ** 61).list;
my @triples = ((21, 21, 42), (42, 21, 100), |triples-of((0 .. 4), (0 .. 4), (0 .. 4), :n(150))).list;
my @crowds = pairs-of((1 .. 6), (1, 10, 200), :n(12));
sub crowd($threads, &code) { in-time { await (^$threads).map(-> $t { start { code($t) } }) } }

law 'cas on an atomicint changes it only from the expected value', @triples, -> $is, $expected, $new {
    my atomicint $x = $is;
    my $seen = cas($x, $expected, $new);
    ('gives what it saw' => equal($seen, $is), 'value' => equal($x, $is == $expected ?? $new !! $is)) };
law 'cas on a wide atomicint',                 pairs-of(@ints, @ints), -> $a, $b {
    my atomicint $x = $a;
    ('gives what it saw' => equal(cas($x, $a, $b), $a), 'value' => equal($x, $b)) };
law 'cas on a variable goes by identity of the object', pairs-of((0 .. 3), (0 .. 3), :n(16)), -> $i, $j {
    my class Node { has $.value }
    my @nodes = (^4).map({ Node.new(value => $_) });
    my ($new, $x) = Node.new(value => 9), @nodes[$i];
    my $seen = cas($x, @nodes[$j], $new);
    ('gives what it saw' => $seen === @nodes[$i], 'value' => equal($x.value, $i == $j ?? 9 !! $i)) };
law 'cas from a type object',                  [1], -> $ {
    my class Node { has $.value }
    my Node $x;
    my $seen = cas($x, Node, Node.new(value => 10));
    ('gives what it saw' => $seen === Node, 'value' => equal($x.value, 10)) };
law 'cas with code puts in what the code gives', ((21, 21), |pairs-of(@ints, @ints)).list, -> $a, $b {
    my $s = $a; my atomicint $n = $a; my $was;
    ('variable' => equal(cas($s, { $was = $_; $_ + $b }), $a + $b), 'given' => equal($was, $a), 'value' => equal($s, $a + $b),
     'atomicint' => equal(cas($n, { $_ + $b }), $a + $b), 'its value' => equal($n, $a + $b)) };
law 'cas minds the type of the variable',      ('foo', 1.5, 2e0), -> $x {
    my Int $i = 42;
    my Int $j = 42;
    my $by-value = throws-a { cas($i, $i, $x) }, X::TypeCheck::Assignment;
    my $by-code  = throws-a { cas($j, { $x }) }, X::TypeCheck::Assignment;
    ('value' => $by-value, 'code' => $by-code, 'unchanged' => $i == $j == 42) };

law 'a loop of cas in many threads adds it all up', (|@crowds, (4, 10000)).list, -> $threads, $k {
    my atomicint $x = 0;
    crowd $threads, { for 1 .. $k -> int $i { loop { my int $was = $x; last if cas($x, $was, $was + $i) == $was } }; True };
    equal $x, $threads * $k * ($k + 1) div 2 };
law 'cas with code in many threads adds it all up', (|@crowds, (4, 10000)).list, -> $threads, $k {
    my $s = 0; my atomicint $n = 0;
    crowd $threads, { for 1 .. $k -> $i { cas $s, * + $i; cas $n, -> $v { $v + $i } }; True };
    ('variable' => equal($s, $threads * $k * ($k + 1) div 2), 'atomicint' => equal($n, $threads * $k * ($k + 1) div 2)) };
law 'a list linked together with cas in many threads has every node', (|@crowds, (4, 1000)).list, -> $threads, $k {
    my class Node { has $.value; has $.next }
    my $head = Node;
    crowd $threads, -> $t { for ^$k -> $i { cas $head, -> $next { Node.new(value => "$t-$i", :$next) } }; True };
    my %seen;
    loop (my $n = $head; $n.defined; $n = $n.next) { %seen{$n.value}++ }
    ('nodes' => equal(%seen.elems, $threads * $k), 'once each' => ?(%seen.values.all == 1)) };
law 'cas on an element of an array and on an attribute', (|@crowds, (4, 10000)).list, -> $threads, $k {
    my class Holder {
        has atomicint $.count = 0;
        has $.total = 0;
        method add($i) { loop { my int $was = $!count; last if cas($!count, $was, $was + $i) == $was }; cas $!total, * + $i }
    }
    my $h = Holder.new;
    my atomicint @typed = 0, 0;
    my @plain = 0, 0;
    my $at = $threads % 2;
    crowd $threads, {
        for 1 .. $k -> int $i {
            $h.add($i);
            loop { my int $was = @typed[$at]; last if cas(@typed[$at], $was, $was + $i) == $was }
            cas @plain[$at], * + $i;
        }
        True };
    my $sum = $threads * $k * ($k + 1) div 2;
    ('atomicint attribute' => equal($h.count, $sum), 'attribute' => equal($h.total, $sum),
     'atomicint element' => equal(@typed[$at], $sum), 'element' => equal(@plain[$at], $sum), 'the other elements' => @typed[1 - $at] == @plain[1 - $at] == 0) };

done-laws;
