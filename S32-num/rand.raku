# Laws behind roast/S32-num/rand.t
# These use the implementation's own random numbers, so they have no tables.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

law '0 <= rand < 1',                          (^500).list, -> $ { 0 <= rand < 1 };
law 'rand is a Num',                          (^50).list,  -> $ { rand ~~ Num };
law '0 <= n.rand < n',                        (flat positives.grep(* < 2 ** 200), tame-nums, small-rats.map(*.abs + 1/7), |((2, 3, 5, 7, 11, 4, 4/3, 32.75e0) xx 20)), -> $n { 0 <= $n.rand < $n };
law 'n.rand is a Num',                        (flat positives.grep(* < 2 ** 60), small-rats.map(*.abs + 1/7)), -> $n { $n.rand ~~ Num };
law 'rand is not constant',                   [1], -> $ { (rand xx 20).unique.elems > 15 };
law 'the mean of many rands is near 1/2',     [1], -> $ { 0.45 < (rand xx 20000).sum / 20000 < 0.55 };
law 'rand covers the whole of [0, 1)',        [1], -> $ { (rand xx 20000).map({ (10 * $_).floor }).unique.elems == 10 };

law 'the same seed gives the same numbers',   (|naturals(:n(40)).grep(* < 2 ** 62), 314159).List, -> $s {
    srand($s); my @a = (rand xx 100).list; srand($s); my @b = (rand xx 100).list; @a eqv @b };
law 'the same seed gives the same picks',     naturals(:n(40)).grep(* < 2 ** 62).list, -> $s {
    srand($s); my @a = (^1000).pick(5); srand($s); my @b = (^1000).pick(5); @a eqv @b };
law 'different seeds give different numbers', [0, 1, 2, 42, 314159], -> $s { srand($s); my @a = (rand xx 100).list; srand($s + 1); my @b = (rand xx 100).list; @a[0] != @b[0] && @a[99] != @b[99] };

my @ranges = pairs-of((-50 .. 50), (0 .. 60)).map(-> ($a, $n) { ($a, $a + $n) }).list;
law 'pick is in the range',                   @ranges, -> $a, $b { $a <= ($a .. $b).pick <= $b };
law 'roll is in the range',                   @ranges, -> $a, $b { $a <= ($a .. $b).roll <= $b };
law 'pick(*) is a permutation',               @ranges, -> $a, $b { ($a .. $b).pick(*).sort eqv ($a .. $b).sort };
law 'pick(k) gives k different elements',     @ranges, -> $a, $b { my $k = ($b - $a + 1) min 5; ($a .. $b).pick($k).unique.elems == $k };
law 'pick(k) never gives more than there are', @ranges, -> $a, $b { ($a .. $b).pick($b - $a + 10).elems == $b - $a + 1 };
law 'roll(k) gives k elements of the range',  @ranges, -> $a, $b { my @r = ($a .. $b).roll(7); @r == 7 && so @r.all ~~ $a .. $b };
law 'an Int range picks Ints',                @ranges, -> $a, $b { ($a .. $b).pick ~~ Int };

# Roast's own test, cut down so that it runs: chi squared over the cells of a range.
law 'rand fills the cells of a range evenly: chi squared is near the number of cells', (64, 256).list, -> $cells { my $wanted = 100; my int @seen = 0 xx $cells; @seen[ $cells.rand.Int ]++ for ^($cells * $wanted); my $cs = @seen.map({ ($_ - $wanted) ** 2 }).sum / $wanted; (1 - $cs / ($cells - 1)).abs < 0.9 };

done-laws;
