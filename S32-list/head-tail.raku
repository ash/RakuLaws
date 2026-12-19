# Laws behind roast/S32-list/head.t, tail.t, skip.t and toggle.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(200));
my @ln    = pairs-of(@lists, (-3 .. 11).list);
my @lnn   = triples-of(@lists, (0 .. 6).list, (0 .. 6).list);

# ---- head, tail and skip ----

law 'head and skip share out the list',          @ln, -> @a, $n { alike((|@a.head($n), |@a.skip($n)).List, @a.List) };
law 'head(n) has n elements, or all there are',  @ln, -> @a, $n { equal(@a.head($n).elems, (0 max $n) min @a.elems) && equal(@a.tail($n).elems, (0 max $n) min @a.elems) };
law 'skip(n) has what is left',                  @ln, -> @a, $n { equal(@a.skip($n).elems, 0 max (@a.elems - (0 max $n))) };
law 'head(n) is the first n by index',           @ln, -> @a, $n { alike(@a.head($n).List, @a[^((0 max $n) min @a.elems)].List) };
law 'tail(n) is the last n by index',            @ln, -> @a, $n { my $k = (0 max $n) min @a.elems; alike(@a.tail($n).List, @a[@a.elems - $k ..^ @a.elems].List) };
law 'tail is head from the other end',           @ln, -> @a, $n { alike(@a.tail($n).List, @a.reverse.head($n).reverse.List) };
law 'tail(n) is skip of the rest',               @ln, -> @a, $n { alike(@a.tail($n).List, @a.skip(0 max (@a.elems - (0 max $n))).List) };
law 'head and tail with no argument are the ends', @lists, -> @a {
    ('head' => @a.head === (@a ?? @a[0] !! Nil), 'tail' => @a.tail === (@a ?? @a[*-1] !! Nil),
     'head(1)' => alike(@a.head(1).List, @a[^(1 min @a.elems)].List), 'skip' => alike(@a.skip.List, @a.skip(1).List)) };
law 'head(*-n) is all but the last n',           @ln, -> @a, $n {
    ('head' => alike(@a.head(*-$n).List, @a.head(0 max (@a.elems - $n)).List), 'skip' => alike(@a.skip(*-$n).List, @a.tail(0 max $n).List)) };
law 'tail(*-n) is all but the first n',          @ln, -> @a, $n { alike(@a.tail(*-$n).List, @a.skip(0 max $n).List) };
law 'head, tail and skip compose',               @lnn, -> @a, $m, $n {
    ('head head' => alike(@a.head($m).head($n).List, @a.head($m min $n).List), 'skip skip' => alike(@a.skip($m).skip($n).List, @a.skip($m + $n).List),
     'tail tail' => alike(@a.tail($m).tail($n).List, @a.tail($m min $n).List), 'slice' => alike(@a.skip($m).head($n).List, @a[($m ..^ $m + $n).grep(* < @a.elems)].List)) };
law 'the subs and the methods agree',            @ln, -> @a, $n {
    ('head' => alike(head($n, @a).List, @a.head($n).List), 'tail' => alike(tail($n, @a).List, @a.tail($n).List),
     'skip' => alike(skip($n, @a).List, @a.skip($n).List)) };
law 'head, tail and skip give a Seq and leave the list alone', @ln, -> @a, $n { my @b = @a;
    @b.head($n) ~~ Seq && @b.tail($n) ~~ Seq && @b.skip($n) ~~ Seq && alike(@b.List, @a.List) };
law 'head and tail of all or more are the list', @lists, -> @a {
    alike(@a.head(@a.elems + 3).List, @a.List) && alike(@a.tail(@a.elems + 3).List, @a.List) && alike(@a.head(Inf).List, @a.List) && alike(@a.tail(*).List, @a.List) && alike(@a.head(*).List, @a.List) };
law 'skip of all or more is empty',              @lists, -> @a { alike(@a.skip(@a.elems).List, ()) && alike(@a.skip(@a.elems + 5).List, ()) && alike(@a.skip(*).List, ()) };
law 'head and tail of a lazy or infinite list',  pairs-of((0 .. 9).list, (0 .. 9).list), -> $m, $n {
    ('head' => alike((1 .. *).head($n).List, (1 .. $n).List), 'skip' => alike((1 .. *).skip($m).head($n).List, ($m + 1 .. $m + $n).List),
     'gather' => alike((gather { take $_ for 1 .. * }).head($n).List, (1 .. $n).List), 'tail of a Seq' => alike((1 .. $m).map(* * 2).tail($n).List, (1 .. $m).List.map(* * 2).tail($n).List)) };
law 'head, tail and skip of a range and of one value', triples-of((-5 .. 5).list, (-5 .. 5).list, (0 .. 6).list), -> $a, $b, $n {
    ('head' => alike(($a .. $b).head($n).List, ($a .. $b).List.head($n).List), 'tail' => alike(($a .. $b).tail($n).List, ($a .. $b).List.tail($n).List),
     'skip' => alike(($a .. $b).skip($n).List, ($a .. $b).List.skip($n).List),
     'one value' => alike($a.head($n).List, ($a,).head($n).List) && alike($a.tail($n).List, ($a,).tail($n).List) && alike($a.skip($n).List, ($a,).skip($n).List)) };

# ---- toggle ----

law 'toggle lets through while the test passes', @ln, -> @a, $n {
    my $stop = @a.first(* >= $n, :k) // @a.elems; alike(@a.toggle(* < $n).List, @a.head($stop).List) };
law 'toggle :off lets through from where the test first passes', @ln, -> @a, $n {
    my $start = @a.first(* >= $n, :k) // @a.elems; alike(@a.toggle(:off, * >= $n).List, @a.skip($start).List) };
law 'the two toggles share out the list',        @ln, -> @a, $n { alike((|@a.toggle(* < $n), |@a.toggle(:off, * >= $n)).List, @a.List) };
law 'toggle with no test lets all or nothing through', @lists, -> @a { alike(@a.toggle.List, @a.List) && alike(@a.toggle(:off).List, ()) };
law 'toggle with two tests: on, off, and on again', @ln, -> @a, $n {
    my $off = @a.first(* >= $n, :k) // @a.elems; my $on = (@a.skip($off).first(* < $n, :k) // @a.elems) + $off;
    alike(@a.toggle(* < $n, * < $n).List, (|@a.head($off), |@a.skip($on)).List) };
law 'toggle gives a Seq of elements of the list, in order', @ln, -> @a, $n { my $t = @a.toggle(* < $n);
    $t ~~ Seq && { my @t = $t.List; @t.elems <= @a.elems && alike(@t.List, @a.head(+@t).List) }() };

done-laws;
