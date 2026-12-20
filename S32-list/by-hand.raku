# Laws behind roast/S32-list: are.t, batch.t, categorize.t, categorize-list.t, classify.t, classify-list.t, combinations.t, cross.t, deepmap.t, duckmap.t, end.t,
# first*.t, flat.t, grep*.t, head.t, skip.t, tail.t, toggle.t, join.t, map.t. The lists of those tests are in the domains; what must come out is worked out
# by plain loops, not with the routine that is asked.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @short = int-lists(:n(60));

# ---- what a list is made of ----

my Mu @chain = Int, Rat, Num, Str, List, Date, Real, Cool, Any;
sub narrowest(@l) { return Nil unless @l; for @chain -> Mu \t { my $all = True; for @l -> Mu \v { $all = False unless v ~~ t }; return t if $all }; Mu }
my @made-of = (|(^40).map({ (1, |(^rnd(4)).map({ one-of((2, 3.5, 3e0, "foo", <42>, (1, 2))) })).eager.List }), (), (1, 2, 3), (1,), (1, 2, 3.5), (1, 2, 3e0), (1, 2, 3, "foo"), (1, 2, 3, <42>), (1, 2, 3, <42.0>), (1, 2, 3, <42e0>), <a b c 42>, (1, 2, 3, Date.today), (1, 2, 3, (1, 2, 3)), (Int, Cool, Rat, Num), (2.5, 1.5), ("a", "b")).List;
law 'are gives the narrowest type that takes every value, Nil where there is none', @made-of, -> @l { my Mu \got = @l.are; my Mu \want = narrowest(@l); got.WHAT =:= want.WHAT && !got.defined };
law 'among things of which one is only Mu the type is Mu', ((1, 2, 3), (), <a b>), -> @l { my Mu \got = (|@l, Mu.new).are; got.WHAT =:= Mu && !got.defined };
my @ranged = (^10), (^10).List, [^10], (), <a b c>, (5,);
sub in-pieces(@e, $n) { my @p; for ^@e -> $i { @p.push([]) if $i %% $n; @p[@p - 1].push: @e[$i] }; @p.map(*.List).List }
law 'batch cuts into pieces of one size, the last as short as it must be', (@ranged X (1, 2, 3, 9, 10, 20)).map({ (.[0], .[1]) }).List, -> $s, $n { my @e = each-of($s); alike($s.batch($n).List, in-pieces(@e, $n)) && $s.batch($n).WHAT === Seq };
sub each-of($s) { my @e; if $s ~~ Iterable { for $s<> { @e.push: $_ } } else { @e.push: $s }; @e.List }
law 'a batch of 0 or less is out of range, and the error tells the number', (0, -1), -> $n { my $x = exception-of({ (^10).batch($n).List }); $x ~~ X::OutOfRange && alike($x.got, $n) };

# ---- classify and categorize ----

