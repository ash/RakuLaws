# Laws behind roast/S32-list/pick.t and roll.t
# What is picked is the implementation's choice: these are the properties that hold whatever it picks.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(200));
my @full  = @lists.grep(*.elems).list;
my @ln    = pairs-of(@lists, (0 .. 12).list);
my @fn    = pairs-of(@full, (0 .. 12).list);

# ---- pick ----

law 'pick(n) gives n elements, or all there are', @ln, -> @a, $n { equal(@a.pick($n).elems, $n min @a.elems) };
law 'what is picked is in the list, no more often than there', @ln, -> @a, $n { so @a.pick($n).Bag (<=) @a.Bag };
law 'pick(*) is the whole list in some order',   @lists, -> @a { alike(@a.pick(*).Bag, @a.Bag) && alike(@a.pick(*).sort.List, @a.sort.List) && equal(@a.pick(*).elems, @a.elems) };
law 'pick of all or more is the whole list in some order', @lists, -> @a { alike(@a.pick(@a.elems).sort.List, @a.sort.List) && alike(@a.pick(@a.elems + 5).sort.List, @a.sort.List) };
law 'pick with no argument is an element',       @full, -> @a { my $x = @a.pick; $x ~~ Int && so $x == @a.any };
law 'pick of nothing is Nil, or nothing',        [1], -> $ { ().pick === Nil && alike(().pick(3).List, ()) && alike(().pick(*).List, ()) && [].pick === Nil };
law 'pick(0) gives nothing',                     @lists, -> @a { alike(@a.pick(0).List, ()) && alike(pick(0, @a).List, ()) };
law 'pick does not change the list',             @ln, -> @a, $n { my @b = @a; @b.pick($n); @b.pick; @b.pick(*); alike(@b.List, @a.List) };
law 'the sub and the method follow the same rules', @ln, -> @a, $n {
    ('count' => equal(pick($n, @a).elems, $n min @a.elems), 'bag' => so pick($n, @a).Bag (<=) @a.Bag, 'all' => alike(pick(*, @a).sort.List, @a.sort.List),
     'of a slip' => equal(pick($n, |@a).elems, $n min @a.elems)) };
law 'pick of distinct elements gives distinct elements', pairs-of((0 .. 12).list, (0 .. 12).list), -> $m, $n {
    my @p = (^$m).pick($n); equal(@p.unique.elems, @p.elems) && equal(@p.elems, $m min $n) && so @p.all ~~ ^$m };
law 'pick from a range, a Bag and a Set stays inside', @fn, -> @a, $n {
    ('range' => so (1 .. 10).pick($n).all ~~ 1 .. 10, 'range count' => equal((1 .. 10).pick($n).elems, $n min 10),
     'bag' => so @a.Bag.pick($n).Bag (<=) @a.Bag, 'bag count' => equal(@a.Bag.pick($n).elems, $n min @a.elems),
     'set' => so @a.Set.pick($n).Set (<=) @a.Set, 'set count' => equal(@a.Set.pick($n).elems, $n min @a.Set.elems)) };
law 'pick of one value is that value',           (-5 .. 5).list, -> $x { $x.pick === $x && alike($x.pick(3).List, ($x,)) && alike($x.pick(*).List, ($x,)) };
law 'pick from a list of one kind keeps it',     pairs-of((1 .. 6).list, (0 .. 8).list), -> $k, $n {
    alike(('a' xx $k).pick($n).List, ('a' xx ($n min $k)).List) && alike((7 xx $k).pick(*).List, (7 xx $k).List) };
law 'pick takes a number in any form',           @fn, -> @a, $n {
    equal(@a.pick($n + 0.7).elems, $n min @a.elems) && equal(@a.pick(~$n).elems, $n min @a.elems) && equal(@a.pick(Inf).elems, @a.elems) };
law 'pickpairs of a Bag are pairs of the Bag',   @full, -> @a { my $b = @a.Bag;
    so $b.pickpairs(*).map({ $b{.key} == .value }).all and equal($b.pickpairs(*).elems, $b.elems) };

# ---- roll ----

law 'roll(n) gives n elements',                  @fn, -> @a, $n { equal(@a.roll($n).elems, $n) };
law 'what is rolled is in the list',             @fn, -> @a, $n { so @a.roll($n).Set (<=) @a.Set };
law 'roll with no argument is an element',       @full, -> @a { my $x = @a.roll; $x ~~ Int && so $x == @a.any };
law 'roll of nothing is Nil, or nothing',        (0 .. 5).list, -> $n { ().roll === Nil && alike(().roll($n).List, ()) && [].roll === Nil };
law 'roll(0) gives nothing',                     @lists, -> @a { alike(@a.roll(0).List, ()) && alike(roll(0, @a).List, ()) };
law 'roll(*) never ends, and stays inside the list', @full, -> @a { my $r = @a.roll(*);
    $r.is-lazy && { my @h = $r.head(20); @h.elems == 20 && so @h.Set (<=) @a.Set }() };
