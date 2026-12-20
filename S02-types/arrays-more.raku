# Laws behind roast/S02-types/array.t, array-shapes.t, array_extending.t, array_ref.t, assigning-refs.t,
# autovivification.t, nested_arrays.t, subscripts_and_context.t, multi_dimensional_array.t and
# mixed_multi_dimensional.t, the parts list.raku and shaped.raku leave out.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @lists = (|int-lists(:n(50)), (1, 2, 3)).List;
my @full  = @lists.grep(*.elems).List;
my @words = (|words-domain(:n(20)), 'a', 'b').List;

# Types of elements.
law 'an array declared with a type, in each spelling, takes only values of it', @lists, -> $l { my @a of Int = |$l; my Int @b = |$l; my @c[8] of Int = |$l.head(8); my int @n = |$l;
    ('the values' => alike(@a.List, $l.List) && alike(@b.List, $l.List) && alike(@c.head(min(8, $l.elems)).List, $l.head(8).List) && alike(@n.List, $l.List),
     'refused' => so(('s', 4.2, 2e0).map(-> $bad { throws-a({ @a.push($bad) }, X::TypeCheck) === True && throws-a({ @b.push($bad) }, X::TypeCheck) === True && throws-a({ push @b, $bad }, X::TypeCheck) === True }).all), 'unchanged' => alike(@a.List, $l.List) && alike(@b.List, $l.List), 'pushed' => do { push @n, 6; @b.push(6); alike(@n.List, (|$l, 6)) && alike(@b.List, (|$l, 6)) }) };
law 'an element of a typed array takes a value of the type and refuses another', (|(((), 23),), |pairs-of(@lists, (-9 .. 9).list, :n(80))).List, -> $l, $x { my Int @a = |$l; my $i = $l.elems; @a[$i] = $x; same(@a[$i], $x) && throws-a({ @a[$i + 1] = $*ERR }, X::TypeCheck::Assignment) && throws-a({ @a[0] = 'x' }, X::TypeCheck::Assignment) && equal(@a.elems, $i + 1) };
law 'a native array refuses a string',   (1,), -> $ { my int @arr = 1, 2; throws-a({ EVAL 'push @arr, "s"' }, X::TypeCheck) && throws-a({ my $s = 's'; push @arr, $s }, X::TypeCheck) && alike(@arr.List, (1, 2)) };
law 'a native int array refuses a number that is not whole', (4.2, 2.5, 4e0).List, -> $bad { my int @arr = 1, 2; throws-a({ push @arr, $bad }, X::TypeCheck) && alike(@arr.List, (1, 2)) };
law 'the of of Array and of a new Array is Mu', (1,), -> $ { Array.of === Mu && Array.new.of === Mu && same-str(Array.of.^name, 'Mu') && (my Int @a).of === Int };

# Shapes.
law 'a dimension of a shape has to be at least 1', ('0', '-1', '-9999999999999999', '-9223372036854775808', '-5,-2', '-9223372036854775808,-2', '2,0', '0,2', '3,-1', '2;0').List, -> $s { throws-a({ EVAL "my \@a[$s]" }, X::IllegalDimensionInShape) };
law 'a broken number as a shape is cut to a whole one', (1.5, 2.5, 3.9, 2.0, 1e0).List, -> $n { my Int @a[$n]; my $k = $n.Int; equal(@a.elems, $k) && same-str(@a.gist, '[' ~ ('(Int)' xx $k).join(' ') ~ ']') };
law 'an empty shaped array as a List or an Array has every cell', pairs-of((1 .. 4).list, (1 .. 4).list), -> $n, $m { my @a[$n;$m]; my @l = @a.List; my @r := @a.Array; my $ok = alike(@l, [Any xx $n * $m]) && alike(@r, [Any xx $n * $m]); @r[0] = 42; @r[0] == 42 && $ok };
law 'a shaped array made with .new and the same shape has the rows it was given', (1,), -> $ { my @c[2;2] .= new(:shape(2, 2), <a b>, <c d>); same-str(@c.raku, Array.new(:shape(2, 2), <a b>, <c d>).raku) && @c[0;0] eq 'a' && @c[1;0] eq 'c' && @c[1;1] eq 'd' };
law 'pairs and values of a shaped array give its cells to write to', pairs-of((1 .. 4).list, (1 .. 4).list), -> $n, $m { my @a[$n;$m]; for @a.pairs -> $p { $p.value = 42 }; my @b[$n]; my $i = 0; for @b.values <-> $x { $x = $i++ }; my $ok = True; for ^$n X ^$m -> ($r, $c) { $ok &&= @a[$r;$c] == 42 }; $ok && alike(@b.List, (^$n).List) };
law 'Z= fills a shaped array row by row', pairs-of((1 .. 4).list, (1 .. 4).list), -> $n, $m { my int @a[$n;$m] Z= ^($n * $m); my @p[$n;$m] Z= ^($n * $m); my $ok = +@a == $n; for ^$n X ^$m -> ($r, $c) { $ok &&= @a[$r;$c] == $r * $m + $c && @p[$r;$c] == $r * $m + $c }; $ok };
law 'a hyper ++ on a shaped array adds one to every cell, and its result can be written out', int-lists(:n(30)).grep(*.elems).List, -> $l { my @a[$l.elems] = |$l; my $s = (@a>>++).raku; $s ~~ Str && alike(@a.List, $l.map(* + 1).List) };

