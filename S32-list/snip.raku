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

# Each test in turn takes what it can from the front; what is left after the last is one more piece.
sub cut-up(@l, @tests) { my @p; my $at = 0; for @tests -> $t { last if $at >= @l; my @piece; @piece.push(@l[$at++]) while $at < @l && @l[$at] ~~ $t; @p.push(@piece.List) }; @p.push(@l[$at ..^ +@l].List) if $at < @l; @p.List }
my @limits = (* < 10,), (* < 10, * < 20), (Int,), (Int, Str), (* < 3, * < 7, * < 14);
law 'snip gives each test what it takes from the front and then the rest: of an array, of many arguments and as a method', (|(((2, 2, 2, 5, 5, 7, 13, 9, 6, 2, 20, 4), (1, 12, 25), (2, 3, 8)) X @limits).map({ (.[0], .[1]) }).grep({ cut-up(.[0], .[1]).all.elems }), ((2, 2, 2, 5, 5, "a", "b", "c"), (Int,)), ((1, 2, "a", 3.5, "b"), (Int, Str))).List, -> @l, @at { my @a = @l; my $want = cut-up(@l, @at); my \cut = @at == 1 ?? @at[0] !! @at;
    ('method' => alike(@a.snip(cut).map(*.List).List, $want), 'sub' => alike(snip(cut, @a).map(*.List).List, $want), 'arguments' => alike(snip(cut, |@l).map(*.List).List, $want), 'the pieces are Lists' => @a.snip(cut).map({ .WHAT === List }).all.so) };

done-laws;