my sub tens-of($a) { $a - ($a % 10) }
my sub odd-even($a) { ($a % 2) ?? 'odd' !! 'even' }
my sub kinds-of($c) { gather { take 'perlish' if $c.lc ~~ /<[perl]>/; take 'vowel' if $c.lc eq any <a e i o u>; take ($c eq $c.uc) ?? 'uppercase' !! 'lowercase' } }
my @one-class = (&tens-of, (29, 7, 12, 9, 18, 23, 3, 7)), ({ $_ - ($_ % 10) }, (29, 7, 12, 9, 18, 23, 3, 7)), (&odd-even, (1, 2, 3, 4)), ({ ($_ % 2) ?? 'odd' !! 'even' }, (1, 2, 3, 4)), ({ $_ * 5 }, (1, 2, 3, 4)), ({ $^a == 1 ?? 'cat1' !! 'cat2' }, (1, 2, 3)), ({ "foo" }, ()), ({ "foo" }, (1, 2)), ({ $_ }, (42,)), ({ $_ }, ("A",)), |@short.head(20).map({ ({ $_ %% 3 ?? 'three' !! 'not' }, .map(*.abs).eager.List) });
my @classes = ({ $^a == 1 ?? <cat1 cat3> !! <cat2 cat4> }, (1, 2, 3)), ({ $^a == 0 ?? () !! 'cat2' }, (0, 1, 2)), ({ $^a.comb }, <A♣ 10♣ 6♥ 3♦ A♠ 3♣ K♠ J♥ 6♦ Q♠ K♥ 8♦ 5♠>), ({ my @c = ($_ % 2) ?? 'odd' !! 'even'; unless $_ % 3 { push @c, 'triple' }; @c }, (1, 2, 3, 4, 5, 6)), (&kinds-of, <P a d r e>);
# Each value under each of its categories, by hand.
sub sorted-out(&f, @v, %into, &as = { $_ }) { for @v -> $v { for f($v).list -> $c { %into{$c} = [] without %into{$c}; %into{$c}.push: as($v) } }; %into }
law 'classify and categorize give an object hash with an Array for each class: by a routine, by a hash and by a list, as method and as sub', (|@one-class, |@classes).List, -> &f, @v { my $one = !@classes.grep({ .[0] === &f }); my $want := sorted-out(&f, @v, :{ }); my %by = @v.map({ $_ => f($_).list.elems == 1 ?? f($_).list[0] !! f($_).list.List }); my @by = (^60).map({ $_ ~~ Int ?? (f($_) // 'none') !! 'none' }) if @v.all ~~ Int && &f !=== &kinds-of; my @ways = &f, |((%by,) if @v), |((@by.List,) if @by);
    my &as = { "val $_" }; my $want-as := sorted-out(&f, @v, :{ }, &as);
    ('categorize' => @ways.map({ alike(@v.categorize($_<>), $want<>) && alike(categorize($_<>, @v), $want<>) }).all.so, 'classify' => (!$one || @ways.map({ alike(@v.classify($_<>), $want<>) && alike(classify($_<>, @v), $want<>) }).all.so), ':as' => alike(@v.categorize(&f, :&as), $want-as<>), 'to a hash' => alike((my %g = @v.categorize(&f)), sorted-out(&f, @v, my %)), 'elems' => equal(@v.categorize(&f).elems, $want.elems), 'many arguments' => (@v < 2 || alike(categorize(&f, |@v), $want<>) && (!$one || alike(classify(&f, |@v), $want<>)))) };
law 'one thing is sorted into its class like a list of one', (42, "A", 2.5), -> $x { my %want := :{ }; %want{$x} = [$x]; alike($x.classify({ $_ }), %want) && alike($x.categorize({ $_ }), %want) };
my @before = (), (a => 42,);
law 'classify-list and categorize-list add to what a hash or a BagHash holds, by a routine, a hash and a list, the values in one array or one by one', (((|@one-class[^6], |@classes[^2]).List) X @before).map({ (|.[0], .[1]) }).List, -> &f, @v, @b { my $one = !@classes.grep({ .[0] === &f }); my &as = { "val $_" }; my %want = sorted-out(&f, @v, %(@b)); my %want-as = sorted-out(&f, @v, %(@b), &as); my %by = @v.map({ $_ => f($_).list.elems == 1 ?? f($_).list[0] !! f($_).list.List }); my @by = (^30).map({ f($_) // 'none' }); my @ways = &f, %by, @by.List; my $bag = BagHash.new(|@b.map(*.key)); for @v -> $v { $bag{$_}++ for f($v).list };
    ('categorize-list' => @ways.map({ alike(%(@b).categorize-list($_<>, [|@v]), %want) && alike(%(@b).categorize-list($_<>, |@v), %want) }).all.so, ':as' => @ways.map({ alike(%(@b).categorize-list(:&as, $_<>, [|@v]), %want-as) }).all.so, 'classify-list' => (!$one || @ways.map({ alike(%(@b).classify-list($_<>, [|@v]), %want) && alike(%(@b).classify-list($_<>, |@v), %want) }).all.so), 'a Range' => (@v.List !eqv (0, 1, 2) || alike(%(@b).categorize-list(&f, ^3), %want)),
     'BagHash' => @ways.map({ alike(BagHash.new(|@b.map(*.key)).categorize-list($_<>, [|@v]), $bag) && (!$one || alike(BagHash.new(|@b.map(*.key)).classify-list($_<>, [|@v]), $bag) && alike(BagHash.new(|@b.map(*.key)).classify-list($_<>, |@v), $bag)) }).all.so) };
law 'a list for a class is a path through hashes in hashes', (|(^15).map({ (^(1 + rnd(12))).map({ 100 + rnd(300) }).eager.List }), (|(100 .. 119), 104, 119)).List, -> @n { my $want = :{ }; for @n { my ($x, $y, $z) = .comb; $want{$x} = :{ } without $want{$x}; $want{$x}{$y} = :{ } without $want{$x}{$y}; $want{$x}{$y}{$z} = [] without $want{$x}{$y}{$z}; $want{$x}{$y}{$z}.push: $_ }; alike(classify({ .comb }, @n), $want<>) && alike(@n.classify({ .comb }), $want<>) };

# ---- combinations and cross ----

sub of-size(@l, $k) { my @all = (^2 ** @l).map(-> $bits { (^@l).grep({ $bits +& (1 +< $_) }).List }).grep(*.elems == $k).sort({ .fmt('%03d', ' ') }); @all.map({ .map({ @l[$_] }).List }).List }
my @sizes = 0, 1, 2, 3, 4, 0..0, 0..3, 1..2, 2..3, 1..1, 2..4;
law 'combinations of a size, of a range of sizes or of every size: all choices of places, in order', (((1, 2, 3), <a b c>, (), (7,), (^5).List) X @sizes).grep({ .[0].elems || .[1] eqv 0 || .[1] eqv 0..0 }).map({ (.[0], .[1]) }).List, -> @l, $k { my @n = $k ~~ Range ?? $k.list !! ($k,); my $want = @n.map({ |of-size(@l, $_) }).List; my $every = (0 .. +@l).map({ |of-size(@l, $_) }).List; my @on = (^@l).List;
    ('method' => alike(@l.combinations($k).List, $want), 'every size' => alike(@l.combinations.List, $every), 'sub of a number' => alike(combinations(+@l, $k).List, @n.map({ |of-size(@on, $_) }).List) && alike(combinations(+@l).List, (0 .. +@l).map({ |of-size(@on, $_) }).List)) };
law 'cross pairs each of the first with each of the second, or joins them by an operator', (|pairs-of(@short, @short, :n(40)), (<a b>, <1 2>), ((1, 2), (3,)), ((), (1, 2))).List, -> @x, @y { my (@p, @j); for @x -> $x { for @y -> $y { @p.push(($x, $y)); @j.push($x ~ $y) } }; alike(cross(@x, @y).List, @p.List) && alike(cross(@x, @y, with => &[~]).List, @j.List) };

# ---- deepmap and duckmap ----

my @nests = (1, 2, 3), (1, 2, (3, (4,))), (1, 2, (3, (4))), (1, 2, (), (3, ())), ("a", ("bb", "ccc"), "dddd"), (1, (2, 3), "a"), (), [1, (2, 3), [8, 9]], [1, [2, 3], 4];
sub at-leaves(\x, &f) { return f(x) unless x ~~ Iterable; my @r; @r.push(at-leaves($_, &f)) for x.list; x ~~ Array ?? @r !! @r.List }
law 'deepmap does its block to each leaf, duckmap to each leaf the block accepts; the nest stays as it was', @nests, -> \n { my \x = n<>; my &chars = { .chars }; my &more = -> Int $x { $x ~~ Int ?? $x + 1 !! Any };
    ('deepmap' => alike(deepmap(&chars, x), at-leaves(x, &chars)) && alike(x.deepmap(&chars), at-leaves(x, &chars)) && alike(x.deepmap(*.chars), at-leaves(x, &chars)), 'plus one' => (so at-leaves(x, { $_ ~~ Int }).flat(:hammer).all) && x ?? alike(deepmap(* + 1, x), at-leaves(x, { $_ + 1 })) && alike(deepmap({ $_ + 1 }, x), at-leaves(x, { $_ + 1 })) !! True, 'duckmap' => alike(duckmap(&more, x), at-leaves(x, { $_ ~~ Int ?? $_ + 1 !! $_ })) && alike(duckmap(-> Int $x { $x ~~ Int ?? $x !! Any }, x), x)) };
law 'a hyper or a deepmap of the type object of a list ends', (Array, List), -> \t { my $n = 0; my $h = t».gist; $n++; my $d = deepmap *.self, t; ++$n == 2 && $h.gist.chars > 0 };

# ---- end ----

law 'end is the last index, as method and as sub, after each change of the array', (1 .. 12, 43).flat.List, -> $n { my @a; my @seen; sub note { @seen.push: (@a.end, end(@a), (end @a)) }
    note; @a = 1...$n; note; @a.pop; note; @a.push(1, 2); @a.shift; note; @a.unshift('foo'); note; @a.push('bar'); note; pop @a; note; shift @a; note; unshift @a, 'foo'; note; push @a, 'bar'; note;
    alike(@seen.List, (-1, $n - 1, $n - 2, $n - 1, $n, $n + 1, $n, $n - 1, $n, $n + 1).map({ ($_, $_, $_) }).List) };
law 'one thing is a list whose end is 0', (3, 'abc', 0, 2.5, Date.today), -> $v { equal($v.end, 0) && equal(end($v), 0) };

# ---- first: every adverb, from either end ----

my @ten = (1 ... 10).List; my @eight = (1 .. 8).List; my @fancy = 1, 2, "Hello", 3/4, 4.Num; my @books = <Philosopher Goblet Prince>;
my @searches = (@ten, 'odd', { $^a % 2 }, 0, 8), (@eight, 'odd of eight', { $^a % 2 }, 0, 6), (@ten, 'is 4', { $^a == 4 }, 3, 3), (@ten, 'is 11', { $^a == 11 }, Nil, Nil), (@ten, 'a typed sub', sub (Int $x) { $x % 2 }, 0, 8), (@ten, '4..6', 4..6, 3, 5), (@ten, '4^..6', 4^..6, 4, 5), (@ten, '4..^6', 4..^6, 3, 4), ((^10).List, 'Int', Int, 0, 9), (@ten, '* > 20', * > 20, Nil, Nil), (@ten, '* < 0', * < 0, Nil, Nil),
    (@fancy.List, 'fancy Str', Str, 2, 2), (@fancy.List, 'fancy Int', Int, 0, 1), (@fancy.List, 'fancy Rat', Rat, 3, 3), (@books.List, '/o/', /o/, 0, 1), (@books.List, '/ob/', /ob/, 1, 1), (<a b c b a>, 'c|b', 'c' | 'b', 1, 3), ((True, False, Int), 'Bool', Bool, 0, 1), (<a b c d e>, '<c e>.any', <c e>.any, 2, 4), (<a b c d e>, '<e d>.any', <e d>.any, 3, 4), (<a b c d e>, '<b d>.any', <b d>.any, 1, 3), (<a b c>, 'nothing asked', { True }, 0, 2);
my @adverbs = ('none', {}), (':v', { :v }), (':k', { :k }), (':p', { :p }), (':kv', { :kv }), (':!k', { :!k }), (':!p', { :!p }), (':!kv', { :!kv });
sub as-asked($name, $i, @l) { return Nil without $i; given $name { when ':k' { $i }; when ':p' { $i => @l[$i] }; when ':kv' { ($i, @l[$i]) }; default { @l[$i] } } }
law 'first finds the first that matches, from the front or with :end, and gives it as each adverb asks, Nil where there is none; as method, as sub of a list and of many arguments', (@searches X @adverbs).map({ (|.[0], |.[1]) }).List, -> @l, $, Mu $m, $front, $back, $adverb, %named { my Mu $want := as-asked($adverb, $front, @l); my Mu $late := as-asked($adverb, $back, @l);
    ('method' => alike(@l.first($m, |%named), $want), 'sub' => alike(first($m, @l, |%named), $want), 'arguments' => alike(first($m, |@l, |%named), $want), 'method :end' => alike(@l.first($m, :end, |%named), $late), 'sub :end' => alike(first($m, @l, :end, |%named), $late), 'arguments :end' => alike(first($m, |@l, :end, |%named), $late), ':!end' => alike(@l.first($m, :!end, |%named), $want)) };
law 'first without a matcher gives the first of all, or the last with :end, as each adverb asks', (<a b c>, (3,), (42, 'x')), -> @l { @adverbs[^5].map(-> ($name, %named) { alike(@l.first(|%named), as-asked($name, 0, @l)) && alike(@l.first(:end, |%named), as-asked($name, @l.end, @l)) }).all.so };
law 'first asks its matcher until it answers, and no further', ^5, -> $i { my %named = @adverbs[$i][1]; my $count = 0; my $m = sub (Int $x) { $count++; $x % 2 }; @ten.first($m, |%named); my $front = $count; $count = 0; @ten.first($m, :end, |%named); equal($front, 1) && equal($count, 2) };

# ---- flat ----

class Named { method Str { 'foo' } }
my $named = Named.new;
my @unflat = { (1, 2, 3).Seq }, { (1, (2, (3,))).Seq }, { (1, 2, 3) }, { (1, (2, (3,))) }, { 1..3 }, { (1, 2..3) }, { (1, $(2, $(3,))) }, { [<a b c>] }, { ['a', ['b', ['c']]] }, { ($named,) }, { (Complex, $(Any, $(Int,))) }, { (1, (2, (3, (4, 5)))) }, { [1, [2, [3, [4, 5]]]] }, { () }, { ((), (1, ()), [(2, 3), 4]) };
# What stands in a container (an item, an element of an Array) stays whole.
sub opened(Mu \x) { my @r; for x.list -> Mu \e { if e ~~ Iterable && e.VAR.WHAT !=== Scalar { @r.append(opened(e)) } else { @r.push(e) } }; @r }
law 'flat takes lists apart to any depth and leaves what an item or an Array holds, as method and as sub', @unflat, -> &made { my $want = opened(made()<>).List; alike(made().flat.List, $want<>) && alike(flat(made()).List, $want<>) && made().flat.WHAT === Seq && alike(flat(made(), 9).List, (|$want, 9)) };
law 'a list with the type object of a list in it has one element, that one', (Iterable, List, Array, array, Seq, Slip), -> Mu \t { my $l = (t,); $l.elems == 1 && $l[0].WHAT =:= t.WHAT && ($l eqv (t,)) };

# ---- grep ----

my @sieves = (@ten, 'odd', { ($_ % 2) }, (0, 2, 4, 6, 8)), ((^10).List, 'Int', Int, (^10).List), ((2, [], 4, [], 5), 'Int among arrays', Int, (0, 2, 4)), ((True, False, Int), 'Bool', Bool, (0, 1)), (<a b c>, 'any(<b c d>)', any(<b c d>), (1, 2)), ((42,), '1', { 1 }, (0,)), (('str',), '1', { 1 }, (0,)), (('foo',), 'a block that gives a regex', { /foo/ }, (0,)), (('foo', 'bar'), 'a regex', /foo/, (0,)), (@ten, 'none', { False }, ());
law 'grep gives all that match, as each adverb asks, as method, as sub of a list and of many arguments', (@sieves X @adverbs).map({ (|.[0], |.[1]) }).List, -> @l, $, Mu $m, @at, $adverb, %named { my @want = @at.map({ my Mu $one := as-asked($adverb, $_, @l); $adverb eq ':kv' ?? |$one !! $one }); my $want = @want.List; my @kept = @l.grep($m, |%named);
    ('method' => alike(@l.grep($m, |%named).List, $want), 'sub' => alike(grep($m, @l, |%named).List, $want), 'arguments' => alike(grep($m, |@l, |%named).List, $want), 'kept' => alike(@kept, @want) && equal(+@kept, +@want), 'a Seq' => @l.grep($m, |%named).WHAT === Seq) };
law 'grep by two at a time keeps the pairs that pass', ((1, 1, 2, 3, 4, 4), (1, 2, 3, 3), (), |@short.grep(*.elems %% 2).head(30)).List, -> @l { my @want; for ^(@l div 2) -> $i { @want.push((@l[2 * $i], @l[2 * $i + 1])) if @l[2 * $i] == @l[2 * $i + 1] }; alike(@l.grep({ $^a == $^b }).List, @want.List) && alike((grep { $^a == $^b }, @l).List, @want.List) };
law 'what grep gives are the places of the array itself', ((1 .. 10).List, |@short.head(30)).List, -> @l { my @a = @l; @a.grep(* %% 2).>>++; alike(@a, @l.map({ $_ %% 2 ?? $_ + 1 !! $_ }).Array) };

# ---- head, skip, tail ----

my @letters = <a b b c d e b b e b b f b>;
my @sources = ('List', @letters.List), ('Array', @letters.Array), ('short List', <a b c>), ('short Array', [<a b c>]), ('number', 42), ('another', 2.5), ('^10', ^10), ('^3', ^3), ('empty List', ()), ('empty Array', []), ('^0', ^0), ('nine', <a b b c d e b b e>);
sub from-to(@e, $a, $b) { my @o; for ^@e { @o.push: @e[$_] if $a <= $_ < $b }; @o.List }
my @counts = 0, -1, 1, 2, 3, 5, 10, 13, 20;
law 'head, skip and tail of n, as method, as sub of what is bound and as sub of one item', (@sources X @counts).map({ (|.[0], .[1]) }).List, -> $, $s, $n { my @e = each-of($s); my $k = $n max 0; my $head = from-to(@e, 0, $k); my $skip = from-to(@e, $k, +@e); my $tail = from-to(@e, +@e - $k, +@e); my $one = ($s,);
    ('head' => alike($s.head($n).List, $head) && alike(head($n, $s<>).List, $head), 'head of an item' => alike(head($n, $s).List, $k ?? $one !! ()), 'skip' => alike($s.skip($n).List, $skip) && alike(skip($n, $s<>).List, $skip), 'skip of an item' => alike(skip($n, $s).List, $k ?? () !! $one), 'tail' => alike($s.tail($n).List, $tail) && alike(tail($n, $s<>).List, $tail), 'tail of an item' => alike(tail($n, $s).List, $k ?? $one !! ()), 'Seqs' => $s.head($n).WHAT === Seq && $s.skip($n).WHAT === Seq && $s.tail($n).WHAT === Seq) };
law 'head, skip and tail of an array variable', (@sources X @counts).map({ (.[0][0], each-of(.[0][1]), .[1]) }).List, -> $, @e, $n { my @a = @e; my $k = $n max 0; my $was = @a.raku; alike(head($n, @a).List, from-to(@e, 0, $k)) && alike(skip($n, @a).List, from-to(@e, $k, +@e)) && alike(tail($n, @a).List, from-to(@e, +@e - $k, +@e)) && alike(@a.head($n).List, from-to(@e, 0, $k)) && alike(@a.skip($n).List, from-to(@e, $k, +@e)) && alike(@a.tail($n).List, from-to(@e, +@e - $k, +@e)) && same-str(@a.raku, $was) };
law 'head and tail without a number are the first and the last, or Nil; skip leaves out the first', @sources, -> $, $s { my @e = each-of($s); alike($s.head, @e ?? @e[0] !! Nil) && alike($s.tail, @e ?? @e[@e - 1] !! Nil) && alike($s.skip.List, from-to(@e, 1, +@e)) };
law 'head, skip and tail as subs of one string, or of two, take it for a list', @counts, -> $n { alike(head($n, 'abc').List, $n > 0 ?? ('abc',) !! ()) && alike(skip($n, 'abc').List, $n > 0 ?? () !! ('abc',)) && alike(tail($n, 'abc').List, $n > 0 ?? ('abc',) !! ()) && alike(skip($n, 'abc', 'de').List, $n <= 0 ?? <abc de> !! $n == 1 ?? ('de',) !! ()) };
law 'head and skip of a list without end', (1, 2, 5, 100), -> $n { my $inf = ^Inf; alike($inf.head($n).List, (^$n).List) && alike(head($n, $inf<>).List, (^$n).List) && alike($inf.skip($n)[0], $n) && alike(skip($n, $inf<>)[0], $n) && alike($inf.skip($n).head(3).List, ($n, $n + 1, $n + 2)) && alike($inf.head, 0) && alike($inf.skip[0], 1) };
law 'head, skip and tail of one another', (@counts X @counts).map({ (.[0], .[1]) }).List, -> $n, $m { my @e = @letters; my $k = $n max 0; my $j = $m max 0; my $t = from-to(@e, +@e - $k, +@e); my $h = from-to(@e, 0, $k); alike(@e.tail($n).tail($m).List, from-to($t, +$t - $j, +$t)) && alike(@e.tail($n).tail, $t ?? $t[$t - 1] !! Nil) && alike(@e.head($n).tail($m).List, from-to($h, +$h - $j, +$h)) && alike(@e.tail($n).head($m).List, from-to($t, 0, $j)) && alike(@e.skip(13 - $k).skip($m).List, from-to($t, $j, +$t)) };

# ---- toggle ----

# On or off, and which test is asked, step by step.
sub toggled(@e, @tests, $on is copy) { my @t = @tests; my @r; for @e -> $x { if @t { my $said = ?@t[0]($x); if $said != $on { $on = $said; @t.shift } }; @r.push($x) if $on }; @r.List }
my @test-lists = (), (?*,), (!*,), (?*, * > 3, !*, * < 7, !*), (* < 8,), (* > 5,), (* %% 2, * > 4), (* < 3, * > 6);
law 'toggle lets values through or not, each test turning it over once', ((^10, (^10).List, [^10], (), (3, 8, 1)) X @test-lists).map({ (.[0], .[1]) }).List, -> $s, @t { my @e = each-of($s); alike($s.toggle(|@t).List, toggled(@e, @t, True)) && alike($s.toggle(:off, |@t).List, toggled(@e, @t, False)) };

# ---- join ----

my @seps = '|', ', ', ':', '', '!', "\n"; my @threes = <a b c>, ('hi', '', 'x y'), (1, 2.5, 3);
law 'join of three, with its separator a literal or a variable, as method, as sub with or without parentheses', (@threes X @seps).map({ (.[0], .[1]) }).List, -> @l, $sep { my $want = @l[0] ~ $sep ~ @l[1] ~ $sep ~ @l[2]; my @a = @l; my ($x, $y, $z) = @l; my $bare = join $sep, @a; my $many = join $sep, $x, $y, $z; my $array = join $sep, [$x, $y, $z];
    ('methods' => same-str([$x, $y, $z].join($sep), $want) && same-str(@a.join($sep), $want) && same-str(@l.join($sep), $want) && same-str(($x, $y, $z).join($sep), $want), 'subs' => same-str(join($sep, @a), $want) && same-str(join($sep, $x, $y, $z), $want) && same-str(join($sep, [$x, $y, $z]), $want), 'bare' => same-str($bare, $want) && same-str($many, $want) && same-str($array, $want), 'an item' => same-str(join($sep, $[$x, $y, $z]), @l[0] ~ ' ' ~ @l[1] ~ ' ' ~ @l[2])) };
law 'join of one thing is that thing, of none is nothing, and the separator is nothing unless given', (('hi', '!'), ('hi', ':'), ('', '|'), ('x y', ', ')), -> $s, $sep { same-str(join($sep, $s), $s) && same-str(join($sep, ($s,)), $s) && same-str(($s,).join($sep), $s) && same-str($s.join($sep), $s) && same-str(($s).join($sep), $s) && same-str(join("!", <hi>), 'hi') && same-str(().join, '') && same-str(().join($sep), '') && same-str(($s, $s, 'c').join, $s ~ $s ~ 'c') && same-str(<a b c>.join, 'abc') };

# ---- map ----

my @things = (1, 2, 3, 4, 5), ("foo", "bar"), <a b c d>, <foo bar baz>, (42,), ('str',), (), (a => 5, b => 6), (1, 2, 3);
my sub second($x) { substr(~$x, 1, 1) }
law 'map collects in order what its block gives for each element: one value, a Slip of several, a pair, a hash, a list or array however empty', @things, -> @l { my @a = @l; my @none = (); my $none = []; my %want; for @l -> $x { %want<path>.push("fish/$x"); %want<slip>.push($x); %want<slip>.push("$x+"); %want<pair>.push($x => 1); %want<hash>.push(%( v => $x, d => $x )); %want<array>.push([$x, $x]); %want<second>.push(second($x)); %want<empty>.push(()); %want<nothing>.push([]) }; my &is = -> $k, @got { my @r = @got; alike(@r, (%want{$k} // []).Array) && equal(+@got, +(%want{$k} // [])) };
    ('statements' => is('path', map { my $p = "fish/$_"; $p; }, @a) && is('path', @a.map: { my $p = "fish/$_"; $p }), 'slip' => is('slip', map { slip($_, "$_+") }, @a) && is('slip', map({ ($_, "$_+").Slip }, @a)), 'pair' => is('pair', map {; $_ => 1 }, @a) && is('pair', @a.map({; $_ => 1 })), 'hash' => is('hash', map { hash("v" => $_, "d" => $_) }, @a) && equal(+(map { {"v" => $_, "d" => $_} }, @a), +@l), 'array' => is('array', @a.map: { [$_, $_] }) && is('array', map { [$_, $_] }, @a),
     'substr' => is('second', @l.map: { (~$_).substr(1, 1) }) && is('second', map { second($_) }, @l) && is('second', map &second, @l) && same-str(~(@l.map: { second($_) }), (%want<second> // []).join(' ')), '()' => is('empty', map { () }, @a), '[]' => is('nothing', map { [] }, @a) && is('nothing', map { @none }, @a) && is('nothing', map { $none }, @a), 'itself' => alike(@l.map({ $_ }).List, @l)) };
law 'in the block of map $_ is the element, and after it what it was before', (|@short.head(20), (1, 2, 3)).List, -> @l { $_ = 4; my $s = ~(@l.map: { .Int }); my $twice = ~(@l.map: { 2 * $_ }); same-str($s, @l.join(' ')) && same-str($twice, @l.map(-> $x { $x + $x }).join(' ')) && equal($_, 4) };
law 'map of one thing is map of a list of it', (42, 'str', 2.5, (a => 5), True), -> $x { alike($x.map({ $_ }).List, ($x,)) && alike($x.map({ .gist, 6 }).List, (($x.gist, 6),)) && alike($x.map({; .gist => 6 }).List, ($x.gist => 6,)) };
law 'a block of map may change the elements where they are, and gives its last value', (<a b c d>, <foo bar baz>, ('',), ()), -> @l { my @a = @l; my $said = ~(@a.map: { $_ ~= "c"; $_ ~ "d" }); my @b = @l; map { s/a/A/ }, @b; my @c = @l; same-str($said, @l.map(* ~ 'cd').join(' ')) && alike(@a, @l.map(* ~ 'c').Array) && alike(@b, @l.map(*.subst('a', 'A')).Array) };
law 'a map of pairs, or a flat map of keys and values, fills a hash', (<a b c>, ('x',), (1, 2, 3, 4, 5), ()), -> @l { my %want; %want{$_} = "<$_>" for @l; my %p = map { $_ => "<$_>"; }, @l; my %f = flat map { $_, "<$_>" }, @l; my %s = map {; $_ => "<$_>" }, @l; alike(%p, %want) && alike(%f, %want) && alike(%s, %want) && same-str(~%p.sort, @l.map({ "$_\t<$_>" }).join(' ')) };
law 'next leaves an element out of map, last ends it', (3, 5, 2), -> $k { my (@n, @l); for 1 .. 10 { @n.push(2 * $_) unless $_ % $k }; for 1 .. 10 { last if $_ % $k == 0; @l.push(2 * $_) }; alike((1..10).map({ next if $_ % $k; 2 * $_ }).List, @n.List) && alike((1..10).map({ last if $_ % $k == 0; 2 * $_ }).List, @l.List) };

done-laws;
