# Laws behind roast/S09-subscript/multidim-assignment.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Distinct indices for each of two or three dimensions, and enough values for every combination.
sub some($n, $of) { my @v = (^$of).map({ rnd(3) ?? $_ !! Empty }); @v = rnd($of),  unless @v; (rnd(2) ?? @v.reverse !! @v).head($n).List }
my @two   = (^120).map({ (some(3, 4), some(3, 4)) }).List;
my @three = (^60).map({ (some(2, 3), some(2, 3), some(2, 3)) }).List;
my @words = <red green blue tall>;
my @keys  = (^120).map({ (some(3, 4).map({ @words[$_] }).List, some(3, 4).map({ @words[$_] }).List) }).List;

law 'assigning to @a[is; js] assigns to each [i][j], the last index fastest', @two, -> $is, $js { my @a; my @b; my $n = 0; @a[$is.list; $js.list] = 1 .. $is * $js; for $is.list -> $i { for $js.list -> $j { @b[$i][$j] = ++$n } }; alike(@a, @b) };
law 'the same with three dimensions', @three, -> $is, $js, $ks { my @a; my @b; my $n = 0; @a[$is.list; $js.list; $ks.list] = 1 .. $is * $js * $ks; for $is.list -> $i { for $js.list -> $j { for $ks.list -> $k { @b[$i][$j][$k] = ++$n } } }; alike(@a, @b) };
law 'the same with hashes', @keys, -> $is, $js { my %a; my %b; my $n = 0; %a{$is.list; $js.list} = 1 .. $is * $js; for $is.list -> $i { for $js.list -> $j { %b{$i}{$j} = ++$n } }; alike(%a, %b) };
law 'the cells not named keep their values', @two, -> $is, $js { my @a = (^4).map(-> $i { [(^4).map({ 100 + $i * 4 + $_ })] }); @a[$is.list; $js.list] = 1 .. $is * $js; my %in = ($is.list X~ $js.list).map(* => 1);
    so((^4 X ^4).map(-> ($i, $j) { %in{"$i$j"} ?? @a[$i][$j] < 100 !! @a[$i][$j] == 100 + $i * 4 + $j }).all) };
law 'what was assigned is read back by the same subscript', @two, -> $is, $js { my @a; my @v = 1 .. $is * $js; @a[$is.list; $js.list] = @v; alike(@a[$is.list; $js.list].List, @v.List) };
law 'too few values leave the rest undefined, too many are dropped', @two, -> $is, $js { my @a; my @b; my $n = $is * $js; @a[$is.list; $js.list] = 1 .. $n + 2; @b[$is.list; $js.list] = (1,);
    ('too many' => alike(@a[$is.list; $js.list].List, (1 .. $n).List), 'too few' => equal(@b[$is.list; $js.list].grep(*.defined).elems, 1) && @b[$is[0]][$js[0]] == 1) };
law 'a * in an empty array or hash names nothing', (0 .. 5).list, -> $j { my @a; my %h; @a[*; $j] = 'x'; %h{*; $j} = 'x'; equal(@a.elems, 0) && equal(%h.elems, 0) };
law 'a * runs over the rows that are there', pairs-of((1 .. 4).list, (0 .. 3).list), -> $r, $j { my @a = (^$r).map({ [0, 0] }); my @b = (^$r).map({ [0, 0] }); @a[*; $j] = 1 .. $r; @b[$_][$j] = $_ + 1 for ^$r; alike(@a, @b) };
law 'indices counted from the end', pairs-of((2 .. 4).list, (2 .. 4).list), -> $r, $c { my @a = (^$r).map({ [0 xx $c] }); my @b = (^$r).map({ [0 xx $c] }); @a[*-1, *-2; *-1] = 1, 2; @b[$r - 1][$c - 1] = 1; @b[$r - 2][$c - 1] = 2; alike(@a, @b) };
law 'an array with rows made on the way can be written out', @two, -> $is, $js { my @a; @a[$is.list; $js.list] = 1 .. $is * $js; @a.raku ~~ Str && @a.gist ~~ Str && equal(@a.elems, $is.max + 1) };

law 'a block as an index is given the number of elements of the row it is used on', pairs-of((1 .. 4).list, (1 .. 4).list), -> $r, $c { my sub grid { my @g = (^$r).map(-> $i { [(^$c).map({ $i * 10 + $_ })] }); @g }; my @a = grid; my @b = grid; my @e = grid; my @f = grid; my @v = 'aa', 'ab' ... *;
    @a[*; { $_ }; 0, 1] = @v[^(2 * $r)]; @b[$_].push: [@v[2 * $_], @v[2 * $_ + 1]] for ^$r; @e[*; { $_ - 1 }] = @v[^$r]; @f[$_][$c - 1] = @v[$_] for ^$r; my @h = grid; my @k = grid; @h[{ $_ - 1 }; *-1] = 'z'; @k[$r - 1][$c - 1] = 'z';
    ('past the end' => alike(@a, @b), 'the last' => alike(@e, @f), 'the last row' => alike(@h, @k)) };

done-laws;
