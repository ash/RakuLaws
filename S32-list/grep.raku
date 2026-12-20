# Laws behind roast/S32-list/grep.t, grep-k.t, grep-kv.t, grep-p.t and grep-v.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(200));
my @two   = pairs-of(@lists, @lists);
my @words = lists-of(words-domain(:n(40)).eager.List, :n(120));
my @lk    = (|(((0, 1, 2), 1), ((0, 1, 2), 0), ((0, 1, 2), 3)), |pairs-of(@lists, (-5 .. 5).list)).List;

law 'everything grep keeps passes, and nothing it drops does', @lists, -> @a {
    so @a.grep(* > 0).all > 0 and equal(@a.grep(* > 0).elems + @a.grep(* <= 0).elems, @a.elems) };
law 'grep is map that gives the element or nothing', @lists, -> @a { alike(@a.grep(* %% 2).List, @a.map({ $_ %% 2 ?? $_ !! Empty }).List) };
law 'grep is idempotent',                        @lists, -> @a { alike(@a.grep(* > 0).grep(* > 0).List, @a.grep(* > 0).List) };
law 'two greps are one grep with both tests, in either order', @lists, -> @a {
    alike(@a.grep(* > -2).grep(* %% 2).List, @a.grep({ $_ > -2 && $_ %% 2 }).List) && alike(@a.grep(* %% 2).grep(* > -2).List, @a.grep(* > -2).grep(* %% 2).List) };
law 'grep of a concatenation',                   @two, -> @a, @b { alike((|@a, |@b).grep(* < 2).List, (|@a.grep(* < 2), |@b.grep(* < 2)).List) };
law 'grep with a test that always or never passes', @lists, -> @a { alike(@a.grep({ True }).List, @a.List) && alike(@a.grep({ False }).List, ()) };
law 'the sub and the method agree',              @lists, -> @a {
    ('block' => alike(grep({ $_ > 0 }, @a).List, @a.grep({ $_ > 0 }).List), 'whatever' => alike(grep(* > 0, @a).List, @a.grep(* > 0).List),
     ':k' => alike(grep(* > 0, @a, :k).List, @a.grep(* > 0, :k).List), ':kv' => alike(grep(* > 0, @a, :kv).List, @a.grep(* > 0, :kv).List),
     ':p' => alike(grep(* > 0, @a, :p).List, @a.grep(* > 0, :p).List), 'value' => alike(grep(1, @a).List, @a.grep(1).List)) };
law 'grep gives a Seq and leaves the list alone', @lists, -> @a { my @b = @a; @b.grep(* > 0) ~~ Seq && alike(@b.List, @a.List) };
law 'grep smartmatches: a value',                @lk, -> @a, $k { alike(@a.grep($k).List, @a.grep(* == $k).List) && equal(@a.grep($k).elems, @a.Bag{$k}) };
law 'grep smartmatches: a type',                 @lists, -> @a { my @m = (@a Z @a.map({ "s$_" })).flat;
    ('Int' => alike(@m.grep(Int).List, @a.List), 'Str' => alike(@m.grep(Str).List, @a.map({ "s$_" }).List),
     'Any' => alike(@m.grep(Any).List, @m.List), 'Num' => alike(@m.grep(Num).List, ())) };
law 'grep smartmatches: a range, a junction, a set', @lists, -> @a {
    ('range' => alike(@a.grep(-1 .. 2).List, @a.grep({ -1 <= $_ <= 2 }).List), 'any' => alike(@a.grep(1 | 3 | -4).List, @a.grep({ $_ == 1 || $_ == 3 || $_ == -4 }).List),
     'none' => alike(@a.grep(none(0, 1)).List, @a.grep({ $_ != 0 && $_ != 1 }).List)) };
law 'grep smartmatches: a regex',                @words, -> @a {
    ('regex' => alike(@a.grep(/a/).List, @a.grep(*.contains('a')).List), 'anchored' => alike(@a.grep(/^ <[A..Z]>/).List, @a.grep({ .substr(0, 1) ~~ 'A' .. 'Z' }).List),
     'string' => alike(@a.grep('a').List, @a.grep(* eq 'a').List)) };
