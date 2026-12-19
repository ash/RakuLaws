# Laws behind roast/S02-types/set.t, sethash.t, set-iterator.t and quanthash.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(120));
my @keys  = flat (-5 .. 5), <a b c>;
my @mixed = lists-of(@keys, :n(80));
my @two   = pairs-of(@lists, @lists, :n(300));
my @three = triples-of(@lists, @lists, @lists, :n(300));

# What a Set is.
law 'a Set holds each distinct element once',      @lists, -> $l { equal($l.Set.elems, $l.unique.elems) };
law 'the keys of a Set are the distinct elements', @lists, -> $l { alike($l.Set.keys.sort.List, $l.unique.sort.List) };
law 'every value of a Set is True',                @lists, -> $l { so $l.Set.values.all === True };
law 'total of a Set is its number of elements',    @lists, -> $l { equal($l.Set.total, $l.Set.elems) };
law 'a Set is true iff it is not empty',           @lists, -> $l { $l.Set.Bool === ?$l.elems };
law 'set(), .Set and Set.new agree',               @lists, -> $l {
    ('set' => alike(set(|$l), $l.Set), 'new' => alike(Set.new(|$l), $l.Set)) };
law 'the order of the elements does not matter',   @lists, -> $l { alike($l.reverse.Set, $l.Set) && alike($l.sort.Set, $l.Set) };
law 'a Set of a Set is the same Set',              @lists, -> $l { $l.Set.Set === $l.Set };
law 'two Sets of the same elements are ===',       @lists, -> $l { $l.Set === $l.reverse.Set && $l.Set.WHICH eq $l.reverse.Set.WHICH };
law 'membership: s{x}, (elem), ∈ and (cont) agree', pairs-of(@lists, (-6 .. 6).list), -> $l, $x { my $s = $l.Set; my $in = ?$l.grep($x);
    ('{}' => $s{$x} === $in, '(elem)' => ($x (elem) $s) === $in, '∈' => ($x ∈ $s) === $in, '∉' => ($x ∉ $s) === !$in,
     '(cont)' => ($s (cont) $x) === $in, '∋' => ($s ∋ $x) === $in, '∌' => ($s ∌ $x) === !$in, ':exists' => ($s{$x}:exists) === $in) };
law 'elements are told apart by type: 1 and "1"',  (-5 .. 5).list, -> $x { my $s = set($x, ~$x);
    $s.elems == 2 && $s{$x} && $s{~$x} && !set($x){~$x} };
