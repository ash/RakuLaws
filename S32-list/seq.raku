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
    ('Seq' => alike(Seq.new(Countdown.new(:$n)).List, ($n ... 1).grep({ $n > 0 }).List), 'push-all' => (my @all; Countdown.new(:$n).push-all(@all); +@all == $n),
     'head' => alike(Seq.new(Countdown.new(:$n)).head(3).List, ($n, $n - 1, $n - 2).grep(* > 0).List),
     'map' => alike(Seq.new(Countdown.new(:$n)).map(* * 2).List, (1 .. $n).reverse.map(* * 2).List)) };
law 'an iterator may give type objects and Mu',  [1], -> $ { my $it = (Mu, Int, Any).iterator;
    $it.pull-one =:= Mu && $it.pull-one =:= Int && $it.pull-one =:= Any && $it.pull-one =:= IterationEnd };
law 'the iterators of ranges, Seqs and hashes give the same elements', @ln, -> @a, $n {
    ('range' => alike(Seq.new((1 .. $n).iterator).List, (1 .. $n).List), 'seq' => alike(Seq.new(fresh(@a).iterator).List, @a.List),
     'one value' => alike(Seq.new($n.iterator).List, ($n,)), 'count' => equal(Seq.new(@a.pairs.iterator).elems, @a.elems)) };

done-laws;
