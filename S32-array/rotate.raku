# Laws behind roast/S32-array/rotate.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = flat int-lists, lists-of(<a b c d e>, :n(60)), <a b c d e>.Array.item;
my @by = |([<a b c d e>,] X (1, 2, -2, 0, 5, 15, 7, -8)).map({ (.[0].Array.item, .[1]) }), |pairs-of(@lists, (-20 .. 20));   # the first are Roast's
my @full = @by.grep(-> ($l, $n) { $l.elems }).list;

# The elements of a rotation, as a List: what kind of list rotate returns is not part of these laws.
sub rot(@a, $n) { @a.rotate($n).List }

law 'rotate(n) puts element (i + n) mod elems at i', @full, -> $l, $n { my @a = @$l;
    alike(rot(@a, $n), (^@a.elems).map({ @a[($_ + $n) mod @a.elems] }).List) };
law 'rotate(n) is the tail from n followed by the head', @full, -> $l, $n { my @a = @$l; my $k = $n mod @a.elems;
    alike(rot(@a, $n), (flat @a[$k .. *], @a[^$k]).List) };
law 'rotate() is rotate(1)',                         @lists, -> $l { my @a = @$l; alike(@a.rotate.List, rot(@a, 1)) };
law 'rotate(0) and rotate by the length change nothing', @by, -> $l, $n { my @a = @$l;
    ('zero' => alike(rot(@a, 0), @a.List), 'length' => alike(rot(@a, @a.elems), @a.List), 'multiple' => alike(rot(@a, $n * @a.elems), @a.List)) };
law 'rotate(-n) undoes rotate(n)',                   @by, -> $l, $n { my @a = @$l; alike(rot(rot(@a, $n), -$n), @a.List) };
law 'rotations add',                                 triples-of(@lists, (-9 .. 9), (-9 .. 9)), -> $l, $m, $n { my @a = @$l;
    alike(rot(rot(@a, $m), $n), rot(@a, $m + $n)) };
law 'rotate(n) depends on n mod elems only',         @full, -> $l, $n { my @a = @$l;
    alike(rot(@a, $n), rot(@a, $n mod @a.elems)) && alike(rot(@a, $n), rot(@a, $n + @a.elems)) };
law 'rotate keeps the elements and the length',      @by, -> $l, $n { my @a = @$l; my @r = rot(@a, $n);
    +@r == +@a && alike(@r.sort(*.Str).List, @a.sort(*.Str).List) };
law 'rotate leaves the array as it was',             @by, -> $l, $n { my @a = @$l; @a.rotate($n).List; rotate(@a, $n).List; alike(@a, [@$l]) };
law 'the sub does what the method does',             @by, -> $l, $n { my @a = @$l; alike(rotate(@a, $n).List, rot(@a, $n)) && alike(rotate(@a).List, @a.rotate.List) };
law 'the amount may be a string or a fraction, cut towards zero',     @by, -> $l, $n { my @a = @$l;
    ('Str' => alike(rot(@a, ~$n), rot(@a, $n)), 'Rat' => alike(rot(@a, $n + ($n < 0 ?? -0.5 !! 0.5)), rot(@a, $n)), 'Num' => alike(rot(@a, $n.Num), rot(@a, $n))) };
law 'a List rotates as the Array does',              @by, -> $l, $n { my @a = @$l; alike(rot(@a.List, $n), rot(@a, $n)) };
law 'an empty list rotates to an empty list',        (-20 .. 20).list, -> $n { alike(rot((), $n), ()) && alike(rot([], $n), ()) };
law 'the reverse of a rotation is the reverse rotated the other way', @by, -> $l, $n { my @a = @$l;
    alike(rot(@a, $n).reverse.List, rot(@a.reverse.List, -$n)) };

table 'rotate', (flat (-7 .. 7), '2', 2.5, -2.5, 2.5e0, True), -> $n { <a b c d e>.rotate($n).List };
table 'rotate type', ([1, 2, 3], (1, 2, 3), [], ()), -> $l { $l.rotate(1).^name };

done-laws;
