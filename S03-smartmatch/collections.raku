# Laws behind roast/S03-smartmatch/array-array.t, array-hash.t, array-map.t, hash-hash.t, scalar-hash.t, regex-hash.t, any-hash-pair.t and any-pair.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @l  = int-lists(:n(120), :max(5));
my @ll = pairs-of(@l, @l);
my @keys = <a b c d e ab ba>;
my @kl = lists-of(@keys, :n(100), :max(4));
sub H(@ks) { my %h = @ks.map({ $_ => $_.chars }); %h }

# Array against Array.
law 'a ~~ b holds iff they have the same elements in order', @ll, -> @a, @b { my $t = +@a == +@b && so all(@a Z== @b); same(@a ~~ @b, $t) && same(@a !~~ @b, !$t) && @a ~~ @a };
law 'a list matches its copy, as an Array or a List', @l, -> @a { my @c = @a.list; @a ~~ @c && @a.List ~~ @c && @a ~~ @c.List && @a.List ~~ @a.List && @a.Seq ~~ @c };
law 'the elements are smartmatched: numbers with strings, values with types', @l, -> @a { @a ~~ @a.map(~*).Array && @a.map(~*).Array ~~ @a && @a ~~ [Int xx @a] && same(@a ~~ [Str xx @a], !@a) && @a.map(*.Rat).Array ~~ @a };
law 'a * in the pattern matches one element',  pairs-of(@l.grep(*.elems), (0 .. 4).list), -> @a, $k { my $i = $k % @a; my @p = @a.list; @p[$i] = *; my @other = @a.list; @other[$i] = 99;
    @a ~~ @p && @other ~~ @p && same([|@a, 1] ~~ @p, False) && same(@a.head(@a - 1).Array ~~ @p, False) };
