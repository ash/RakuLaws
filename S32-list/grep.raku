# Laws behind roast/S32-list/grep.t, grep-k.t, grep-kv.t, grep-p.t and grep-v.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(200));
my @two   = pairs-of(@lists, @lists);
my @words = lists-of(words-domain(:n(40)).eager.List, :n(120));
my @lk    = pairs-of(@lists, (-5 .. 5).list);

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

done-laws;
