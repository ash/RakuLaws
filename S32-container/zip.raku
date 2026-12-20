# Laws behind roast/S32-container/zip.t, roundrobin.t and cat.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = lists-of((flat -5 .. 5, <a b c>), :max(7));
my @two   = (|(((0, 2, 4), (1, 3, 5)), ((0, 2), (1, 3, 5)), ((1, 2, 3), (1, 2, 3))), |pairs-of(@lists, @lists)).List;
my @three = (|(((0, 3), (1, 4), (2, 5)), ((0, 2, 4), (1, 3, 5), (0, 2, 4)), ((0, 2), (1, 3, 5), (0, 2))), |triples-of(@lists, @lists, @lists)).List;
my @nums  = lists-of((1 .. 9).list, :max(6));

# ---- zip ----

law 'zip pairs the elements up to the length of the shortest', @two, -> @a, @b { my @z = zip(@a, @b);
    ('elems' => equal(+@z, min(+@a, +@b)), 'tuples' => so (^@z).map({ @z[$_] eqv (@a[$_], @b[$_]) }).all, 'Seq of Lists' => zip(@a, @b) ~~ Seq && so @z.map({ $_ ~~ List }).all) };
law 'zip of three lists',                  @three, -> @a, @b, @c { my @z = zip(@a, @b, @c);
    equal(+@z, min(+@a, +@b, +@c)) && so (^@z).map({ @z[$_] eqv (@a[$_], @b[$_], @c[$_]) }).all };
law 'Z is zip',                            @three, -> @a, @b, @c {
    ('two' => (@a Z @b).List eqv zip(@a, @b).List, 'three' => (@a Z @b Z @c).List eqv zip(@a, @b, @c).List, 'semicolons' => zip(|@a; |@b; |@c).List eqv zip(@a, @b, @c).List) };
law 'the columns of a zip are the lists, cut to the shortest', @two, -> @a, @b { my $n = min(+@a, +@b); my @z = zip(@a, @b);
    @z.map(*[0]).List eqv @a.head($n).List && @z.map(*[1]).List eqv @b.head($n).List };
law 'zipping the zip of equal lists gives the lists back', pairs-of(@lists.grep(*.elems == 3), @lists.grep(*.elems == 3)), -> @a, @b {
    ([Z] zip(@a, @b)).List eqv (@a.List, @b.List) };
law 'zip of one list zips its elements; of none it is empty', @two, -> @a, @b { my \both = (@a, @b);
    zip(both).List eqv zip(@a, @b).List && zip(@a).List eqv (@a ?? (@a.List,) !! ()) && zip().elems == 0 };
law 'swapping the lists swaps each tuple', @two, -> @a, @b { zip(@b, @a).List eqv zip(@a, @b).map(*.reverse.List).List };
law 'the flattened zip of equal lists alternates them', pairs-of(@lists.grep(*.elems == 4), @lists.grep(*.elems == 4)), -> @a, @b {
    (@a Z @b).flat.List eqv (^4).map({ |(@a[$_], @b[$_]) }).List && (@a Z @b).flat.elems == 8 };
law 'ranges and lists zip alike',          (0 .. 8).list, -> $n { (('a' .. 'z') Z (1 .. $n)).List eqv zip(('a' .. 'z').head($n).List, (1 .. $n).List).List };

law 'zip with an operator applies it to each tuple', pairs-of(@nums, @nums), -> @a, @b { my $n = min(+@a, +@b);
    ('+' => zip(@a, @b, :with(&infix:<+>)).List eqv (^$n).map({ @a[$_] + @b[$_] }).List, 'Z+' => (@a Z+ @b).List eqv (^$n).map({ @a[$_] + @b[$_] }).List,
     '~' => zip(@a, @b, :with(&infix:<~>)).List eqv (^$n).map({ @a[$_] ~ @b[$_] }).List, 'Z=>' => (@a Z=> @b).List eqv (^$n).map({ @a[$_] => @b[$_] }).List,
     'block' => zip(@a, @b, :with({ $^x * $^y })).List eqv (^$n).map({ @a[$_] * @b[$_] }).List) };
