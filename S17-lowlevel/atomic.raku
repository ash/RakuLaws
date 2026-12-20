# Laws behind roast/S17-lowlevel/atomic.t and atomic-ops.t
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent(2).add("S17-supply").Str;
use Test::Laws;
use Supplies;

# Far enough from the ends of 64 bits for sums of two.
my @ints = (42, 101, 10, |ints.grep(*.abs < 2 ** 61)).list;
my @crowds = pairs-of((1 .. 8), (1, 10, 500), :n(16));

# Runs &code in each of so many threads, all at once.
sub crowd($threads, &code) { in-time { await (^$threads).map(-> $t { start { code($t) } }) } }

law 'atomic fetch and assign are fetch and assign', ((42, 101), |pairs-of(@ints, @ints)).list, -> $a, $b {
    my Int $s = $a; my atomicint $n = $a;
    ('⚛s' => same(⚛$s, $a), '⚛n' => equal(⚛$n, $a), 's ⚛= b' => equal(($s ⚛= $b), $b), 'n ⚛= b' => equal(($n ⚛= $b), $b),
     's' => equal($s, $b), 'n' => equal($n, $b)) };
law 'the operators are the subs',              @ints, -> $a {
    my atomicint $x = $a; my atomicint $y = $a;
    ('fetch' => equal(⚛$x, atomic-fetch($y)), 'x⚛++' => equal($x⚛++, atomic-fetch-inc($y)), '++⚛x' => equal(++⚛$x, atomic-inc-fetch($y)),
     'x⚛--' => equal($x⚛--, atomic-fetch-dec($y)), '--⚛x' => equal(--⚛$x, atomic-dec-fetch($y)),
     '⚛=' => equal(($x ⚛= 5), atomic-assign($y, 5)), 'last' => equal($x, $y)) };
law 'x⚛++ gives the old value, ++⚛x the new',  @ints, -> $a {
    my atomicint $x = $a;
    ('x⚛++' => equal($x⚛++, $a), '++⚛x' => equal(++⚛$x, $a + 2), 'x⚛--' => equal($x⚛--, $a + 2), '--⚛x' => equal(--⚛$x, $a)) };
law '⚛+= and ⚛-= give the new value, atomic-fetch-add the old', ((10, 10), |pairs-of(@ints, @ints)).list, -> $a, $b {
    my atomicint $x = $a; my atomicint $y = $a; my atomicint $z = $a;
    ('⚛+=' => equal(($x ⚛+= $b), $a + $b), '⚛-=' => equal(($y ⚛-= $b), $a - $b),
     'fetch-add' => equal(atomic-fetch-add($z, $b), $a), 'then' => equal(atomic-add-fetch($z, $b), $a + 2 * $b)) };
law 'an atomic assign minds the type of the variable', ('foo', 1.5, 2e0), -> $x {
    my Int $i = 42;
    my $thrown = throws-a { $i ⚛= $x }, X::TypeCheck::Assignment;
    ('thrown' => $thrown, 'unchanged' => equal($i, 42)) };
law 'an atomic assign minds a subset type',    (-6 .. 6), -> $x {
    my subset Even of Int where * %% 2;
    my Even $i = 2;
    my $e = exception-of { $i ⚛= $x };
    ('thrown' => same($e.defined, !($x %% 2)), 'value' => equal(⚛$i, $x %% 2 ?? $x !! 2)) };
law 'an atomicint has the range of an int',    [1], -> $ { atomicint.Range eqv int.Range && atomicint.Range.max == 2 ** 63 - 1 };

law 'x⚛++ in many threads counts them all, and gives each number once', @crowds, -> $threads, $k {
    my atomicint $x = 0;
    my @seen = (crowd $threads, { (^$k).map({ $x⚛++ }).eager.List }).map(*.Slip);
    ('count' => equal(⚛$x, $threads * $k), 'numbers' => alike(@seen.sort.List, (^($threads * $k)).List)) };
law 'x⚛-- in many threads counts down to 0',   @crowds, -> $threads, $k {
    my atomicint $x = $threads * $k;
    crowd $threads, { $x⚛-- for ^$k; True };
    equal ⚛$x, 0 };
law '⚛+= in many threads loses nothing',       @crowds, -> $threads, $k {
    my atomicint $x = 0;
    crowd $threads, -> $t { $x ⚛+= $t for ^$k; True };
    equal ⚛$x, $k * (^$threads).sum };
law 'as many ups as downs leave it as it was', @crowds, -> $threads, $k {
    my atomicint $x = 7;
    crowd 2 * $threads, -> $t { for ^$k { $t %% 2 ?? $x⚛++ !! $x⚛-- }; True };
    equal ⚛$x, 7 };
law 'a flag set in one thread is seen in another', (1 .. 10), -> $ {
    my atomicint $flag = 0;
    in-time { my $p = start { until ⚛$flag { }; True }; $flag ⚛= 1; await $p } };
law 'full-barrier can be called',              [1], -> $ { full-barrier(); True };

done-laws;
