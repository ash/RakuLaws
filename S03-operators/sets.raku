# Laws behind roast/S03-operators/set_addition.t, set_difference.t, set_elem.t, set_equality.t, set_intersection.t, set_multiply.t, set_proper_subset.t, set_subset.t, set_symmetric_difference.t and set_union.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Lists of small integers with many repeats; the operators coerce them to Sets or Bags.
my @l  = int-lists(:n(120));
my @ll = pairs-of(@l, @l);
my @lll = triples-of(@l, @l, @l);
my @e  = (-6 .. 6).list;
sub S(@a) { @a.Set }
sub B(@a) { @a.Bag }
sub in(@a, $x) { so @a.first(* == $x).defined }
sub count(@a, $x) { +@a.grep(* == $x) }

# Membership.
law 'x (elem) list iff the list has it',      pairs-of(@e, @l), -> $x, @a { my $t = in(@a, $x);
    ('(elem)' => same($x (elem) @a, $t), '∈' => same($x ∈ @a, $t), '∉' => same($x ∉ @a, !$t), '(cont)' => same(@a (cont) $x, $t), '∋' => same(@a ∋ $x, $t),
     '∌' => same(@a ∌ $x, !$t), 'Set' => same($x ∈ S(@a), $t), 'Bag' => same($x ∈ B(@a), $t), 'subscript' => same(S(@a){$x}, $t)) };

# Union, intersection, difference, symmetric difference: by membership.
law 'x is in a ∪ b iff it is in a or in b',   triples-of(@e, @l, @l), -> $x, @a, @b { same($x ∈ (@a ∪ @b), in(@a, $x) || in(@b, $x)) && same($x ∈ (@a (|) @b), in(@a, $x) || in(@b, $x)) };
law 'x is in a ∩ b iff it is in a and in b',  triples-of(@e, @l, @l), -> $x, @a, @b { same($x ∈ (@a ∩ @b), in(@a, $x) && in(@b, $x)) && same($x ∈ (@a (&) @b), in(@a, $x) && in(@b, $x)) };
law 'x is in a ∖ b iff it is in a and not in b', triples-of(@e, @l, @l), -> $x, @a, @b { same($x ∈ (@a ∖ @b), in(@a, $x) && !in(@b, $x)) && same($x ∈ (@a (-) @b), in(@a, $x) && !in(@b, $x)) };
law 'x is in a ⊖ b iff it is in exactly one', triples-of(@e, @l, @l), -> $x, @a, @b { same($x ∈ (@a ⊖ @b), in(@a, $x) != in(@b, $x)) && same($x ∈ (@a (^) @b), in(@a, $x) != in(@b, $x)) };
law 'the operators on lists give Sets, the same as on Sets', @ll, -> @a, @b {
    ('∪' => alike(@a ∪ @b, S(@a) ∪ S(@b)), '∩' => alike(@a ∩ @b, S(@a) ∩ S(@b)), '∖' => alike(@a ∖ @b, S(@a) ∖ S(@b)), '⊖' => alike(@a ⊖ @b, S(@a) ⊖ S(@b)),
     'type' => (@a ∪ @b) ~~ Set && (@a ∩ @b) ~~ Set && (@a ∖ @b) ~~ Set && (@a ⊖ @b) ~~ Set) };
law 'the ASCII forms are the Unicode ones',   @ll, -> @a, @b {
    alike(@a (|) @b, @a ∪ @b) && alike(@a (&) @b, @a ∩ @b) && alike(@a (-) @b, @a ∖ @b) && alike(@a (^) @b, @a ⊖ @b) && alike(@a (+) @b, @a ⊎ @b) && alike(@a (.) @b, @a ⊍ @b)
    && same(@a (<=) @b, @a ⊆ @b) && same(@a (<) @b, @a ⊂ @b) && same(@a (>=) @b, @a ⊇ @b) && same(@a (>) @b, @a ⊃ @b) && same(@a (==) @b, @a ≡ @b) };

