# Laws behind roast/S17-lowlevel/*.t: the atomic subs on every kind of variable and in many threads, cas by value on nodes,
# and conditions with a plain wait.
use lib $*PROGRAM.parent(2).add('lib').Str, $*PROGRAM.parent(2).add('S17-supply').Str;
use Test::Laws;
use Supplies;

my @crowds = pairs-of((1 .. 4).list, (1, 10, 300).list, :n(12));
sub crowd($threads, &code) { in-time { await (^$threads).map(-> $t { start { code($t) } }); True } }
class Node { has $.value; has $.next }
class Head { has $.head = Node; method add($v) { loop { my $was = $!head; last if cas($!head, $was, Node.new(value => $v, next => $was)) === $was } } }
sub chain-of($n is copy) { my @v; while $n.defined { @v.push: $n.value; $n = $n.next }; @v }

law 'atomic-fetch and atomic-assign on an Int, an atomicint and an object', pairs-of((42, 101, -7, 0), (101, 5, 2 ** 40)), -> $a, $b { my Int $s = $a; my atomicint $n = $a; my $o = "x$a";
    ('fetch' => same(atomic-fetch($s), $a) && equal(atomic-fetch($n), $a) && same-str(atomic-fetch($o), "x$a"), 'assign' => same(atomic-assign($s, $b), $b) && equal(atomic-assign($n, $b), $b) && same-str(atomic-assign($o, "y$b"), "y$b"), 'after' => same(atomic-fetch($s), $b) && equal(atomic-fetch($n), $b) && same($s, $b) && equal($n, $b) && same-str($o, "y$b")) };
law 'atomic-assign minds the type and the subset of the variable', ('foo', 2.5, 3, 6), -> $x { my Int $i = 42; my subset Even of Int where * %% 2; my Even $e = 2; my $fits = $x ~~ Int; my $even = $fits && $x %% 2;
    my $a = exception-of({ atomic-assign($i, $x) }); my $given; my $b = exception-of({ $given = atomic-assign($e, $x) }); ('Int' => $fits ?? !$a.defined && same($i, $x) !! $a ~~ X::TypeCheck::Assignment && $i == 42, 'subset' => $even ?? !$b.defined && same($given, $x) && equal(atomic-fetch($e), $x) !! $b ~~ X::TypeCheck::Assignment && $e == 2) };
law 'a flag of any kind set in one thread is seen by a loop in another', <Bool-sub Bool-op int-sub int-op>, -> $how { my Bool $b = False; my atomicint $n = 0;
    in-time { my $p = start { given $how { when 'Bool-sub' { until atomic-fetch($b) { } }; when 'Bool-op' { until ⚛$b { } }; when 'int-sub' { until atomic-fetch($n) { } }; default { until ⚛$n { } } }; True }; given $how { when 'Bool-sub' { atomic-assign($b, True) }; when 'Bool-op' { $b ⚛= True }; when 'int-sub' { atomic-assign($n, 1) }; default { $n ⚛= 1 } }; await $p } };
law 'fetch-inc, fetch-dec and fetch-add give what was there before', (10, 0, -3), -> $x { my atomicint $n = $x; alike((atomic-fetch-inc($n), atomic-fetch-inc($n), atomic-fetch-dec($n), atomic-fetch-dec($n), atomic-fetch-add($n, 10), atomic-fetch-add($n, 10), atomic-fetch($n)), ($x, $x + 1, $x + 2, $x + 1, $x, $x + 10, $x + 20)) };
law 'the subs lose nothing in many threads',   (|@crowds, (4, 20000)).List, -> $threads, $k { my atomicint $up = 0; my atomicint $down = $threads * $k; my atomicint $by = 100; my atomicint $fi = 0; my atomicint $fd = 0; my atomicint $fa = 0;
    crowd($threads, { for ^$k { atomic-inc-fetch($up); atomic-dec-fetch($down); atomic-add-fetch($by, 4); atomic-fetch-inc($fi); atomic-fetch-dec($fd); atomic-fetch-add($fa, 3) } });
    ('inc-fetch' => equal($up, $threads * $k), 'dec-fetch' => equal($down, 0), 'add-fetch' => equal($by, 100 + 4 * $threads * $k), 'fetch-inc' => equal($fi, $threads * $k), 'fetch-dec' => equal($fd, -$threads * $k), 'fetch-add' => equal($fa, 3 * $threads * $k)) };