law 'grep :v is grep',                           @lists, -> @a { alike(@a.grep(* > 0, :v).List, @a.grep(* > 0).List) };
law 'grep :k gives the places of what passes',   @lists, -> @a {
    ('indices' => alike(@a.grep(* > 0, :k).List, (^@a).grep({ @a[$_] > 0 }).List), 'slice' => alike(@a[@a.grep(* > 0, :k)].List, @a.grep(* > 0).List),
     'ascending' => ?([<] @a.grep(* > 0, :k)), 'the rest' => alike((|@a.grep(* > 0, :k), |@a.grep(* <= 0, :k)).sort.List, @a.keys.List)) };
law 'grep :p gives the pairs of what passes',    @lists, -> @a {
    ('pairs' => alike(@a.grep(* > 0, :p).List, @a.pairs.grep(*.value > 0).List), 'keys' => alike(@a.grep(* > 0, :p).map(*.key).List, @a.grep(* > 0, :k).List),
     'values' => alike(@a.grep(* > 0, :p).map(*.value).List, @a.grep(* > 0).List)) };
law 'grep :kv gives place and value in turn',    @lists, -> @a {
    ('flat pairs' => alike(@a.grep(* > 0, :kv).List, @a.grep(* > 0, :p).map({ |(.key, .value) }).List),
     'count' => equal(@a.grep(* > 0, :kv).elems, 2 * @a.grep(* > 0).elems),
     'back to pairs' => alike(@a.grep(* > 0, :kv).map(-> $k, $v { $k => $v }).List, @a.grep(* > 0, :p).List)) };
law 'the adverbs with a value or a type to match', @lk, -> @a, $k {
    (':k' => alike(@a.grep($k, :k).List, (^@a).grep({ @a[$_] == $k }).List), ':p' => alike(@a.grep($k, :p).List, @a.pairs.grep(*.value == $k).List),
     ':kv' => alike(@a.grep(Int, :kv).List, @a.kv.List), ':v' => alike(@a.grep($k, :v).List, @a.grep($k).List)) };
law 'a false adverb is no adverb',               @lists, -> @a {
    alike(@a.grep(* > 0, :!k).List, @a.grep(* > 0).List) && alike(@a.grep(* > 0, :!p).List, @a.grep(* > 0).List) && alike(@a.grep(* > 0, :!kv).List, @a.grep(* > 0).List) };
law 'a block of two parameters tests two at a time', @lists.grep(*.elems %% 2).list, -> @a {
    alike(@a.grep(-> $x, $y { $x < $y }).List, @a.rotor(2).grep({ .[0] < .[1] }).List) };
law 'grep keeps the order of the list',          @lists, -> @a { ?([<=] @a.sort.grep(* %% 2)) && alike(@a.grep(* > 0).reverse.List, @a.reverse.grep(* > 0).List) };
law 'grep over a range and over one value',      pairs-of((-9 .. 9).list, (-9 .. 9).list), -> $a, $b {
    alike(($a .. $b).grep(* %% 3).List, ($a .. $b).List.grep(* %% 3).List) && alike($a.grep(* > $b).List, ($a > $b ?? ($a,) !! ())) };
law 'grep changes the list through $_',          @lists, -> @a { my @b = @a; $_++ for @b.grep(* > 0); alike(@b.List, @a.map({ $_ > 0 ?? $_ + 1 !! $_ }).List) };
law 'the count of a grep',                       @lists, -> @a { equal(+@a.grep(* > 0), @a.map({ +($_ > 0) }).sum) && equal(@a.grep(* > 0).elems, @a.elems - @a.grep(* !> 0).elems) };

# ---- every kind of matcher, under every adverb ----

my @matching = (|(Str, Int, Rat, Num, Array, Any).map(-> $m { slip(|lists-of((1, 2, 'Hello', 3/4, 4e0, 'x', [5], []).list, :n(8)).map({ ($_, $m.^name => $m) }), ([2, [], 4, [], 5], $m.^name => $m)) }).eager,
    |(('b', 'c', 'd'), ('e', 'd'), ('a', 'd')).map(-> $w { slip(|lists-of(<a b c d e>, :n(8)).map({ ($_, "any$w.raku()" => any(|$w)) }), ([<a b c>], "any$w.raku()" => any(|$w))) }).eager,
    |(/o/, /ob/, /^P/).map(-> $m { slip(|lists-of(<Philosopher Goblet Prince x>, :n(8)).map({ ($_, $m.raku => $m) })) }).eager, |((4 .. 6), (4 ^..^ 7), 4).map(-> $m { slip(|lists-of((1 .. 10).list, :n(8), :max(10)).map({ ($_, $m.raku => $m) })) }).eager,
    |lists-of((True, False, Int, 1, 'True', Bool).list, :n(30)).map({ ($_, 'Bool' => Bool) }).eager).List;
