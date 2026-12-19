# Laws behind roast/S32-num/rand.t
# These use the implementation's own random numbers, so they have no tables.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

law '0 <= rand < 1',                          (^500).list, -> $ { 0 <= rand < 1 };
law 'rand is a Num',                          (^50).list,  -> $ { rand ~~ Num };
law '0 <= n.rand < n',                        (flat positives.grep(* < 2 ** 200), tame-nums, small-rats.map(*.abs + 1/7)), -> $n { 0 <= $n.rand < $n };
law 'n.rand is a Num',                        (flat positives.grep(* < 2 ** 60), small-rats.map(*.abs + 1/7)), -> $n { $n.rand ~~ Num };
law 'rand is not constant',                   [1], -> $ { (rand xx 20).unique.elems > 15 };
law 'the mean of many rands is near 1/2',     [1], -> $ { 0.45 < (rand xx 20000).sum / 20000 < 0.55 };
law 'rand covers the whole of [0, 1)',        [1], -> $ { (rand xx 20000).map({ (10 * $_).floor }).unique.elems == 10 };

law 'the same seed gives the same numbers',   naturals(:n(40)).grep(* < 2 ** 62).list, -> $s {
    srand($s); my @a = (rand xx 5).list; srand($s); my @b = (rand xx 5).list; @a eqv @b };
law 'the same seed gives the same picks',     naturals(:n(40)).grep(* < 2 ** 62).list, -> $s {
    srand($s); my @a = (^1000).pick(5); srand($s); my @b = (^1000).pick(5); @a eqv @b };
law 'different seeds give different numbers', [0, 1, 2, 42, 314159], -> $s { srand($s); my $a = rand; srand($s + 1); $a != rand };

my @ranges = pairs-of((-50 .. 50), (0 .. 60)).map(-> ($a, $n) { ($a, $a + $n) }).list;
law 'pick is in the range',                   @ranges, -> $a, $b { $a <= ($a .. $b).pick <= $b };
law 'roll is in the range',                   @ranges, -> $a, $b { $a <= ($a .. $b).roll <= $b };
law 'pick(*) is a permutation',               @ranges, -> $a, $b { ($a .. $b).pick(*).sort eqv ($a .. $b).sort };
law 'pick(k) gives k different elements',     @ranges, -> $a, $b { my $k = ($b - $a + 1) min 5; ($a .. $b).pick($k).unique.elems == $k };
law 'pick(k) never gives more than there are', @ranges, -> $a, $b { ($a .. $b).pick($b - $a + 10).elems == $b - $a + 1 };
law 'roll(k) gives k elements of the range',  @ranges, -> $a, $b { my @r = ($a .. $b).roll(7); @r == 7 && so @r.all ~~ $a .. $b };
law 'an Int range picks Ints',                @ranges, -> $a, $b { ($a .. $b).pick ~~ Int };

done-laws;
