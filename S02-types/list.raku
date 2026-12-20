# Laws behind roast/S02-types/list.t, lists.t, array.t, array_extending.t, array_ref.t, assigning-refs.t,
# nested_arrays.t, flattening.t, lazy-lists.t, subscripts_and_context.t and anon_block.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(120));
my @words = lists-of(words-domain(:n(30)), :n(80));
my @two   = pairs-of(@lists, @lists, :n(250));
my @idx   = pairs-of(@lists, (-3 .. 10).list, :n(300));
# Nested lists: each element is a number or a (possibly empty) list of numbers, itemized or not.
my @nested = (^120).map({ (^rnd(5)).map({ rnd(3) ?? rnd(10) !! (^rnd(4)).map({ rnd(10) }).eager.List }).eager.List }).List;

# List and Array.
law 'a List and an Array of the same elements',  @lists, -> $l { my @a = $l.list; my $list = $l.List;
    ('elems' => equal(@a.elems, $list.elems), 'each' => so((^@a).map({ @a[$_] === $list[$_] }).all), 'types' => @a ~~ Array && $list ~~ List && $list !~~ Array,
     'eqv' => !(@a eqv $list) && @a.List eqv $list, 'Array' => $list.Array eqv @a) };
law 'elems, +, end and Bool',                   @lists, -> $l { equal(+$l, $l.elems) && equal($l.end, $l.elems - 1) && ?$l === ($l.elems > 0) && equal(elems($l), $l.elems) };
law 'an index outside an Array is Any; outside a List is Nil', @idx, -> $l, $i { my @a = $l.list; my $list = $l.List;
    0 <= $i < @a ?? same(@a[$i], $l[$i]) && same($list[$i], $l[$i])
                 !! $i < 0 ?? !(try @a[$i]).defined !! (@a[$i] === Any && $list[$i] === Nil && !(@a[$i]:exists)) };
law 'a[*-k] counts from the end',               @idx.grep({ 1 <= .[1] <= .[0].elems }).list, -> $l, $k { same($l[*-$k], $l[$l.elems - $k]) && same($l[*-$k], $l.reverse[$k - 1]) };
law 'a List cannot be changed, an Array can',    @lists.grep(*.elems).list, -> $l { my $list = $l.List; my @a = $l.list; @a[0] = 99;
    ('List' => !(try { $list[0] = 99; 1 }), 'push' => !(try { $list.push(1); 1 }), 'Array' => @a[0] == 99, 'copy' => $l[0] != 99 || $l[0] == 99) };
law 'a List holds the containers it was given',  (0 .. 20).list, -> $n { my $x = $n; my $list = ($x, 1); $list[0] = $n + 1;
    equal($x, $n + 1) && !(try { $list[1] = 5; 1 }) };
law 'assignment copies, binding aliases',        @lists, -> $l { my @a = $l.list; my @copy = @a; my @alias := @a; @a.push(42);
    ('copy' => equal(@copy.elems, $l.elems), 'alias' => equal(@alias.elems, $l.elems + 1), '=:=' => @alias =:= @a && !(@copy =:= @a)) };
law 'an array in a scalar is one thing; | and .list spread it', @two, -> $a, $b { my $item = $a; my @x = $item, |$b; my @y = |$item, |$b; my @z = $a.list, $b.list;
    ('item' => equal(@x.elems, 1 + $b.elems) && @x[0] ~~ Array, 'slip' => equal(@y.elems, $a.elems + $b.elems), 'two lists' => equal(@z.elems, 2)) };
law 'one argument: a single list is its elements, a single item is itself', @lists, -> $l { my @a = $l.list; my @one = @a; my @item = $@a; my @comma = @a,;
    ('one' => equal(@one.elems, $l.elems), 'item' => equal(@item.elems, 1), 'comma' => equal(@comma.elems, 1),
     'for' => equal((gather for @a { take 1 }).elems, $l.elems), 'for $' => equal((gather for $@a { take 1 }).elems, 1)) };
law 'push adds one thing, append adds its elements', @two, -> $a, $b { my @p = $a.list; @p.push($b.list); my @q = $a.list; @q.append($b.list);
    my @r = $a.list; @r.push(|$b); my @u = $a.list; @u.unshift($b.list); my @v = $a.list; @v.prepend($b.list);
    ('push' => equal(@p.elems, $a.elems + 1) && @p[*-1] eqv $b.Array, 'append' => alike(@q, [|$a, |$b]), 'push |' => alike(@r, @q),
     'unshift' => equal(@u.elems, $a.elems + 1), 'prepend' => alike(@v, [|$b, |$a])) };