law 'with three lists the operator keeps its associativity', triples-of(@nums, @nums, @nums.map({ .map(* % 3).Array.item }).list), -> @a, @b, @c { my $n = min(+@a, +@b, +@c);
    ('list' => zip(@a, @b, @c, :with(&infix:<~>)).List eqv (^$n).map({ @a[$_] ~ @b[$_] ~ @c[$_] }).List,
     'left' => zip(@a, @b, @c, :with(&infix:</>)).List eqv (^$n).map({ @c[$_] == 0 ?? Nil !! @a[$_] / @b[$_] / @c[$_] }).List || so @c.head($n).any == 0,
     'right' => zip(@a, @b, @c, :with(&infix:<**>)).List eqv (^$n).map({ @a[$_] ** (@b[$_] ** @c[$_]) }).List,
     'chain' => zip(@a, @b, @c, :with(&infix:<==>)).List eqv (^$n).map({ @a[$_] == @b[$_] == @c[$_] }).List,
     '-' => zip(@a, @b, @c, :with(&infix:<->)).List eqv (^$n).map({ @a[$_] - @b[$_] - @c[$_] }).List) };

# ---- roundrobin ----

law 'roundrobin goes on to the end of the longest, leaving out what a list lacks', @three, -> @a, @b, @c { my @r = roundrobin(@a, @b, @c);
    ('elems' => equal(+@r, max(+@a, +@b, +@c)), 'rows' => so (^@r).map(-> $i { @r[$i] eqv (@a, @b, @c).grep({ $i < +$_ }).map({ $_[$i] }).List }).all,
     'all of them' => equal(@r.map(*.elems).sum, @a + @b + @c)) };
law 'flattened, a roundrobin holds every element, each list in its own order', @three, -> @a, @b, @c {
    my @tagged = roundrobin(@a.map({ ('a', $_) }), @b.map({ ('b', $_) }), @c.map({ ('c', $_) })).map(*.Slip);
    @tagged.grep(*[0] eq 'a').map(*[1]).List eqv @a.List && @tagged.grep(*[0] eq 'b').map(*[1]).List eqv @b.List
        && @tagged.grep(*[0] eq 'c').map(*[1]).List eqv @c.List };
law 'roundrobin of lists of one length is zip', pairs-of(@lists.grep(*.elems == 3), @lists.grep(*.elems == 3)), -> @a, @b {
    roundrobin(@a, @b).List eqv zip(@a, @b).List };
law 'roundrobin begins as zip does',       @two, -> @a, @b { roundrobin(@a, @b).head(min(+@a, +@b)).List eqv zip(@a, @b).List };
law 'roundrobin of one list goes round its elements; of none it is empty', @two, -> @a, @b { my \both = (@a, @b);
    roundrobin(both).List eqv roundrobin(@a, @b).List && roundrobin(@a).List eqv (@a ?? (@a.List,) !! ()) && roundrobin().elems == 0 && roundrobin(1).join eq '1' };
law 'an item is one element to roundrobin and to zip', @two.grep(-> (@a, @b) { @b.elems }).list, -> @a, @b {
    my @rest = @b.skip.map({ ($_,) });
    roundrobin($(@a), @b).List eqv (($(@a), @b[0]), |@rest) && roundrobin(@b, $(@a)).List eqv ((@b[0], $(@a)), |@rest)
        && zip($(@a), @b).List eqv (($(@a), @b[0]),) };

# ---- spellings ----

