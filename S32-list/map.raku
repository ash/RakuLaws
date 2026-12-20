# Laws behind roast/S32-list/map.t, map_function_return_values.t, deepmap.t, duckmap.t and flat.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = (|int-lists(:n(200)), (1, 2, 3, 4, 5), (1, 2, 3, 4), (1, 2, 3), (1, 4, 2, 5, 3, 6)).List;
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
     'count' => equal(@a.map(-> $x, $y { 1 }).elems, @a.elems div 2),
     'sub' => alike((map -> $x, $y { $x + $y }, @a).List, (^(@a.elems div 2)).map(-> $i { @a[2 * $i] + @a[2 * $i + 1] }).List)) };
law 'a block of three parameters takes three at a time', @lists.grep(*.elems %% 3).list, -> @a {
    alike(@a.map(-> $x, $y, $z { $x + $y * $z }).List, @a.rotor(3).map({ .[0] + .[1] * .[2] }).List) &&
    alike(map({ $^x + $^y * $^z }, @a).List, (^(@a.elems div 3)).map(-> $i { @a[3 * $i] + @a[3 * $i + 1] * @a[3 * $i + 2] }).List) };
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

# ---- nested shapes, made together with their answers ----

my class Gone { }
# A random nest and, beside it, the same nest with &f done to its leaves; a leaf whose answer is Gone is left out.
sub nest($depth, &f, $hashes) { my @kinds = |($depth ?? (($hashes ?? 'hash' !! 'list'), 'list', 'array') !! ()), 'int', 'int', 'str', 'empty';
    given $depth == 3 ?? <list array>[rnd(2)] !! @kinds[rnd(+@kinds)] {
        when 'int' { my $v = rnd(19) - 9; ($v, f($v)) }
        when 'str' { my $v = <a bb ccc>[rnd(3)]; ($v, f($v)) }
        when 'empty' { rnd(2) ?? ([], []) !! ((), ()) }
        when 'hash' { my (%h, %g); for <a b c d>.head(1 + rnd(3)) -> $k { my $p = nest($depth - 1, &f, $hashes); $p = (7, f(7)) if $p.grep({ $_ ~~ Positional && .elems == 1 }); %h{$k} = $p[0]; %g{$k} = $p[1] if $p[1] !=== Gone }; ({ %h }, { %g }) }
        when 'array' { my @p = (^rnd(5)).map({ nest($depth - 1, &f, $hashes) }); ([@p.map({ .[0].item })], [@p.grep({ .[1] !=== Gone }).map({ .[1].item })]) }
        default { my @p = (^rnd(5)).map({ nest($depth - 1, &f, $hashes) }); (@p.map({ .[0].item }).eager.List, @p.grep({ .[1] !=== Gone }).map({ .[1].item }).eager.List) } } }
my &twice = { $_ ~~ Int ?? $_ * 2 + 1 !! $_ ~ '_' }; my &only = { $_ ~~ Int ?? $_ + 10 !! Gone };
law 'deepmap goes into lists, arrays and hashes of any depth, keeps their kinds, and leaves out what gives Empty', (^120).map({ (nest(3, &twice, True).List, nest(3, &only, True).List) }).List, -> $x { my ($in, $want) = $x[0].list; my ($a, $b) = $x[1].list;
    ('every leaf' => alike($in.deepmap(&twice), $want), 'sub' => alike(deepmap(&twice, $in), $want), 'some' => alike($a.deepmap({ $_ + 10 if $_ ~~ Int }), $b)) };