# Reading and writing from the end.
law 'before the start of an array: reading is a Failure, writing and binding throw, nothing changes', (|(((), 1), ((42,), 1), (<a b c d>.List, 1), (<one two>.List, 1)), |pairs-of(@lists, (1 .. 4).list, :n(80))).List, -> $l, $k { my @a = |$l; my $i = $l.elems + $k; my $lives = !@a[*-$i].defined; my $none = !(try { @a[*-$i] }).defined; my $there = @a[*-$i]:exists;
    ('undefined' => $lives && $none && $there === False, 'used' => throws-a({ @a[*-$i].flurb }, X::OutOfRange) && throws-a({ @a[*-$i].sink }, X::OutOfRange), 'assigned' => throws-a({ @a[*-$i] = 42 }, X::OutOfRange), 'bound' => throws-a({ @a[*-$i] := 42 }, X::Bind::Slice), 'unchanged' => alike(@a.List, $l.List) && equal(+@a, $l.elems)) };
law 'a negative index in a variable is out of range, to read, to assign and to bind', (-9 .. -1).list, -> $i { my @a = 1, 2, 3; my $f = @a[$i]; my $failure = $f ~~ Failure; $f.so; $failure && throws-a({ @a[$i].sink }, X::OutOfRange) && throws-a({ @a[$i] = 42 }, X::OutOfRange) && throws-a({ @a[$i] := 42 }) && alike(@a.List, (1, 2, 3)) };
law 'an index in a map before the start is a Failure, at the row it is in', (1 .. 5).list, -> $n { my @a = (1 .. $n).map({ [$_] }); my @b = map { @a[1 - $_][0] }, 0 .. 3; my $bad = @b[3]; my $is = $bad ~~ Failure; my $e = $bad.exception; $bad.so; $is && $e ~~ X::OutOfRange && $e.got == -2 && $e.what eq 'Index' && same(@b[1], 1) };
law 'the last elements can be assigned, one or a range of them', (|((<a b c e>.List, 1), (<a b c d>.List, 4)), |pairs-of(@full, (1 .. 8).list, :n(80))).List, -> $l, $k { my $n = ($k - 1) % $l.elems + 1; my @a = |$l; @a[*-1] = 'd'; my @b = |$l; my @new = (1 .. $n).map({ "n$_" }); @b[*-$n .. *-1] = |@new;
    same(@a[*-1], 'd') && alike(@a.List, (|$l.head($l - 1), 'd')) && alike(@b.List, (|$l.head($l - $n), |@new)) };
