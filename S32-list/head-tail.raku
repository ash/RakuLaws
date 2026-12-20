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

# ---- the sub forms, where an itemized list is one element, and other kinds of source ----

# Each source with its elements written out; an endless one with its first 20.
my @sources = (<a b b c d e b b e b b f b>, <a b b c d e b b e b b f b>), (<a b c>, <a b c>), ((), ()), ([], ()), ([1, [2, 3], Int], (1, [2, 3], Int)), (^10, (0, 1, 2, 3, 4, 5, 6, 7, 8, 9)),
    (^3, (0, 1, 2)), (^0, ()), (5 .. 2, ()), ('b' .. 'e', <b c d e>), (42, (42,)), ('', ('',)), (2.5, (2.5,)), (0, (0,)), (Int, (Int,));
my @endless = (^Inf, (0 .. 19).List), (5 .. *, (5 .. 24).List);
my @counts  = (-2, -1, 0, 1, 2, 3, 5, 12, 13, 14);
sub first-of(@e, $n) { my @l; for ^@e { @l.push(@e[$_]) if $_ < $n }; @l.List }
sub after(@e, $n)    { my @l; for ^@e { @l.push(@e[$_]) if $_ >= $n }; @l.List }
law 'head, tail and skip as subs: an itemized list counts as one element, a list with its container off as its elements', pairs-of((|@sources, |@endless), @counts), -> $x, $n { my $item = $x[0]; my @e := $x[1]; my $endless = $item ~~ Range && $item.max === Inf;
    my @one := $n > 0 ?? ($item,) !! (); my @none := $n > 0 ?? () !! ($item,); my $k = 0 max $n;
    ('head, item' => alike(head($n, $item).List, @one), 'skip, item' => alike(skip($n, $item).List, @none), |('tail, item' => alike(tail($n, $item).List, @one) if !$endless || $n > 0),
     'head' => alike(head($n, $item<>).List, first-of(@e, $k)), 'head method' => alike($item.head($n).List, first-of(@e, $k)),
     'skip' => alike(skip($n, $item<>).head(5).List, first-of(after(@e, $k), 5)), 'skip method' => alike($item.skip($n).head(5).List, first-of(after(@e, $k), 5)),
     |('tail' => alike(tail($n, $item<>).List, after(@e, @e - $k)) unless $endless), |('tail method' => alike($item.tail($n).List, after(@e, @e - $k)) unless $endless)) };
law 'head, tail and skip of any source with no argument', (|@sources, |@endless).List, -> $x { my $item = $x[0]; my @e := $x[1]; my $endless = $item ~~ Range && $item.max === Inf;
    ('head' => alike($item.head, @e ?? @e[0] !! Nil), 'skip' => alike($item.skip.head(5).List, first-of(after(@e, 1), 5)), |('tail' => alike($item.tail, @e ?? @e[@e - 1] !! Nil) unless $endless)) };
law 'tail of a list without an end is refused, with a count or not', pairs-of((-> { ^Inf }, -> { 3 .. * }, -> { 1, 2, 4 ... * }, -> { 1 xx * }, -> { (1 .. Inf).map(* + 1) }), (Nil, 1, 5, 100).List), -> &src, $n {
    throws-a({ $n.defined ?? src().tail($n) !! src().tail }, X::Cannot::Lazy) };
law 'a count too large for a machine integer, either way', triples-of(@sources.grep({ .[0] !~~ Range }).List, (2 ** 63, 2 ** 64, 2 ** 100, 999999999999999999999999999).list, (1, -1).list), -> $x, $big, $sign { my $item = $x[0]; my @e := $x[1]; my $n = $big * $sign; my @all := $sign > 0 ?? @e !! (); my @no := $sign > 0 ?? () !! @e;
    ('head' => alike($item.head($n).List, @all), 'tail' => alike($item.tail($n).List, @all), 'skip' => alike($item.skip($n).List, @no)) };
law 'a count that is not whole is cut towards zero', pairs-of(@sources, (1/2, 0.0, -1/2, 3/2, 2.99, 12.5, -7/2, '2', 2e0).list), -> $x, $q { my $item = $x[0]; my @e := $x[1]; my $k = $q == 0.5 | 0 | -0.5 | -3.5 ?? 0 !! $q == 1.5 ?? 1 !! $q == 12.5 ?? 12 !! 2;
    ('head' => alike($item.head($q).List, first-of(@e, $k)), |('tail' => alike($item.tail($q).List, after(@e, @e - $k)) if $item.WHAT === List), 'skip' => alike($item.skip($q).List, after(@e, $k))) };
law 'head, tail and skip with *-k and *+k, of any source, one value and a type object too', pairs-of((|@sources.grep({ .[0] !~~ Array }), (Any, (Any,)), (Str, (Str,))), (0, 1, 2, 10, 99999).list), -> $x, $k { my $item = $x[0]; my @e := $x[1];
    ('head *-k' => alike($item.head(*-$k).List, first-of(@e, @e - $k)), 'tail *-k' => alike($item.tail(*-$k).List, after(@e, $k)), 'skip *-k' => alike($item.skip(*-$k).List, after(@e, @e - $k)),
     'head *+k' => alike($item.head(*+$k).List, @e), 'tail *+k' => alike($item.tail(*+$k).List, @e), 'skip *+k' => alike($item.skip(*+$k).List, ())) };
