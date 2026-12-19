# Laws behind roast/S32-list/combinations.t, permutations.t and cross.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub fact($n) { [*] 1 .. $n }
sub choose($n, $k) { 0 <= $k <= $n ?? fact($n) div (fact($k) * fact($n - $k)) !! 0 }

my @nk    = (0 .. 7).map(-> $n { |(0 .. $n + 1).map(-> $k { ($n, $k) }) }).list;
my @sizes = (0 .. 6).list;
my @small = int-lists(:n(80), :max(5));
my @two   = pairs-of(@small, @small, :n(200));
my @three = triples-of(@small, @small, @small, :n(100));

# ---- combinations ----

law 'there are n-choose-k combinations of k from n', @nk, -> $n, $k { equal((^$n).combinations($k).elems, choose($n, $k)) };
law 'each combination has k elements, in the order of the list, none twice', @nk, -> $n, $k {
    so (^$n).combinations($k).map({ .elems == $k && ?([<] $_) }).all };
law 'the combinations are all different and come in order', @nk, -> $n, $k { my @c = (^$n).combinations($k).map(*.List);
    equal(@c.map(*.Str).unique.elems, @c.elems) && so @c.rotor(2 => -1).map({ (.[0] cmp .[1]) === Less }).all };
law 'combinations with no size are every subset, shortest first', (0 .. 7).list, -> $n { my @c = (^$n).combinations.map(*.List);
    ('count' => equal(@c.elems, 2 ** $n), 'by size' => alike(@c.List, (0 .. $n).map({ |(^$n).combinations($_).map(*.List) }).List),
     'sets' => equal(@c.map(*.Set).unique(:with(&[eqv])).elems, 2 ** $n)) };
law 'combinations of a range of sizes',          @nk, -> $n, $k {
    alike((^$n).combinations(0 .. $k).map(*.List).List, (0 .. $k).map({ |(^$n).combinations($_).map(*.List) }).List) };
law 'what a combination leaves out is a combination too', @nk, -> $n, $k {
    alike((^$n).combinations($k).map({ ((^$n) (-) $_).keys.sort.List }).sort.List, (^$n).combinations($n - $k).map(*.List).sort.List) };
law 'combinations of a list are the list at combinations of its indices', pairs-of(@small, (0 .. 5).list, :n(150)), -> @a, $k {
    alike(@a.combinations($k).map(*.List).List, (^@a).combinations($k).map({ @a[$_].List }).List) };
law 'the sub form counts from zero',             @nk, -> $n, $k {
    alike(combinations($n, $k).map(*.List).List, (^$n).combinations($k).map(*.List).List) && alike(combinations($n).map(*.List).List, (^$n).combinations.map(*.List).List) };
law 'more than there are, or fewer than none, gives nothing', (0 .. 6).list, -> $n {
    alike((^$n).combinations($n + 1).List, ()) && alike((^$n).combinations(-1).List, ()) && alike((^$n).combinations(0).map(*.List).List, ((),)) };
law 'Pascal: with the first element or without it', @nk.grep(*.[0] > 0).list, -> $n, $k {
    equal((^$n).combinations($k).elems, (^$n).combinations($k).grep(*.[0] === 0).elems + (1 ..^ $n).combinations($k).elems) };

# ---- permutations ----

law 'there are n! permutations',                 @sizes, -> $n { equal((^$n).permutations.elems, fact($n)) };
law 'each permutation holds every element once', @sizes, -> $n { so (^$n).permutations.map({ alike(.sort.List, (^$n).List) }).all };
law 'the permutations are all different and come in order', @sizes, -> $n { my @p = (^$n).permutations.map(*.List);
    equal(@p.map(*.Str).unique.elems, @p.elems) && so @p.rotor(2 => -1).map({ (.[0] cmp .[1]) === Less }).all };
law 'the first permutation is the list and the last is its reverse', @sizes, -> $n {
    alike((^$n).permutations.head.List, (^$n).List) && alike((^$n).permutations.tail.List, (^$n).reverse.List) };
law 'permutations of a list are the list at permutations of its indices', @small, -> @a {
    alike(@a.permutations.map(*.List).List, (^@a).permutations.map({ @a[$_].List }).List) };
law 'the sub form counts from zero',             @sizes, -> $n {
    alike(permutations($n).map(*.List).List, (^$n).permutations.map(*.List).List) && alike(permutations((^$n).List).map(*.List).List, (^$n).permutations.map(*.List).List) };
law 'the permutations that start with x are x and the permutations of the rest', (1 .. 5).list, -> $n {
    so (^$n).map(-> $x { alike((^$n).permutations.grep(*.[0] == $x).map(*.skip.List).List, (^$n).grep(* != $x).permutations.map(*.List).List) }).all };