law 'deepmap of one hash', (^40).map({ nest(1, &twice, True) }).grep({ .[0] ~~ Hash }).List, -> $x { alike($x[0].deepmap(&twice), $x[1]) && alike(deepmap(&twice, $x[0]), $x[1]) };
my &more = -> Int $x { $x * 2 + 1 }; my &odd = { $_ ~~ Int ?? $_ * 2 + 1 !! $_ };
law 'duckmap with a block for Int goes into what is not one, keeping arrays arrays and lists lists', (^120).map({ nest(3, &odd, False).List }).List, -> $x { alike($x[0].duckmap(&more), $x[1]) && alike(duckmap(&more, $x[0]), $x[1]) };
law 'duckmap with a block for anything asks about the elements only, not about what is in them', (^80).map({ nest(3, &odd, False)[0] }).List, -> $l { my @e = |$l; my $f = { $_ ~~ Str ?? $_ ~ 'b' !! $_ ~~ Iterable ?? .elems !! Any }; my @want = @e.map($f);
    ('answers' => alike($l.duckmap($f).List, @want.List), 'kind' => $l.duckmap($f).WHAT === $l.WHAT, 'sub' => alike(duckmap($f, $l).List, @want.List)) };
law 'the lists that deepmap gives inside a list are items', (|(((0, 1), (2, 3)),), |pairs-of(@lists, @lists, :n(60))).List, -> @a, @b { my $r := (@a.List, @b.List, 5).deepmap(* + 1); same-str($r.raku, '($(' ~ shown(@a) ~ '), $(' ~ shown(@b) ~ '), 6)') };
sub shown(@a) { !@a ?? ' ' !! @a == 1 ?? "{@a[0] + 1}," !! @a.map(* + 1).join(', ') }
law 'next in the block of deepmap, nodemap, duckmap and map leaves that element out', pairs-of(lists-of(<a b c d>, :n(80)), <a b c>), -> @a, $no { my @want = @a.grep(* ne $no).map(*.uc); my &f = { next if $_ eq $no; .uc };
    ('deepmap' => alike(@a.List.deepmap(&f).List, @want.List), 'nodemap' => alike(@a.List.nodemap(&f).List, @want.List), 'duckmap' => alike(@a.List.duckmap(&f).List, @want.List), 'map' => alike(@a.map(&f).List, @want.List)) };
law 'deepmap of a typed array is typed as long as the answers fit, else a List', (|((<a bb cccc>.List, (1, 2, 4)),), |pairs-of(lists-of(<a bb cccc>, :n(40)), @lists.head(60))).List, -> @w, @n { my Str @s = @w; my Int @i = @n;
    ('Str to Str' => alike(@s.deepmap('x' ~ *), Array[Str].new(@w.map('x' ~ *))), 'Int to Int' => alike(@i.deepmap(* + 1), Array[Int].new(@n.map(* + 1))),
     |('Str to Int' => alike(@s.deepmap(*.chars), @w.map(*.chars).List) if @w), |('Int to Rat' => alike(@i.deepmap(* / 2), @n.map(* / 2).List) if @n)) };

# ---- more of flat ----

# One level at a time: a list in a list is opened; :hammer opens arrays and items too.
sub open-up(@l, $levels) { my @r = @l; for ^$levels { my @n; my $any = False; for @r { if $_ ~~ Iterable { @n.push($_) for .list; $any = True } else { @n.push($_) } }; @r = @n; last unless $any }; @r.List }
law 'flat with :hammer opens the given number of levels, arrays and items too; without it an array stays as it is', pairs-of((^80).map({ nest(3, *.self, False)[0] }).List, (0, 1, 2, 3, 4, Inf).list), -> $l, $n { my @e = |$l;
    (|(':hammer, levels' => alike($l.flat($n, :hammer).List, open-up(@e, $n)) if $n && $n < Inf), ':hammer' => alike($l.flat(:hammer).List, open-up(@e, 9)), 'an array' => alike([@e].flat.List, @e.List), |('an array, levels' => alike([@e].flat($n).List, @e.List) if $n && $n < Inf)) };
law 'flat of lists with one that never ends', triples-of((0 .. 6).list, (0 .. 4).list, (^3).list), -> $m, $n, $how { my &l = { $how == 0 ?? ((^$m).List, $m .. *) !! $how == 1 ?? ((^$m).List, ((), ($m .. $m + $n, $m + $n + 1 .. *))) !! (^$m, (($m ... *),)) };
    ('method' => alike(l().flat.head(20).List, (^20).List), 'slice' => alike(flat(l())[^20], (^20).List), 'a range' => alike(($m .. *).flat.head(5).List, ($m ..^ $m + 5).List)) };
