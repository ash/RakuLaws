# Laws behind roast/S09-typed-arrays/arrays.t
# Not covered: the parts Roast skips or marks todo for Rakudo (typed .values and .keys, `our Int @a`, untyped rows into Array of Int)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @lists = int-lists(:n(80));
my @wrong = ('a', 1.5, 2e0, True.Str, [1, 2]).List;

# With values of the right type, a typed array is the plain array.
my @ops = (^100).map({ (one-of(@lists), (^(1 + rnd(8))).map({ (one-of(<push unshift append prepend pop shift store splice>), rnd(9), rnd(50)) }).eager.List) }).List;
sub play(@a, $ops) { for $ops.list -> ($op, $i, $v) { given $op {
    when 'push' { @a.push($v) }; when 'unshift' { @a.unshift($v) }; when 'append' { @a.append($v, $v + 1) }; when 'prepend' { @a.prepend($v, $v + 1) }
    when 'pop' { @a.pop if @a }; when 'shift' { @a.shift if @a }; when 'store' { @a[$i min @a.elems] = $v }; when 'splice' { @a.splice($i min @a.elems, 1, $v, $v) } } } }
law 'a run of operations on a typed array gives what it gives on a plain one', @ops, -> $l, $ops { my Int @t = $l.list; my @p = $l.list; play(@t, $ops); play(@p, $ops); alike(@t.List, @p.List) };
law 'of is the element type, however it was declared', [1], -> $ { my Int @a; my @b of Int; my @c is Array[Int]; my @p; my Array of Int @n;
    ('my Int @a' => @a.of === Int, 'of Int' => @b.of === Int, 'is Array[Int]' => @c.of === Int, 'plain' => @p.of === Mu, 'nested' => @n.of === Array[Int], 'same type' => @a.WHAT === @b.WHAT, 'not that of a plain one' => @a.WHAT !=== @p.WHAT) };
law 'a typed array is an Array, and Positional of its type and of what that is', @lists, -> $l { my Int @a = $l.list; @a ~~ Array && @a ~~ Positional[Int] && @a ~~ Positional[Cool] && @a ~~ Array[Int] && @a !~~ Positional[Str] && $l.Array !~~ Positional[Int] };

# The wrong type is refused wherever it comes in, and the array is left as it was where one element was asked for.
law 'a value of another type is refused by every way in', @wrong, -> $x { my Int @a = 1, 2, 3;
    ('element' => throws-a({ @a[1] = $x }, X::TypeCheck), 'slice' => throws-a({ @a[0, 1] = $x, $x }, X::TypeCheck), 'push' => throws-a({ @a.push($x) }, X::TypeCheck), 'unshift' => throws-a({ @a.unshift($x) }, X::TypeCheck),
     'append' => throws-a({ @a.append($x, $x) }, X::TypeCheck), 'splice' => throws-a({ @a.splice(0, 1, 'x') }, X::TypeCheck), 'bind' => throws-a({ @a[0] := $x }), 'past the end' => throws-a({ @a[@a.elems] = $x }, X::TypeCheck),
     'list' => throws-a({ my Int @b = 1, $x }, X::TypeCheck)) };
law 'a refused assignment to an element changes nothing', @wrong, -> $x { my Int @a = 1, 2, 3; try { @a[1] = $x }; try { @a[0] := $x }; alike(@a.List, (1, 2, 3)) };
law 'the exception says what was got and what was wanted', @wrong, -> $x { my Int @a; my $e = exception-of { @a[0] = $x }; $e ~~ X::TypeCheck && $e.expected === Int && $e.got === $x };
law 'a subset as the element type checks every write', (-3 .. 15).list, -> $n { my subset Y of Int where 1 .. 10; my Y @y; my $ok = 1 <= $n <= 10; my $v = $n;
    ('push' => ?(try { @y.push($v); True }) === $ok, 'store' => ?(try { @y[0] = $v; True }) === $ok, '++' => do { my Y @z = ($n max 1) min 10; my $was = @z[0]; my $r = ?(try { @z[0]++; True }); $r === ($was < 10) }) };

# Elements that are not there.
law 'the elements not given are the type object', pairs-of((0 .. 8).list, (1 .. 9).list, :n(40)), -> $i, $v { my Int @a; @a[$i] = $v; my Int @b = 1, 2, 3; @b[1]:delete;
    ('holes' => so((^$i).map({ @a[$_] === Int }).all), 'map' => so(@b.map({ $_ ~~ Int }).all) && @b[1] === Int, 'past the end' => @a[$i + 1] === Int, '++' => do { @a[$i + 2]++; @a[$i + 2] === 1 }) };
law 'gist and raku show the type objects', (0 .. 6).list, -> $i { my Int @a; @a[$i]++; ('gist' => same-str(@a.gist, '[' ~ ('(Int) ' x $i) ~ '1]'), 'raku' => same-str(@a.raku, 'Array[Int].new(' ~ ('Int, ' x $i) ~ '1)')) };
law '.raku evaluates to an equal array of the same type', @lists.head(30).List, -> $l { my Int @a = $l.list; my \b = EVAL(@a.raku); ('type' => b.of === Int, 'equal' => ?(b eqv @a)) };