law 'a Set cannot be changed',                     @lists, -> $l { my $s = $l.Set;
    ('assign' => !(try { $s{99} = True; 1 }), 'delete' => !(try { $s{$l[0] // 0}:delete; 1 })) };
law 'Set.raku and .gist round trip',               @mixed, -> $l { use MONKEY-SEE-NO-EVAL; alike(EVAL($l.Set.raku), $l.Set) };
law 'iterating a Set gives pairs element => True', @lists, -> $l { my @p = $l.Set.pairs;
    @p.elems == $l.Set.elems && so @p.all ~~ Pair && alike(@p.map(*.key).sort.List, $l.Set.keys.sort.List) && so @p.map(*.value).all === True };
law 'kv, antipairs and invert of a Set',           @lists, -> $l { my $s = $l.Set;
    ('kv' => equal($s.kv.elems, 2 * $s.elems), 'antipairs' => alike($s.antipairs.map(*.value).sort.List, $s.keys.sort.List),
     'invert' => equal($s.invert.elems, $s.elems)) };
law 'a Set in list context is its pairs; .list and for agree', @lists, -> $l { my $s = $l.Set; my @seen; @seen.push(.key) for $s.list; my %s := $s; my @also; @also.push(.key) for %s;
    alike(@seen.sort.List, $s.keys.sort.List) && alike(@also.sort.List, $s.keys.sort.List) };

# The algebra of the operators.
law 'union is commutative',               @two,   -> $a, $b { alike($a.Set (|) $b.Set, $b.Set (|) $a.Set) };
law 'intersection is commutative',        @two,   -> $a, $b { alike($a.Set (&) $b.Set, $b.Set (&) $a.Set) };
law 'symmetric difference is commutative', @two,  -> $a, $b { alike($a.Set (^) $b.Set, $b.Set (^) $a.Set) };
law 'union is associative',               @three, -> $a, $b, $c { alike(($a.Set (|) $b.Set) (|) $c.Set, $a.Set (|) ($b.Set (|) $c.Set)) };
law 'intersection is associative',        @three, -> $a, $b, $c { alike(($a.Set (&) $b.Set) (&) $c.Set, $a.Set (&) ($b.Set (&) $c.Set)) };
law 'intersection distributes over union', @three, -> $a, $b, $c {
    alike($a.Set (&) ($b.Set (|) $c.Set), ($a.Set (&) $b.Set) (|) ($a.Set (&) $c.Set)) };
law 'union distributes over intersection', @three, -> $a, $b, $c {
    alike($a.Set (|) ($b.Set (&) $c.Set), ($a.Set (|) $b.Set) (&) ($a.Set (|) $c.Set)) };
law 'De Morgan: a (-) (b (|) c) is (a (-) b) (&) (a (-) c)', @three, -> $a, $b, $c {
    alike($a.Set (-) ($b.Set (|) $c.Set), ($a.Set (-) $b.Set) (&) ($a.Set (-) $c.Set)) };
law 'the empty set is the identity of union and difference', @lists, -> $l { my $s = $l.Set;
    ('|' => alike($s (|) set(), $s), '-' => alike($s (-) set(), $s), '&' => alike($s (&) set(), set()), '^' => alike($s (^) set(), $s)) };
law 'a set with itself',                  @lists, -> $l { my $s = $l.Set;
    ('|' => alike($s (|) $s, $s), '&' => alike($s (&) $s, $s), '-' => alike($s (-) $s, set()), '^' => alike($s (^) $s, set())) };
law 'the operators by membership',        triples-of(@lists, @lists, (-6 .. 6).list), -> $a, $b, $x { my ($s, $t) = $a.Set, $b.Set;
    ('|' => ($s (|) $t){$x} === ($s{$x} || $t{$x}), '&' => ($s (&) $t){$x} === ($s{$x} && $t{$x}),
     '-' => ($s (-) $t){$x} === ($s{$x} && !$t{$x}), '^' => ($s (^) $t){$x} === ($s{$x} ^^ $t{$x}).so) };
law 'inclusion and exclusion: |a ∪ b| + |a ∩ b| == |a| + |b|', @two, -> $a, $b {
    equal(($a.Set (|) $b.Set).elems + ($a.Set (&) $b.Set).elems, $a.Set.elems + $b.Set.elems) };
law 'symmetric difference is the union less the intersection', @two, -> $a, $b {
    alike($a.Set (^) $b.Set, ($a.Set (|) $b.Set) (-) ($a.Set (&) $b.Set)) };
law 'the Unicode operators are the ASCII ones', @two, -> $a, $b { my ($s, $t) = $a.Set, $b.Set;
    ('∪' => alike($s ∪ $t, $s (|) $t), '∩' => alike($s ∩ $t, $s (&) $t), '∖' => alike($s ∖ $t, $s (-) $t), '⊖' => alike($s ⊖ $t, $s (^) $t),
     '⊆' => ($s ⊆ $t) === ($s (<=) $t), '⊂' => ($s ⊂ $t) === ($s (<) $t), '⊇' => ($s ⊇ $t) === ($s (>=) $t), '⊃' => ($s ⊃ $t) === ($s (>) $t),
     '⊈' => ($s ⊈ $t) === !($s (<=) $t), '⊄' => ($s ⊄ $t) === !($s (<) $t), '⊉' => ($s ⊉ $t) === !($s (>=) $t), '⊅' => ($s ⊅ $t) === !($s (>) $t)) };
law 'the operators take lists as sets',   @two,   -> $a, $b {
    ('|' => alike($a.List (|) $b.List, $a.Set (|) $b.Set), '&' => alike($a.List (&) $b.List, $a.Set (&) $b.Set),
     '-' => alike($a.List (-) $b.List, $a.Set (-) $b.Set), '<=' => ($a.List (<=) $b.List) === ($a.Set (<=) $b.Set)) };
law 'the operators on Sets give Sets',    @two,   -> $a, $b { my ($s, $t) = $a.Set, $b.Set;
    so ($s (|) $t, $s (&) $t, $s (-) $t, $s (^) $t).all ~~ Set };

# Subsets.
law 'a (<=) b iff every element of a is in b', @two, -> $a, $b { ($a.Set (<=) $b.Set) === so $a.all (elem) $b.Set };
law 'a (<=) b iff a (&) b is a, iff a (|) b is b', @two, -> $a, $b { my ($s, $t) = $a.Set, $b.Set;
    ('&' => ($s (<=) $t) === (($s (&) $t) eqv $s), '|' => ($s (<=) $t) === (($s (|) $t) eqv $t), '-' => ($s (<=) $t) === !($s (-) $t)) };
law 'a (<) b iff a (<=) b and they differ', @two, -> $a, $b { my ($s, $t) = $a.Set, $b.Set; ($s (<) $t) === (($s (<=) $t) && $s !eqv $t) };
law '(>=) and (>) are the mirrors',       @two,   -> $a, $b { my ($s, $t) = $a.Set, $b.Set;
    ('>=' => ($s (>=) $t) === ($t (<=) $s), '>' => ($s (>) $t) === ($t (<) $s)) };
law 'subset both ways is equality: (==) and ≡', @two, -> $a, $b { my ($s, $t) = $a.Set, $b.Set; my $eq = ($s (<=) $t) && ($t (<=) $s);
    ('eqv' => $eq === ($s eqv $t), '===' => $eq === ($s === $t), '(==)' => $eq === ($s (==) $t), '≡' => $eq === ($s ≡ $t), '≢' => $eq === !($s ≢ $t)) };
law 'subset is transitive',               @three, -> $a, $b, $c { my ($s, $t, $u) = $a.Set, ($a.Set (|) $b.Set), ($a.Set (|) $b.Set (|) $c.Set);
    ($s (<=) $t) && ($t (<=) $u) && ($s (<=) $u) };
law 'the parts are subsets of the whole', @two,   -> $a, $b { my ($s, $t) = $a.Set, $b.Set;
    ('&' => ($s (&) $t) (<=) $s, '|' => $s (<=) ($s (|) $t), '-' => ($s (-) $t) (<=) $s) };

# SetHash.
law 'a SetHash holds what the Set holds',  @lists, -> $l { my $h = $l.SetHash;
    ('type' => $h ~~ SetHash, 'elems' => equal($h.elems, $l.Set.elems), 'Set' => alike($h.Set, $l.Set), 'back' => alike($l.Set.SetHash.Set, $l.Set)) };
law 'adding to a SetHash is union',        pairs-of(@lists, (-6 .. 6).list), -> $l, $x { my $h = $l.SetHash; $h{$x} = True;
    alike($h.Set, $l.Set (|) set($x)) };
law 'removing from a SetHash is difference', pairs-of(@lists, (-6 .. 6).list), -> $l, $x {
    my $h = $l.SetHash; $h{$x} = False; my $g = $l.SetHash; $g{$x}:delete; my $f = $l.SetHash; $f.unset($x);
    ('False' => alike($h.Set, $l.Set (-) set($x)), 'delete' => alike($g.Set, $h.Set), 'unset' => alike($f.Set, $h.Set)) };
law 'delete gives what h{x} was: True or False', pairs-of(@lists, (-6 .. 6).list), -> $l, $x { my $h = $l.SetHash; same($h{$x}:delete, ?$l.grep($x)) };
law 'set and unset take lists',            @two,   -> $a, $b { my $h = $a.SetHash; $h.set($b.List); my $g = $a.SetHash; $g.unset($b.List);
    ('set' => alike($h.Set, $a.Set (|) $b.Set), 'unset' => alike($g.Set, $a.Set (-) $b.Set)) };
law '++ and -- on an element add and remove it', pairs-of(@lists, (-6 .. 6).list), -> $l, $x { my $h = $l.SetHash; $h{$x}++; my $g = $l.SetHash; $g{$x}--;
    ('++' => alike($h.Set, $l.Set (|) set($x)), '--' => alike($g.Set, $l.Set (-) set($x))) };
law 'a SetHash and a Set are equal sets but not eqv', @lists, -> $l { ($l.SetHash (==) $l.Set) && !($l.SetHash eqv $l.Set) };
law 'the operators on SetHashes hold what they hold on Sets', @two,  -> $a, $b { my ($s, $t) = $a.SetHash, $b.SetHash;
    ('|' => alike(($s (|) $t).Set, $a.Set (|) $b.Set), '&' => alike(($s (&) $t).Set, $a.Set (&) $b.Set), '-' => alike(($s (-) $t).Set, $a.Set (-) $b.Set),
     '^' => alike(($s (^) $t).Set, $a.Set (^) $b.Set)) };
law 'a clone of a SetHash is independent', @lists, -> $l { my $h = $l.SetHash; my $c = $h.clone; $c{99} = True;
    !$h{99} && $c{99} && equal($c.elems, $h.elems + 1) };
law 'Set.SetHash.Set and Set.Bag.Set and Set.Mix.Set give the Set back', @lists, -> $l { my $s = $l.Set;
    ('SetHash' => alike($s.SetHash.Set, $s), 'Bag' => alike($s.Bag.Set, $s), 'Mix' => alike($s.Mix.Set, $s), 'BagHash' => alike($s.BagHash.Set, $s)) };

# Taking elements out.
law 'pick(*) is a permutation; roll and pick stay inside', @lists, -> $l { my $s = $l.Set;
    ('pick*' => alike($s.pick(*).sort.List, $s.keys.sort.List), 'pick' => (!$s || $s.pick (elem) $s), 'roll' => so($s.roll(5).all (elem) $s) || !$s,
     'pick n' => equal($s.pick(2).elems, min(2, $s.elems))) };
law 'grabpairs and grab empty a SetHash',  @lists, -> $l { my $h = $l.SetHash; my @g = $h.grab(*);
    alike(@g.sort.List, $l.Set.keys.sort.List) && $h.elems == 0 };

# A hash key or a pair makes a set by its truth; a Hash gives its true keys.
law 'a Hash becomes the Set of its keys with true values', @lists, -> $l { my %h = $l.map({ "k$_" => $_ });
    alike(%h.Set, %h.grep(*.value).map(*.key).Set) };

table 'set-gist', (^6).map({ (^$_).list }), -> $l { $l.Set.gist.chars };

done-laws;