# The algebra of sets.
law '∪ and ∩ commute',                        @ll, -> @a, @b { alike(@a ∪ @b, @b ∪ @a) && alike(@a ∩ @b, @b ∩ @a) && alike(@a ⊖ @b, @b ⊖ @a) };
law '∪ and ∩ are associative',                @lll, -> @a, @b, @c { alike((@a ∪ @b) ∪ @c, @a ∪ (@b ∪ @c)) && alike((@a ∩ @b) ∩ @c, @a ∩ (@b ∩ @c)) && alike(@a ∪ @b ∪ @c, (@a ∪ @b) ∪ @c) && alike(@a ∩ @b ∩ @c, (@a ∩ @b) ∩ @c) };
law '∪ and ∩ distribute over each other',     @lll, -> @a, @b, @c { alike(@a ∩ (@b ∪ @c), (@a ∩ @b) ∪ (@a ∩ @c)) && alike(@a ∪ (@b ∩ @c), (@a ∪ @b) ∩ (@a ∪ @c)) };
law 'idempotence, identity and absorption',   @ll, -> @a, @b { my $s = S(@a);
    ('a ∪ a' => alike(@a ∪ @a, $s), 'a ∩ a' => alike(@a ∩ @a, $s), 'a ∪ ∅' => alike(@a ∪ (), $s), 'a ∩ ∅' => alike(@a ∩ (), set()), 'a ∖ a' => alike(@a ∖ @a, set()),
     'a ∖ ∅' => alike(@a ∖ (), $s), 'a ⊖ a' => alike(@a ⊖ @a, set()), 'absorb ∪' => alike(@a ∪ (@a ∩ @b), $s), 'absorb ∩' => alike(@a ∩ (@a ∪ @b), $s), '∅' => alike(∅, set())) };
law 'De Morgan, relative to a third set',     @lll, -> @a, @b, @c { alike(@c ∖ (@a ∪ @b), (@c ∖ @a) ∩ (@c ∖ @b)) && alike(@c ∖ (@a ∩ @b), (@c ∖ @a) ∪ (@c ∖ @b)) };
law 'a ⊖ b is (a ∖ b) ∪ (b ∖ a), and (a ∪ b) ∖ (a ∩ b)', @ll, -> @a, @b { alike(@a ⊖ @b, (@a ∖ @b) ∪ (@b ∖ @a)) && alike(@a ⊖ @b, (@a ∪ @b) ∖ (@a ∩ @b)) };
law '⊖ of two is associative as a nested operation', @lll, -> @a, @b, @c { alike((@a ⊖ @b) ⊖ @c, @a ⊖ (@b ⊖ @c)) };
law 'a ∖ b is a ∩ (a ∖ b), and a is (a ∖ b) ∪ (a ∩ b)', @ll, -> @a, @b { alike(S(@a), (@a ∖ @b) ∪ (@a ∩ @b)) && alike((@a ∖ @b) ∩ @b, set()) };
law '|a ∪ b| == |a| + |b| - |a ∩ b|',         @ll, -> @a, @b { equal((@a ∪ @b).elems, S(@a).elems + S(@b).elems - (@a ∩ @b).elems) && equal((@a ⊖ @b).elems, (@a ∪ @b).elems - (@a ∩ @b).elems) };
law 'the elements of a Set are the unique elements of the list', @l, -> @a { alike(S(@a).keys.sort.List, @a.unique.sort.List) && equal(S(@a).elems, @a.unique.elems) };

# Subsets and equality.
law 'a ⊆ b iff every element of a is in b',   @ll, -> @a, @b { my $t = so @a.map({ in(@b, $_) }).all;
    ('⊆' => same(@a ⊆ @b, $t), '⊇' => same(@b ⊇ @a, $t), '⊈' => same(@a ⊈ @b, !$t), '⊉' => same(@b ⊉ @a, !$t), 'by ∪' => same($t, (@a ∪ @b) eqv S(@b)), 'by ∩' => same($t, (@a ∩ @b) eqv S(@a))) };
law 'a ⊂ b iff a ⊆ b and they differ',        @ll, -> @a, @b { my $t = (@a ⊆ @b) && !(@b ⊆ @a);
    ('⊂' => same(@a ⊂ @b, $t), '⊃' => same(@b ⊃ @a, $t), '⊄' => same(@a ⊄ @b, !$t), '⊅' => same(@b ⊅ @a, !$t), 'by size' => same($t, (@a ⊆ @b) && S(@a).elems < S(@b).elems)) };
law 'a ≡ b iff each is a subset of the other', @ll, -> @a, @b { my $t = (@a ⊆ @b) && (@b ⊆ @a);
    ('≡' => same(@a ≡ @b, $t), '≢' => same(@a ≢ @b, !$t), '(==)' => same(@a (==) @b, $t), 'eqv of Sets' => same(S(@a) eqv S(@b), $t), 'sorted unique' => same($t, @a.unique.sort.List eqv @b.unique.sort.List)) };