law 'zip and roundrobin of lists between semicolons take :with and nothing after the call too', (|(((1, 2), (3, 4)), ((1, 2), (1, 3)), ((1, 2), (1, 2))), |pairs-of(@nums.grep(*.elems == 2), @nums.grep(*.elems == 2), :n(30))).List, -> @a, @b { my ($p, $q) = @a; my ($r, $s) = @b; my $t = $p % 3;
    ('~' => alike(zip($p, $q; $r, $s; 5, 6):with(&infix:<~>).List, ("$p$r" ~ '5', "$q$s" ~ '6')), '/' => alike(zip($p, $q; $r, $s; 2, 4):with(&infix:</>).List, ($p / ($r * 2), $q / ($s * 4))), '**' => alike(zip($p, $q; $t, 1; 2, 3):with(&infix:<**>).List, ($p ** ($t * $t), $q)),
     'eqv' => alike(zip($p, $q; $p, $q; $p, $s):with(&infix:<eqv>).List, (True, $q eqv $s)), 'none' => alike(zip($p, $q; $r, $s).List, (($p, $r), ($q, $s))), 'roundrobin' => alike(roundrobin($p, $q; $r).List, (($p, $r), ($q,)))) };
law 'a list without parentheses is one side of Z', triples-of((1 .. 9).list, (1 .. 9).list, (1 .. 9).list, :n(40)), -> $a, $b, $c { my @x = $a Z $b; my @l = ('a' .. 'c' Z $a, $b, $c); my @r = ($a, $b, $c Z 'a' .. 'c'); my @f = ($a, $b Z flat '?', 'a' .. 'b'); my @p = ($a, $b Z+ $b, $c);
    ('on the right' => alike(@l, [('a', $a), ('b', $b), ('c', $c)]), 'on the left' => alike(@r, [($a, 'a'), ($b, 'b'), ($c, 'c')]), 'a call in it' => alike(@f, [($a, '?'), ($b, 'a')]), 'Z+' => alike(@p, [$a + $b, $b + $c])) };
law 'roundrobin of one list that is not read yet goes round its elements', @lists, -> @l { ('map' => alike(roundrobin(@l.map({ $_ })).List, (@l ?? (@l.List,) !! ())), 'range' => same-str(roundrobin(1 .. +@l).Str, (1 .. +@l).Str), 'one flat' => alike(roundrobin(%( a => @l[0] // True ).values.map(*.flat)).List, ((@l[0] // True,),))) };

law 'roundrobin of any number of lists, also empty ones, has at each place what the lists have there', (([], [1], [2 .. 4], [5 .. 7], <a b>), |(^40).map({ (^(2 + rnd(5))).map({ one-of(@lists) }).eager.List })).List, -> @of { my $longest = @of.map(*.elems).max; alike(roundrobin(|@of.map(*<>)).List, (^$longest).map(-> $i { @of.grep({ $i < .elems }).map({ .[$i] }).List }).List) };

law 'zip and roundrobin take Lists, items of them, Arrays in brackets, Ranges and lists not read yet alike', (((0, 2, 4), (1, 3, 5)), ((1, 2), <a b c>), ((1, 2, 3, 5), (6, 7, 8, 10)), ((0, 3), (1, 4)), ((1,), (2, 3))).List, -> $a, $b { my $n = min(+$a, +$b); my $want = (^$n).map({ ($a[$_], $b[$_]) }).List;
    my @x = $a.list; my @y = $b.list; my $rest = $b.skip.map({ ($_,) }).List; my $left = $a.skip.map({ ($_,) }).List;
    ('zip' => alike(zip($a.List, $b.List).List, $want), 'brackets' => alike(zip([@x], [@y]).List, $want), 'Z' => alike((@x Z @y).List, $want), 'flat' => alike(((flat $a.List) Z (flat $b.List)).flat.List, $want.flat.List),
     'item' => alike(roundrobin($($a.List), $b.List).List, (($($a.List), $b[0]), |$rest)), 'item last' => alike(roundrobin($a.List, $($b.List)).List, (($a[0], $($b.List)), |$left)), 'Range' => same-str(roundrobin(1 .. 3).Str, '1 2 3')) };

done-laws;
