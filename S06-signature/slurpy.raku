# Laws behind roast/S06-signature/slurpy-params.t, slurpy-and-interpolation.t, multidimensional.t, passing-arrays.t and passing-hashes.t
# Not covered: slurpy-blocks.t (its `foo():{ ... }` is implemented nowhere; Roast skips it)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ints   = small-ints(:max(9));
my @lists  = int-lists;
my @two    = pairs-of(@lists, @lists, :n(150));

# Trees of lists: an Int, or a list of trees. No containers inside, so *@ flattens them all.
sub a-tree($depth) { $depth && rnd(3) ?? (^rnd(4)).map({ a-tree($depth - 1) }).eager.List !! rnd(10) }
my @trees = (^120).map({ (^rnd(5)).map({ a-tree(3) }).eager.List.item }).eager.List;
sub leaves($t) { $t ~~ Int ?? ($t,) !! $t.map({ |leaves($_) }).List }

law '*@ flattens every list, **@ none', @trees, -> @t {
    my sub flat-slurpy(*@a) { @a }
    my sub lol(**@a)        { @a }
    ('*@' => alike(flat-slurpy(|@t).List, leaves(@t.List)), 'one argument' => alike(flat-slurpy(@t.List).List, leaves(@t.List)),
     '**@' => alike(lol(|@t).List, @t.List), '**@ one argument' => equal(lol(@t.List).elems, 1)) };
law '+@ takes one list apart and leaves more than one as they are', @trees, -> @t {
    my sub one(+@a)   { @a }
    my sub bare(+a)   { a }
    ('one list' => alike(one(@t.List).List, @t.List), 'two lists' => equal(one(@t.List, @t.List).elems, 2), 'items' => @t.elems == 1 || alike(one(|@t).List, @t.List),
     '+a' => equal(bare(@t.List).elems, @t.elems) && equal(bare(@t.List, 1).elems, 2)) };
law 'an itemized list is one argument for *@ and for +@', @lists, -> @l {
    my sub flat-slurpy(*@a) { @a.elems }
    my sub one(+@a)         { @a.elems }
    equal(flat-slurpy($(@l)), 1) && equal(one($(@l)), 1) && equal(flat-slurpy($(@l), |@l), 1 + @l) };
law '+@ treats a range, a Seq, an array and a list alike', (0 .. 10).list, -> $n {
    my sub one(+@a) { @a.List }
    my $want = (1 .. $n).List;
    ('range' => alike(one(1 .. $n), $want), 'Seq' => alike(one((1 .. $n).map(*.self)), $want), 'array' => alike(one([1 .. $n]), $want), 'with another' => equal(one(1 .. $n, 4).elems, 2)) };
law '+@ makes a Seq a List; +a hands the Seq itself on', (0 .. 10).list, -> $n {
    my sub listed(+@a) { @a }
    my sub bare(+a)    { a }
    my \l = listed((1 .. $n).grep(* > 0));
    ('List' => l.WHAT === List, 'twice' => alike((|l, |l), (|(1 .. $n), |(1 .. $n))), 'Seq' => bare((1 .. $n).grep(* > 0)).WHAT === Seq) };

law 'a flattened argument list is the arguments themselves', @two, -> @a, @b {
    my sub f(*@x) { @x.elems }
    my sub g(|c)  { c.list.elems }
    ('*@' => equal(f(|@a, 0, |@b), @a + 1 + @b), '|c' => equal(g(|@a, 0, |@b), @a + 1 + @b), 'one list' => equal(g(@a, @b), 2)) };
law 'positionals are filled before the slurpy', @lists, -> @l {
    my sub f($p, $q = 'none', *@rest) { "$p|$q|@rest.join(',')" }
    my &call = { f(|@l) };
    @l ?? same-str(call(), "@l[0]|{@l[1] // 'none'}|{@l.skip(2).join(',')}") !! throws-a(&call) };
law 'a sub given with its arguments is called with just those', @two.head(80).list, -> @a, @b {
    my sub invoke(&f, *@args) { f(|@args) }
    my sub through(&f, |c)    { f(|c) }
    ('sum' => equal(invoke({ @_.sum }, |@a, |@b), @a.sum + @b.sum), 'exact' => equal(invoke(-> $x, $y { $x - $y }, 7, 2), 5),
     'capture' => equal(through(-> $x, :$y { $x - $y }, 7, :y(2)), 5), 'too many' => throws-a({ invoke(-> $x { $x }, 1, 2) })) };
law '**@ with ; between the lists, and with commas', @two, -> @a, @b {
    my sub f(**@l) { @l.map(*.List).List }
    ('comma' => alike(f(@a, @b), (@a.List, @b.List)), ';' => alike(f(@a; @b).map(*.flat.List).List, (@a.List, @b.List))) };
