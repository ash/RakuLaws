# Laws behind roast/S32-list/join.t, end.t, create.t and are.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(150));
my @words = lists-of(words-domain(:n(60)).eager.List, :n(150));
my @seps  = '', ' ', ',', ', ', '-', '|', '::', "\n", 'é', '日本';
my @ws    = pairs-of(@words, @seps);
my @two   = pairs-of(@words, @words);

# Whether the code dies with an exception of the type.
sub dies-with(&code, $type) { my $r = try code(); my $e = $! // ($r ~~ Failure ?? $r.exception !! Nil); $e ~~ $type }


# ---- join ----

law 'join has the characters of the parts and of the separators between', @ws, -> @a, $sep {
    equal(@a.join($sep).chars, @a.map(*.chars).sum + $sep.chars * (0 max @a.elems - 1)) };
law 'join with no separator is concatenation',   @words, -> @a { same-str(@a.join, [~] @a) && same-str(@a.join, @a.join('')) };
law 'join is the parts with the separator before each but the first', @ws, -> @a, $sep {
    same-str(@a.join($sep), @a ?? @a[0] ~ @a.skip.map({ $sep ~ $_ }).join !! '') };
law 'split undoes join',                         @ws.grep({ .[1].chars && .[0].elems && !.[0].first(*.contains(.[1])) }).list, -> @a, $sep {
    alike(@a.join($sep).split($sep).List, @a.List) };
law 'join of a concatenation',                   triples-of(@words, @words, @seps), -> @a, @b, $sep {
    same-str((|@a, |@b).join($sep), (@a && @b) ?? @a.join($sep) ~ $sep ~ @b.join($sep) !! @a.join($sep) ~ @b.join($sep)) };
law 'the sub and the method agree',              @ws, -> @a, $sep {
    ('join' => same-str(join($sep, @a), @a.join($sep)), 'of a slip' => same-str(join($sep, |@a), @a.join($sep)),
     'of a List' => same-str(@a.List.join($sep), @a.join($sep)), 'of a Seq' => same-str(@a.Seq.join($sep), @a.join($sep))) };
law 'join gives a Str',                          @ws, -> @a, $sep { @a.join($sep) ~~ Str && @a.join ~~ Str };
law 'join turns each element into a string',     @lists, -> @a {
    ('ints' => same-str(@a.join(','), @a.map(~*).join(',')), 'mixed' => same-str((|@a, 1.5, 'x', True).join('|'), (|@a.map(~*), '1.5', 'x', 'True').join('|')),
     'separator' => same-str(@a.join(0), @a.map(~*).join('0'))) };
law 'join of one element is its string, of nothing the empty string', @seps, -> $sep {
    same-str(('x',).join($sep), 'x') && same-str(().join($sep), '') && same-str(42.join($sep), '42') && same-str('abc'.join($sep), 'abc') };
law 'join of the characters is the string',      strings(:n(80)).eager.List, -> $s { same-str($s.comb.join, $s) };
law 'join of the reverse is the reverse of the parts', @ws, -> @a, $sep {
    same-str(@a.reverse.join($sep).flip, @a.map(*.flip).join($sep.flip)) };
law 'the string of a list is its join with spaces', @words, -> @a { same-str(@a.Str, @a.join(' ')) && same-str("@a[]", @a.join(' ')) && same-str(~@a, @a.join(' ')) };
law 'join goes into a list inside with spaces',  @two, -> @a, @b {
    same-str((@a.List, @b.List).join('|'), @a.join(' ') ~ '|' ~ @b.join(' ')) };
law 'join of a range',                           pairs-of((-5 .. 5).list, (-5 .. 5).list), -> $a, $b { same-str(($a .. $b).join(','), ($a .. $b).List.join(',')) };

# ---- end and elems ----

law 'end is one less than elems',                @lists, -> @a { equal(@a.end, @a.elems - 1) && equal(end(@a), @a.end) && equal(@a.List.end, @a.end) };
law 'end is the index of the tail',              @lists.grep(*.elems).list, -> @a { same(@a[@a.end], @a.tail) && same(@a[*-1], @a[@a.end]) };
law 'a list in numeric context is its length',   @lists, -> @a { equal(+@a, @a.elems) && equal(elems(@a), @a.elems) && equal(@a.Int, @a.elems) && same(?@a, @a.elems > 0) };
law 'end of a concatenation',                    pairs-of(@lists, @lists), -> @a, @b { equal((|@a, |@b).end, @a.end + @b.end + 1) };
law 'end of one value is 0',                     (-5 .. 5).list, -> $x { equal($x.end, 0) && equal(end($x), 0) && equal($x.elems, 1) };
law 'end follows push and pop',                  @lists, -> @a { my @b = @a; @b.push(1); my $e = @b.end; @b.pop; equal($e, @a.end + 1) && equal(@b.end, @a.end) };

# ---- making a list ----

law 'list and List.new make a List of their arguments', @lists, -> @a {
    ('list' => alike(list(|@a), @a.List), 'List.new' => alike(List.new(|@a), @a.List), 'type' => list(|@a) ~~ List && list(|@a) !~~ Array,
     'elems' => equal(+list(|@a), @a.elems), '.list' => alike(@a.List.list, @a.List)) };
law 'a List cannot be assigned into',            @lists.grep(*.elems).list, -> @a { my $l = @a.map(* + 0).List;
    dies-with({ $l[0] = 99 }, Exception) && alike($l, @a.List) };
law 'a variable declared is List holds a List',  @lists, -> @a { my @l is List = |@a;
    @l ~~ List && @l !~~ Array && alike(@l, @a.List) && equal(+@l, @a.elems) };
law 'a comma makes a list of one',               (-5 .. 5).list, -> $x { alike(($x,), List.new($x)) && equal(($x,).elems, 1) && ($x) === $x };
law 'an Array and a List of the same elements',  @lists, -> @a {
    ('==' => ?(@a.List == @a.Array), 'eqv elements' => alike(@a.Array.List, @a.List), 'not eqv' => !(@a.List eqv @a.Array), 'round trip' => alike(@a.List.Array.List, @a.List)) };

# ---- are ----

my @ints  = lists-of(ints(:n(20)), :n(60), :max(5)).grep(*.elems).list;
my @rats  = lists-of(rats(:n(20)), :n(60), :max(5)).grep(*.elems).list;
my @strs  = lists-of(words-domain(:n(20)).eager.List, :n(60), :max(5)).grep(*.elems).list;
law 'are of values of one type is that type',    pairs-of(@ints, @strs, :n(120)), -> @i, @s {
    ('Int' => @i.are === Int, 'Str' => @s.are === Str, 'Rat' => @i.map(* / 3 + 0.5).are === Rat, 'Num' => @i.map(*.Num).are === Num, 'Bool' => @i.map(* > 0).are === Bool) };
law 'are of mixed numbers is Real, with strings Cool', triples-of(@ints, @rats, @strs, :n(120)), -> @i, @r, @s {
    ('Real' => (|@i, |@r).are === Real, 'Real with Num' => (|@i, 1e0).are === Real, 'Cool' => (|@i, |@s).are === Cool, 'Cool with a list' => (|@i, (1, 2)).are === Cool,
     'Numeric' => (|@i, 1i).are === Numeric, 'Any' => (|@i, Date.new(2026, 12, 19)).are === Any, 'Mu' => (|@i, Mu.new).are === Mu) };
law 'every element is of the type are gives',    triples-of(@ints, @rats, @strs, :n(120)), -> @i, @r, @s {
    so (|@i, |@r).all ~~ (|@i, |@r).are and so (|@i, |@s).all ~~ (|@i, |@s).are and so (|@r, |@s, 1e0).all ~~ (|@r, |@s, 1e0).are };
law 'are does not depend on the order',          pairs-of(@ints, @strs, :n(120)), -> @i, @s { (|@i, |@s).are === (|@s, |@i).are && (|@i, 1.5).reverse.are === (|@i, 1.5).are };
law 'are of an allomorph list is the type of the plain values', @ints, -> @i {
    (|@i, <42>).are === Int && (|@i, <4.2>).are === Real && (<a b>.Slip, <42>).are === Str };
law 'are of nothing is Nil, of type objects their common type', [1], -> $ { ().are === Nil && (Int, Rat, Num).are === Real && (Int, Str).are === Cool && (Int, Int).are === Int };
law 'are with a type says whether all are of it', pairs-of(@ints, @strs, :n(120)), -> @i, @s {
    ('Int' => @i.are(Int) === True, 'Cool' => (|@i, |@s).are(Cool) === True, 'not Int' => (|@i, |@s).are(Int).so === False) };

law 'join takes an item as one element, undefined ones as the empty string, and nothing at all', pairs-of(lists-of((1, 'a', '', Any, Mu, Int, Str, 2.5), :n(80), :max(5)), @seps), -> @a, $sep { my $want = ''; for ^@a -> $i { $want ~= $sep if $i; $want ~= @a[$i].defined ?? ~@a[$i] !! '' }; my @d = @a.grep(*.defined).map(~*); my $spaced = ''; $spaced ~= ($_ ?? ' ' !! '') ~ @d[$_] for ^@d;
    ('method' => same-str((quietly @a.join($sep)), $want), 'sub' => same-str((quietly join($sep, @a)), $want), 'an item' => same-str(join($sep, $[@d]), $spaced), 'a list in an item' => same-str(join($sep, $(@d.List)), $spaced), 'an item among others' => same-str(join($sep, 'x', $[@d], 'y'), 'x' ~ $sep ~ $spaced ~ $sep ~ 'y'), 'no arguments' => same-str(join(), ''), 'only a separator' => same-str(join($sep), '')) };
law 'a variable declared is List refuses a second assignment, and keeps what it has', (|(((1, 2, 3), (4, 5, 6)),), |pairs-of(@lists.grep(*.elems).List, @lists, :n(60))).List, -> @a, @b { my @l is List = |@a.map(* + 0); my $e = exception-of({ @l = |@b }); $e ~~ X::Assignment::RO && alike(@l.List, @a.List) };
my class Ztr is Str { }
my role Plain { }
my class Has does Plain { }
my @common = ((1, 2, <42e0>), Real), ((<1e0>, <2e0>), NumStr), ((1, <42>), Int), ((1, <42.0>), Real), ((1.5, <2.5>), Rat), (('a', <42>), Str), (('a', <4.2>), Str), ((1, 2e0), Real), ((1, 2.5, <1e0>), Real), ((Int, Cool, Rat, Num), Cool), ((Int, Int), Int), ((Cool, 1), Cool), ((Int, Any), Any), ((Int, Mu), Mu), ((1, Mu.new), Mu), ((Real, 1), Real),
    (('foo', Ztr.new(value => 'bar')), Str), ((Ztr.new(value => 'x'), Ztr.new(value => 'y')), Ztr), ((Ztr, 1), Cool), ((Numeric, 42), Numeric), ((Numeric, 42, 2.5), Numeric), ((1, Numeric), Numeric), ((Plain, Has.new), Plain), ((True, 1), Int), ((True, False), Bool), ((1, (1, 2)), Cool), ((1, Date.new(2020, 1, 1)), Any), ((Has.new, Has), Has);
law 'are: the nearest type above allomorphs, type objects, subclasses and roles', @common, -> (@l, Mu $type) { my @r = @l.reverse; @l.are === $type && @r.are === $type && (|@l, @l[0]).are === $type };

done-laws;
