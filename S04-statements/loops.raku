# Laws behind roast/S04-statements/for.t, while.t, until.t, loop.t, repeat.t,
# for_with_only_one_item.t, for-scope.t, map-and-sort-in-for.t and lazy.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @counts = (0 .. 10).list;
my @lists  = int-lists;
my @even   = @lists.grep({ .elems %% 2 }).list;
my @two    = pairs-of(@lists, @lists, :n(150));

# ---- for ----

law 'for visits the items of a list in order', @lists, -> @l {
    my @seen;
    for @l { @seen.push: $_ }
    alike(@seen, [@l]) };
law 'for with a pointy parameter visits the same items', @lists, -> @l {
    my @seen;
    for @l -> $x { @seen.push: $x }
    alike(@seen, [@l]) };
law 'for ^n visits 0 .. n-1', @counts, -> $n {
    my @seen;
    for ^$n { @seen.push: $_ }
    ('items' => alike(@seen, [0 ..^ $n]), 'count' => equal(+@seen, $n)) };
law 'for 1..n sums to n(n+1)/2', @counts, -> $n {
    my $sum = 0;
    for 1 .. $n { $sum += $_ }
    equal($sum, $n * ($n + 1) div 2) };
law 'for over a reversed range counts down', @counts, -> $n {
    my @seen;
    for reverse 1 .. $n { @seen.push: $_ }
    my @model;
    my $i = $n;
    while $i > 0 { @model.push: $i; $i = $i - 1 }
    alike(@seen, @model) };
law 'for with two parameters takes the items two at a time', @even, -> @l {
    my @seen;
    for @l -> $a, $b { @seen.push: $a * 100 + $b }
    my @model;
    loop (my $i = 0; $i < @l.elems; $i += 2) { @model.push: @l[$i] * 100 + @l[$i + 1] }
    alike(@seen, @model) };
law 'for with two parameters dies on an odd number of items, and only then', @lists, -> @l {
    my $lived = (try { for @l -> $a, $b { }; True }) // False;
    equal($lived, @l.elems %% 2) };
law 'an optional second parameter is undefined on the odd item', @lists, -> @l {
    my @seen;
    for @l -> $a, $b? { @seen.push: $b.defined ?? 2 !! 1 }
    ('blocks' => equal(+@seen, (@l.elems + 1) div 2), 'items' => equal(@seen.sum, @l.elems)) };
law 'for with three parameters takes the items three at a time', @lists.grep({ .elems %% 3 }).list, -> @l {
    my @seen;
    for @l -> $a, $b, $c { @seen.push: "$a,$b,$c" }
    alike(@seen, [@l.rotor(3).map(*.join(','))]) };
law 'for with <-> changes the array in place', @lists, -> @l {
    my @a = @l;
    for @a <-> $x { $x = $x * 2 }
    alike(@a, [@l.map(* * 2)]) };
law '$_ in for is the element itself, not a copy', @lists, -> @l {
    my @a = @l;
    for @a { $_ += 1 }
    alike(@a, [@l.map(* + 1)]) };
law 'a parameter marked is copy leaves the array alone', @lists, -> @l {
    my @a = @l;
    my @seen;
    for @a -> $x is copy { $x += 1; @seen.push: $x }
    ('array' => alike(@a, [@l]), 'seen' => alike(@seen, [@l.map(* + 1)])) };
law 'a plain pointy parameter is read-only', @lists.grep(*.elems).list, -> @l {
    my @a = @l;
    my $lived = (try { for @a -> $x { $x = 0 }; True }) // False;
    !$lived && alike(@a, [@l]) };
law 'for over .kv gives each index with its item', @lists, -> @l {
    my @is;
    my $ok = True;
    for @l.kv -> $i, $v { @is.push: $i; $ok = False unless $v === @l[$i] }
    $ok && alike(@is, [^@l.elems]) };
