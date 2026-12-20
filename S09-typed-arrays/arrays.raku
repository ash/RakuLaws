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

# Every way to declare one, and every way to fill it, with the values and the ranges Roast uses.
my %ways = 'my Int @x' => { my Int @x; @x }, 'my @x of Int' => { my @x of Int; @x }, 'is Array[Int]' => { my @x is Array[Int]; @x }, 'Array[Int].new' => { Array[Int].new };
law 'each way to fill a typed array gives its elements', %ways.keys.sort.List, -> $w { my &made = %ways{$w}; my sub got(&do) { my @x := made().self; my $r := do(@x); (@x.List, $r) }
    ('= list' => alike(got(-> @x { @x = 1, 2, 3 })[0], (1, 2, 3)), '= range' => alike(got(-> @x { @x = 1 .. 3 })[0], (1, 2, 3)), 'push' => alike(got(-> @x { @x = 1 .. 3; @x.push: 3, 4 })[0], (1, 2, 3, 3, 4)), 'unshift' => alike(got(-> @x { @x = 1 .. 3; @x.unshift: 3 })[0], (3, 1, 2, 3)),
     'slice' => do { my @x := made().self; @x[0, 2] = 2, 3; @x[0] === 2 && @x[1] === Int && @x[2] === 3 && equal(@x.elems, 3) }, 'pop' => do { my ($l, $r) = got(-> @x { @x = 2, 3, 4; @x.pop }); alike($r, 4) && alike($l, (2, 3)) }, 'VAR.of' => do { my @x := made().self; @x.VAR.of === Int && @x.of === Int }, 'gist of the type' => so(made().WHAT.gist ~~ /Array/)) };
law 'initialized in the declaration, by a list or a range', [1], -> $ { my Int @a = 1, 2, 3; my Int @b = 1 .. 3; my @c of Int = 1 .. 3; my Str @d = <foo bar baz>; ('list' => alike(@a.List, (1, 2, 3)), 'range' => alike(@b.List, (1, 2, 3)), 'of' => alike(@c.List, (1, 2, 3)), 'Str' => alike(@d.List, ('foo', 'bar', 'baz')) && alike(@d.keys.List, (0, 1, 2))) };

# Arrays of arrays.
my %rows = 'my Array @x' => { my Array @x; @x }, 'my @x of Array' => { my @x of Array; @x };
law 'an array of Array takes arrays, and refuses numbers by every way in', %rows.keys.sort.List, -> $w { my &made = %rows{$w}; my @wrong = 1, 2, 3; my sub no(&do) { my @x := made().self; throws-a({ do(@x); 1 }, X::TypeCheck) }; my @y := made().self; @y = [1, 2], [3, 4];
    ('of' => @y.of === Array && @y.VAR.of === Array, 'an array' => no(-> @x { @x = @wrong }), 'a range' => no(-> @x { @x = 1 .. 3 }), 'push' => no(-> @x { @x.push: 3, 4 }), 'unshift' => no(-> @x { @x.unshift: 3 }), 'slice' => no(-> @x { @x[0, 2] = 2, 3 }), 'rows' => equal(@y.elems, 2) && alike(@y[0], [1, 2]) && alike(@y[1], [3, 4])) };
my %nested = <Int Str Bool>.map(-> $t { $t => EVAL('sub ($good) { my @x := Array[Array[' ~ $t ~ ']].new; my @r := Array[' ~ $t ~ '].new($good, $good); @x.push: @r; (@x.item, Array[' ~ $t ~ '].item) }') });
law 'an array of Array of T checks the rows, and the rows check their elements', (('Int', 3, 'foo'), ('Str', 'x', 8), ('Bool', True, 1)), -> $t, $good, $bad { my ($x, \A) = |%nested{$t}($good); my @x := $x; ('of' => @x.VAR.of === A && @x.of === A, 'a row' => @x[0].WHAT === A, 'not a value' => throws-a({ @x.push: $good }), 'into the row' => do { @x[0].push: $good; equal(@x[0].elems, 3) }, 'wrong in the row' => throws-a({ @x[0].push: $bad }), 'still' => equal(@x.elems, 1) && equal(@x[0].elems, 3)) };
law 'a row written in plain brackets is taken by my Array of Int @x', ([2, 3], [5, 6], [8, 9]), -> $row { my Array of Int @x; @x = [2, 3], [5, 6]; @x.push: $row; equal(@x.elems, 3) };    # (todo on Rakudo)
my @bools = ((True, False, True), (True,)), ((False,), ()), ((True, True), (False, True, False));
law 'Array[Array[Bool]].new keeps its rows, bound or assigned', @bools, -> $p, $q { my sub row($l) { Array[Bool].new(|$l) }; my @bound := Array[Array[Bool]].new($(row($p)), $(row($q))); my Array of Bool @given .= new($(row($p)), $(row($q)));
    ('bound' => alike(@bound[0, 1]».List, ($p, $q)) && @bound[0].WHAT === Array[Bool] && @bound[1].WHAT === Array[Bool], 'assigned' => alike(@given[0, 1]».List, ($p, $q)) && @given[0].WHAT === Array[Bool] && @given[1].WHAT === Array[Bool], 'of' => @bound.of === Array[Bool] && @given.of === Array[Bool]) };