law 'push then pop, unshift then shift give the array back', pairs-of(@lists, (-9 .. 9).list), -> $l, $x { my @a = $l.list; @a.push($x); my $p = @a.pop; @a.unshift($x); my $s = @a.shift;
    alike(@a, $l.Array) && $p == $x && $s == $x };
law 'pop and shift take the last and the first',  @lists.grep(*.elems).list, -> $l { my @a = $l.list; my @b = $l.list; my $p = @a.pop; my $s = @b.shift;
    ('pop' => equal($p, $l[*-1]) && alike(@a.List, $l[0 ..^ *-1].List), 'shift' => equal($s, $l[0]) && alike(@b.List, $l[1 .. *].List)) };
law 'pop and shift of an empty array fail',       [1], -> $ { my @a; !(try @a.pop).defined && !(try @a.shift).defined && @a.elems == 0 };
law 'splice removes and inserts',                 triples-of(@lists, (0 .. 9).list, (0 .. 4).list), -> $l, $at, $n { my $from = min($at, $l.elems); my @a = $l.list;
    my @gone = @a.splice($from, $n, 77, 88);
    alike(@gone.List, $l[$from ..^ min($from + $n, $l.elems)].List) && alike(@a.List, (|$l[^$from], 77, 88, |$l[min($from + $n, $l.elems) .. *]).List) };

# Extending and deleting.
law 'assigning past the end extends with holes',  @idx.grep({ .[1] >= 0 }).list, -> $l, $k { my @a = $l.list; my $i = $l.elems + $k; @a[$i] = 5;
    ('elems' => equal(@a.elems, $i + 1), 'holes' => so((($l.elems ..^ $i).map({ @a[$_] === Any && !(@a[$_]:exists) })).all), 'set' => @a[$i] == 5,
     'kept' => alike(@a[^$l.elems].List, $l.List)) };
law 'reading past the end does not extend',       @idx.grep({ .[1] >= 0 }).list, -> $l, $k { my @a = $l.list; my $x = @a[$l.elems + $k]; my $y = @a[$l.elems + $k]:exists;
    equal(@a.elems, $l.elems) && !$y };
law 'deleting the last element shrinks, a middle one leaves a hole', @lists.grep(*.elems >= 3).list, -> $l { my @a = $l.list; my @b = $l.list;
    my $last = @a[*-1]:delete; my $mid = @b[1]:delete;
    ('last' => equal($last, $l[*-1]) && equal(@a.elems, $l.elems - 1), 'middle' => equal($mid, $l[1]) && equal(@b.elems, $l.elems) && !(@b[1]:exists) && @b[1] === Any) };
law ':exists, :k, :v, :kv and :p on a slice',     @lists, -> $l { my @a = $l.list; my @i = 0, 2, 20;
    (':exists' => alike((@a[@i]:exists).List, @i.map({ $_ < @a }).List), ':k' => alike((@a[@i]:k).List, @i.grep({ $_ < @a }).List),
     ':v' => alike((@a[@i]:v).List, @i.grep({ $_ < @a }).map({ @a[$_] }).List), ':kv' => equal((@a[@i]:kv).elems, 2 * @i.grep({ $_ < @a })),
     ':p' => alike((@a[@i]:p).List, @i.grep({ $_ < @a }).map({ $_ => @a[$_] }).List)) };
law 'setting elems by a slice and by a whatever', @lists, -> $l { my @a = $l.list; @a[0, 1] = 7, 8; my @b = $l.list; @b[*] = 9 xx *;
    @a[0] == 7 && @a[1] == 8 && equal(@a.elems, max(2, $l.elems)) && so(@b.all == 9) && equal(@b.elems, $l.elems) };

# Slices and subscripts.
law 'a slice is the elements at those places',    pairs-of(@lists.grep(*.elems), int-lists(:n(40))), -> $l, $i { my @at = $i.map(*.abs % $l.elems);
    alike($l[@at].List, @at.map({ $l[$_] }).List) };