law 'roll does not change the list',             @fn, -> @a, $n { my @b = @a; @b.roll($n); @b.roll; alike(@b.List, @a.List) };
law 'the sub and the method follow the same rules', @fn, -> @a, $n {
    ('count' => equal(roll($n, @a).elems, $n), 'set' => so roll($n, @a).Set (<=) @a.Set, 'lazy' => equal(roll(*, @a).head(7).elems, 7)) };
law 'roll from a list of one kind gives it n times', pairs-of((1 .. 6).list, (0 .. 8).list), -> $k, $n {
    alike(('a' xx $k).roll($n).List, ('a' xx $n).List) && alike((7 xx $k).roll(*).head($n).List, (7 xx $n).List) && (7 xx $k).roll === 7 };
law 'roll of one value is that value n times',   pairs-of((-5 .. 5).list, (0 .. 6).list), -> $x, $n { $x.roll === $x && alike($x.roll($n).List, ($x xx $n).List) };
law 'roll from a range, a Bag and a Set stays inside', @fn, -> @a, $n {
    ('range' => so (1 .. 10).roll($n).all ~~ 1 .. 10, 'range count' => equal((1 .. 10).roll($n).elems, $n),
     'exclusive' => so (1 ^..^ 5).roll($n).all ~~ 2 .. 4, 'bag' => so @a.Bag.roll($n).Set (<=) @a.Set, 'bag count' => equal(@a.Bag.roll($n).elems, $n),
     'set' => so @a.Set.roll($n).Set (<=) @a.Set) };
law 'roll takes a number in any form',           @fn, -> @a, $n { equal(@a.roll($n + 0.7).elems, $n) && equal(@a.roll(~$n).elems, $n) };
law 'Bool.pick and Bool.roll are Bools',         (0 .. 6).list, -> $n {
    Bool.pick ~~ Bool && Bool.roll ~~ Bool && equal(Bool.pick($n).elems, $n min 2) && equal(Bool.roll($n).elems, $n) && alike(Bool.pick(*).sort.List, (False, True)) };

# ---- other things to pick and roll from ----

my @nested = lists-of(([1, 2], [3, 4], (5, 6, 7).List, [], [[8],]).map(*.item).list, :n(60), :max(5)).grep(*.elems).list;
sub is-one-of($x, @of) { ?@of.grep({ $_ eqv $x }) }
law 'pick and roll of a list of lists give whole lists, not what is in them', pairs-of(@nested, (0 .. 6).list), -> @a, $n { my @all = @a.map(*.raku).sort;
    ('pick' => is-one-of(@a.pick, @a), 'roll' => is-one-of(@a.roll, @a), 'pick(*)' => alike(@a.pick(*).map(*.raku).sort.List, @all.List), 'pick(n)' => @a.pick($n).elems == ($n min +@a) && !@a.pick($n).grep({ !is-one-of($_, @a) }),
     'roll(n)' => @a.roll($n).elems == $n && !@a.roll($n).grep({ !is-one-of($_, @a) })) };
my enum Fruit <apple pear plum>; my enum Lone <only>; my enum Named (one => 'eins', two => 'zwei');
my @kinds = (Order, (Less, Same, More)), (Bool, (False, True)), (Fruit, (apple, pear, plum)), (Lone, (only,)), (Named, (one, two));
law 'pick of an enum type gives its values, each once; of a value, that value', triples-of(@kinds, (0, 1, 2, 3, 4, 9, *).list, (^6).list), -> $x, $n, $at { my Mu $type := $x[0]; my @v := $x[1]; my $k = $n ~~ Whatever ?? @v.elems !! $n min @v.elems; my @p = $type.pick($n); my $one = @v[$at % @v.elems];
    ('count' => equal(+@p, $k), 'once' => equal(@p.unique.elems, $k), 'its own' => !@p.grep({ !is-one-of($_, @v) }), 'no argument' => is-one-of($type.pick, @v), 'of a value' => $type === Bool || $one.pick.head === $one, 'n of a value' => $type === Bool || alike($one.pick($n).List, $k ?? ($one,) !! ())) };
law 'roll of an enum type gives n of its values; of a value, that value n times', triples-of(@kinds, (0, 1, 2, 4, 9).list, (^6).list), -> $x, $n, $at { my Mu $type := $x[0]; my @v := $x[1]; my @p = $type.roll($n); my $one = @v[$at % @v.elems];
    ('count' => equal(+@p, $n), 'its own' => !@p.grep({ !is-one-of($_, @v) }), 'no argument' => is-one-of($type.roll, @v), 'of a value' => $type === Bool || $one.roll.head === $one, 'n of a value' => $type === Bool || alike($one.roll($n).List, ($one xx $n).List)) };