sub places(@a, Mu $m) { my @at; for ^@a { @at.push($_) if @a[$_] ~~ $m }; @at }
my @shapes = (\(), -> $i, \v { v }), (\(:k), -> $i, \v { $i }), (\(:kv), -> $i, \v { |($i, v) }), (\(:p), -> $i, \v { $i => v }), (\(:v), -> $i, \v { v });
# The places that pass, written as each adverb writes them, against what the call gives.
sub asked(@a, @at, &call) { @shapes.map(-> ($adverb, &shape) { "{$adverb.raku}" => alike(call($adverb).List, @at.map({ shape($_, @a[$_]<>) }).List) }) }
sub good(*@parts) { my @bad = @parts.grep(!*.value); @bad ?? @bad.head(3).List !! True }

law 'grep with a type, junction, regex or range, under each adverb', @matching, -> $x { my @a := $x[0]; my Mu $m := $x[1].value; my @at = places(@a, $m);
    good(asked(@a, @at, -> $c { @a.grep($m, |$c) }), asked(@a, @at, -> $c { grep($m, @a, |$c) }), asked(@a, @at, -> $c { grep($m, |@a, |$c) })) };
law 'grep of one value that is not a list: a list of one, under each adverb', pairs-of((42, 'str', 2.5, 0, True).list, (1, 0).list, :n(40)), -> $v, $yes { good(asked([$v], ($yes ?? (0,) !! ()), -> $c { $v.grep({ $yes }, |$c) })) };
law 'a test that changes $_ changes the list, and grep gives what it became', pairs-of(lists-of(<a b c d>, :n(60)), @shapes.map(*[0]).List), -> @a, $c { my @b = @a; my $n = 0; my @got = @b.grep({ $_ ~= 'c'; 1 }, |$c); my @want = @a.map(* ~ 'c');
    ('list' => alike(@b, @want), 'given' => alike(@got, @want.grep({ True }, |$c).Array), 'half' => do { my @d = @a; @d.grep({ $_ ~= 'x'; ++$n %% 2 }, |$c).eager; alike(@d, @a.map(* ~ 'x').Array) }) };
law 'last in a test ends the grep, next leaves the element out', pairs-of(@lists, (-5 .. 5).list), -> @a, $k { my $stop = (^@a).first({ @a[$_] == $k }) // @a.elems; my @at = (^@a).grep({ @a[$_] %% 2 });
    good(asked(@a, @at.grep(* < $stop).List, -> $c { @a.grep({ last if $_ == $k; $_ %% 2 }, |$c) }).map({ "last {.key}" => .value }), asked(@a, @at.grep({ @a[$_] != $k }).List, -> $c { @a.grep({ next if $_ == $k; $_ %% 2 }, |$c) }).map({ "next {.key}" => .value }),
        'sub' => alike(grep({ last if $_ == $k; $_ %% 2 }, @a).List, @a[@at.grep(* < $stop)].List)) };
law 'last ends the grep of a list without an end', (0 .. 20).list, -> $n { alike((^Inf).grep({ last if $_ > $n; True }).eager.List, (0 .. $n).List) && alike((1 .. *).grep({ last if $_ > $n; $_ %% 2 }, :k).List, (1 .. $n).grep(* %% 2, :k).List) };
law 'redo in a test asks again about the same element', pairs-of(@lists, (1 .. 4).list, :n(120)), -> @a, $times { my $asked = 0; my $again = 0;
    my @got = @a.grep({ $asked++; if $_ > 0 { if ++$again < $times { redo } else { $again = 0 } }; $_ != 1 }); alike(@got, @a.grep(* != 1).Array) && equal($asked, @a.elems + ($times - 1) * @a.grep(* > 0)) };
