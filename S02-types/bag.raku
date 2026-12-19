# Laws behind roast/S02-types/bag.t, baghash.t, baggy.t and bag-iterator.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(120));
my @keys  = (-6 .. 6).list;
my @two   = pairs-of(@lists, @lists, :n(300));
my @three = triples-of(@lists, @lists, @lists, :n(300));
my @with  = pairs-of(@lists, @keys, :n(300));

# The same bag in every key, as a plain list of counts.
sub counts($b) { @keys.map({ $b{$_} }).List }
sub by-key($a, $b, &f) { @keys.map({ f($a{$_}, $b{$_}) }).List }

# What a Bag is.
law 'a Bag counts each element',                    @with,  -> $l, $x { equal($l.Bag{$x}, $l.grep($x).elems) };
law 'elems is the number of distinct elements, total the number of all', @lists, -> $l { my $b = $l.Bag;
    ('elems' => equal($b.elems, $l.unique.elems), 'total' => equal($b.total, $l.elems), 'sum' => equal($b.values.sum, $l.elems), '+' => equal(+$b, $l.elems)) };
law 'the keys of a Bag are the keys of the Set',    @lists, -> $l { alike($l.Bag.keys.sort.List, $l.Set.keys.sort.List) };
law 'every count is a positive Int',                @lists, -> $l { so $l.Bag.values.all ~~ Int:D && so $l.Bag.values.all > 0 };
law 'a Bag is true iff it is not empty',            @lists, -> $l { $l.Bag.Bool === ?$l.elems };
law 'bag(), .Bag and Bag.new agree',                @lists, -> $l { ('bag' => alike(bag(|$l), $l.Bag), 'new' => alike(Bag.new(|$l), $l.Bag)) };
law 'the order of the elements does not matter',    @lists, -> $l { alike($l.reverse.Bag, $l.Bag) && $l.sort.Bag === $l.Bag };
law 'kxxv gives the elements back',                 @lists, -> $l { alike($l.Bag.kxxv.sort.List, $l.sort.List) };
law 'pairs are element => count; a Bag of pairs sums them', @lists, -> $l { my $b = $l.Bag;
    ('pairs' => so($b.pairs.all ~~ Pair) && alike($b.pairs.map({ .key xx .value }).flat.sort.List, $l.sort.List),
     'from pairs' => alike($b.pairs.Bag, $b), 'new-from-pairs' => alike(Bag.new-from-pairs($b.pairs), $b),
     'antipairs' => alike($b.antipairs.map({ .value => .key }).Bag, $b), 'kv' => equal($b.kv.elems, 2 * $b.elems)) };
law 'Bag.new does not take pairs apart',            @lists, -> $l { my $b = Bag.new($l.Bag.pairs);
    equal($b.elems, $l.Bag.elems) && so $b.keys.all ~~ Pair };
law 'a missing element counts 0 and does not exist', @with, -> $l, $x { my $b = $l.Bag;
    ($b{$x}:exists) === ?$l.grep($x) && ($b{$x} == 0) === !$l.grep($x) };
law 'membership is a positive count',               @with,  -> $l, $x { my $b = $l.Bag;
    ('(elem)' => ($x (elem) $b) === ($b{$x} > 0), '∈' => ($x ∈ $b) === ($b{$x} > 0), '(cont)' => ($b (cont) $x) === ($b{$x} > 0)) };