law '⊆ is reflexive and transitive; ∅ is under everything', @lll, -> @a, @b, @c { (@a ⊆ @a) && (() ⊆ @a) && !(@a ⊂ @a) && (@a ∩ @b ⊆ @a) && (@a ⊆ @a ∪ @b)
    && (!((@a ⊆ @b) && (@b ⊆ @c)) || (@a ⊆ @c)) };

# Bags: the operators count.
law 'a ⊎ b adds the counts',                  triples-of(@e, @l, @l), -> $x, @a, @b { my $r = @a ⊎ @b; $r ~~ Bag && equal($r{$x}, count(@a, $x) + count(@b, $x)) && equal($r.total, @a + @b) };
law 'a ⊍ b multiplies the counts',            triples-of(@e, @l, @l), -> $x, @a, @b { my $r = @a ⊍ @b; $r ~~ Bag && equal($r{$x}, count(@a, $x) * count(@b, $x)) };
law 'on Bags, ∪ takes the larger count and ∩ the smaller', triples-of(@e, @l, @l), -> $x, @a, @b { my ($p, $q) = count(@a, $x), count(@b, $x);
    ('∪' => equal((B(@a) ∪ B(@b)){$x}, max($p, $q)), '∩' => equal((B(@a) ∩ B(@b)){$x}, min($p, $q)), '∖' => equal((B(@a) ∖ B(@b)){$x}, max(0, $p - $q)),
     '⊖' => equal((B(@a) ⊖ B(@b)){$x}, abs($p - $q)), 'types' => (B(@a) ∪ B(@b)) ~~ Bag && (B(@a) ∩ B(@b)) ~~ Bag && (B(@a) ∖ B(@b)) ~~ Bag) };
law 'on Bags, a ⊆ b iff no count in a is larger', @ll, -> @a, @b { my $t = so @e.map({ count(@a, $_) <= count(@b, $_) }).all;
    ('⊆' => same(B(@a) ⊆ B(@b), $t), '⊇' => same(B(@b) ⊇ B(@a), $t), '⊂' => same(B(@a) ⊂ B(@b), $t && @a < @b), '⊃' => same(B(@b) ⊃ B(@a), $t && @a < @b)) };
law 'Bag identities',                         @ll, -> @a, @b { my ($p, $q) = B(@a), B(@b);
    ('⊎ commutes' => alike($p ⊎ $q, $q ⊎ $p), '⊍ commutes' => alike($p ⊍ $q, $q ⊍ $p), '⊎ ∅' => alike($p ⊎ bag(), $p), '⊍ ∅' => alike($p ⊍ bag(), bag()),
     'a ⊎ b == (a ∪ b) ⊎ (a ∩ b)' => alike($p ⊎ $q, ($p ∪ $q) ⊎ ($p ∩ $q)), '(a ⊎ b) ∖ b' => alike(($p ⊎ $q) ∖ $q, $p), 'total' => equal($p.total, +@a)) };
law 'a Bag and a Set together work as Bags',  @ll, -> @a, @b { alike(B(@a) ∪ S(@b), B(@a) ∪ S(@b).Bag) && alike(S(@a) ∩ B(@b), S(@a).Bag ∩ B(@b)) && (B(@a) ∪ S(@b)) ~~ Bag };
law 'reductions fold the operator',           lists-of(@l, :n(60), :max(4)).grep(*.elems).list, -> @sets {
    my $u = set(); $u = $u ∪ $_ for @sets; my $b = bag(); $b = $b ⊎ $_ for @sets; my $i = S(@sets[0]); $i = $i ∩ $_ for @sets;
    ('[∪]' => alike(([∪] @sets), $u), '[(|)]' => alike(([(|)] @sets), $u), '[⊎]' => alike(([⊎] @sets), $b), '[∩]' => alike(([∩] @sets), $i)) };
law 'reductions of no sets are empty',        [1], -> $ { alike(([∪] ()), set()) && alike(([∩] ()), set()) && alike(([⊎] ()), bag()) && alike(([⊖] ()), set()) };
law 'hashes and pairs are sets of their true keys', @l, -> @a { my %h = @a.map({ "k$_" => $_ }); my @true = %h.grep(*.value).map(*.key);
    alike(%h ∪ (), @true.Set) && same('k1' ∈ %h, ?(%h<k1> // 0)) };

table 'symmetric difference of three', triples-of(((1, 2), (2, 3), (1, 2, 3), (), (3,), (1, 1, 2)), ((1, 2), (2, 3), (3, 4), ()), ((1,), (3, 4, 5), (2,)), :n(40)),
    -> @a, @b, @c { (@a (^) @b (^) @c).keys.sort.join(' ') }, :format({ $_ });

done-laws;