# Copies and passing about.
law 'a plain array takes the elements of a typed one, not its type', @lists, -> $l { my Int @a = $l.list; my @p = @a; my Int @b = @a; @p.push('x');
    ('plain' => @p.of === Mu && equal(@p.elems, $l.elems + 1), 'typed' => alike(@b.List, $l.List), 'clone' => @a.clone.of === Int, 'bound' => do { my @x := @a; @x.of === Int && throws-a({ @x.push('x') }) }) };
law 'a plain array is taken by a typed one when all its elements fit', @lists, -> $l { my @p = $l.list; my Int @a = @p; my @q = |$l, 'x'; alike(@a.List, $l.List) && throws-a({ my Int @b = @q }, X::TypeCheck) };
law 'binding an element to a variable', (-5 .. 5).list, -> $n { my Int @a = 1, 2, 3; my Int $x = $n; @a[1] := $x; $x = 9; my $seen = @a[1]; @a[1] = 7; my Str $s = 'a'; equal($seen, 9) && equal($x, 7) && throws-a({ @a[0] := $s }) };
law 'a parameter or a return type asks for the type of the array, not of what is in it', @lists, -> $l { my sub f(Int @x) { @x.elems }; my sub typed(--> Positional[Int]) { my Int @r = $l.list; @r }; my sub plain(--> Positional[Int]) { my @r = $l.list; @r };
    my sub wide(--> Positional[Numeric]) { my Int @r = $l.list; return @r }; my Int @a = $l.list; my @p = $l.list;
    ('typed argument' => equal(f(@a), $l.elems), 'plain argument' => throws-a({ f(@p) }), 'typed return' => alike(typed().List, $l.List), 'plain return' => throws-a({ plain() }), 'a wider type' => alike(wide().List, $l.List)) };
law 'arrays of typed arrays keep the types of the rows', @lists, -> $l { my Array[Int] @n; my Int @r = $l.list; @n.push(@r); my @q := Array[Array[Int]].new(@r.item, @r.item);
    ('row' => @n[0].of === Int && alike(@n[0].List, $l.List), 'inner check' => throws-a({ @n[0].push('x') }), 'outer check' => throws-a({ @n.push(8) }), 'new' => equal(@q.elems, 2) && @q[1].WHAT === Array[Int]) };

# The same for each way to declare one.
my @declared = ('my Int @a', { my Int @a = 1, 2, 3; @a }), ('my @a of Int', { my @a of Int = 1, 2, 3; @a }), ('Array[Int].new', { Array[Int].new(1, 2, 3) });
law 'a slice takes values of the type and refuses others', pairs-of(@declared, @wrong, :n(15)), -> $d, $bad { my @a := $d[1]().self; my @b := $d[1]().self; ('given back' => alike((@a[0, 2] = 5, 6).List, (5, 6)), 'stored' => alike(@a.List, (5, 2, 6)), 'another type' => throws-a({ @b[0, 2] = $bad, $bad }, X::TypeCheck)) };
law 'unshift, push and their relatives give back the array itself', pairs-of(@declared, (-3 .. 3).list), -> $d, $n { my sub does($name, $want) { my @a := $d[1]().self; my $r := @a."$name"($n); $name => $r === @a && alike($r.List, $want.List) }
    (does('unshift', ($n, 1, 2, 3)), does('prepend', ($n, 1, 2, 3)), does('push', (1, 2, 3, $n)), does('append', (1, 2, 3, $n))) };
law 'the values of a typed array are taken by one of the same type', @lists, -> $l { my Int @a = $l.list; my Int @b; my Str @s; @b = @a.values; ('.values' => alike(@b.List, $l.List), '.map' => do { @b = @a.map(*.self); alike(@b.List, $l.List) }, 'another type' => !$l || throws-a({ @s = @a.values; 1 }, X::TypeCheck)) };
my @hashes = (^40).map({ (^rnd(5)).map(-> $ { my %h = (^rnd(3)).map(-> $ { (<x y z>[rnd(3)] => rnd(9)) }); $%h }).eager.List }).List;
law 'an array of Hash keeps each hash as one element, and is returned as such', @hashes, -> $l { my sub made(--> Array[Hash]) { my Hash @r = $l.list }; my @a := made(); ('type' => @a.of === Hash && @a ~~ Array[Hash], 'elems' => equal(@a.elems, $l.elems), 'hashes' => so((^$l.elems).map({ @a[$_] eqv $l[$_] }).all), 'as .new' => @a eqv Array[Hash].new(|$l)) };
law 'the types of two typed arrays are one when their elements have one type', pairs-of((^5).list, (^5).list), -> $i, $j { my sub one($k) { my @a of Int; my @b of Str; my @c of Num; my @d of Array; my @e; (@a, @b, @c, @d, @e)[$k] }; (one($i).WHAT =:= one($j).WHAT) === ($i == $j) };

done-laws;