my &ranges = -> $a, $b { (($a .. $b), $a, $b), (($a ^.. $b), $a + 1, $b), (($a ..^ $b), $a, $b - 1), (($a ^..^ $b), $a + 1, $b - 1) };
law 'pick from a whole range, huge or of one, with ends in or out, is inside it and without repeats', pairs-of(((1, 1_000_000), (1, 10 ** 1000), (-10 ** 30, 10 ** 30), (1, 2), (5, 5), (3, 9), (-4, 4), (0, 2 ** 64)).map({ |ranges(|$_) }).List, (0, 1, 2, 5, 50).list), -> $x, $n { my ($r, $lo, $hi) = @$x; my @p = $r.pick($n); my $k = $n min (0 max $hi - $lo + 1); my $one := $r.pick;
    ('count' => equal(+@p, $k), 'once' => equal(@p.unique.elems, $k), 'inside' => !@p.grep({ !($lo <= $_ <= $hi) }), 'no argument' => $hi < $lo ?? $one === Nil !! $lo <= $one <= $hi) };
law 'roll from a whole range, huge or of one, with ends in or out, is inside it', pairs-of(((1, 1_000_000), (1, 10 ** 1000), (-10 ** 30, 10 ** 30), (1, 2), (3, 9), (0, 2 ** 64)).map({ |ranges(|$_) }).grep({ .[1] <= .[2] }).List, (0, 1, 2, 5, 20).list), -> $x, $n { my ($r, $lo, $hi) = @$x; my @p = $r.roll($n); ('count' => equal(+@p, $n), 'inside' => !@p.grep({ !($lo <= $_ <= $hi) }), 'no argument' => $lo <= $r.roll <= $hi) };
law 'pick and roll from a range of strings or fractions go by its successors', pairs-of((('a' .. 'z', ('a' .. 'z').List), ('b' .. 'e', <b c d e>), ('x' ..^ 'z', <x y>), (1.1 .. 3.1, (1.1, 2.1, 3.1)), (1.1 .. 3, (1.1, 2.1)), (0.5 ^.. 4, (1.5, 2.5, 3.5)), (1.5e0 .. 3.7e0, (1.5e0, 2.5e0, 3.5e0))), (0, 1, 2, 5, 60).list), -> $x, $n { my $r = $x[0]; my @v := $x[1]; my @p = $r.pick($n); my @r = $r.roll($n);
    ('pick' => @p == ($n min +@v) && +@p.unique == +@p && !@p.grep({ !is-one-of($_, @v) }), 'roll' => @r == $n && !@r.grep({ !is-one-of($_, @v) }), 'one' => is-one-of($r.pick, @v) && is-one-of($r.roll, @v), 'all' => alike($r.pick(*).sort.List, @v.List)) };
law 'rand of a range stays inside, off an end that is left out, and is not always the same', ((0.1, 0.100001), (0, 1), (-5, 5), (2.5e0, 1e10), (7, 7.5)), -> ($a, $b) { my @all = (($a .. $b), ($a ^.. $b), ($a ..^ $b), ($a ^..^ $b)).map(-> $r { ($r, (^50).map({ $r.rand }).List) });
    ('inside' => !@all.grep({ my $r = .[0]; .[1].grep({ $_ !~~ $r }) }), 'varied' => !@all.grep({ .[1].unique < 40 })) };
law 'pick and roll of a hash, its keys strings or objects, give its pairs', pairs-of(({ a => 1 }, { a => 1, b => Any, '' => [1, 2], c => 1 }, :{ question => 42 }, :{ 42 => 'foo', (True) => False, 42e0 => 1/2 }, :{ (Int) => Str }).List, (0, 1, 2, 9).list), -> %h, $n { my @v = %h.pairs; my @p = %h.pick($n); my @r = %h.roll($n);
    ('pick' => is-one-of(%h.pick, @v), 'roll' => is-one-of(%h.roll, @v), 'pick(n)' => @p == ($n min +@v) && !@p.grep({ !is-one-of($_, @v) }), 'roll(n)' => @r == $n && !@r.grep({ !is-one-of($_, @v) }), 'pick(*)' => alike(%h.pick(*).map(*.raku).sort.List, @v.map(*.raku).sort.List)) };
law 'pick(**) never ends and gives the whole list, reordered, round after round', @full, -> @a { my $p := @a.pick(**); my $lazy = $p.is-lazy; my @h = $p.head(3 * @a); my @s = @a.sort;
    ('lazy' => $lazy, 'rounds' => @h.elems == 3 * @a && !@h.rotor(+@a).grep({ .sort.List !eqv @s.List })) };

done-laws;