# Return types: whatever is written after returns or -->, with return or without.
my @subs = (('Positional of Int', 'Int', '1, 2, 3', True), ('Positional of Int', '', '1, 2, 3', False), ('Positional of Int', 'Num', '1e0, 2e0', False), ('Positional of Numeric', 'Int', '1, 2, 3', True), ('Positional of Numeric', 'Num', '1e0', True), ('Positional of Numeric', 'Str', '"a"', False), ('Array of Str', 'Str', '"foo", "bar"', True), ('Array of Str', 'Int', '1', False), ('Array of Str', '', '"foo"', False)).map(-> $p { |(True, False).map(-> $r { (|$p, $r) }) }).List;
law 'a return type of arrays looks at the type of the array, with return or without', @subs, -> $want, $type, $values, $good, $return { my $e = exception-of { EVAL "sub f returns $want \{ my $type \@a = $values; {$return ?? 'return @a;' !! '@a'} \}; f(); 1" }; my $g = exception-of { EVAL "sub f(--> $want) \{ my $type \@a = $values; {$return ?? 'return @a;' !! '@a'} \}; f(); 1" }; ('returns' => $e.defined !=== $good, '-->' => $g.defined !=== $good, 'the exception' => $good || $e ~~ X::TypeCheck::Return) };
law 'an Array of Str returned is that array', (<foo bar baz>, ('a',), ()), -> $l { my sub foo(--> Array of Str) { my Str @a = $l.list; @a }; my $r = foo(); ('of' => $r.of === Str, 'equal' => $r eqv Array[Str].new(|$l) && alike($r.List, $l.List)) };
law 'a parameter Int @a takes an array declared with of', @lists.head(20).List, -> $l { my sub f(Int @a) { @a.elems }; my @a of Int = $l.list; equal(f(@a), $l.elems) };

# The exceptions, also for statements whose value is not used.
law 'a list of another type is refused where it is declared, sunk or not', (('Int', '"ab", "cd"'), ('Int', '1, "cd"'), ('Str', '"a", 1'), ('Int', '1.5')), -> $t, $v { throws-a({ EVAL "my $t \@a = $v" }, X::TypeCheck::Assignment) && throws-a({ EVAL "my $t \@a = $v; 42.Str;" }, X::TypeCheck::Assignment) };
law 'one element of another type: X::TypeCheck::Assignment for =, and binding it dies too', @wrong, -> $x { my Int @a = 1, 2; ('past the end' => throws-a({ @a[@a.elems] = $x }, X::TypeCheck::Assignment), 'inside' => throws-a({ @a[0] = $x }, X::TypeCheck::Assignment), 'bind' => throws-a({ @a[0] := $x }), 'bind a literal' => throws-a({ @a[0] := 'foo' }), 'bind a typed variable' => throws-a({ my Str $s = 'foo'; @a[0] := $s }), 'kept' => alike(@a.List, (1, 2))) };
law 'pushed values of a subset type are checked when they change', (1 .. 10).list, -> $n { my subset Y of Int where 1 .. 10; my Y @x; @x.push: $n; my $e = exception-of { @x[0]++ }; $n == 10 ?? ($e ~~ X::TypeCheck && equal(@x[0], 10)) !! (!$e.defined && equal(@x[0], $n + 1)) };

# Containers.
law 'binding an element to a variable: the array reads it, typed or not', ((5, 0), (6, 2), (-1, 1), (0, 0)), -> $n, $i { my Int @a = ^3; my Int @b = ^3; my Int $x = $n; my $y = $n; @a[$i] := $x; @b[$i] := $y; my @want = 0, 1, 2; @want[$i] = $n; my $was = ~@a; my $wasb = ~@b; $x = 40; ('typed' => same-str($was, "@want[0] @want[1] @want[2]"), 'untyped' => same-str($wasb, "@want[0] @want[1] @want[2]"), 'the variable' => @a[$i] === 40) };
law 'a deleted element shows its type in .map, a hole in .gist and .raku', (0 .. 4).list, -> $i { my Int @a = 0 .. 2; @a[1]:delete; my Int @b; @b[$i]++; my Int @c; @c[$i + 1] = 42; my \back = EVAL(@c.raku); my Str @d; @d[$i + 1] = 'x';
    ('map' => alike(@a.map({ .^name }).List, ('Int', 'Int', 'Int')), 'gist' => same-str(@b.gist, '[' ~ '(Int) ' x $i ~ '1]'), 'back from .raku' => back.of === Int && equal(back.elems, $i + 2) && so((0 .. $i).map({ back[$_] === Int }).all) && back[$i + 1] === 42, 'Str' => same-str(@d.gist, '[' ~ '(Str) ' x ($i + 1) ~ 'x]')) };
law 'an untyped attribute array takes anything beside a typed array', (1, 'x', 2.5, Any), -> $v { my class Holder { has @.it is rw }; my Int @typed; my $h = Holder.new; $h.it[0] = $h; $h.it[1] = $v; $h.it[0] === $h && $h.it[1] === $v && $h.it.of === Mu };
law '.values and .keys of a typed array give values its own type takes', @lists, -> $l { my Int @a = $l.list; my Int @b = @a.values; my Int @k = @a.keys; my Int @c; @c = @a; alike(@b.List, $l.List) && alike(@k.List, (^$l.elems).List) && alike(@c.List, $l.List) };
law 'an our array without a type stands beside an our array with one', ('our Int @a1; our @a2; @a2[0] = "string"; @a2[0]', 'our Int @b1 = 1, 2; our @b2 = "string", 1; @b2[0]'), -> $program { (EVAL $program) eq 'string' };    # (Rakudo has no types on our-variables)
my @recs = (({ :x<y>, :y<z>, :w<c> }, { :x<y>, :y<t>, :w<c> }, { :x<y>, :y<z>, :w<h> }), ($({ :a(1) }),), ({ }, { :b(2) }));
law 'returns Array of Hash gives the hashes it was made of', @recs, -> $l { my sub f returns Array of Hash { my Hash @r = $l.list }; my $r = f(); ($r eqv Array[Hash].new(|$l)) && equal($r.elems, $l.elems) && $r.of === Hash };

done-laws;