law 'grep with True or False as the matcher is refused: it was an expression', (|(|((True, False) X @shapes.map(*[0])).map({ ((1, 2, 3), |$_) })), |triples-of(@lists.grep(*.elems).list, (True, False).list, @shapes.map(*[0]).List, :n(60))).List, -> @a, $bool, $c {
    ('method' => throws-a({ @a.grep($bool, |$c) }, X::Match::Bool), 'sub' => throws-a({ grep($bool, @a, |$c) }, X::Match::Bool), 'sub of a list' => throws-a({ grep($bool, |@a, |$c) }, X::Match::Bool)) };
law 'a false :v is refused',                     @lists, -> @a { throws-a({ @a.grep(Int, :!v) }) };
law 'an adverb grep does not have is refused, and named', (|(((1, 2, 3, 4, 5, 6, 7, 8, 9, 10), 'asdfblargs'), (List, 'asdfblargs')), |pairs-of((|@lists.head(20), List, (1, 2)).List, <asdfblargs x kk end>, :n(40))).List, -> $l, $name { my $e = exception-of({ $l.grep(Mu, |{ $name => True }) });
    $e ~~ X::Adverb && $e.unexpected.contains($name) || Mismatch.new(got => ($e ?? $e.^name !! Nil), want => X::Adverb) };
law 'a grep is true when it gives something, whatever it gives', @lk, -> @a, $k { ('value' => ?@a.grep($k) === ?(@a.first({ $_ == $k }, :k).defined), 'block' => ?@a.grep({ $_ == $k }) === ?@a.grep({ $_ == $k }).elems, 'strings' => ?<0 1 2>.grep($k) === (0 <= $k <= 2)) };
law 'a test that gives a junction counts by its truth', lists-of(((0, 0), (0, 1), (1, 1), (1, 0), (0, 0, 1), ()).list, :n(80)), -> @l {
    ('any' => alike(@l.grep(*.any).List, @l.grep(*.sum > 0).List), 'one' => alike(@l.grep(*.one).List, @l.grep(*.sum == 1).List), 'none' => alike(@l.grep(*.none).List, @l.grep(*.sum == 0).List), 'all' => alike(@l.grep(*.all).List, @l.grep({ .sum == .elems }).List)) };
law 'a test of several parameters takes that many, and keeps or drops them together', pairs-of(@lists, (1 .. 4).list), -> @a, $n { my @whole = @a.head(@a.elems - @a.elems % 12); @whole = |@a xx 12; my @by = @whole.rotor($n).map(*.List);
    my @tests = { $^a %% 2 }, { ($^a + $^b) %% 2 }, * + * + * == 3, { ($^a + $^b + $^c + $^d) %% 2 };
    alike(@whole.grep(@tests[$n - 1]).map(*.List).List, @by.grep({ $n == 3 ?? .sum == 3 !! .sum %% 2 }).List) };
law 'the elements grep gives can be changed where they are', @lk, -> @a, $k { my @b = @a; @b.grep(* > $k).>>++; my @c = @a; $_ = 0 for @c.grep(* > $k); alike(@b, @a.map({ $_ > $k ?? $_ + 1 !! $_ }).Array) && alike(@c, @a.map({ $_ > $k ?? 0 !! $_ }).Array) };
law 'a grep is lazy exactly when its list is',   pairs-of(@lists, (1 .. 9).list, :n(40)), -> @a, $n { ('no end' => (^Inf).grep(* %% $n).is-lazy === True, 'sub' => grep(* %% $n, ^Inf).is-lazy === True, 'twice' => (^Inf).grep(* %% $n).grep(* %% 2).is-lazy === True,
     'an end' => @a.grep(* %% $n).is-lazy === False, 'sub, an end' => grep(* %% $n, @a).is-lazy === False, 'first few' => alike((^Inf).grep(* %% $n).head(4).List, (0, $n, 2 * $n, 3 * $n))) };
law 'grep of a hyper list is grep, and of a race list too but for the order', (0, 1, 2, 63, 64, 65, 130, 500).list, -> $n { my @has = ^$n; my $w = '2'; my $want = @has.grep(*.contains('2')).List; my @l = "a\nb\nc\nbo\n".lines;
    ('hyper' => alike(@has.hyper.grep(/$w/).List, $want), 'race' => alike(@has.race.grep(/$w/).sort.List, $want), 'hyper block' => alike(@has.hyper.grep(* %% 3).List, @has.grep(* %% 3).List), 'lines' => alike(@l.race.grep(/b/).sort.List, <b bo>) && alike(@l.hyper.grep(/b/).List, <b bo>)) };

done-laws;