law 'slurpy scalars take the first items of the flattened list', @lists.grep(* > 1).list, -> @l {
    my sub f(*$a, *$b, *@r) { "$a $b {@r.join(',')}" }
    same-str(f(|@l), "@l[0] @l[1] {@l.skip(2).join(',')}") };
law 'a slurpy array is the own one of the call', @lists, -> @l {
    my sub f(*@a) { @a.push(0); @a[0] = 'changed'; @a.elems }
    my @mine = @l;
    ('elems' => equal(f(@mine), @l + 1), 'the array passed' => alike(@mine, [|@l])) };
law 'slurpy and junctions: the junction is one argument', @lists.grep(*.elems).list, -> @l {
    my $calls = 0;
    my sub f(*@a) { $calls++; @a.elems }
    my multi g(*@a) { $calls++; @a.elems }
    equal(f(any(@l)), 1) && equal(g(any(@l)), 1) && equal($calls, 2) };
law 'a slurpy given an endless list stays lazy', (0 .. 20).list, -> $n {
    my sub f(*@a) { @a }
    f($n .. Inf).is-lazy && equal(f($n .. Inf)[$n], 2 * $n) && f($n … ∞).is-lazy === True && (-> *@a { @a.is-lazy })(1…∞) === True };
law 'a slurpy hash cannot take positionals nor a slurpy array names', @lists.grep(*.elems).list, -> @l {
    my sub h(*%h) { 1 }
    my sub a(*@a) { 1 }
    throws-a({ h(|@l) }) && throws-a({ a(:name(@l)) }) };
law 'long flattened argument lists arrive whole', (0, 1, 255, 256, 257, 1000, 5000, 20000), -> $n {
    my sub f(*@a) { @a.elems }
    my sub g(|c)  { c.list.elems }
    equal(f(|(2 xx $n)), $n) && equal(g(1, |(2 xx $n)), $n + 1) };

# Arrays and hashes as ordinary parameters.
law 'an @ parameter is the array that was passed, whatever kind of list', @lists, -> @l {
    my sub elems(@a) { @a.elems }
    my sub through(@a) { elems(@a) }
    my sub change(@a) { @a.push(99) }
    my @mine = @l;
    change(@mine);
    ('array' => equal(elems(@l), +@l), 'List' => equal(elems(@l.List), +@l), 'Seq' => equal(elems(@l.map(*.self)), +@l), 'range' => equal(elems(^@l.elems), +@l),
     'through another sub' => equal(through(@l), +@l), 'the same array' => equal(+@mine, @l + 1)) };
law 'a Seq for an @ parameter is kept as a list, to be read twice', @lists, -> @l {
    my sub f(@a) { (|@a, |@a).List }
    my sub p(Positional $a) { (|$a, |$a).List }
    alike(f(@l.map(*.self)), (|@l, |@l)) && alike(p(@l.map(*.self)), (|@l, |@l)) };
law 'a value that is no list is refused by an @ parameter, one that is no hash by a % one', @ints, -> $x {
    my sub a(@a) { 1 }
    my sub h(%h) { 1 }
    ('@' => throws-a({ a($x) }), '%' => throws-a({ h($x) }), 'two for one %' => throws-a({ h($x, $x) }), '% takes a pair' => equal(h((k => $x)), 1)) };
law 'a % parameter is the hash that was passed', @lists, -> @l {
    my %h = @l.kv.map(-> $i, $v { "k$i" => $v });
    my sub change(%p) { %p<new> = 1; %p }
    my $same = change(%h) === %h;
    ('elems' => equal(+%h, @l + 1), 'same' => $same) };

law 'arguments written one by one arrive one by one', ((1,), (1, 2, 5), (1, 2, 3), (7, 8), ('a', 'b', 'c', 'd')), -> *@args {
    my sub f(*@a) { (@a.elems, @a.join('|'), ~@a[0]) }
    my $text = @args.map(*.raku).join(', ');
    alike(EVAL("f($text)"), (+@args, @args.join('|'), ~@args[0])) };

law 'a sub and a multi with a slurpy array are called once for a junction', (3|4|5, 1|2, 1 & 2 & 3, 1 ^ 2, none(1, 2)).map({ [$_] }).List, -> $in {
    my $calls = 0;
    my sub f(*@a)   { $calls++ }
    my multi g(*@a) { $calls++ }
    f($in[0]); my $sub = $calls; g($in[0]);
    equal($sub, 1) && equal($calls, 2) };

done-laws;