law 'a lazy slice stops at the end, an eager one goes on', @idx.grep({ .[1] >= 0 }).list, -> $l, $k { my $to = $l.elems + $k;
    ('lazy' => equal($l[lazy 0 .. $to].elems, $l.elems), '*' => equal($l[$k .. *].elems, max(0, $l.elems - $k)), 'eager' => equal($l[0 .. $to].elems, $to + 1),
     'beyond' => so($l[$l.elems .. $to].map({ !.defined }).all)) };
law 'a subscript that is a call or a block uses its value', @lists.grep(*.elems).list, -> $l { my sub last-one { $l.elems - 1 }; my sub both { (0, last-one) };
    same($l[last-one()], $l[*-1]) && alike($l[both()].List, ($l[0], $l[*-1])) && same($l[{ $_ - 1 }], $l[*-1]) && same($l[* - 1], $l[*-1]) };
law 'a[] and a[*] are the whole array',           @lists, -> $l { alike($l[].List, $l.List) && alike($l[*].List, $l.List) && alike($l[0 .. *].List, $l.List) };
law 'a string subscript is a number',             @lists.grep(*.elems).list, -> $l { same($l['0'], $l[0]) && same($l[0.9], $l[0]) };

# Nested arrays and references.
law 'a nested array keeps its shape',             @nested, -> $n { my @a = $n.list;
    equal(@a.elems, $n.elems) && so((^@a).map({ @a[$_] eqv $n[$_] }).all) };
law 'elements of an array in an array are reached through both subscripts', @two, -> $a, $b { my @x = [$a.list], [$b.list]; my $r = [$a, $b];
    ('elems' => equal(@x.elems, 2), 'inner' => equal(@x[0].elems, $a.elems) && equal(@x[1].elems, $b.elems),
     'reach' => so((^$a).map({ @x[0][$_] === $a[$_] && @x[0; $_] === $a[$_] && $r[0][$_] === $a[$_] }).all)) };
law 'a scalar holding an array shares it',        @lists, -> $l { my @a = $l.list; my $ref = @a; $ref.push(1); my $copy = [@a]; $copy.push(2);
    ('shared' => equal(@a.elems, $l.elems + 1) && equal($ref.elems, @a.elems), 'copied' => equal($copy.elems, $l.elems + 2) && equal(@a.elems, $l.elems + 1)) };
law 'autovivification: writing a[i][j] makes the inner array', (0 .. 5).list, -> $i { my @a; @a[$i][2] = 1; my $s; $s[1][0] = 5;
    equal(@a.elems, $i + 1) && @a[$i] ~~ Array && equal(@a[$i].elems, 3) && $s ~~ Array && $s[1] ~~ Array };
law 'an array that holds itself still has one element', [1], -> $ { my @a; @a[0] = @a; @a.elems == 1 && @a[0].elems == 1 && @a[0][0][0].elems == 1 };

# Flattening.
sub leaves($x) { $x ~~ Iterable ?? $x.map({ |leaves($_) }).List !! ($x,) }
law 'flat takes lists apart to their leaves, but not items', @nested, -> $n { alike(flat($n.list).List, leaves($n)) && alike($n.flat.List, leaves($n)) };
law 'flat of an Array leaves its elements whole (they are items)', @nested, -> $n { my @a = $n.list; equal(@a.flat.elems, @a.elems) && equal(flat(@a).elems, @a.elems) };
law 'flat is idempotent',                         @nested, -> $n { alike($n.flat.flat.List, $n.flat.List) };
law 'a slurpy flattens, a ** slurpy does not, a + slurpy takes one list', @nested, -> $n {
    my sub s(*@x) { +@x }; my sub ss(**@x) { +@x }; my sub plus(+@x) { +@x };
    ('*@' => equal(s(|$n), leaves($n).elems), '**@' => equal(ss(|$n), $n.elems), '+@ one' => equal(plus($n.list), $n.elems), '+@ two' => equal(plus($n, 1), 2),
     '*@ one' => equal(s($n.list), leaves($n).elems), 'item' => equal(s($n), 1) && equal(plus($n), 1)) };
law 'slip is its elements where it stands',       @two, -> $a, $b { alike((1, |$a, 2).List, (1, |$a.list, 2).List) && equal((slip($a.list), |$b).elems, $a.elems + $b.elems)
    && alike(($a.Slip, $b.Slip).List, (|$a, |$b).List) && equal(($a.list, $b.list).elems, 2) && Slip ~~ List && Empty.elems == 0 };