law 'skip reads on in a Seq nobody has read, and leaves a cached one whole', (|(((1, 2, 3), Nil), ((1, 2, 3), 1), ((1, 2, 3), 2)), |pairs-of(@lists, (Nil, 0, 1, 2, 3, 9).list)).List, -> @a, $n { my &cut = -> $s { $n.defined ?? $s.skip($n) !! $s.skip }; my $k = $n // 1;
    my $new := @a.map(*.self); my $rest := cut($new); my $gone = $k == 0 || exception-of({ $new.List.elems }) ~~ X::Seq::Consumed; my $kept := @a.map(*.self); $kept.cache; my $after := cut($kept);
    ('rest' => alike($rest.List, after(@a, $k)), 'the first one is used up' => $gone, 'cached' => alike($kept.List, @a.List), 'rest of the cached one' => alike($after.List, after(@a, $k))) };

# An iterator that counts how it is read, over 1 .. $max, with the first $i gone already.
my class Counted does PredictiveIterator { has $.i is rw = 0; has $.max = 10; has $.pulled is rw = 0; has $.ended is rw = 0;
    method pull-one { $!pulled++; $!i >= $!max ?? do { $!ended++; IterationEnd } !! ++$!i }
    method skip-one { $!i >= $!max ?? False !! ?(++$!i) }
    method count-only { 0 max $!max - $!i } }
my class Plain does Iterator { has $.i is rw = 0; has $.max = 10; has $.ended is rw = 0;
    method pull-one { die 'read past the end' if $!ended; $!i >= $!max ?? do { $!ended = 1; IterationEnd } !! ++$!i } }
law 'the tail of a Seq that knows its count pulls that one element only', pairs-of((0 .. 12).list, (0 .. 12).list), -> $max, $i { my $it = Counted.new(:$max, :i($i min $max)); my $left = $max - ($i min $max); my $got := Seq.new($it).tail;
    ('value' => alike($got, $left ?? $max !! Nil), 'pulls' => ($left ?? $it.pulled == 1 !! $it.pulled <= 1)) };
law 'head, tail and skip never ask an iterator for more after its end', pairs-of((0 .. 6).list, (0, 1, 2, 5, 6, 7, 20).list), -> $max, $n { my @e = 1 .. $max; my &s = { Seq.new(Plain.new(:$max)) };
    ('tail' => alike(s().tail($n).List, after(@e, @e - $n)), 'tail *-n' => alike(s().tail(*-$n).List, after(@e, $n)), 'tail *+n' => alike(s().tail(*+$n).List, @e.List), 'tail of one' => alike(s().tail, $max ?? $max !! Nil),
     'head' => alike(s().head($n).List, first-of(@e, $n)), 'head *-n' => alike(s().head(*-$n).List, first-of(@e, @e - $n)), 'skip' => alike(s().skip($n).List, after(@e, $n)), 'skip *-n' => alike(s().skip(*-$n).List, after(@e, @e - $n))) };
law 'a skip over a map that gives slips sees every value, sunk or kept', pairs-of(lists-of((<a b>, <c d e>, ('f',)).list, :n(40), :max(6)), (Nil, 1, 2, 4).list), -> @a, $n { my $k = $n // 1; my @all; for @a { @all.push($_) for .list };
    my %by = 'one' => { |$_ }, 'one, phaser' => { NEXT { ; }; |$_ }, 'two' => -> $a, $b? { |(|$a, |($b // ())) }, 'two, phaser' => -> $a, $b? { NEXT { ; }; |(|$a, |($b // ())) };
    my @bad; for %by.sort(*.key) -> (:key($what), :value(&block)) { my $seen = 0; my $src := @a.map({ $seen++; $_ }); my $s := $src.map(&block); $n.defined ?? $s.skip($n).sink !! $s.skip.sink; my $sunk = $seen;
        my $t := @a.map(&block); my $kept := $n.defined ?? $t.skip($n) !! $t.skip; $kept.elems; @bad.push($what => ($sunk, $kept.join)) unless $sunk == @a && $kept.join eq after(@all, $k).join }
    !@bad || Mismatch.new(got => @bad.List, want => (+@a, after(@all, $k).join)) };

law 'chained toggles: each works on what the one before lets through', triples-of((0 .. 12).list, (-1 .. 13).list, (-1 .. 13).list), -> $n, $a, $b { my @e = ^$n; my @left = @e.grep(* < $a); my @both = @left.grep(* > $b);
    ('on, off' => alike((^$n).toggle(* < $a).toggle(:off, * > $b).List, @both.List), 'with a skip and a grep' => alike((^$n).skip(3).toggle(* < $a).grep(* %% 2).toggle(:off, * > $b).List, @both.grep({ $_ >= 3 && $_ %% 2 }).List)) };
law 'a long chain of toggles stops at the smallest bound', (1, 2, 10, 50).list, -> $links { my $s := ^60; for ^$links + 10 -> \v { $s := $s.toggle(* < v) }; alike($s.List, (0, 1, 2, 3, 4, 5, 6, 7, 8, 9)) };
# The state after each test: lets through or not; on to the next test when it has changed.
sub toggled(@e, @tests, $off) { my @got; my $on = !$off; my $t = 0; for @e -> \v { if $t < @tests && (?@tests[$t](v)) != $on { $on = !$on; $t++ }; @got.push(v) if $on }; @got.List }
my @tests = (), (?*,), (!*,), (?*, !*), (!*, ?*), (* > 3, * < 7), (?*, * > 3, !*, * < 7, !*), (* < 3, * > 5, * < 8);
law 'toggle of every kind of source, empty ones and one value too, against the states written out', triples-of((^10, (0, 1, 2, 3, 4, 5, 6, 7, 8, 9), [^10], 42, 0, 5, (), [], Map.new, %(), set(), mix(), (^10).Seq.cache).list, @tests, (False, True).list), -> $src, @t, $off { my @e = $src ~~ Iterable | Associative ?? $src.list !! ($src,);
    ('toggle' => alike($src.toggle(|@t, :$off).List, toggled(@e, @t, $off)), 'a Seq' => $src.toggle(|@t, :$off) ~~ Seq) };

done-laws;
