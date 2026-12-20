# Laws behind roast/S32-list/seq.t and iterator.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(150));
my @ln    = pairs-of(@lists, (0 .. 9).list);

# Whether the code dies with an exception of the type.
sub dies-with(&code, $type) { my $r = try code(); my $e = $! // ($r ~~ Failure ?? $r.exception !! Nil); $e ~~ $type }
# A Seq that has not been read, made anew each time.
sub fresh(@a) { @a.map({ $_ }) }

# ---- Seq ----

law 'a Seq holds what its list held',            @lists, -> @a {
    ('List' => alike(@a.Seq.List, @a.List), 'Array' => alike(@a.Seq.Array.List, @a.List), 'elems' => equal(@a.Seq.elems, @a.elems),
     'join' => same-str(@a.Seq.join(','), @a.join(',')), 'Slip' => alike((|@a.Seq,).List, @a.List), 'eager' => alike(fresh(@a).eager.List, @a.List),
     'list' => alike(fresh(@a).list.List, @a.List), 'Str' => same-str(fresh(@a).Str, @a.Str), 'gist' => same-str(fresh(@a).gist, @a.List.gist)) };
law 'two Seqs of the same elements are eqv, and a Seq is not a List', @lists, -> @a {
    alike(fresh(@a), @a.Seq) && !(fresh(@a) eqv @a.List) && fresh(@a) ~~ Seq && fresh(@a) !~~ List && fresh(@a) ~~ Iterable };
law 'a Seq can be read once',                    @lists, -> @a { my $s = fresh(@a); my @first = $s.List;
    alike(@first.List, @a.List) && dies-with({ $s.List.elems }, X::Seq::Consumed) && dies-with({ $s.iterator }, X::Seq::Consumed) };
law 'a second loop over a read Seq dies',        @lists, -> @a { my $s = fresh(@a); my $n = 0; $n++ for $s<>;
    equal($n, @a.elems) && dies-with({ for $s<> { } ; 1 }, X::Seq::Consumed) };
law 'a cached Seq can be read again and again',  @lists, -> @a { my $s = fresh(@a); $s.cache;
    ('twice' => alike($s.List, @a.List) && alike($s.List, @a.List), 'index' => (!@a || $s[0] === @a[0] && $s[@a.end] === @a[*-1]),
     'elems' => equal($s.elems, @a.elems), 'eqv' => alike($s, $s), 'join' => same-str($s.join, @a.join), 'cache' => alike($s.cache.List, @a.List)) };
law 'indexing a Seq caches it',                  @lists.grep(*.elems).list, -> @a { my $s = fresh(@a);
    $s[0] === @a[0] && $s[@a.end] === @a[*-1] && alike($s.List, @a.List) };
law 'assigning a Seq to an array reads it all',  @lists, -> @a { my @b = fresh(@a); my ($x, $y) = fresh(@a);
    alike(@b.List, @a.List) && @b ~~ Array && $x === (@a.elems > 0 ?? @a[0] !! Any) && $y === (@a.elems > 1 ?? @a[1] !! Any) };
law 'a Seq in a list stays one element',         @lists, -> @a { my @b = fresh(@a), 1; my @c = 1, fresh(@a);
    equal(@b.elems, 2) && @b[0] ~~ Seq && alike(@b[0].List, @a.List) && equal(@c.elems, 2) && @c[1] ~~ Seq };
law 'the lazy methods of a list give Seqs, the reifying ones do not', @lists, -> @a {
    ('Seqs' => so (@a.map(* + 1), @a.grep(* > 0), @a.reverse, @a.sort, @a.unique, @a.head(2), @a.skip(1), @a.kv, @a.keys, @a.values, @a.pairs, @a.flat, @a.rotor(2)).map(* ~~ Seq).all,
     'not Seqs' => !(@a.List ~~ Seq) && !(@a.Array ~~ Seq) && !(@a.eager ~~ Seq) && !(@a.cache ~~ Seq)) };
law 'a Seq of a Seq is the same Seq',            @lists, -> @a { my $s = fresh(@a); $s.Seq === $s };
law 'a Seq that ends is not lazy, one that does not is', @ln, -> @a, $n {
    !fresh(@a).is-lazy && (1 .. *).map(* + $n).is-lazy && (1, 2 ... *).is-lazy && !(1 .. $n).map(* + 1).is-lazy && @a.Seq.lazy.is-lazy };
law 'elems of a lazy Seq fails, head of it does not', @ln, -> @a, $n {
    dies-with({ (1 .. *).map(* + 1).elems }, Exception) && alike((1 .. *).map(* + 1).head($n).List, (2 .. $n + 1).List) };
law 'a Seq is read only as far as asked',        @ln, -> @a, $n { my $seen = 0; my @h = (1 .. 20).map({ $seen++; $_ }).head($n);
    alike(@h.List, (1 .. $n).List) && equal($seen, $n) };
law 'a lazy loop runs only when read',           (0 .. 8).list, -> $n { my $ran = 0; my $s = lazy for ^$n { $ran++; $_ * 2 };
    my $before = $ran; my @got = $s.eager; equal($before, 0) && alike(@got.List, (^$n).map(* * 2).List) && equal($ran, $n) };
law 'a loop in parentheses runs at once and gives a List', (0 .. 8).list, -> $n { my $ran = 0; my $l = (for ^$n { $ran++; $_ * 2 });
    equal($ran, $n) && $l ~~ List && alike($l.List, (^$n).map(* * 2).List) };
law 'raku of a Seq evaluates to an equal Seq',   @lists, -> @a { use MONKEY-SEE-NO-EVAL;
    my $back = EVAL fresh(@a).raku; $back ~~ Seq && alike($back.List, @a.List) };
law 'Seq.from-loop gives the values of the body while the condition holds', (0 .. 10).list, -> $n {
    my $i = 0; my $s = Seq.from-loop({ ++$i }, { $i < $n }); my $j = 0; my $after = 0; my $t = Seq.from-loop({ $j }, { $j < $n }, { $j++; $after++ });
    $s ~~ Seq && alike($s.List, (1 .. $n).List) && alike($t.List, (^$n).List) && equal($after, $n) };
law 'a Seq as a Capture is its list as a Capture', @lists, -> @a { alike(fresh(@a).Capture, @a.List.Capture) };
law 'a Seq spreads over parameters as a list does', @lists.grep(*.elems == 2).list, -> @a {
    (-> ($k, $v) { $k === @a[0] && $v === @a[1] })(fresh(@a)) };
law 'sink reads an unread Seq and leaves a cached one', @lists, -> @a {
    my $pulled = 0; my $s = @a.map({ $pulled++; $_ }); $s.sink; my $again = 0; my $c = @a.map({ $again++; $_ }); $c.cache; my $mid = $again; $c.sink;
    equal($pulled, @a.elems) && equal($again, $mid) };
law 'skip with a whatever on a Seq keeps the last n', @ln, -> @a, $n { alike(fresh(@a).skip(*-$n).List, @a.tail($n).List) };

# ---- iterators ----

law 'pull-one gives each element and then IterationEnd', @lists, -> @a { my $it = @a.iterator; my @got;
    until (my \v = $it.pull-one) =:= IterationEnd { @got.push: v }
    alike(@got.List, @a.List) && $it.pull-one =:= IterationEnd };
law 'push-all gives what is left',               @ln, -> @a, $n { my $it = @a.iterator; my $k = $n min @a.elems; $it.pull-one for ^$k;
    my @rest; my \end = $it.push-all(@rest); alike(@rest.List, @a.skip($k).List) && end =:= IterationEnd };
law 'push-exactly gives n, or says the iterator has ended', @ln, -> @a, $n { my $it = @a.iterator; my @got; my \r = $it.push-exactly(@got, $n + 1);
    alike(@got.List, @a.head($n + 1).List) && (@a.elems < $n + 1 ?? r =:= IterationEnd !! r !=:= IterationEnd) };
law 'skip-one and skip-at-least step over elements', @ln, -> @a, $n { my $it = @a.iterator; my $ok = $it.skip-at-least($n); my $more = $it.skip-one;
    my @rest; $it.push-all(@rest);
    equal(?$ok, @a.elems >= $n) && equal(?$more, @a.elems > $n) && alike(@rest.List, @a.skip($n + 1).List) };
law 'sink-all reads to the end',                 @lists, -> @a { my $seen = 0; my $it = @a.map({ $seen++; $_ }).iterator;
    $it.sink-all =:= IterationEnd && equal($seen, @a.elems) };
law 'a Seq made from an iterator gives its elements', @lists, -> @a { alike(Seq.new(@a.iterator).List, @a.List) && Seq.new(@a.iterator) ~~ Seq };
law 'a class that does Iterator needs only pull-one', (0 .. 10).list, -> $n {
    my class Countdown does Iterator { has $.n; method pull-one { $!n > 0 ?? $!n-- !! IterationEnd } }
    ('Seq' => alike(Seq.new(Countdown.new(:$n)).List, ($n ... 1).grep({ $n > 0 }).List), 'push-all' => do { my @all; Countdown.new(:$n).push-all(@all); +@all == $n },
     'head' => alike(Seq.new(Countdown.new(:$n)).head(3).List, ($n, $n - 1, $n - 2).grep(* > 0).List),
     'map' => alike(Seq.new(Countdown.new(:$n)).map(* * 2).List, (1 .. $n).reverse.map(* * 2).List)) };
law 'an iterator may give type objects and Mu',  [1], -> $ { my $it = (Mu, Int, Any).iterator;
    $it.pull-one =:= Mu && $it.pull-one =:= Int && $it.pull-one =:= Any && $it.pull-one =:= IterationEnd };
law 'the iterators of ranges, Seqs and hashes give the same elements', @ln, -> @a, $n {
    ('range' => alike(Seq.new((1 .. $n).iterator).List, (1 .. $n).List), 'seq' => alike(Seq.new(fresh(@a).iterator).List, @a.List),
     'one value' => alike(Seq.new($n.iterator).List, ($n,)), 'count' => equal(Seq.new(@a.pairs.iterator).elems, @a.elems)) };

# ---- a Seq assigned to a slice ----

# The values by place: an index without a value gets Any, the rest of the array stays.
sub filled(@n, @at, @v) { my @w = @n; for ^@at -> $i { @w[@at[$i]] = $i < @v ?? @v[$i] !! Any }; @w }
my @slots = (^150).map({ my @n = ^rnd(6); my @at = (^7).sort({ rnd(1000) }).head(rnd(6)); (@n.List, @at.List, <a b c d e f>.head(rnd(7)).List) }).List;
law 'a Seq assigned to a slice fills its indices in turn, gives Any to those left over, and is read at once', @slots, -> (@n, @at, @v) { my @want = filled(@n, @at, @v); my $read = 0; my @a = @n; @a[@at] = @v.map({ $read++; $_ }); my @b = @n; @b[@at.map(*.self)] = @v.map(*.self); my @c = @n; @c[|@at, ] = @v.map(*.self);
    ('list' => alike(@a, @want), 'indices in a Seq' => alike(@b, @want), 'a list of indices' => !@at || alike(@c, @want), 'read' => $read == (@v min @at.elems) || $read == +@v) };
law 'a Seq assigned to * or counted from the end', pairs-of((^6).list, (0 .. 6).list), -> $n, $k { my @v = <a b c d e f>.head($k); my @a = ^$n; @a[*] = @v.map(*.self); my @w = @v.head($n); @w.push(Any) while @w < $n; my @b = ^($n + 2); @b[*-1, *-2] = @v.map(*.self); my @x = |(^$n), @v[1] // Any, @v[0] // Any;
    ('*' => alike(@a, @w), '*-1, *-2' => alike(@b, @x)) };
law 'indices and values that come from the array itself are read before it is changed', ((0,), |(^59).map({ ((^(2 + rnd(4))).sort({ rnd(1000) })).eager.List }).eager).List, -> @p { my @v = <a b c d e f>.head(+@p); my @want; @want[@p[$_]] = @v[$_] for ^@p; my @twice = @p.map({ "{$_}x" });
    my @a = @p; @a[@a.map(* + 0)] = @v.map(*.self); my @b = @p; @b[^@b] = @b.map({ "{$_}x" }); my @c = @p; @c[@c.sort] = @v.map(*.self); my @d = @p; my @m = @p; @m[^@m] = @d[^@d] = @v.map(*.self);
    ('indices' => alike(@a, @want), 'values' => alike(@b, @twice), 'sorted' => alike(@c, @v), 'a chain' => alike(@d, @v) && alike(@m, @v)) };
law 'a Seq assigned to one index is one element; to a slice of one index it gives its first', pairs-of(@lists.grep(*.elems).List, (0 .. 3).list), -> @v, $i { my @a = ^4; @a[$i] = @v.map(*.self); my @b = ^4; @b[$i,] = @v.map(*.self); my @w = ^4; @w[$i] = @v[0]; my @x = ^4; @x[$i] = @v;
    ('one index' => @a.elems == 4 && alike(@a[$i].List, @v.List) && @a[$i] ~~ Seq, 'a slice' => alike(@b, @w)) };
law 'Seq.from-loop with a body only never ends and is lazy', (0 .. 9).List, -> $n { my $i = 0; my $s = Seq.from-loop({ $i++ * 3 }); ('lazy Seq' => $s.WHAT === Seq && $s.is-lazy, 'not begun' => $i == 0, 'values' => alike($s.head($n).List, (^$n).map(* * 3).List)) };
law 'is-lazy of a used up lazy Seq dies, sinking one again does not, and elems keeps it', (0 .. 8).List, -> $n { my $l = lazy gather { .take for ^$n }; $l.sink; my $s = (^$n).map(*.self); $s.sink; my $e = Seq.new((^$n).iterator); my $k = $e.elems;
    ('is-lazy' => throws-a({ $l.is-lazy }, X::Seq::Consumed), 'sink' => !exception-of({ $s.sink; $s.sink }).defined, 'elems' => equal($k, $n), 'and again' => alike(@$e.List, (^$n).List) && alike($e[^$n].List, (^$n).List) && $e.elems == $n && [+](@$e) == [+](^$n)) };

# ---- every way to read an iterator, on every kind of list ----

my @made = 'list' => { .List }, 'lazy list' => { (.[0] .. .[*-1]).List }, 'sequence' => { (.[0] ... .[*-1]).List }, 'array' => { (my @ = .List) }, 'shaped array' => { my @a[.elems] = .List; @a }, 'Str array' => { (my Str @ = .List) }, 'shaped Str array' => { my Str @a[.elems] = .List; @a },
    'str array' => { (my str @ = .List) }, 'shaped str array' => { my str @a[.elems] = .List; @a }, 'Seq' => { .map(*.self) }, 'a reversed list' => { .reverse.List.reverse.List }, 'a range' => { .[0] .. .[*-1] };
my @asked = 'self' => (*.self, -> $i, \v { v }), 'kv' => (*.kv, -> $i, \v { |($i, v) }), 'keys' => (*.keys, -> $i, \v { $i }), 'values' => (*.values, -> $i, \v { v }), 'pairs' => (*.pairs, -> $i, \v { $i => v }), 'antipairs' => (*.antipairs, -> $i, \v { (v) => $i });
sub all-ways(&it, @e, $k) { my sub until-end(&step) { my @g; my $n = 0; Nil until step(@g) =:= IterationEnd || $n++ > 99; @g.List }; my $n = +@e;
    my @one; { my $i = it(); my \none = IterationEnd; loop { my \v = $i.pull-one; last if v =:= IterationEnd; @one.push(v) } };
    my %r = 'pull-one' => @one.List, 'push-exactly' => { my $i = it(); until-end(-> @g { $i.push-exactly(@g, $k) }) }(), 'push-at-least' => { my $i = it(); until-end(-> @g { $i.push-at-least(@g, $k) }) }(), 'push-all' => { my $i = it(); my @g; die 'no end' unless $i.push-all(@g) =:= IterationEnd; @g.List }(),
        'push-until-lazy' => { my $i = it(); my @g; $i.push-until-lazy(@g); $i.push-all(@g); @g.List }();
    my @bad = %r.grep({ !(.value eqv @e.List) }).map({ .key => .value }); my $i = it(); my $seen = 0; $seen++ while $i.skip-one && $seen < 99; @bad.push('skip-one' => $seen) if $seen != $n;
    $i = it(); @bad.push('sink-all') unless $i.sink-all =:= IterationEnd; my $j = it(); my $to = $k min $n - 1; @bad.push('skip-at-least') unless so $j.skip-at-least($to) and $j.pull-one eqv @e[$to]; my $h = it(); @bad.push('skip-at-least-pull-one') unless $h.skip-at-least-pull-one($n - 1) eqv @e[$n - 1] && $h.pull-one =:= IterationEnd;
    my $c = it(); if $c.can('count-only') { @bad.push('count-only' => $c.count-only) if $c.count-only != $n }; if $c.can('bool-only') { @bad.push('bool-only') unless $c.bool-only }; my @after; $c.push-all(@after); @bad.push('after counting') unless @after.List eqv @e.List; @bad }
my @runs = ('a' .. 'h', 'c' .. 'c', 'm' .. 'n', 'a' .. 'z', 'p' .. 't').map(*.List).List;
law 'every way to read it to the end gives what the list, array, range or Seq holds, and keys, values, kv, pairs and antipairs too', (@made X @asked X (^2)).map({ (.[0], .[1], one-of(@runs), one-of((1, 2, 3, 5, 30).List)) }).List, -> $x { my $kind = $x[0]; my $of = $x[1]; my @v := $x[2]; my $k = $x[3]; my &make = $kind.value; my &ask = $of.value[0]; my &shape = $of.value[1];
    my @e = (^@v).map(-> $i { shape($i, @v[$i]) }); my @bad = all-ways({ ask(make(@v)).iterator }, @e, $k); !@bad || Mismatch.new(got => ("{$kind.key}.{$of.key}", |@bad.head(2)).List, want => @e.List) };
law 'an iterator read in two ways goes on where it was', (@made X @asked).map({ (.[0], .[1], one-of(@runs), one-of((1, 2, 3, 5, 30).List)) }).List, -> $x { my $kind = $x[0]; my $of = $x[1]; my @v := $x[2]; my $k = $x[3]; my &make = $kind.value; my &ask = $of.value[0]; my &shape = $of.value[1]; my @e = (^@v).map(-> $i { shape($i, @v[$i]) });
    my &it = { ask(make(@v)).iterator }; my $p = it(); my @two; $p.push-all(@two) unless $p.push-exactly(@two, $k) =:= IterationEnd; my $i = it(); my @one; @one.push($i.pull-one); $i.push-all(@one); my $s = it(); my @past; $s.skip-one; $s.push-all(@past); ('some, then the rest' => alike(@two, @e), 'one, then the rest' => alike(@one, @e), 'past one' => alike(@past.List, @e.skip.List)) };
my class Own { has $.v }
law 'the iterator of one value gives it, a type object too, and ends', (Mu, Any, Int, Own, 0, '', 42, 2.5, Own.new(:1v), Mu.new, Own.new(:2v)).map({ [$_] }).List, -> $box { my Mu $v := $box.AT-POS(0)<>; my $i := $v.iterator; my Mu $first := $i.pull-one; my $end = $i.pull-one =:= IterationEnd; my $still = $i.pull-one =:= IterationEnd;
    ('an Iterator' => $i ~~ Iterator, 'the value' => $first =:= $v || $first === $v, 'then the end' => $end) };

done-laws;
