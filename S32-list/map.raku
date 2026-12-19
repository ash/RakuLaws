# Laws behind roast/S32-list/map.t, map_function_return_values.t, deepmap.t, duckmap.t and flat.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(200));
my @two   = pairs-of(@lists, @lists);
my @three = triples-of(@lists, @lists, @lists, :n(200));

# ---- map ----

law 'map with the identity is the list',         @lists, -> @a { alike(@a.map({ $_ }).List, @a.List) && alike(@a.map(*.self).List, @a.List) };
law 'map keeps the length',                      @lists, -> @a { equal(@a.map(* + 1).elems, @a.elems) };
law 'map applies the block to each element in order', @lists, -> @a { my @m = @a.map(* * 3); so (^@a).map({ @m[$_] == @a[$_] * 3 }).all };
law 'map of a map is the map of the composition', @lists, -> @a {
    alike(@a.map(* + 1).map(* * 2).List, @a.map({ ($_ + 1) * 2 }).List) && alike(@a.map(* + 1).map(* * 2).List, @a.map((* * 2) o (* + 1)).List) };
law 'map of a concatenation',                    @two, -> @a, @b { alike((|@a, |@b).map(* ** 2).List, (|@a.map(* ** 2), |@b.map(* ** 2)).List) };
law 'the sub and the method agree',              @lists, -> @a {
    ('block' => alike(map({ $_ + 1 }, @a).List, @a.map({ $_ + 1 }).List), 'whatever' => alike(map(* + 1, @a).List, @a.map(* + 1).List),
     'sub' => alike(map(&abs, @a).List, @a.map(&abs).List), 'of a slip' => alike(map(-*, |@a).List, @a.map(-*).List),
     'pointy' => alike((map -> $x { $x - 1 }, @a).List, @a.map(-> $x { $x - 1 }).List)) };
law 'map gives a Seq and leaves the list alone', @lists, -> @a { my @b = @a; my $s = @b.map(* + 1); $s ~~ Seq && alike(@b.List, @a.List) };
law 'map is what a for loop collects',           @lists, -> @a {
    ('do for' => alike((do for @a { $_ * 2 }).List, @a.map(* * 2).List), 'gather' => alike((gather for @a { take $_ * 2 }).List, @a.map(* * 2).List),
     'push' => alike((do { my @r; @r.push($_ * 2) for @a; @r.List }), @a.map(* * 2).List)) };
law 'a hyper method call is a map',              @lists, -> @a { alike(@a».abs.List, @a.map(*.abs).List) && alike((@a »+» 1).List, @a.map(* + 1).List) };
law 'a block of two parameters takes two at a time', @lists.grep(*.elems %% 2).list, -> @a {
    ('sums' => alike(@a.map(-> $x, $y { $x + $y }).List, @a.rotor(2).map({ .[0] + .[1] }).List),
     'placeholders' => alike(@a.map({ $^a - $^b }).List, @a.rotor(2).map({ .[0] - .[1] }).List),
     'count' => equal(@a.map(-> $x, $y { 1 }).elems, @a.elems div 2)) };
law 'a block of three parameters takes three at a time', @lists.grep(*.elems %% 3).list, -> @a {
    alike(@a.map(-> $x, $y, $z { $x + $y * $z }).List, @a.rotor(3).map({ .[0] + .[1] * .[2] }).List) };
law 'an optional second parameter takes what is left', @lists, -> @a {
    alike(@a.map(-> $x, $y = 100 { $x + $y }).List, @a.batch(2).map({ .[0] + (.elems > 1 ?? .[1] !! 100) }).List) };
law 'a block that gives Empty drops the element', @lists, -> @a {
    alike(@a.map({ $_ %% 2 ?? $_ !! Empty }).List, @a.grep(* %% 2).List) && alike(@a.map({ Empty }).List, ()) };
law 'a block that gives a slip adds its elements', @lists, -> @a {
    ('twice' => alike(@a.map({ |($_, $_) }).List, (@a Z @a).flat.List), 'count' => equal(@a.map({ |($_ xx 3) }).elems, 3 * @a.elems),
     'slip()' => alike(@a.map({ slip($_, -$_) }).List, @a.map({ |($_, -$_) }).List),
     'abs many' => equal(@a.map({ |(1 xx .abs) }).elems, @a.map(*.abs).sum)) };
law 'a block that gives a list adds one element', @lists, -> @a {
    ('count' => equal(@a.map({ ($_, $_) }).elems, @a.elems), 'each a List' => so @a.map({ ($_, $_) }).all ~~ List,
     'array' => equal(@a.map({ [$_, 1, 2] }).elems, @a.elems), 'empty list' => equal(@a.map({ () }).elems, @a.elems),
     'pair' => alike(@a.map({ $_ => 1 }).List, @a.map({ Pair.new($_, 1) }).List)) };