law 'flat of what never ends is lazy, of what ends is not', (0 .. 5).List, -> $m { ('range' => (($m .. *).flat.is-lazy, flat($m .. *).is-lazy, (^$m).flat.is-lazy, flat(^$m).is-lazy) eqv (True, True, False, False), 'list' => (1, 2, $m).flat.is-lazy === False, 'sequence' => ($m ... *).flat.is-lazy === True) };

# ---- more blocks for map ----

law 'a block of four or of five parameters takes as many at a time', (lists-of((1 .. 9).list, :n(120), :max(20)).List), -> @a { my @b := @a.head(@a div 4 * 4).List; my @c := @a.head(@a div 5 * 5).List; my (@x, @y);
    for ^(@b / 4) -> $i { @x.push(@b[4 * $i] ~ @b[4 * $i + 1] ~ @b[4 * $i + 2] ~ @b[4 * $i + 3]) }; for ^(@c / 5) -> $i { @y.push((^5).map({ @c[5 * $i + $_] }).join) };
    ('four' => alike(@b.map({ $^a ~ $^b ~ $^c ~ $^d }).List, @x.List), 'five' => alike(@c.map({ $^a ~ $^b ~ $^c ~ $^d ~ $^e }).List, @y.List), 'five, pointy' => alike(@c.map(-> $a, $b, $c, $d, $e { "$a$b$c$d$e" }).List, @y.List)) };
law 'a block that needs more elements than are left dies', pairs-of((1 .. 11).list, ((2, { $^a + $^b }), (3, { $^a + $^b + $^c }), (4, -> $a, $b, $c, $d { $a }))), -> $n, ($k, &f) { my $dies = throws-a({ (^$n).List.map(&f).eager }, Exception); $n %% $k ?? (^$n).List.map(&f).elems == $n div $k !! $dies };
law 'a block that gives an undefined value gives one element each time', (|((<a b c d>.List, -> $ { Mu }), (<a b c d>.List, { my $u = Mu; $u })), |pairs-of(@lists, (-> $ { Mu }, -> $ { Any }, -> $ { Int }, { my $u; $u }, { my $u = Mu; $u }, -> $ { Nil }, -> $ { Failure }))).List, -> @a, &f { my @r = map(&f, @a); my @m = @a.map(&f); +@r == @a && +@m == @a && @a.map(&f).elems == @a && !@m.grep(*.defined) };
law 'a method call, or a call, with nothing before it works on the element', @lists, -> @a { my @calls = @a.map(-> $v { -> { $v * 3 } }); my @want = @a.map(-> $v { $v * 3 }); my @abs = @a.map(-> $v { $v < 0 ?? -$v !! $v }); $_ = 4; my @r = @a.map: { .abs };
    ('.abs' => alike(@r.List, @abs.List), '$_.abs' => alike(@a.map({ $_.abs }).List, @abs.List), 'outside' => .Int === 4, '.()' => alike(@calls.map({ .() }).List, @want.List), '$_()' => alike(@calls.map({ $_() }).List, @want.List), 'after a lone $_' => alike(@calls.map({ $_; $_() }).List, @want.List)) };
law 'a block that says what it returns gives its values, kept or sunk', @lists, -> @a { my $i = 0; @a.map(-> \x --> Int { $i++ }).sink; my $j = 0; my @r = @a.map(-> \x --> Int { $j++; x }); my @s = @a.map(sub (Int $x --> Int:D) { $x }); $i == @a && $j == @a && alike(@r.List, @a.List) && alike(@s.List, @a.List) };

law 'a list or array of one, or of one such, in a hash stays what it was under deepmap', (-> { (('x',), ('x_',)) }, -> { (['x'], ['x_']) }, -> { ((('x',),), (('x_',),)) }, -> { ([['x'],], [['x_'],]) }, -> { ({ b => ('x',) }, { b => ('x_',) }) }), -> &two { my ($in, $want) = two(); alike({ a => $in }.deepmap(* ~ '_'), { a => $want }) };

done-laws;
