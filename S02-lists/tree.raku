# Laws behind roast/S02-lists/tree.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Lists of lists of small integers, and lists nested up to three deep.
my @flat   = int-lists(:n(60));
my @rows   = (^100).map({ (^(1 + rnd(4))).map({ (^(1 + rnd(4))).map({ rnd(10) }).eager.List }).eager.List.item }).list;
sub nested(Int $d) { (^(1 + rnd(3))).map({ $d > 0 && rnd(2) ?? nested($d - 1) !! rnd(10) }).eager.List }
my @deep   = (^100).map({ nested(3).item }).list;
my @scalars = flat ints(:n(30)), strings(:n(30)), 1.5, 2e0, True, 'x' => 1;

law '.tree keeps the elements and their nesting',     @deep, -> $l { same-str($l.tree.gist, $l.gist) && equal($l.tree.elems, $l.elems) };
law '.tree and .tree(*) are the same',                @deep, -> $l { alike($l.tree(*), $l.tree) };
law '.tree(0) is the list itself',                    @deep, -> $l { my @a = $l.list; @a.tree(0) === @a };
law '.tree(1) keeps the first level',                 @deep, -> $l { equal($l.tree(1).elems, $l.elems) && $l.tree(1).join('|') eq $l.join('|') };
law '.tree(n) reaches n levels down and no element is lost', pairs-of(@deep, (1 .. 4).list, :n(150)), -> $l, $n {
    $l.tree($n).flat.join(' ') eq $l.flat.join(' ') };
law '.tree on something that is not a list is the thing itself', @scalars, -> $x {
    ('tree' => $x.tree === $x, '(0)' => $x.tree(0) === $x, '(1)' => $x.tree(1) === $x, '(*)' => $x.tree(*) === $x, '([&f])' => $x.tree([{;}]) === $x) };
law '.tree on a type object is the type object',      (List, Array, Int, Str, Any), -> \T { T.tree === T };
law '.tree(&f) is f of the list',                     @rows, -> $l { $l.tree(*.elems) == $l.elems && $l.tree(*.flat.join('|')) eq $l.flat.join('|') };
law '.tree(&outer, &inner) applies inner to each row, then outer to the results', @rows, -> $l {
    same-str($l.tree(*.join(' '), *.join('|')), $l.map(*.join('|')).join(' ')) };
law '.tree with a third closure for the third level', pairs-of(@rows, @rows, :n(100)), -> $a, $b { my $l = ($a, $b);
    same-str($l.tree(*.join('-'), *.join('+'), *.join('|')), $l.map({ .map(*.join('|')).join('+') }).join('-')) };
law '.tree([&first]) calls first with the list and gives its result', @flat, -> $l { my @a = $l.list; my $seen;
    @a.tree([{ $seen := $^arg; 42 }]) == 42 && $seen === @a };
sub nest($k, $d) { $k == $d ?? ($k, $k + 1) !! ($k, nest($k + 1, $d)) }
# (1, (2, (3, ...))), $d levels deep: at each level two elements, the number of the level and the rest.
law '.tree(n) is a list of its own length on each of n levels, and all that is below is still there', pairs-of((2 .. 7).list, (1 .. 6).list, :n(60)), -> $d, $n { my $x = nest(1, $d).tree($n); my $ok = True;
    for 1 .. ($n min $d) -> $k { $ok &&= $x.elems == 2 && $x[0] == $k; $x = $x[1] }; $ok && ($n >= $d ?? $x == $d + 1 !! $x.flat.elems == $d - $n + 1) };
law '.tree([&first, *@rest]) on something that is not a list is the thing itself', @scalars, -> $x { my $called = 0; $x.tree([{ $called++ }]) === $x && $x.tree([{ $called++ }, 1, 2, 3]) === $x && $x.tree([*.Str, *.Str]) === $x && $called == 0 };
# Rows and single elements side by side, as tree.t has them.
law 'lists and single elements mixed: an inner closure is for lists only', (1,), -> $ {
    ('elems' => (1, 2, (3, 4)).tree.elems == 3, 'join' => same-str((1, 2, (3, 4)).tree.join('|'), '1|2|3 4'), '(1)' => same-str((1, 2, (3, 4)).tree(1).join('|'), '1|2|3 4'), 'three closures' => same-str((1, ((2, 3),  (4, 5))).tree(*.join('-'), *.join('+'), *.join('|')), '1-2|3+4|5'),
     'two' => same-str(((1, 2), (3, 4)).tree(*.join(' '), *.join('|')), '1|2 3|4'), 'one' => same-str(((1, 2), (3, 4)).tree(*.flat.join('|')), '1|2|3|4'), 'zip' => (<a b c> Z <X Y Z>).tree[].map(~*).join('|') eq 'a X|b Y|c Z') };
law '.tree(*) of an Array is its .tree', @deep, -> $l { my @a = $l.list; same-str(@a.tree(*).List.gist, @a.List.gist) && same-str(@a.tree(*).List.gist, @a.tree.List.gist) && same(@a.tree([{ .elems + 42 }]), @a + 42) && @a.tree([{ $_ =:= @a ?? 1 !! 0 }]) == 1 };
law 'tree of what is no list is that thing, whatever the argument', (42, 2.5, 'abc', True).List, -> $i {
    ('none' => $i.tree === $i, '(1)' => $i.tree(1) === $i, '(0)' => $i.tree(0) === $i, '(*)' => $i.tree(*) === $i, '([{;}])' => $i.tree([{;}]) === $i, '([{;}, 1, 2, 3])' => $i.tree([{;}, 1, 2, 3]) === $i) };

done-laws;
