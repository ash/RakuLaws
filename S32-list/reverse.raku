# Laws behind roast/S32-list/reverse.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(200));
my @words = lists-of(words-domain(:n(60)).eager.List, :n(120));
my @two   = pairs-of(@lists, @lists);

law 'reverse twice is the list',                 @lists, -> @a { alike(@a.reverse.reverse.List, @a.List) };
law 'reverse keeps the length and the elements', @lists, -> @a { equal(@a.reverse.elems, @a.elems) && alike(@a.reverse.Bag, @a.Bag) };
law 'reverse puts element i at n - 1 - i',       @lists, -> @a { my @r = @a.reverse; so (^@a).map({ @r[$_] === @a[@a.end - $_] }).all };
law 'the sub and the method agree',              @lists, -> @a { alike(reverse(@a).List, @a.reverse.List) && (!@a || alike(reverse(|@a).List, @a.reverse.List)) };
law 'reverse leaves its list alone',             @lists, -> @a { my @b = @a; @b.reverse; alike(@b.List, @a.List) };
law 'reverse swaps head and tail',               pairs-of(@lists, (0 .. 9).list), -> @a, $n {
    ('head' => alike(@a.reverse.head($n).List, @a.tail($n).reverse.List), 'tail' => alike(@a.reverse.tail($n).List, @a.head($n).reverse.List)) };
law 'reverse of a concatenation',                @two, -> @a, @b { alike((|@a, |@b).reverse.List, (|@b.reverse, |@a.reverse).List) };
law 'reverse commutes with map',                 @lists, -> @a { alike(@a.reverse.map(* * 2).List, @a.map(* * 2).reverse.List) };
law 'a palindrome is its own reverse',           @lists, -> @a { my @p = |@a, |@a.reverse; alike(@p.reverse.List, @p.List) };
law 'reverse of a sorted list sorts downwards',  @lists, -> @a { ?([>=] @a.sort.reverse) };
law 'reverse of a range',                        pairs-of((-9 .. 9).list, (-9 .. 9).list), -> $a, $b {
    alike(($a .. $b).reverse.List, ($a .. $b).List.reverse.List) && alike(($a .. $b).reverse.List, ($b, $b - 1 ... $a).grep({ $a <= $b }).List) };
law 'reverse of one value is that value',        (-9 .. 9).list, -> $x { alike($x.reverse.List, ($x,)) && alike(reverse($x).List, ($x,)) };
law 'flip of a join is the join of the flips, reversed', @words, -> @a { same-str(@a.join.flip, @a.reverse.map(*.flip).join) };
law 'reverse of the characters is flip',         words-domain().eager.List, -> $s { same-str($s.comb.reverse.join, $s.flip) };
law 'reverse of an array gives the same elements whatever holds them', @lists, -> @a {
    alike(@a.List.reverse.List, @a.reverse.List) && alike(@a.Seq.reverse.List, @a.reverse.List) };
law 'assigning the reverse back reverses in place', @lists, -> @a { my @b = @a; @b = @b.reverse; my @c = @a; @c .= reverse;
    alike(@b.List, @a.reverse.List) && alike(@c.List, @b.List) };

done-laws;
