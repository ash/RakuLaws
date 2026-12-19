# Laws behind roast/S03-operators/context.t and context-forcers.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @x = flat ints(:n(60)), (^60).map({ (rnd(20001) - 10000) / 8 });      # numbers whose .Str is exact
my @s = strings(:n(60));
my @l = int-lists;

law '+ on a list is its number of elements', @l, -> @a { same(+@a, @a.elems) && same(+@a.List, @a.elems) && same(@a.Numeric, @a.elems) && same(@a + 0, @a.elems) };
law '~ on a list joins with spaces',        @l, -> @a { same(~@a, @a.join(' ')) && same(@a.Str, @a.join(' ')) && same("@a[]", @a.join(' ')) };
law '? on a list says whether it has elements', @l, -> @a { same(?@a, @a.elems > 0) && same(!@a, @a.elems == 0) && same(so(@a), ?@a) };
law '+ on a hash counts its pairs; ? says whether it has any', @l, -> @a { my %h = @a.map({ $_ => 1 }); same(+%h, @a.unique.elems) && same(?%h, ?@a) };
law '+ on a numeric string is the number',  @x, -> $a { equal(+"$a", $a) && (+"$a") ~~ Int | Rat && equal("$a".Numeric, $a) };
law '+ - on a string of an Int give Ints',  ints(:n(80)), -> $a { same(+"$a", $a) && same(-"$a", -$a) && same(+" $a ", $a) && same("$a" + 0, $a) };
law '~ on a number is its .Str, and reads back', @x, -> $a { same(~$a, $a.Str) && equal(+~$a, $a) && (~$a) ~~ Str };
law '? on a number is != 0; on a string, non-empty', (flat @x, @s), -> $a { same(?$a, $a ~~ Str ?? $a.chars > 0 !! $a != 0) };
law '+ on a Bool is 0 or 1, ~ is its name', (True, False), -> $b { same(+$b, $b ?? 1 !! 0) && same(~$b, $b ?? 'True' !! 'False') && same($b + $b, $b ?? 2 !! 0) && same(?+$b, $b) };
law 'the item contextualizer keeps a list as one thing', @l, -> @a { my @b = $(@a), 1; my @c = @a.item, 1; my @d = |@a, 1; my @e = $@a, 1;
    equal(+@b, 2) && equal(+@c, 2) && equal(+@d, @a + 1) && equal(+@e, 2) && @b[0] === @a };
law 'the list contextualizer spreads an item', @l, -> @a { my $i = @a.item; my @b = @($i); my @c = @$i; my @d = $i.list; my @e = $i;
    equal(+@b, +@a) && equal(+@c, +@a) && equal(+@d, +@a) && equal(+@e, 1) && alike(@b, [@a.list]) };
law 'the hash contextualizer makes a hash from pairs', @l, -> @a { my @p = @a.map({ "k$_" => $_ }); my %h = %(@p); my $h = %(@p); alike(%h, @p.Hash) && $h ~~ Hash && equal(+$h, @a.unique.elems) };
law 'an item in a for loop is one element',  @l, -> @a { my $n = 0; $n++ for $(@a); my $m = 0; $m++ for @a; my $k = 0; $k++ for @a.item, ; my $j = 0; $j++ for @(@a.item); equal($n, 1) && equal($m, +@a) && equal($k, 1) && equal($j, +@a) };
law 'a slip flattens into the list around it', pairs-of(@l, @l), -> @a, @b { alike((|@a, |@b).List, (flat @a.list, @b.list).List) && equal((@a, @b).elems, 2) && equal((|@a, @b).elems, @a + 1) && equal((@a.Slip, @b.Slip).elems, @a + @b) };
law 'a string in a list context is one element', @s, -> $s { my @a = $s; equal(+@a, 1) && equal($s.list.elems, 1) && equal(($s,).elems, 1) && same(@a[0], $s) };
law 'numeric context of a string that is no number fails', <abc 1x x1 1.2.3 -->, -> $s { my $r = try { +$s }; my $e = $!; $e //= $r.exception if $r ~~ Failure; $r.defined; $e ~~ X::Str::Numeric };

done-laws;
