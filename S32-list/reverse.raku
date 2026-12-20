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

law 'reverse of lists in a list turns the order, not the lists', (|((['a', 'b'], ['c', 'd']),), |pairs-of(@lists, @words)).List, -> @a, @b { alike((@a.List, @b.List, 1, []).reverse.List, ([], 1, @b.List, @a.List)) && alike(((1, 2), @a.List).reverse.List, (@a.List, (1, 2))) && alike([@a, @b].reverse.List, ([@b], [@a])) };
law 'reverse gives a Seq, which is Iterable and a list in a scalar too', (|@words, |@lists).List, -> @a { my $r = @a.reverse; my @want; @want.unshift($_) for @a; my $s = @a.reverse;
    ('Iterable' => @a.reverse ~~ Iterable && $r ~~ Iterable, 'Seq' => $r.WHAT === Seq, 'elements' => alike($r.List, @want.List), 'text' => same-str(~$s, @want.join(' '))) };
law 'reverse gives an array its holes as type objects, and the containers, holes too, to assign to', (^80).map({ (1 + rnd(7), (^7).grep({ rnd(3) == 0 }).eager.List) }).List, -> ($n, @out) { my Int @a = ^$n; my @b = ^$n; my @gone = @out.grep(* < $n - 1); @a[$_]:delete for @gone; @b[$_]:delete for @gone; my @want = (^$n).map({ $_ == @gone.any ?? Int !! $_ }); my @any = (^$n).map({ $_ == @gone.any ?? Any !! $_ });
    my @r = @a.reverse; my @s = @b.reverse; my $i = 0; $_ = ++$i for @a.reverse; $i = 0; $_ = ++$i for @b.reverse; my @full; @full.unshift($_) for 1 .. $n;
    ('Int' => @r.map(*.raku).join(' ') eq @want[(^$n).map($n - 1 - *)].map(*.raku).join(' '), 'Any' => @s.map(*.raku).join(' ') eq @any[(^$n).map($n - 1 - *)].map(*.raku).join(' '), 'assigned' => alike(@a, Array[Int].new(@full)) && alike(@b, @full)) };

done-laws;