law 'a Bag cannot be changed',                      @lists, -> $l { my $b = $l.Bag;
    ('assign' => !(try { $b{99} = 2; 1 }), '++' => !(try { $b{99}++; 1 }), 'delete' => !(try { $b{$l[0] // 0}:delete; 1 })) };
law 'Bag.raku round trips',                         @lists, -> $l { use MONKEY-SEE-NO-EVAL; alike(EVAL($l.Bag.raku), $l.Bag) };
law 'two Bags of the same elements are ===',        @lists, -> $l { $l.Bag === $l.reverse.Bag };
law 'a Bag is a Set with counts: .Set forgets them', @lists, -> $l { alike($l.Bag.Set, $l.Set) && alike($l.Set.Bag, $l.unique.Bag) };
law 'min, max of the counts and their keys',        @lists.grep(*.elems).list, -> $l { my $b = $l.Bag;
    ('max' => equal($b.values.max, $l.map({ $l.grep($_).elems }).max), 'maxpairs' => so($b.maxpairs.map(*.value).all == $b.values.max),
     'minpairs' => so($b.minpairs.map(*.value).all == $b.values.min)) };

# The operators, key by key.
law 'union is the larger count',        @two, -> $a, $b { alike(counts($a.Bag (|) $b.Bag), by-key($a.Bag, $b.Bag, &max)) };
law 'intersection is the smaller count', @two, -> $a, $b { alike(counts($a.Bag (&) $b.Bag), by-key($a.Bag, $b.Bag, &min)) };
law 'addition adds the counts',         @two, -> $a, $b { alike(counts($a.Bag (+) $b.Bag), by-key($a.Bag, $b.Bag, &[+])) };
law 'multiplication multiplies the counts', @two, -> $a, $b { alike(counts($a.Bag (.) $b.Bag), by-key($a.Bag, $b.Bag, &[*])) };
law 'difference subtracts, never below 0', @two, -> $a, $b { alike(counts($a.Bag (-) $b.Bag), by-key($a.Bag, $b.Bag, { max(0, $^x - $^y) })) };
law 'symmetric difference is the distance between the counts', @two, -> $a, $b {
    alike(counts($a.Bag (^) $b.Bag), by-key($a.Bag, $b.Bag, { abs($^x - $^y) })) };
law 'the results are Bags, with no zero counts', @two, -> $a, $b { my ($s, $t) = $a.Bag, $b.Bag;
    so ($s (|) $t, $s (&) $t, $s (+) $t, $s (-) $t, $s (.) $t, $s (^) $t).map({ $_ ~~ Bag && so .values.all > 0 }).all };

# The algebra.
law 'union, intersection, addition and multiplication are commutative', @two, -> $a, $b { my ($s, $t) = $a.Bag, $b.Bag;
    ('|' => alike($s (|) $t, $t (|) $s), '&' => alike($s (&) $t, $t (&) $s), '+' => alike($s (+) $t, $t (+) $s),
     '.' => alike($s (.) $t, $t (.) $s), '^' => alike($s (^) $t, $t (^) $s)) };
law 'union, intersection, addition and multiplication are associative', @three, -> $a, $b, $c { my ($s, $t, $u) = $a.Bag, $b.Bag, $c.Bag;
    ('|' => alike(($s (|) $t) (|) $u, $s (|) ($t (|) $u)), '&' => alike(($s (&) $t) (&) $u, $s (&) ($t (&) $u)),
     '+' => alike(($s (+) $t) (+) $u, $s (+) ($t (+) $u)), '.' => alike(($s (.) $t) (.) $u, $s (.) ($t (.) $u))) };
law 'the empty bag is the identity of union and addition', @lists, -> $l { my $b = $l.Bag;
    ('|' => alike($b (|) bag(), $b), '+' => alike($b (+) bag(), $b), '-' => alike($b (-) bag(), $b), '&' => alike($b (&) bag(), bag()),
     '.' => alike($b (.) bag(), bag()), '^' => alike($b (^) bag(), $b)) };
law 'a bag with itself',                @lists, -> $l { my $b = $l.Bag;
    ('|' => alike($b (|) $b, $b), '&' => alike($b (&) $b, $b), '-' => alike($b (-) $b, bag()), '^' => alike($b (^) $b, bag()),
     '+' => equal(($b (+) $b).total, 2 * $b.total)) };
law 'a (+) b is (a (|) b) (+) (a (&) b)', @two, -> $a, $b { my ($s, $t) = $a.Bag, $b.Bag; alike($s (+) $t, ($s (|) $t) (+) ($s (&) $t)) };
law '(a (-) b) (+) (a (&) b) is a',     @two, -> $a, $b { my ($s, $t) = $a.Bag, $b.Bag; alike(($s (-) $t) (+) ($s (&) $t), $s) };
law 'total of a sum is the sum of the totals', @two, -> $a, $b { equal(($a.Bag (+) $b.Bag).total, $a.elems + $b.elems) };
law 'adding bags is concatenating lists', @two, -> $a, $b { alike($a.Bag (+) $b.Bag, (|$a, |$b).Bag) };
law 'the Unicode operators are the ASCII ones', @two, -> $a, $b { my ($s, $t) = $a.Bag, $b.Bag;
    ('∪' => alike($s ∪ $t, $s (|) $t), '∩' => alike($s ∩ $t, $s (&) $t), '⊎' => alike($s ⊎ $t, $s (+) $t), '⊍' => alike($s ⊍ $t, $s (.) $t),
     '∖' => alike($s ∖ $t, $s (-) $t), '⊖' => alike($s ⊖ $t, $s (^) $t), '⊆' => ($s ⊆ $t) === ($s (<=) $t), '⊂' => ($s ⊂ $t) === ($s (<) $t),
     '⊇' => ($s ⊇ $t) === ($s (>=) $t), '⊃' => ($s ⊃ $t) === ($s (>) $t)) };
law 'a Set and a Bag give a Bag; two Sets under (+) give a Bag', @two, -> $a, $b {
    ('|' => alike($a.Set (|) $b.Bag, $a.Set.Bag (|) $b.Bag), '&' => alike($a.Bag (&) $b.Set, $a.Bag (&) $b.Set.Bag),
     '+' => alike($a.Set (+) $b.Set, $a.Set.Bag (+) $b.Set.Bag), '.' => ($a.Set (.) $b.Set) ~~ Bag) };

# Subsets.
law 'a (<=) b iff no count of a is larger', @two, -> $a, $b { my ($s, $t) = $a.Bag, $b.Bag; ($s (<=) $t) === so by-key($s, $t, &[<=]).all };
law 'a (<=) b iff a (&) b is a, iff a (-) b is empty', @two, -> $a, $b { my ($s, $t) = $a.Bag, $b.Bag;
    ('&' => ($s (<=) $t) === (($s (&) $t) eqv $s), '|' => ($s (<=) $t) === (($s (|) $t) eqv $t), '-' => ($s (<=) $t) === !($s (-) $t)) };
law 'a (<) b iff a (<=) b and they differ; (>=) and (>) mirror', @two, -> $a, $b { my ($s, $t) = $a.Bag, $b.Bag;
    ('<' => ($s (<) $t) === (($s (<=) $t) && $s !eqv $t), '>=' => ($s (>=) $t) === ($t (<=) $s), '>' => ($s (>) $t) === ($t (<) $s),
     '==' => ($s (==) $t) === ($s eqv $t)) };
law 'the parts are sub-bags of the whole', @two, -> $a, $b { my ($s, $t) = $a.Bag, $b.Bag;
    ('&' => ($s (&) $t) (<=) $s, '|' => $s (<=) ($s (|) $t), '+' => $s (<=) ($s (+) $t), '-' => ($s (-) $t) (<=) $s) };

# BagHash.
law 'a BagHash holds what the Bag holds', @lists, -> $l { my $h = $l.BagHash;
    ('type' => $h ~~ BagHash, 'counts' => alike(counts($h), counts($l.Bag)), 'Bag' => alike($h.Bag, $l.Bag), 'total' => equal($h.total, $l.elems),
     'back' => alike($l.Bag.BagHash.Bag, $l.Bag)) };
law 'h{x}++ is adding one x',            @with,  -> $l, $x { my $h = $l.BagHash; $h{$x}++; alike($h.Bag, (|$l, $x).Bag) };
law 'h{x} += n and h.add(x) add',        @with,  -> $l, $x { my $h = $l.BagHash; $h{$x} += 3; my $g = $l.BagHash; $g.add($x) for ^3;
    alike($h.Bag, $l.Bag (+) ($x xx 3).Bag) && alike($g.Bag, $h.Bag) };
law 'h{x}-- removes one, and stops at none', @with, -> $l, $x { my $h = $l.BagHash; $h{$x}--; my $g = $l.BagHash; $g.remove($x);
    alike($h.Bag, $l.Bag (-) bag($x)) && alike($g.Bag, $h.Bag) };
law 'a count set to 0 removes the element; delete gives the count', @with, -> $l, $x {
    my $h = $l.BagHash; $h{$x} = 0; my $g = $l.BagHash; my $was = $g{$x}:delete;
    ('0' => !($h{$x}:exists) && equal($h.total, $l.elems - $l.grep($x).elems), 'delete' => alike($g.Bag, $h.Bag), 'was' => same($was, $l.grep($x).elems)) };
law 'assigning a count sets it',         triples-of(@lists, @keys, (0 .. 5).list), -> $l, $x, $n { my $h = $l.BagHash; $h{$x} = $n;
    equal($h{$x}, $n) && equal($h.total, $l.elems - $l.grep($x).elems + $n) };
law 'grab(*) empties a BagHash and gives every element', @lists, -> $l { my $h = $l.BagHash; my @g = $h.grab(*);
    alike(@g.sort.List, $l.sort.List) && $h.elems == 0 && $h.total == 0 };
law 'a clone of a BagHash is independent', @lists, -> $l { my $h = $l.BagHash; my $c = $h.clone; $c{99} = 4; !$h{99} && $c{99} == 4 };
law 'a BagHash value can be changed through its pair', @lists.grep(*.elems).list, -> $l { my $h = $l.BagHash;
    .value++ for $h.pairs; equal($h.total, $l.elems + $l.unique.elems) };

# Taking elements out.
law 'pick(*) gives every element once per count', @lists, -> $l { alike($l.Bag.pick(*).sort.List, $l.sort.List) };
law 'pick(n) gives min(n, total) elements, all from the bag', pairs-of(@lists, (0 .. 10).list), -> $l, $n { my @p = $l.Bag.pick($n);
    equal(@p.elems, min($n, $l.elems)) && ?(@p.Bag (<=) $l.Bag) };
law 'roll(n) gives n elements of a non-empty bag', pairs-of(@lists.grep(*.elems), (0 .. 10).list), -> $l, $n { my @r = $l.Bag.roll($n);
    equal(@r.elems, $n) && so @r.all (elem) $l.Bag };
law 'pickpairs(*) gives every pair once', @lists, -> $l { alike($l.Bag.pickpairs(*).sort.List, $l.Bag.pairs.sort.List) };

# Coercions.
law 'a Hash of counts becomes that Bag',  @lists, -> $l { my %h; %h{"k$_"}++ for $l.list; alike(%h.Bag, $l.map({ "k$_" }).Bag) };
law 'Bag.Mix and Bag.Set and back',       @lists, -> $l { my $b = $l.Bag;
    ('Mix' => alike($b.Mix.Bag, $b), 'MixHash' => alike($b.MixHash.Bag, $b), 'Set' => alike($b.Set.keys.sort.List, $b.keys.sort.List),
     'Bag' => $b.Bag === $b, 'hash' => alike($b.hash.values.sum, $b.total)) };
law 'ACCEPTS: a Bag smart-matches an equal one', @two, -> $a, $b { ($a.Bag ~~ $b.Bag) === ($a.Bag eqv $b.Bag) };

table 'bag-gist', (^5).map({ (flat ^$_, ^$_).list }), -> $l { $l.Bag.gist.chars };

done-laws;
