# Laws behind roast/S09-multidim/assign.t and decl.t
# S02-types/shaped.raku has the plain laws of shape, bounds and filling; these are the rest.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @dims = (1 .. 4).list;
my @rc   = pairs-of(@dims, @dims, :n(60));
# A shape and a list of rows of any lengths, some of which do not fit it.
# The first, a row that is too wide, comes very often: Rakudo takes it after some 200 times.
my @jagged = (|((4, 1, ((95, 61),)) xx 600), |(^150).map({ my ($r, $c) = 1 + rnd(4), 1 + rnd(4); ($r, $c, (^rnd($r + 2)).map({ (^rnd($c + 2)).map({ 1 + rnd(99) }).eager.List }).eager.List) })).List;
sub rows($r, $c) { (^$r).map(-> $i { (^$c).map({ $i * 10 + $_ + 1 }).List }).List }

law 'rows that fit are stored, and what they leave out stays undefined; rows that do not fit are refused', @jagged, -> $r, $c, $rows { my @a[$r; $c]; my $fits = $rows.elems <= $r && so($rows.map(*.elems <= $c).all);
    my $e = exception-of { @a = $rows.list; 1 };
    $fits ?? ('lives' => !$e.defined, 'cells' => so((^$r X ^$c).map(-> ($i, $j) { (@a[$i; $j] // 0) == (($rows[$i] // ())[$j] // 0) }).all)) !! ('refused' => $e.defined,) };
law 'the same for a native array, where what is left out is 0', @jagged, -> $r, $c, $rows { my int @a[$r; $c]; my $fits = $rows.elems <= $r && so($rows.map(*.elems <= $c).all);
    my $e = exception-of { @a = $rows.list; 1 };
    $fits ?? ('lives' => !$e.defined, 'cells' => so((^$r X ^$c).map(-> ($i, $j) { @a[$i; $j] == (($rows[$i] // ())[$j] // 0) }).all)) !! ('refused' => $e.defined,) };
law 'a flat list cannot be assigned to two dimensions', @rc, -> $r, $c { my @a[$r; $c]; my int @n[$r; $c];
    ('object' => throws-a({ @a = 1 .. $r * $c; 1 }, X::Assignment::ToShaped), 'native' => throws-a({ @n = 1 .. $r * $c; 1 }, X::Assignment::ToShaped)) };
law 'a shaped array can be assigned to one of the same shape only', triples-of(@rc, @rc, [1], :n(100)), -> $p, $q, $ { my ($r, $c) = $p.list; my ($s, $d) = $q.list; my @a[$r; $c] = rows($r, $c); my @b[$s; $d]; my $e = exception-of { @b = @a; 1 };
    ($r, $c) eqv ($s, $d) ?? ('lives' => !$e.defined, 'copied' => alike(@b.values.List, @a.values.List)) !! ('refused' => $e ~~ X::Assignment::ArrayShapeMismatch,) };
law 'native and object arrays of one shape can be assigned to each other', @rc, -> $r, $c { my @a[$r; $c] = rows($r, $c); my int @n[$r; $c] = @a; my @b[$r; $c] = @n; my int @m[$r; $c] = @n;
    ('to native' => alike(@n.values.List, @a.values.List), 'and back' => alike(@b.values.List, @a.values.List), 'native to native' => alike(@m.values.List, @n.values.List)) };
law 'an assignment copies: changing the copy leaves the first alone', @rc, -> $r, $c { my @a[$r; $c] = rows($r, $c); my @b[$r; $c] = @a; @b[0; 0] = 'x'; equal(@a[0; 0], 1) && @b[0; 0] eq 'x' };
law 'a typed shaped array takes its type only', @rc, -> $r, $c { my Str @a[$r; $c] = rows($r, $c).map(*.map(~*).List); my Int @b[$r; $c] = rows($r, $c); my $bad = 'x';
    ('Str' => alike(@a.values.List, rows($r, $c).map(*.list.Slip).map(~*).List), 'Int' => alike(@b.values.List, rows($r, $c).map(*.list.Slip).List), 'refuses' => throws-a({ @b[0; 0] = $bad }), 'kept' => equal(@b[0; 0], 1)) };
law 'one dimension: a shorter list leaves the rest undefined, or 0', pairs-of((1 .. 8).list, (0 .. 8).list, :n(80)), -> $n, $k { my $m = $k min $n; my @a[$n] = 1 .. $m; my int @i[$n] = 1 .. $m;
    ('object' => equal(@a.grep(*.defined).elems, $m), 'native' => alike(@i.List, (|(1 .. $m), |(0 xx $n - $m)).List)) };

# Declarations.
law 'an array declared without a shape says (*,)', [1], -> $ { my @a; my Int @b; my int @c; my str @d; so((@a, @b, @c, @d).map({ .shape.elems == 1 && .shape[0] ~~ Whatever }).all) };
law 'a comma in the declaration is a semicolon', @rc, -> $r, $c { my @a[$r, $c]; my @b[$r; $c]; alike(@a.shape, @b.shape) && alike(@a.shape, ($r, $c)) };
law 'the dimensions may be computed', @rc, -> $r, $c { my @a[$r + 1; $c * 2]; my int @b[$r + 1]; ('object' => alike(@a.shape, ($r + 1, $c * 2)), 'native' => alike(@b.shape, ($r + 1,))) };
law 'elems is the first dimension, and the cells are the product', triples-of(@dims, @dims, @dims, :n(40)), -> $x, $y, $z { my @a[$x; $y; $z]; my int @n[$x; $y; $z];
    ('elems' => equal(@a.elems, $x) && equal(@n.elems, $x), 'cells' => equal(@a.keys.elems, $x * $y * $z) && equal(@n.values.elems, $x * $y * $z), 'end' => equal(@a.end, $x - 1)) };
law 'a shaped attribute gives each object its own array', (1 .. 9).list, -> $v { my class C { has @.a[3, 2] }; my $x = C.new; my $y = C.new; $x.a[2; 1] = $v;
    ('shape' => alike($x.a.shape, (3, 2)), 'stored' => equal($x.a[2; 1], $v), 'own' => !$y.a[2; 1].defined, 'bounds' => throws-a({ $x.a[3; 1] = 1 }) && throws-a({ $x.a[1; 2] = 1 })) };

law 'a native shaped array can be assigned to one of the same shape only', (((2, 3), (2, 3), 1), ((2, 3), (2, 2), 1), ((2, 3), (2, 4), 1), ((2, 3), (3, 3), 1), |triples-of(@rc, @rc, [1], :n(100))).List, -> $p, $q, $ { my ($r, $c) = $p.list; my ($s, $d) = $q.list; my int @a[$r; $c] = rows($r, $c); my int @b[$s; $d]; my $e = exception-of { @b = @a; 1 }; my $f = exception-of { my int @n[$s; $d] = @a; 1 };
    ($r, $c) eqv ($s, $d) ?? ('lives' => !$e.defined && !$f.defined, 'copied' => alike(@b.values.List, @a.values.List)) !! ('refused' => $e ~~ X::Assignment::ArrayShapeMismatch, 'in a declaration' => $f ~~ X::Assignment::ArrayShapeMismatch) };
law 'the elems of a shaped attribute are its first dimension', [1], -> $ { my class C { has @.a[3, 2]; has int @.n[4; 2] }; my $x = C.new; equal($x.a.elems, 3) && alike($x.a.shape, (3, 2)) && equal($x.n.elems, 4) };

done-laws;