law 'a list linked by cas with a value: in a variable, an element and an attribute', (|@crowds, (4, 1000)).list, -> $threads, $k { my $head = Node; my @heads[1]; @heads[0] = Node; my $obj = Head.new;
    crowd($threads, { for 1 .. $k -> $i { loop { my $was = $head; last if cas($head, $was, Node.new(value => $i, next => $was)) === $was }; loop { my $was = @heads[0]; last if cas(@heads[0], $was, Node.new(value => $i, next => $was)) === $was }; $obj.add($i) } }); my $want = $threads * $k * ($k + 1) div 2;
    ('variable' => equal(chain-of($head).sum, $want) && chain-of($head) == $threads * $k, 'element' => equal(chain-of(@heads[0]).sum, $want), 'attribute' => equal(chain-of($obj.head).sum, $want)) };
law 'cas with code gives what it put in, and the code gets what was there, a type object too', (10, 20), -> $v { my Node $head; my $was = 'WRONG'; my $next = Node.new(value => $v); my $got = cas($head, { $was = $_; $next }); my $wrong = exception-of({ cas($head, { Any.new }) });
    ('gives' => $got === $next, 'was' => $was === Node, 'is' => $head === $next && $head.value == $v, 'of another type' => $wrong ~~ X::TypeCheck::Assignment) };
law 'a plain wait in a loop, and a wait with code, end before the thread is joined', pairs-of((Lock, ::('Lock::Soft')), (True, False), :n(24)), -> $kind, $plain { my $l = $kind.new; my $c = $l.condition; my $count = 0; my $woken;
    my $t1 = Thread.start({ $l.protect({ if $plain { while $count == 0 { $c.wait() } } else { $c.wait({ $count }) }; $woken = $count }) }); my $t2 = Thread.start({ $l.protect({ $count++; $c.signal() }) }); in-time { $t1.join; $t2.join; True }; equal($woken // 'not yet', 1) };
law 'log of two threads, one waiting for the signal of the other', (Lock, ::('Lock::Soft')), -> $kind { my $l = $kind.new; my $c = $l.condition; my @log; my $t1 = Thread.start({ $l.protect({ @log.push('ale'); $c.wait(); @log.push('stout') }) }); in-time { until $l.protect({ @log.elems }) == 1 { }; True };
    my $t2 = Thread.start({ $l.protect({ @log.push('porter'); $c.signal() }) }); in-time { $t1.join; $t2.join; True }; alike(@log.List, <ale porter stout>) };
law 'a semaphore of one guards the elements of an array', (10, 1000), -> $n { my $s = Semaphore.new(1); my @r; in-time { await (^$n).map(-> $i { start { $s.acquire; @r[$i]++; $s.release } }); True }; alike(@r.List, (1 xx $n).List) };

law 'the operators lose nothing in many threads, up from 0, and down and by fours from a hundred thousand', ((4, 20000), (3, 10)), -> $threads, $k { my atomicint $up = 0; my atomicint $down = 100000; my atomicint $by = 100000;
    crowd $threads, { $up⚛++ for ^$k; $down⚛-- for ^$k; $by ⚛+= 4 for ^$k; True }; ('⚛++' => equal(atomic-fetch($up), $threads * $k), '⚛--' => equal(atomic-fetch($down), 100000 - $threads * $k), '⚛+=' => equal(⚛$by, 100000 + 4 * $threads * $k)) };
law 'cas with a method as its code counts exactly in threads of one\'s own', ((3, 10000), (2, 50)), -> $threads, $k { my $seen = 0; my @t = (^$threads).map({ Thread.start({ cas $seen, { .succ } for ^$k }) }).eager; .finish for @t; equal($seen, $threads * $k) };
law 'cas with a value goes by identity, the type object among the nodes, and minds the type', (^4 X ^4).list, -> $i, $j { my @n = Node, |(1 .. 3).map({ Node.new(value => 10) }); my Node $x = @n[$i]; my $new = Node.new(value => 20, next => @n[$i]); my $seen = cas($x, @n[$j], $new); my $now = $x; my $want = $i == $j ?? $new !! @n[$i];
    ('gives what it saw' => $seen === @n[$i], 'now' => $now === $want, 'another type' => throws-a({ cas($x, $x, Any.new) }, X::TypeCheck::Assignment), 'unchanged' => $x === $want) };

done-laws;
