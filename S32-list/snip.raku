# Laws behind roast/S32-list/snip.t
use v6.e.PREVIEW;       # snip is in 6.e
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(200));
my @ln    = pairs-of(@lists, (-6 .. 6).list);

law 'the pieces of a snip put together are the list', @ln, -> @a, $n { alike(@a.snip(* < $n).map(*.Slip).List, @a.List) };
law "snip cuts where the test first fails, when the head passes it", @ln.grep({ .[0].elems && .[0][0] < .[1] }).list, -> @a, $n {
    my $cut = @a.first(* >= $n, :k) // @a.elems;
    alike(@a.snip(* < $n).map(*.List).List, (@a.head($cut).List, @a.skip($cut).List).head($cut == @a.elems ?? 1 !! 2).List) };
law "snip of nothing is nothing", [1], -> $ { alike(().snip(* < 1).List, ()) };
law 'the first piece passes the test when a second follows it', @ln, -> @a, $n { my @p = @a.snip(* < $n);
    @p.elems < 2 || (so @p[0].all < $n and @p[1][0] >= $n) };
law 'two tests cut twice',                       @ln, -> @a, $n { my @p = @a.snip((* < $n, * < $n + 3));
    alike(@p.map(*.Slip).List, @a.List) && @p.elems <= 3 };
law 'the sub and the method agree',              @ln, -> @a, $n {
    alike(snip(* < $n, @a).map(*.List).List, @a.snip(* < $n).map(*.List).List) && alike(snip(* < $n, |@a).map(*.List).List, @a.snip(* < $n).map(*.List).List) };
law 'snip by a type cuts at the first other type', pairs-of(@lists, @lists), -> @a, @b { my @m = |@a, |@b.map({ "s$_" });
    alike(@m.snip(Int).map(*.Slip).List, @m.List) && (!@a || !@b || alike(@m.snip(Int).map(*.List).List, (@a.List, @b.map({ "s$_" }).List))) };

table 'snip', @ln, -> @a, $n { @a.snip(* < $n).map(*.List).List };

done-laws;