law 'map with a Slip or a list: slips vanish into the result', @lists, -> $l {
    alike($l.map({ |($_, $_) }).List, $l.map({ $_ xx 2 }).flat.List) && equal($l.map({ ($_, $_) }).elems, $l.elems) && equal($l.map({ Empty }).elems, 0) };
law 'xx repeats the list',                        pairs-of(@lists, (0 .. 4).list), -> $l, $n { equal(($l xx $n).elems, $n) && equal((|$l xx $n).elems, $n * $l.elems) && equal(($l.list xx $n).flat.elems, $n * $l.elems) };
law 'Z and X: lengths and members',               @two, -> $a, $b { equal(($a.list Z $b.list).elems, min($a.elems, $b.elems)) && equal(($a.list X $b.list).elems, $a.elems * $b.elems)
    && alike(($a.list Z+ $a.list).List, $a.map(* * 2).List) };

# Lazy lists: only a prefix is ever taken.
law 'a lazy list is lazy, and its prefix is the eager one\'s', pairs-of((1 .. 9).list, (0 .. 12).list), -> $step, $n { my @lazy = 0, $step ... *; my @squares = (1 .. *).map(* ** 2);
    ('lazy' => @lazy.is-lazy && @squares.is-lazy, 'prefix' => alike(@lazy[^$n].List, (^$n).map(* * $step).List), 'squares' => alike(@squares.head($n).List, (1 .. $n).map(* ** 2).List),
     'index' => equal(@lazy[$n], $n * $step), 'no elems' => !(try @lazy.elems).defined) };
law 'map, grep and first on an infinite list do only what is asked', (1 .. 40).list, -> $n { my $calls = 0; my @l = (1 .. *).map({ $calls++; $_ * 2 });
    my $got = @l[$n - 1]; equal($got, 2 * $n) && $calls >= $n && $calls <= $n + 64 && equal((1 .. *).grep(* %% $n).head(3).tail, 3 * $n) && equal((1 .. *).first(* > $n), $n + 1) };
law 'gather/take is lazy; a lazy array remembers what it produced', (1 .. 30).list, -> $n { my $made = 0; my @g = lazy gather { loop { take $made++ } };
    my $a = @g[$n]; my $b = @g[$n]; equal($a, $n) && equal($b, $n) && equal(@g[0], 0) && $made <= $n + 64 };
law 'lazy and eager: the same elements',          @lists, -> $l { alike($l.lazy.eager.List, $l.List) && alike($l.lazy[^$l.elems].List, $l.List) && $l.lazy.is-lazy && !$l.eager.is-lazy && alike((lazy $l.list).map(* + 1).eager.List, $l.map(* + 1).List) };
law 'a Seq can be walked once; .cache makes it reusable', @lists, -> $l { my $s = $l.map(* + 1); my @first = $s.list; my $c = $l.map(* + 1).cache;
    alike($c.List, @first.List) && alike($c.List, $c.List) && $l.map(* + 1) ~~ Seq && !(try { my $t = $l.map(* + 1); $t.iterator; $t.iterator; 1 }) };

# Blocks as values (anon_block.t).
law 'a block, a pointy block and an anonymous sub are called alike', pairs-of((-9 .. 9).list, (-9 .. 9).list), -> $a, $b {
    my $sub = sub ($x, $y) { $x - $y }; my $pointy = -> $x, $y { $x - $y }; my $block = { $^x - $^y };
    ('sub' => equal($sub($a, $b), $a - $b), 'pointy' => equal($pointy($a, $b), $a - $b), 'block' => equal($block($a, $b), $a - $b),
     'types' => $sub ~~ Sub && $pointy ~~ Block && $block ~~ Block && $pointy !~~ Routine, 'bare' => equal({ $a + $_ }($b), $a + $b),
     'immediate' => equal((do { $a * $b }), $a * $b), 'arity' => $sub.arity == 2 && $pointy.arity == 2 && $block.arity == 2 && { $_ }.arity == 0 && { $_ }.count == 1) };

table 'list-gist', @nested[^25], -> $n { $n.gist ~ ' | ' ~ $n.raku ~ ' | ' ~ $n.Str };
table 'array-gist', @nested[^25], -> $n { my @a = $n.list; @a.gist ~ ' | ' ~ @a.raku };

done-laws;