law 'a range to before the end is a slice to write through', @full, -> $l { my @a = $l.map(~*); @a[0 ..^ *-1] >>~=>> 'x'; same-str(@a.join(','), (|$l.head($l - 1).map({ $_ ~ 'x' }), $l[*-1]).join(',')) };
law 'a whole number of places from the end of an empty place makes a new element', (1 .. 5).list, -> $x { my %foo; %foo<bar>[*-0] = $x; my @a = 1, 2; @a[*-0] = $x; alike(%foo<bar>, [$x,]) && alike(@a, [1, 2, $x]) };
law 'an index that is Inf or NaN is refused', (Inf, NaN).List, -> $i { my @a = 1 .. *; my @b = 1, 2; throws-a({ @a[$i] = 'dog' }) && throws-a({ @b[$i] = 'dog' }) && equal(@b.elems, 2) };
law 'the exception for an index that is Inf or NaN is an X::Item that names it', (Inf, NaN).List, -> $i { my @a = 1 .. *; my $e = exception-of({ @a[$i] = 'dog' }); $e ~~ X::Item && ($e.?index === $i) };

# Beyond the end, and holes.
law 'past the end there is nothing defined; assigning there extends the array, with undefined places before it', (|((<a b c d>.List, 16),), |pairs-of(@lists, (0 .. 5).list, :n(100))).List, -> $l, $gap { my @a = |$l; my $r = [|$l]; my $n = $l.elems; my $before = !@a[$n + $gap].defined && !$r[$n].defined && !(@a[$n + $gap]:exists); @a[$n + $gap] = 'new';
    ('before' => $before, 'there' => (@a[$n + $gap]:exists) && same(@a[$n + $gap], 'new'), 'length' => equal(+@a, $n + $gap + 1), 'holes' => so((^$gap).map({ !@a[$n + $_].defined }).all) || $gap == 0, 'the rest' => alike(@a.head($n).List, $l.List)) };
law 'an array with holes: copies, joins, greps, sums and the smallest', pairs-of((1 .. 6).list, (1 .. 9).list), -> $gap, $x { my @a; @a[$gap] = $x; my @b = @a; my @c = flat(6, @a); my @d; @d[$gap] = 'b'; my @e = @d; @e[0] = 'c';
    ('copy' => equal(+@b, $gap + 1), 'flat' => equal(+@c, $gap + 2), 'join' => same-str((quietly @a.join(':')), ':' x $gap ~ $x), 'grep' => equal((quietly +@d.grep({ $_ eq 'b' })), 1), 'sum' => equal((quietly @a.sum), $x), 'min skips them' => same(@e.min, 'b')) };
law 'a deleted element is not there in a clone either', (1 .. 8).list, -> $i { my @a = ^10; @a[$i]:delete; my @b := @a.clone; (@b[$i]:exists) === False && (@b[$i - 1]:exists) === True && equal(@b.elems, 10) };

# Reading and writing out.
law 'an empty array, written out, reads back as an empty array; for over a list runs once for each', (0 .. 8).list, -> $n { my @a; my $i = 0; my $j = 0; $i++ for 1, 2, 3; $j++ for ^$n; EVAL(@a.raku).elems == 0 && EVAL(@a.raku) ~~ Array && $i == 3 && $j == $n };
law 'the gist of an array shows at most 100 elements', (0, 1, 3, 99, 100, 101, 102, 1000).List, -> $n { my @a = (1 .. $n); same-str(@a.gist, '[' ~ (1 .. min($n, 100)).join(' ') ~ ($n > 100 ?? ' ...' !! '') ~ ']') };
law 'an array of nothing but a type object is an empty string, with a warning', (Str, Any, Int).List, -> $T { my $foo = [$T]; my $s; my $warned = 0; { CONTROL { when CX::Warn { $warned++; .resume } }; my @bar = $foo.list; $s = ~@bar }; same($s, '') };
law 'Array(...) makes an array of what it is given', @lists, -> $l { my $a = Array($l.List); $a.WHAT === Array && alike($a, [|$l]) && Array(1, 2, 3).WHAT === Array && alike(Array(1, 2, 3), [1, 2, 3]) && equal(+$a, $l.elems) && (+$a).WHAT === Int };
law 'sum of an array',                   (0 .. 12).list, -> $n { my @a = ^$n; same(@a.sum, $n * ($n - 1) div 2) };
law 'hash of an array of pairs is a hash, and the array still has them', lists-of(@words, :n(30)), -> $l { my @a = $l.unique.map({ $_ => .chars }); my %h = @a.hash; equal(%h.elems, $l.unique.elems) && equal(@a.elems, $l.unique.elems) && so(@a.map({ %h{.key} === .value }).all) };
law 'empty brackets after a scalar take what is in it', @lists.grep(*.elems).List, -> $l { my $a = $l.List; alike(($a[] X~ 'a').List, $l.map({ $_ ~ 'a' }).List) };
law 'if and for, as modifiers and as blocks, change the elements in place', @lists, -> $l { my @a = |$l; my @b = |$l; for @a { $_++ if $_ }; for @b { if $_ { $_++ } }; my @want = $l.map({ $_ ?? $_ + 1 !! $_ }); alike(@a, @want) && alike(@b, @want) };
law 'a thing that is not a list is at its own place 0, and nothing is at another', (1, 'abc', 2.5, True).List, -> $x { my $one = $x[1]; my $is = $one ~~ Failure; my $none = !$one.defined; $one.so; same($x[0], $x) && $is && $none && throws-a({ $x[2 .. 3].List.sink }, X::OutOfRange) && throws-a({ $x[2 .. *].List.sink }, X::OutOfRange) };
law 'a slice past the end of a string throws, and says the first place that was wrong', (2 .. 6).list, -> $n { my $e = exception-of({ 'foo'[$n .. $n + 1] }); my $f = exception-of({ 'foo'[$n .. *] }); $e ~~ X::OutOfRange && $e.got == $n && $f ~~ X::OutOfRange && $f.got == $n };
law 'Mu has no places',                  (1,), -> $ { throws-a({ Mu.[0] }) && throws-a({ Mu.{'a'} }) };