law 'a ** in the pattern matches any run of elements', triples-of(@l, @l, @l), -> @a, @b, @c { (|@a, |@b, |@c) ~~ (|@a, **, |@c) && (|@a, |@b) ~~ (|@a, **) && (|@b, |@c) ~~ (**, |@c) && @b ~~ (**,)
    && same((|@a, |@b) ~~ (9, **), (@a[0] // @b[0] // 0) == 9) };
law 'a longer or shorter list does not match', pairs-of(@l, (1 .. 3).list), -> @a, $n { !([|@a, |(0 xx $n)] ~~ @a) && !(@a ~~ [|@a, |(0 xx $n)]) };
law 'nested lists are matched element by element', @ll, -> @a, @b { [[@a.list], [@b.list]] ~~ [[@a.list], [@b.list]] && same([[@a.list], 1] ~~ [[@b.list], 1], @a ~~ @b) };
law 'a range matches the list of its elements, and the other way', pairs-of((0 .. 6).list, (0 .. 6).list), -> $a, $b { ($a .. $b) ~~ [($a .. $b).list] && [($a .. $b).list] ~~ ($a .. $b).list && same([($a .. $b).list] ~~ [(0 .. 3).list], $a == 0 && $b == 3 || $a > $b && False) || $a > $b };

# Hash against Hash, and against a key.
law 'h ~~ g holds iff they are eqv: the same keys and values', pairs-of(@kl, @kl), -> @p, @q { my %h = H(@p); my %g = H(@q); my $t = @p.sort.unique.List eqv @q.sort.unique.List;
    same(%h ~~ %g, $t) && same(%h !~~ %g, !$t) && %h ~~ %h && same(%h ~~ %g, %h eqv %g) };
law 'the same keys with another value do not match', @kl.grep(*.elems).list, -> @p { my %h = H(@p); my %g = %h; %g{@p[0]} = 99; !(%h ~~ %g) && !(%g ~~ %h) };
law 'key ~~ hash holds iff the key exists',  pairs-of(@keys, @kl), -> $k, @p { my %h = H(@p); same($k ~~ %h, %h{$k}:exists) && same($k !~~ %h, !(%h{$k}:exists)) };
law 'the value of the key does not matter, only that it exists', @keys, -> $k { my %h = $k => 0, other => Any; $k ~~ %h && 'other' ~~ %h && !('missing' ~~ %h) };
law 'list ~~ hash holds iff any element is a key', pairs-of(@kl, @kl), -> @some, @p { my %h = H(@p); same(@some ~~ %h, so @some.first({ %h{$_}:exists }).defined) };
law 'regex ~~ hash holds iff any key matches the regex', pairs-of(('a', 'b', 'e', 'ab', 'z'), @kl), -> $part, @p { my %h = H(@p); same(/<{ $part }>/ ~~ %h, so @p.first(*.contains($part)).defined) };
law 'hash ~~ regex holds iff any key matches the regex', pairs-of(('a', 'b', 'e', 'ab', 'z'), @kl), -> $part, @p { my %h = H(@p); same(?(%h ~~ /<{ $part }>/), so @p.first(*.contains($part)).defined) };
law 'a hash matches Hash, Map and Associative', @kl, -> @p { my %h = H(@p); %h ~~ Hash && %h ~~ Map && %h ~~ Associative && %h.Map ~~ Map && !(%h.Map ~~ Hash) && same(%h ~~ +%h, True) };

# Against a Pair.
law 'hash ~~ (key => value) matches the value under the key', triples-of(@kl, @keys, (1, 2, 3)), -> @p, $k, $v { my %h = H(@p); same(%h ~~ ($k => $v), (%h{$k} // -1) == $v) && same(%h ~~ ($k => Int), %h{$k}:exists)
    && same(%h ~~ ($k => { $_.defined && $_ > 1 }), (%h{$k} // 0) > 1) };
law 'hash ~~ :key tests the truth of the value', pairs-of(@kl, @keys), -> @p, $k { my %h = @p.map({ $_ => $_.chars - 1 }); same(%h ~~ ($k => True), True) && same(%h ~~ ($k => { .so }), ?%h{$k}) && same(%h ~~ ($k => { .not }), !%h{$k}) };
law 'value ~~ (method => v) compares the truth of what the method gives with the truth of v', pairs-of((-20 .. 20).list, (0, 1, 7, '', 'x')), -> $x, $v { same($x ~~ (abs => $v), ?$x.abs === ?$v) && same($x ~~ (is-prime => $v), $x.is-prime === ?$v) };
law 'a Pair matches a Pair with the same key and a matching value', triples-of(@keys, (1, 2, 3), (1, 2, 3)), -> $k, $v, $w { same(($k => $v) ~~ ($k => $w), $v == $w) && ($k => $v) ~~ Pair && same(($k => $v) ~~ ($k => Int), True) };

# Against a Set, Bag or Mix: equality as sets.
law 'list ~~ Set holds iff the list has exactly the elements of the set', @ll, -> @a, @b { same(@a ~~ @b.Set, @a.Set eqv @b.Set) && same(@a.Set ~~ @b.Set, @a.Set eqv @b.Set) && @a ~~ @a.Set && @a.reverse ~~ @a.Set };
law 'Bag ~~ Bag holds iff the counts agree', @ll, -> @a, @b { same(@a.Bag ~~ @b.Bag, @a.Bag eqv @b.Bag) && @a.Bag ~~ @a.reverse.Bag };

table 'array smartmatch', pairs-of(([1, 2, 3], (1, 2, 3), [1, 2], [], (1,), [1, [2, 3]], 1, '1 2 3', 3, [3], <1 2 3>, (1 .. 3), [*], [1, *]),
                                   ([1, 2, 3], (1, 2, 3), [1, 2], [], [1, *, 3], [**], [1, **], [*], [**, 3], [1, [2, 3]], [Int, Int, Int], [1, 2, 3, **]), :n(150)), -> $x, $y { $x ~~ $y };

done-laws;