law 'the inverse of a permutation is a permutation', (0 .. 5).list, -> $n {
    alike((^$n).permutations.map(-> $p { my @inv; @inv[$p[$_]] = $_ for ^$n; @inv.List }).sort.List, (^$n).permutations.map(*.List).sort.List) };
law 'a permutation of the sum is the sum',       @small, -> @a { so @a.permutations.map(*.sum).all == @a.sum };
law 'permutations of nothing is one empty permutation', [1], -> $ { alike(().permutations.map(*.List).List, ((),)) && alike(permutations(0).map(*.List).List, ((),)) };

# ---- cross ----

law 'a cross has the product of the lengths',    @two, -> @a, @b { equal((@a X @b).elems, @a.elems * @b.elems) && equal(cross(@a, @b).elems, @a.elems * @b.elems) };
law 'a cross is every pair, the right side turning fastest', @two, -> @a, @b { my @x = (@a X @b);
    so (^@a X ^@b).map(-> ($i, $j) { alike(@x[$i * @b + $j].List, (@a[$i], @b[$j])) }).all };
law 'a cross is a map inside a map',             @two, -> @a, @b { alike((@a X @b).map(*.List).List, @a.map(-> $x { |@b.map(-> $y { ($x, $y) }) }).List) };
law 'the sub and the operator agree',            @two, -> @a, @b {
    ('cross' => alike(cross(@a, @b).map(*.List).List, (@a X @b).map(*.List).List), ':with' => alike(cross(@a, @b, :with(&[+])).List, (@a X+ @b).List),
     '[X]' => alike(([X] @a, @b).map(*.List).List, (@a X @b).map(*.List).List)) };
law 'a cross with an operator applies it to each pair', @two, -> @a, @b {
    ('X+' => alike((@a X+ @b).List, (@a X @b).map({ .[0] + .[1] }).List), 'X*' => alike((@a X* @b).List, (@a X @b).map({ .[0] * .[1] }).List),
     'X~' => alike((@a X~ @b).List, (@a X @b).map({ .[0] ~ .[1] }).List), 'X=>' => alike((@a X=> @b).List, (@a X @b).map({ .[0] => .[1] }).List),
     'Xcmp' => alike((@a Xcmp @b).List, (@a X @b).map({ .[0] cmp .[1] }).List)) };
law 'the sum of X* is the product of the sums',  @two, -> @a, @b { equal((@a X* @b).sum, @a.sum * @b.sum) };
law 'a cross of three',                          @three, -> @a, @b, @c {
    ('count' => equal((@a X @b X @c).elems, @a * @b * @c), 'tuples' => so (@a X @b X @c).map(*.elems).all == 3,
     'nested' => alike((@a X @b X @c).map(*.List).List, (@a X @b).map(-> $p { |@c.map(-> $z { (|$p, $z) }) }).List),
     'X+' => alike((@a X+ @b X+ @c).List, (@a X @b X @c).map(*.sum).List), 'cross' => alike(cross(@a, @b, @c).map(*.List).List, (@a X @b X @c).map(*.List).List)) };
law 'a cross with nothing is nothing',           @small, -> @a { alike((@a X ()).List, ()) && alike((() X @a).List, ()) && alike((@a X+ ()).List, ()) };
law 'a cross with one value pairs it with each', pairs-of(@small, (-5 .. 5).list, :n(150)), -> @a, $x {
    alike((@a X $x).map(*.List).List, @a.map({ ($_, $x) }).List) && alike(($x X @a).map(*.List).List, @a.map({ ($x, $_) }).List) && alike((@a X+ $x).List, @a.map(* + $x).List) };
law 'crossing the other way round swaps each pair', @two, -> @a, @b {
    alike((@b X @a).map(*.reverse.List).sort.List, (@a X @b).map(*.List).sort.List) };
law 'a cross of a list with itself holds the diagonal', @small, -> @a { my @x = (@a X @a);
    so (^@a).map({ alike(@x[$_ * @a + $_].List, (@a[$_], @a[$_])) }).all };
law 'a cross of ranges, and of a lazy left side', pairs-of((0 .. 5).list, (0 .. 5).list), -> $m, $n {
    alike((^$m X ^$n).map(*.List).List, ((^$m).List X (^$n).List).map(*.List).List) && alike(((1 .. *) X ^($n + 1)).head($m).map(*.List).List, ((1 .. $m + 1).List X (^($n + 1)).List).head($m).map(*.List).List) };

done-laws;