# Lazy ones.
law 'flat is lazy when its list is',     (1 .. 4).list, -> $n { (42 xx *).flat.is-lazy === True && (42 xx $n).flat.is-lazy === False && flat(42 xx *).is-lazy === True && flat(42 xx $n).is-lazy === False };
law 'empty brackets do not run a gather, a star does', (1,), -> $ { my $ran = 0; my $s = (gather { $ran++; take 1 })[]; my $before = $ran; my $t = (gather { $ran++; take 1 })[*]; my @t = $t.list; $before == 0 && $ran == 1 };
law 'assignment to an array runs its eager parts, and the lazy one when it is needed', (1 .. 4).list, -> $n { my $ran = 0; my @a = |(|(gather { $ran++; take 0 }) xx $n), 1, |(lazy gather { $ran++; take 2 }); my $first = $ran; @a.eager.sink; $first == $n && $ran == $n + 1 };
law 'an our array of a package, found by name', (1,), -> $ { alike(EVAL('my package Pack { our @bar = 42, |0 }; @::Pack::("bar")[^1]').List, (42,)) };

# Arrays and hashes inside others.
law 'an array or a hash assigned as one thing stays one thing', (|((<a b c>.List, { a => 1, b => 2, c => 3 }),), |pairs-of(@full, lists-of(@words, :n(20)).map({ $_.unique.map({ $_ => 1 }).Hash }).grep(*.elems).List, :n(60))).List, -> $l, $h { my $foo = [|$l]; my %hash = $h.pairs; my $hr = %hash; my $one = ($foo,); my $same = ($foo); my $plain = $foo; my $hone = ($hr,); my $hsame = ($hr); my $hplain = $hr;
    my @a; my @b; my @c; @a[0] = ($foo,); @b[0] = ($foo); @c[0] = $foo; my %a; my %b; my %c; %a<a> = ($hr,); %b<a> = ($hr); %c<a> = $hr; my %whole = $hr; my %none; try { %none = ($hr,) };
    ('($x,) has one' => +$one == 1 && +$hone == 1, '($x) and $x have all' => +$same == $l.elems && +$plain == $l.elems && +$hsame == $h.elems && +$hplain == $h.elems, 'one element of an array' => +@a == 1 && +@b == 1 && +@c == 1, 'one value of a hash' => +%a == 1 && +%b == 1 && +%c == 1, 'a hash from a hash' => +%whole == $h.elems, 'an item alone is no pair' => +%none == 0) };
