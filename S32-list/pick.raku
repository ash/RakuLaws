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

done-laws;