law 'for over .pairs gives each index with its item', @lists, -> @l {
    my @seen;
    for @l.pairs -> $p { @seen.push: $p.key * 1000 + $p.value }
    alike(@seen, [(^@l.elems).map({ $_ * 1000 + @l[$_] })]) };
law 'for over a zip visits as many pairs as the shorter list has', @two, -> @a, @b {
    my @seen;
    for @a Z @b -> ($x, $y) { @seen.push: $x * 100 + $y }
    my $n = min(@a.elems, @b.elems);
    alike(@seen, [(^$n).map({ @a[$_] * 100 + @b[$_] })]) };
law 'nested for loops visit the cross product, outer first', @two, -> @a, @b {
    my @seen;
    for @a -> $x { for @b -> $y { @seen.push: $x * 100 + $y } }
    alike(@seen, [(@a X @b).map({ .[0] * 100 + .[1] })]) };
law 'for over .sort, .reverse, .map and .grep visits what the method returns', @lists, -> @l {
    my (@s, @r, @m, @g);
    for @l.sort           { @s.push: $_ }
    for @l.reverse        { @r.push: $_ }
    for @l.map(* + 1)     { @m.push: $_ }
    for @l.grep(* > 0)    { @g.push: $_ }
    ('sort' => alike(@s, [@l.sort]), 'reverse' => alike(@r, [@l.reverse]),
     'map' => alike(@m, [@l.map(* + 1)]), 'grep' => alike(@g, [@l.grep(* > 0)])) };
law 'for over the keys of a hash visits each key once', @lists, -> @l {
    my %h = @l.map({ "k$_" => $_ });
    my %seen;
    for %h.keys { %seen{$_}++ }
    my $sum = 0;
    for %h.kv -> $k, $v { $sum += $v }
    ('keys' => alike(%seen.keys.sort.List, %h.keys.sort.List), 'once' => ?(%seen.values.all == 1),
     'values' => equal($sum, %h.values.sum)) };
law 'the value of a for loop is the list of the values of its body', @lists, -> @l {
    my @a = do for @l { $_ * 2 };
    my @b = (for @l { $_ * 2 });
    my @c = do for @l -> $x { $x * 2 };
    my @model = @l.map(* * 2);
    ('do for' => alike(@a, @model), '(for)' => alike(@b, @model), 'pointy' => alike(@c, @model)) };
law 'each iteration has its own parameter for a closure to keep', @lists, -> @l {
    my @subs;
    for @l -> $x { @subs.push: { $x } }
    alike([@subs.map({ $_() })], [@l]) };
law 'a variable declared in the body is new in every iteration', @lists, -> @l {
    my @seen;
    for @l { my $v; $v += $_; @seen.push: $v }
    alike(@seen, [@l]) };
law 'for leaves the outer $_ as it was', @lists, -> @l {
    my $after;
    given 42 { for @l { }; $after = $_ }
    equal($after, 42) };
law 'for over an infinite range runs until last', @counts, -> $n {
    my @seen;
    for 1 .. * { last if $_ > $n; @seen.push: $_ }
    alike(@seen, [1 .. $n]) };

# ---- one item ----

law 'for over an array in a scalar runs once; over its contents, once an item', @lists, -> @l {
    my $item = [@l];
    my ($once, $each, $list) = 0, 0, 0;
    for $item      { $once++ }
    for @$item     { $each++ }
    for $item.list { $list++ }
    ('item' => equal($once, 1), '@$item' => equal($each, @l.elems), '.list' => equal($list, @l.elems)) };
law 'for over one value runs once with that value', small-ints, -> $x {
    my (@a, @b);
    for $x    { @a.push: $_ }
    for ($x,) { @b.push: $_ }
    alike(@a, [$x]) && alike(@b, [$x]) };

# ---- while, until, loop, repeat ----

law 'while with a counter runs n times', @counts, -> $n {
    my @seen;
    my $i = 0;
    while $i < $n { @seen.push: $i; $i++ }
    ('items' => alike(@seen, [^$n]), 'counter' => equal($i, $n)) };