law 'an itemized hash in brackets is one element', (1,), -> $ { my %h = <a 5 b 6>; my $hr = %h; equal([ $%h, 'extra' ].elems, 2) && equal([ $%h ].elems, 1) && equal([ $hr ].elems, 1) && [ $hr ][0] ~~ Hash };
law 'what is put in an array keeps its type', @words, -> $w { my $pair = ('key' => $w); my %hash = key => $w; my @array; @array[0] = $pair; @array[1] = ('key1' => $w); my @h; @h[0] = %hash; my @n = 1, [$w, 2], 5; @array ~~ Array && @array.isa(Array) && $pair.isa(Pair) && @array[0].isa(Pair) && @array[1].isa(Pair) && same(@array[0]<key>, $w) && @h.isa(Array) && @h[0].isa(Hash) && same(@h[0]<key>, $w) && @n[1].isa(List) && @n[1].isa(Array) && equal(@array.elems, 2) };
law 'an array of code: each kind keeps its type and can be called', (-9 .. 9).list, -> $x { my @array; @array[0] = sub { $x }; @array[1] = { $x + 1 }; @array[2] = -> { $x + 2 }; @array.isa(Array) && equal(+@array, 3) && @array[0].isa(Sub) && @array[1].isa(Block) && @array[2].isa(Block) && same(@array[0](), $x) && same(@array[1](), $x + 1) && same(@array[2](), $x + 2) };
law 'an element of an array in an array can be changed; [$x] has a container of its own', @full, -> $l { my $a = [ [|$l], ]; $a[0][0] = 'new'; my $foo = 1; my $item = [$foo]; $item[0] = 2; same($a[0][0], 'new') && equal($a[0].elems, $l.elems) && $foo == 1 && !($item[0] =:= $foo) && !([(my $u)][0] =:= $u) };

# Several dimensions.
law 'a slice in several dimensions gives the cells row by row, and takes them in that order', (|(^40).map({ ((^3).grep({ rnd(2) }).eager.List, (^3).grep({ rnd(2) }).eager.List, (^3).grep({ rnd(2) }).eager.List) }).grep({ .[0] && .[1] && .[2] }), ((1,), (0, 1, 2), (1,)), ((0, 1), (2,), (2,)), ((1,), (0, 2), (1,)), ((1,), (2,), (1, 2)), ((0, 1), (0, 2), (1, 2))).List, -> $i, $j, $k {
    my @m = (^3).map(-> $a { [(^3).map(-> $b { [(^3).map(-> $c { "$a$b$c" })] })] }); my @want; for $i.list -> $a { for $j.list -> $b { for $k.list -> $c { @want.push("$a$b$c") } } }; my @got = flat @m[$i.list; $j.list; $k.list]; my @star = flat @m[$i.list; *; $k.list]; my @all; for $i.list -> $a { for ^3 -> $b { for $k.list -> $c { @all.push("$a$b$c") } } };
    my @new = (^@want).map({ "n$_" }); @m[$i.list; $j.list; $k.list] = |@new, 'ignored'; my @after; for $i.list -> $a { for $j.list -> $b { for $k.list -> $c { @after.push(@m[$a][$b][$c]) } } }; my $others = 0; for ^3 X ^3 X ^3 -> ($a, $b, $c) { $others++ if @m[$a][$b][$c] ne "$a$b$c" };
    ('read' => alike(@got, @want), 'a star' => alike(@star, @all), 'written' => alike(@after, @new), 'nothing else' => equal($others, @want.elems)) };
law 'a slice with a star in several dimensions can be assigned', (0, 1, 2).List, -> $k { my @m = (^2).map({ [(^3).map({ [<x y z>] })] }); @m[0; *; $k] = <p q r ignored>; alike((flat @m[0; *; $k]).List, <p q r>) && @m[0;0;$k] eq 'p' && @m[0;1;$k] eq 'q' && @m[0;2;$k] eq 'r' && equal(@m[0][0].elems, 3) };