law 'flatmap is map and then flat',              @lists, -> @a { alike(@a.flatmap({ ($_, $_ + 1) }).List, @a.map({ ($_, $_ + 1) }).flat.List) };
law 'next drops an element and last ends the map', @lists, -> @a {
    ('next' => alike(@a.map({ next if $_ < 0; $_ }).List, @a.grep(* >= 0).List),
     'last' => alike(@a.map({ last if $_ < 0; $_ }).List, @a.head(@a.first(* < 0, :k) // @a.elems).List)) };
law 'map over the keys and values',              @lists, -> @a {
    ('kv' => alike(@a.kv.map(-> $k, $v { $k * $v }).List, (^@a).map({ $_ * @a[$_] }).List),
     'pairs' => alike(@a.pairs.map({ .key + .value }).List, (^@a).map({ $_ + @a[$_] }).List),
     'keys' => alike(@a.keys.map({ @a[$_] }).List, @a.List)) };
law 'map changes the list through is rw and through $_', @lists, -> @a {
    my @b = @a; @b.map({ $_++ }).sink; my @c = @a; @c.map(-> $x is rw { $x *= 2 }).sink;
    alike(@b.List, @a.map(* + 1).List) && alike(@c.List, @a.map(* * 2).List) };
law 'map over a range is map over its list',     pairs-of((-9 .. 9).list, (-9 .. 9).list), -> $a, $b {
    alike(($a .. $b).map(* * 2).List, ($a .. $b).List.map(* * 2).List) };
law 'map over one value',                        (-9 .. 9).list, -> $x { alike($x.map(* + 1).List, ($x + 1,)) && alike(map(* + 1, $x).List, ($x + 1,)) };
law 'the sum of a map of a linear function',     @lists, -> @a { equal(@a.map(3 * * + 1).sum, 3 * @a.sum + @a.elems) };
law 'map and grep in either order',              @lists, -> @a { alike(@a.map(* + 1).grep(* > 0).List, @a.grep(* > -1).map(* + 1).List) };
law 'what the block returns is what map gives',  @lists, -> @a {
    ('return of a sub' => alike(@a.map(sub ($x) { return $x + 1 }).List, @a.map(* + 1).List),
     'last statement' => alike(@a.map({ my $y = $_; $y * $y }).List, @a.map(* ** 2).List),
     'if without else' => alike(@a.map({ $_ if $_ > 0 }).List, @a.grep(* > 0).List),
     'a string' => alike(@a.map({ "<$_>" }).List, @a.map('<' ~ * ~ '>').List)) };

# ---- deepmap and duckmap ----

law 'deepmap of a flat list is map',             @lists, -> @a { alike(@a.deepmap(* + 1).List, @a.map(* + 1).List) && alike(deepmap(* + 1, @a).List, @a.map(* + 1).List) };
law 'deepmap keeps the structure',               @three, -> @a, @b, @c {
    my $nested = (@a.List, (@b.List, @c.List), 7);
    alike($nested.deepmap(* * 2), (@a.map(* * 2).List, (@b.map(* * 2).List, @c.map(* * 2).List), 14)) };
law 'deepmap of an array gives an array',        @two, -> @a, @b { my @n = [@a.Array, @b.Array];
    my $d = @n.deepmap(-*); $d ~~ Array && $d[0] ~~ Array && alike($d[0].List, @a.map(-*).List) && alike($d[1].List, @b.map(-*).List) };
law 'deepmap with the identity changes nothing', @two, -> @a, @b { my $n = (@a.List, (@b.List, 1)); alike($n.deepmap(*.self), $n) };
law 'a hyper operator is a deepmap',             @two, -> @a, @b { my $n = (@a.List, (@b.List, 1)); alike(-« $n, $n.deepmap(-*)) };
law 'duckmap changes only what the block accepts', @lists, -> @a { my @m = (@a Z @a.map({ "s$_" })).flat;
    ('ints' => alike(@m.duckmap(-> Int $x { $x * 2 }).List, @m.map({ $_ ~~ Int ?? $_ * 2 !! $_ }).List),
     'strs' => alike(@m.duckmap(-> Str $s { $s.uc }).List, @m.map({ $_ ~~ Str ?? .uc !! $_ }).List),
     'sub' => alike(duckmap(-> Int $x { $x * 2 }, @m).List, @m.duckmap(-> Int $x { $x * 2 }).List)) };
law 'duckmap goes into what the block does not accept', @two, -> @a, @b {
    my $n = (@a.List, 'x', @b.List);
    alike($n.duckmap(-> Int $x { $x + 1 }).List, (@a.map(* + 1).List, 'x', @b.map(* + 1).List)) };

# ---- flat ----

law 'flat of a flat list is the list',           @lists, -> @a { alike(@a.flat.List, @a.List) && alike(flat(@a).List, @a.List) };
law 'flat joins the lists inside',               @three, -> @a, @b, @c {
    ('two' => alike((@a.List, @b.List).flat.List, (|@a, |@b).List), 'deep' => alike((@a.List, (@b.List, (@c.List,))).flat.List, (|@a, |@b, |@c).List),
     'sub' => alike(flat(@a.List, @b.List, 1).List, (|@a, |@b, 1).List), 'count' => equal((@a.List, (@b.List, @c.List)).flat.elems, @a + @b + @c)) };
law 'flat is idempotent',                        @two, -> @a, @b { my $n = (@a.List, (@b.List, (1, (2, 3)))); alike($n.flat.flat.List, $n.flat.List) };
law 'flat leaves an item alone',                 @two, -> @a, @b {
    ('$( )' => equal(($(@a.List), @b.List).flat.elems, 1 + @b.elems), 'array element' => equal([@a.List, @b.List].flat.elems, 2),
     '.item' => equal((@a.List.item, 1).flat.elems, 2)) };
law 'flat goes through ranges and Seqs',         pairs-of((0 .. 6).list, (0 .. 6).list), -> $m, $n {
    alike((^$m, (^$n).map(* + 10)).flat.List, (|^$m, |(^$n).map(* + 10)).List) };
law 'flat gives a Seq',                          @lists, -> @a { @a.flat ~~ Seq && flat(@a) ~~ Seq };

done-laws;