law 'until is while with the condition negated', @counts, -> $n {
    my @seen;
    my $i = 0;
    until $i >= $n { @seen.push: $i; $i++ }
    ('items' => alike(@seen, [^$n]), 'counter' => equal($i, $n)) };
law 'loop with three parts runs n times', @counts, -> $n {
    my @seen;
    loop (my $i = 0; $i < $n; $i++) { @seen.push: $i }
    ('items' => alike(@seen, [^$n]), 'counter' => equal($i, $n)) };
law 'loop with two variables meets in the middle', @counts, -> $n {
    my $steps = 0;
    loop (my ($i, $j) = (0, $n); $i < $j; $i++, $j--) { $steps++ }
    equal($steps, ($n + 1) div 2) };
law 'loop without parts runs until last', @counts, -> $n {
    my $i = 0;
    loop { last if $i >= $n; $i++ }
    equal($i, $n) };
law 'loop with an empty condition runs until last', @counts, -> $n {
    my @seen;
    loop (my $i = 0; ; $i++) { last if $i >= $n; @seen.push: $i }
    alike(@seen, [^$n]) };
law 'repeat runs its body once before it tests: max(n, 1) times', @counts, -> $n {
    my ($a, $b, $c, $d) = 0, 0, 0, 0;
    my $i = 0; repeat { $a++; $i++ } while $i < $n;
    $i = 0;    repeat { $b++; $i++ } until $i >= $n;
    $i = 0;    repeat while $i < $n { $c++; $i++ }
    $i = 0;    repeat until $i >= $n { $d++; $i++ }
    my $want = max($n, 1);
    ('repeat {} while' => equal($a, $want), 'repeat {} until' => equal($b, $want),
     'repeat while {}' => equal($c, $want), 'repeat until {}' => equal($d, $want)) };
law 'while tests its condition one time more than it runs its body', @counts, -> $n {
    my ($tests, $runs, $i) = 0, 0, 0;
    my &tested = -> $c { $tests++; $c };
    while tested($i < $n) { $runs++; $i++ }
    ('tests' => equal($tests, $n + 1), 'runs' => equal($runs, $n)) };
law 'while with a pointy block gets the value of the condition', @counts, -> $n {
    my @seen;
    my $i = $n;
    while $i-- -> $v { @seen.push: $v }
    alike(@seen, [reverse 1 .. $n]) };
law 'the value of a while or loop is the list of the values of its body', @counts, -> $n {
    my $i = 0;
    my @w = do while $i < $n { $i++ };
    my @l = do loop (my $j = 0; $j < $n; $j++) { $j * 2 };
    ('while' => alike(@w, [^$n]), 'loop' => alike(@l, [(^$n).map(* * 2)])) };
law 'all the loop forms count the same', @counts, -> $n {
    my ($f, $w, $u, $l) = 0, 0, 0, 0;
    for ^$n { $f++ }
    my $i = 0; while $i < $n { $w++; $i++ }
    $i = 0;    until $i == $n { $u++; $i++ }
    loop (my $k = 0; $k < $n; $k++) { $l++ }
    ('for' => equal($f, $n), 'while' => equal($w, $n), 'until' => equal($u, $n), 'loop' => equal($l, $n)) };

# ---- lazy and eager ----

law 'lazy for and eager for hold the same values as for', @lists, -> @l {
    my @model = @l.map(* + 1);
    my @lazy  = (lazy for @l { $_ + 1 }).eager;
    my @eager = (eager for @l { $_ + 1 });
    ('lazy' => alike(@lazy, @model), 'eager' => alike(@eager, @model)) };
law 'lazy for runs no body until a value is asked for', @lists.grep(*.elems).list, -> @l {
    my $ran = 0;
    my $s = lazy for @l { $ran++; $_ };
    my $before = $ran;
    my $lazy = ?$s.is-lazy;
    my @all = $s.eager;
    ('is-lazy' => $lazy, 'before' => equal($before, 0), 'after' => equal($ran, @l.elems)) };

done-laws;