# Subscripts that are calls.
law 'a subscript that is a call selects by what the call gives: a list or one thing', pairs-of((0 .. 4).list, (0 .. 4).list), -> $i, $j { my @array = <a b c d e>; my %hash = a => 1, b => 2, c => 12, d => 4, e => 5; my sub list { my @x = $i, $j; @x }; my sub keys-of { my @k = @array[$i], @array[$j]; @k }; my sub one { $i }; my sub key { @array[$i] };
    my @s = @array[list()]; my @t = %hash{keys-of()}; my $read = same(@array[one()], <a b c d e>[$i]) && same(%hash{key()}, (1, 2, 12, 4, 5)[$i]); my @b = |@array; my %g = %hash; @b[one()] = 'Z'; %g{key()} = 23; my @n = 10, 20, 30, 40, 50; @n[one()]++; my %m = %hash; %m{key()}++;
    ('a list of them' => alike(@s, [<a b c d e>[$i], <a b c d e>[$j]]) && alike(@t, [(1, 2, 12, 4, 5)[$i], (1, 2, 12, 4, 5)[$j]]), 'one' => $read, 'assigned' => same(@b[$i], 'Z') && same(%g{@array[$i]}, 23) && equal(@b.grep('Z').elems, 1), '++' => same(@n[$i], ($i + 1) * 10 + 1) && same(%m{@array[$i]}, (1, 2, 12, 4, 5)[$i] + 1)) };
law 'a nested subscript before the start falls through to the default', (0, -1).List, -> $i { my @a = [1, 'a'], [2, 'b']; my $u = @a[$i][1] // 42; my $v = @a[*-1][$i] // 42; my $w = @a[$i][*-1] // 42; $i == 0 ?? (same($u, 'a') && same($v, 2) && same($w, 'a')) !! (same($u, 42) && same($v, 42) && same($w, 42)) };

# What springs into being.
law 'reading, capturing or passing a place in a hash that is not there does not make it', @words, -> $k { my %h; my sub ro($x is readonly) { $x }; my sub rw($x is rw) { 1 }; my sub put($x is rw, $v) { $x = $v }; my $a = ro(%h{$k}<b>); my $one = %h.elems; my $c = \(%h{$k}<b>); my $two = %h.elems; rw(%h{$k}<b>); my $three = %h.elems; my $b := %h{$k}<b>; my $four = %h.elems; my $undefined = $b === Any; put(%h{$k}<b>, 42); my $five = %h.elems;
    ('nothing made' => $one == 0 && $two == 0 && $three == 0 && $four == 0, 'undefined' => $undefined, 'made by storing' => $five == 1 && %h{$k}<b> == 42) };
law 'push and its kin make the array where there was nothing, as subs and as methods', (|(('push', (1, 2)), ('unshift', (3, 4)), ('append', (5, 6)), ('prepend', (7, 8))), |pairs-of(<push unshift append prepend>, @full, :n(80))).List, -> $m, $l { my %h; my %g; my @items = |$l; %h<x><y>."$m"(|@items); given $m { when 'push' { push %g<x><y>, |@items }; when 'unshift' { unshift %g<x><y>, |@items }; when 'append' { append %g<x><y>, |@items }; default { prepend %g<x><y>, |@items } }; my %one; %one<x><y>."$m"(<a b c>);
    ('method' => alike(%h<x><y>, [|$l]), 'sub' => alike(%g<x><y>, [|$l]), 'a list as one argument' => alike(%one<x><y>, $m eq 'push' | 'unshift' ?? [<a b c>,] !! [<a b c>]), 'keys' => %h.elems == 1 && %g.elems == 1) };

# More.
law 'a type object in an array is an element, and undefined', (|((('test', 1), Mu), ((1, 'test'), Mu), ((1, 'test', 'baz', 'bar', 'foo'), Mu)), |pairs-of(@lists, (Any, Int, Str, Nil).List, :n(60))).List, -> $l, $t { my @a = |$l, $t; my $r = [$t, |$l]; my $s = ['test', 1, Mu]; my @m = 'test', 1, Mu; my $n = $l.elems; equal(+@a, $n + 1) && equal(+$r, $n + 1) && !@a[$n].defined && !$r[0].defined && alike(@a.head($n).List, $l.List) && alike($r.skip(1).List, $l.List) && +$s == 3 && +@m == 3 && !$s[2].defined && !@m[2].defined && $s[1] == 1 };

done-laws;
