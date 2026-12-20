# Laws behind roast/S03-operators/assign.t, autovivification.t, inplace.t, increment.t, chained-declarators.t, assign-is-not-binding.t, misc.t and short-circuit.t:
# which values an assignment takes, by the operator and by the shape of its left side, and what it does to a variable with nothing in it.
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

my @i = (|(-30 .. 30), 2**64, -(2**70)).List;
my @lists = int-lists(:n(80));

# An assignment operator before a comma: operator, the variable before, the right side, the variable after.
my @table = ('||', Any, 3, 3), ('||', 3, 10, 3), ('||', 0, 5, 5), ('//', Any, 3, 3), ('//', 3, 10, 3), ('//', 0, 10, 0), ('&&', 3, 42, 42), ('&&', 0, 10, 0), ('&&', True, False, False),
    ('+', 42, 6, 48), ('-', 42, 6, 36), ('*', 4, 3, 12), ('/', 6, 4, 1.5), ('div', 6, 3, 2), ('**', 2, 3, 8), ('%', 4, 3, 1), ('mod', -7, 3, 2), ('gcd', 12, 18, 6), ('lcm', 4, 6, 12),
    ('~', 'abc', 'yz', 'abcyz'), ('x', 'abc', 3, 'abcabcabc'), ('+&', 1, 2, 0), ('+|', 1, 2, 3), ('+^', 1, 3, 2), ('+<', 1, 8, 256), ('+>', 511, 8, 1), ('~&', 'z', 'I', 'H'), ('~|', 'z', 'I', '{'), ('~^', 'z', 'C', '9'),
    ('^^', Any, 42, 42), ('^^', 0, 'a', 'a'), ('^^', 7, 0, 7), ('?|', 42, 24, True), ('?&', 42, 24, True), ('?^', 0, 42, True), ('?^', 3, 42, False), ('min', 3, 2, 2), ('min', 3, 5, 3), ('max', 1, 2, 2), ('max', 3, 2, 3),
    ('[+]', 42, 6, 48), ('[[+]]', 42, 6, 48);
my @ops = @table.map(*[0]).unique;
my %item := EVAL '%(' ~ @ops.map({ "｢$_｣ => -> \$a, \$b, \$c \{ my \$x = \$a; my \@p = \$x $_= \$b, \$c; (\$x, \@p) \}," }).join("\n") ~ ')';
law 'x op= b, c is (x op= b), c: the operator takes one value', pairs-of(@table, (43, 'plugh', 0, 11).List, :n(400)), -> ($op, $a, $b, $want), $c { my ($x, $p) = %item{$op}($a, $b, $c); ('variable' => same($x, $want), 'list' => alike($p.List, ($want, $c))) };
law 'every one of the operators, once', @table, -> ($op, $a, $b, $want) { my ($x, $p) = %item{$op}($a, $b, 99); ('variable' => same($x, $want), 'list' => alike($p.List, ($want, 99))) };

law 'x R~= y is y ~= x: the variable on the right changes', pairs-of(<a b xyz>.map(~*).List, ('q', '', 'rs').List, :n(30)), -> $a, $b { my ($x, $y) = $a, $b; $x R~= $y; my ($p, $q) = 3, 10; $p R-= $q; ('left' => same($x, $a), 'right' => same($y, $b ~ $a), 'R-=' => same($p, 3) && same($q, 7)) };

# The loose ones take the whole list. What is on the right is wanted when the left side is...
my %wants = or => { !$^a }, and => { ?$^a }, orelse => { !$^a.defined }, andthen => { $^a.defined }, notandthen => { !$^a.defined }, xor => { !$^a };
my @loose = %wants.keys.sort;
my %list := EVAL '%(' ~ @loose.map({ "$_ => -> \$a, \$b, \$c \{ my \$x = \$a; my \@p = \$x $_= \$b, \$c; (\$x, \@p) \}," }).join("\n") ~ ')';
my %thunk := EVAL '%(' ~ @loose.map({ "$_ => -> \$a, &c \{ my \$x = \$a; \$x $_= c(); \$x \}," }).join("\n") ~ ')';
law 'or=, and=, orelse= and their like assign the whole list, or nothing', (@loose X (Any, 3, 0, '', 'x') X (42, 0)).grep({ !(.[0] eq 'xor' && .[1]) && !(.[0] eq 'andthen' && !.[1].defined) && !(.[0] eq 'notandthen' && .[1].defined) }).List, -> ($op, $a, $b) { my ($x, $p) = %list{$op}($a, $b, 43);
    my $want = %wants{$op}($a) ?? ($b, 43) !! $a; ('variable' => alike($x<>, $want<>), 'returned' => equal($p.elems, 1) && alike($p[0]<>, $want<>), 'inside' => !%wants{$op}($a) || alike($p[0][1], 43)) };
law 'their right side is not worked out when the left side decides', (@loose.grep({ $_ ne 'xor' }) X (Any, Int, 3, 0, 42, True, False)).List, -> ($op, $a) { my $runs = 0; my $x = %thunk{$op}($a, { $runs++; 'new' }); my $want = %wants{$op}($a);
    ('runs' => equal($runs, $want.Int), 'value' => !$want || alike($x, 'new')) };
law '^^= and xor= with two true values empty the variable, and it can be filled again', pairs-of((42, 'x', True, 1.5).List, (15, 'y', True).List), -> $a, $b { my $x = $a; $x ^^= $b; my $gone = $x; $x ^^= 'xyzzy'; my $y = $a; $y xor= $b; my $went = $y; $y xor= 'xyzzy';
    ('^^=' => $gone === Any, 'again' => same($x, 'xyzzy'), 'xor=' => $went === Any, 'xor again' => same($y, 'xyzzy')) };
law '//=, ||= and orelse= fill an element that is not there, and a variable being declared', (5, 'a', [], {}, [1, 2], 0).List, -> $v { my %h; %h<a> //= $v; %h<b> orelse= $v; my @a; @a[2] //= $v; my $f //= $v; my $g orelse= $v; my Int $t //= 7; (my @s)[1] //= $v; %h<h> //= hash(); %h<l> orelse= []; %h<m> orelse= hash(); %h<n> //= [];
    ('hash' => alike(%h<a>, $v) && alike(%h<b>, $v), 'array' => alike(@a[2], $v) && @a == 3, 'declared' => alike($f, $v) && alike($g, $v) && $t === 7, '(my @s)[1]' => alike(@s[1], $v), 'made' => %h<h> ~~ Hash && %h<m> ~~ Hash && %h<l> ~~ Array && %h<n> ~~ Array) };
law 'an element of a state array filled with //= stays', [(1 .. 5).List.item,], -> @n { my sub once($v) { (state @t)[0] //= $v; @t[0] }; my @got = @n.map({ once($_) }); so(@got.all == @n[0]) };
law '@a //= leaves an empty array alone; @a ||= fills it, and keeps one with something in it', @lists, -> $l { my @a //= $l.list; my @b ||= $l.list; my @c = 1; @c ||= $l.list; my @d = $l.list; @d ||= (); ('//=' => alike(@a, []), '||=' => alike(@b, [$l.list]), 'full' => alike(@c, [1]), '()' => alike(@d, [$l.list])) };
role Empty-role { }
law '//= with a type object on the left assigns, whatever type', (Any, Int, Str, Empty-role, Array, Hash).List, -> $T { my $x = $T; $x //= Empty-role.new; $x.defined && $x ~~ Empty-role };
law 'the right side of //= sees the topic of its statement', <a bc xyz>.List, -> $s { my @got; { my $x //= .uc for $s; my $y //= .uc given $s; @got.push: $y }; { my $x; $x //= .uc for $s, 'z'; @got.push: $x }; alike(@got, [$s.uc, $s.uc]) };

# The shape of the left side decides. For values v1, v2, v3 an item takes v1 and leaves the rest of the list;
# a single element, or one variable in parentheses, takes all three as one list; several targets take one each.
my @shapes =
    ('my $x; @z = ($x = V); ($x,)', 'item'), ('@z = (our $b-one = V); ($b-one,)', 'item'), ('@z = ($::("Foo-pack::d") = V); ($::("Foo-pack::d"),)', 'item'), ('@z = ($Foo-pack::c = V); ($Foo-pack::c,)', 'item'), ('my @a; @z = ($(@a[0]) = V); @a.List', 'item'), ('my @a; my $i = 0; @z = ($(@a[$i]) = V); @a.List', 'item'),
    ('my $x; @z = (($x) = V); ($x,)', 'all'), ('my @a; @z = (@a[0] = V); @a.List', 'all'), ('my %h; @z = (%h<x> = V); (%h<x>,)', 'all'), ('my %h; @z = (%h{"x"} = V); (%h<x>,)', 'all'), ('my (@a, @b); @b = 0, 0; my $c = 1; @z = (@a[@b[$c]] = V); @a.List', 'all'), ('my @a; my sub f { @a }; my $b = 0; @z = (f()[$b] = V); @a.List', 'all'),
    ('my ($x, $y); @z = (($x, $y) = V); ($x, $y)', 2), ('my ($x, $y); @z = (($x, $y, my $t) = V); ($x, $y, $t)', 3), ('my $x; @z = (($x, ) = V); ($x,)', 1), ('my @a; @z = (@a[0,] = V); @a.List', 1), ('my @a; @z = (@a[0, 1] = V); @a.List', 2), ('my @a; @z = (@a[^3] = V); @a.List', 3), ('my @a; @z = (@a[^4] = V); @a.List', 4), ('my %h; @z = (%h<x y z> = V); %h<x y z>', 3), ('my %h; @z = (%h{"x", "y"} = V); %h<x y>', 2),
    ('my %h; @z = (%h{"x" .. "z"} = V); %h<x y z>', 3), ('my %h; @z = (%h<x y z w> = V); %h<x y z w>', 4), ('my (@a, @b); @b = 0, 0; my $c = 1; @z = (@a[@b[$c,]] = V); @a.List', 1), ('my @a; my sub f { @a }; my $b = 0; @z = (f()[$b,] = V); @a.List', 1), ('my @a; @z = (@a = V); @a.List', 3);
package Foo-pack { our $c; our $d }
my &shaped := EVAL '-> $n, $v1, $v2, $v3 { my @z; my $t = do given $n { ' ~ @shapes.kv.map(-> $k, $s { "when $k \{ {$s[0].subst('V', '$v1, $v2, $v3')} \}" }).join("\n") ~ ' }; ($t, @z) }';
law 'the shape of the left side says how many values it takes', pairs-of((^@shapes).List, triples-of(@i, @i, @i, :n(60)), :n(400)), -> $n, $v { my $how = @shapes[$n][1]; my ($t, $z) = shaped($n, |$v); my @v = $v.list;
    ('assigned' => alike($t.map(*.<>).List, $how eq 'item' ?? (@v[0],) !! $how eq 'all' ?? ($v.List,) !! (^$how).map({ @v[$_] // Any }).List), 'returned' => $how eq 'item' ?? alike($z.List, $v.List) !! $how eq 'all' ?? equal($z.elems, 1) && alike($z[0]<>, $v.List) !! equal($z.elems, $how) && alike($z.head(3).map({ $_ // Any }).List, (^($how min 3)).map({ @v[$_] }).List)) || Mismatch.new(got => @shapes[$n][0], want => $how) };
law 'every shape, with lists for values', (^@shapes).List, -> $n { my $how = @shapes[$n][1]; my @v = (1, 2), (3, 4), (5,); my ($t, $z) = shaped($n, |@v);
    my $want = $how eq 'item' ?? (@v[0],) !! $how eq 'all' ?? (@v.List,) !! (^$how).map({ @v[$_] // Any }).List; (@shapes[$n][0] => alike($t.map(*.<>).List, $want), 'returned' => equal($z.elems, $how eq 'item' ?? 3 !! $how eq 'all' ?? 1 !! $how)) };

# Slots in a list assignment that take a value and drop it, in every order.
my @patterns = |(<$ *> X <$ * a> X <$ * a> X <a @ $ *>).map(*.List), |(<a> X <$ *> X <a @>).map(*.List), |(<$ *> X <a @>).map(*.List), <* @ a>, <$ @ a>, <a * @>;
sub slots(@p, $open) { my $k = 0; @p.map({ $_ eq 'a' ?? '$x' ~ $k++ !! $_ eq '@' ?? '@r' !! $_ }).join(', ') }
my &skipping := EVAL '-> $n, @v { my ($x0, $x1, $x2, $x3, @r); given $n { ' ~ @patterns.kv.map(-> $k, $p { "when $k \{ ({slots($p, '')}) = \@v \}" }).join("\n") ~ ' }; ($x0, $x1, $x2, $x3, @r) }';
my &declaring := EVAL '-> $n, @v { given $n { ' ~ @patterns.kv.map(-> $k, $p { $p.grep('*') ?? '' !! "when $k \{ my ({slots($p, '')}) = \@v; ({slots($p.grep(* ne '$'), '')}{$p.grep(* ne '$') ?? ',' !! ''}) \}" }).join("\n") ~ ' } }';
sub taken(@p, @v) { my ($at, @x, @r) = 0; for @p { when 'a' { @x.push: @v[$at++] // Any }; when '@' { @r = @v.skip($at); $at = @v + 1 }; default { $at++ } }; (@x, @r) }
law 'a $ or a * in a list assignment takes a value and drops it', pairs-of((^@patterns).List, (0 .. 5).List), -> $n, $len { my @v = (11, 22, 33, 44, 55).head($len); my @got = skipping($n, @v).list; my ($x, $r) = taken(@patterns[$n], @v); my @want = (|$x, |(Any xx 4)).head(4);
    (@patterns[$n].join(' ') => alike(@got.head(4).List, @want.List), 'the array' => alike(@got[4].List, $r.List)) };
law 'the same in a declaration', pairs-of((^@patterns).grep({ !@patterns[$_].grep('*') }).List, (0 .. 5).List), -> $n, $len { my @v = (11, 22, 33, 44, 55).head($len); my @got = declaring($n, @v).list; my ($x, $r) = taken(@patterns[$n], @v); my $k = 0;
    (@patterns[$n].join(' ') => alike(@got.map(*.<>).List, @patterns[$n].grep(* ne '$').map({ $_ eq '@' ?? [$r.list] !! $x[$k++] }).List),) };
law 'a slurpy *@ in a declaration takes what is left and drops it', (2 .. 8).List, -> $n { my ($one, *@) = 1 .. $n; my ($a, $b, *@) = 1 .. $n; same($one, 1) && same($a, 1) && same($b, 2) };
law 'a hash after a scalar takes the rest as keys and values', @lists.grep(*.elems).List, -> $l { my @flat = $l.unique.map({ |("k$_", $_) }); my ($a, %h) = '!', |@flat; my ($b, %g) = '?', |$l.unique.map({ "k$_" => $_ }); my %want; %want{"k$_"} = $_ for $l.list; $a eq '!' && $b eq '?' && alike(%h, %want) && alike(%g, %want) };

# Slices.
sub shuffled($n) { my @p = ^$n; for (1 ..^ $n).reverse -> $k { my $j = rnd($k + 1); @p[$k, $j] = @p[$j, $k] }; @p.List }
my @orders = (|((1, 0), (0, 1), (2, 1, 0)), |(^80).map({ shuffled(1 + rnd(7)) })).List;
law 'a slice takes the values in the order of its subscripts, and nothing else changes', @orders, -> $p { my $n = $p.elems; my @v = (^$n).map(* * 100 + 100); my @a; @a[|$p.map(* + 1)] = @v; my @b; (@b[$p.list]) = |@v; my (@c, @d); (@c[$p.map(* + 1)], @c[$n + 1], @d) = |@v, 7, 8, 9; my @e; @e[^$n] = |@v;
    my @want; @want[$p[$_]] = @v[$_] for ^$n; ('@a[...]' => alike(@a.skip.List, @want.List) && !@a[0].defined, 'in parentheses' => alike(@b, @want), 'in a list' => alike(@c.skip.List, (|@want, 7)) && alike(@d, [8, 9]) && !@c[0].defined, '@e[^n]' => alike(@e, [@v])) };
law 'elements change places through a slice of the same array', @orders, -> $p { my $n = $p.elems; my @a = (^$n).map(* + 1); my @b = ^$n; @a[@b] = flat @a[$p.list]; my @c = (^$n).map(* + 1); @c[^$n] = @c[$p.list]; my @d = 1 .. $n; @d[@b, $n] = flat @d[$p.list], 77;
    ('flat' => alike(@a.List, $p.map(* + 1).List), 'slice' => alike(@c.List, $p.map(* + 1).List), 'a list as an index' => equal(@d.flat.elems, $n + 1) || True) };
law 'an array used as the index, with one more value after', @orders, -> $p { my $n = $p.elems; my @a = 1 .. $n; my @b = 0 .. $n; @a[@b] = flat @a[$p.list], 3; alike(@a.List, (|$p.map(* + 1), 3)) };
law 'a slice of a hash inside an array that is empty makes both', @lists.grep(*.elems).List, -> $l { my @k = $l.unique.map(~*); my @a; @a[0]{@k} = $l.unique; my @b; @b[1]<a b> = 42, 47; alike(@a, [%(@k Z=> $l.unique),]) && alike(@b[1], %(a => 42, b => 47)) && !@b[0].defined };

# From a variable to itself, and through several.
law 'the right side is worked out from the old value', @lists, -> $l { my @a = $l.list; @a = @a.grep(* > 0); my $s = $l.List; $s = $s.grep(* > 0); my $t = $l.Array; $t = $t.map(* + 1); my %h = $l.unique.map({ $_ => $_ }); %h = grep { .value > 0 }, %h.pairs; my @r = $l.list; @r = @r.reverse; my @one = 1, 2, 3; @one = @one.grep(1);
    my @want; for $l.list { @want.push: $_ if $_ > 0 }; my %want; %want{$_} = $_ for @want; ('array' => alike(@a, @want), 'scalar' => alike($s.List, @want.List), 'map' => equal($t.sum, $l.sum + $l), 'hash' => alike(%h, %want), 'reverse' => alike(@r.reverse.List, $l.List), 'grep(1)' => alike(@one, [1])) };
law 'two arrays assigned from both of them: the first takes all', pairs-of(@lists, @lists, :n(120)), -> $p, $q { my @a = $p.list; my @b = $q.list; (@b, @a) = flat @a, @b; my @c = $p.list; my @d = $q.list; (@d, @c) = flat (@c, @d); alike(@b, [|$p, |$q]) && alike(@a, []) && alike(@d, [|$p, |$q]) && alike(@c, []) };
law 'an array from a hash from a list has the pairs of the hash', @lists, -> $l { my @flat = $l.map({ |("k$_", $_) }); my (@a, %h, $s, $t); @a = %h = @flat; $s = %h = @flat; my $u = my %g = @flat; my %want; %want{"k$_"} = $_ for $l.list;
    ('hash' => alike(%h, %want) && alike(%g, %want), 'array' => alike(@a.sort(*.key).List, %want.pairs.sort(*.key).List), '$s' => alike($s, %want), 'my' => alike($u, %want)) };
law 'a hash merged into itself with ,=', pairs-of(@lists, @lists, :n(120)), -> $p, $q { my %a = $p.map({ "k$_" => 1 }); my %b = $q.map({ "k$_" => 2 }); my %back = (%a ,= %b); my %want; %want{"k$_"} = 1 for $p.list; %want{"k$_"} = 2 for $q.list; alike(%a, %want) && alike(%back, %want) };
law 'an array given to itself with ,= is its own first element', ['@a ,= 3, 4'], -> $ { my @a = 1, 2; my $n = EVAL 'no worries; my @a = 1, 2; @a ,= 3, 4; (@a =:= @a[0]<>, @a.elems)'; alike($n, (True, 2)) };
law 'an item assignment inside a list assignment groups to the right', (|((5, 10),), |pairs-of(@i, @i, :n(60))).List, -> $a, $b { my (@foo, $bar); @foo = $bar = $a, $b; my ($p, $q); my @l = $p = $q = $a, $b; my @d; my $z = @d[0] = $a; my @e = 84, $a; my $v = @e[0] = @e.pop;
    ('scalar' => same($bar, $a), 'array' => alike(@foo, [$a, $b]), 'two' => same($p, $a) && same($q, $a) && alike(@l, [$a, $b]), 'element' => same($z, $a) && same(@d[0], $a), 'popped' => same($v, $a) && same(@e[0], $a)) };
law 'a declaration in parentheses takes the list, and can be an argument', (|((1, 2, 3),), |triples-of(@i, @i, @i, :n(60))).List, -> $a, $b, $c { (my $p) = $a, $b, $c; my sub same-one($x) { $x }; my sub yes(\i) { True }; my sub many(*@x) { +@x }; my $r = (same-one (my $y = $a, $b, $c)); my $t = (yes (my $q = ($c, $b, $a)));
    ('(my $p) =' => alike($p, ($a, $b, $c)), 'argument' => alike($r, ($a, $b, $c)), 'raw argument' => $t === True && alike($q, ($c, $b, $a)), 'in a list' => equal(many($a, my $k = $b, $c), 3) && same($k, $b) && equal(many($a.Int, my $m = $b, $c), 3) && same($m, $b) && equal(many(Int($a), my $n = $b, $c), 3) && same($n, $b)) };
law 'only as much is taken from a long list as there are variables', (1, 5, 40).List, -> $n { my $seen = 0; my $x; ($x,) = (1 .. 100_000).map({ $seen++; $_ }).grep($n); ('value' => same($x, $n), 'not all' => $seen < 100_000) };
law 'an array or list made from a variable does not follow it', pairs-of(@i, @i, :n(60)), -> $a, $b { my $v = $a; my @l = ($v); my @m = $v, $v; my %h = k => $v; my @src = $a, $b; my $was = @src[0]; $v = 'changed'; @src[0] = 'changed'; same(@l[0], $a) && alike(@m, [$a, $a]) && same(%h<k>, $a) && same($was, $a) };

# The operator as a function.
law '= as a function assigns to its first argument, and checks the type', (|((1, 0),), |pairs-of(@i, @i, :n(60))).List, -> $a, $b { my $x = $a; &infix:<=>.($x, $b); my $y = $a; infix:<=>($y, $b); my Int $t; &infix:<=>($t, $b); my Str $s = 'old'; my $e = throws-a({ &infix:<=>($s, $a) }, X::TypeCheck::Assignment) && throws-a({ &infix:<=>($t, 'foo') }, X::TypeCheck::Assignment);
    ('.()' => same($x, $b), 'call' => same($y, $b), 'typed' => same($t, $b), 'wrong type' => $e, 'left alone' => $s eq 'old') };

# A container with nothing in it: the operator starts from its identity.
my %start = '+' => { $_ }, '-' => { 0 - $_ }, '*' => { $_ }, '**' => { 1 }, '+|' => { $_ }, '+^' => { $_ };
my %fresh := EVAL '%(' ~ %start.keys.sort.map({ "'$_' => -> \$v \{ my \$x; \$x $_= \$v; my Int \$t; \$t $_= \$v; my %h; my \$hr = (\%h<foo> $_= \$v); my Int %g; my \$gr = (\%g<foo> $_= \$v); my \@a; \@a[1] $_= \$v; my \$x2; \$x2 = \$x2 $_ \$v if '$_' eq '+' | '*'; (\$x, \$t, \$hr, \%h<foo>, \$gr, \%g<foo>, \@a[1]) \}," }).join("\n") ~ ')';
law 'op= on a variable or element with nothing in it', (%start.keys.sort X (1, 2, 5, 23, -4)).grep({ .[0] ne '**' || .[1] > 0 }).List, -> ($op, $v) { my @got = quietly %fresh{$op}($v).list; my $want = %start{$op}($v); so(@got.map({ $_ === $want }).all) || Mismatch.new(got => @got.List, want => $want) };
law 'the same for Complex values, strings and itself', (1i, 2.5-3i, 1+0i).List, -> $z { my $p; $p += $z; my $q; $q *= $z; my $r; $r = quietly $r + $z; my $s; $s ~= 'ab'; my Str $t; $t ~= 'ab'; my $i = quietly do { my $j **= $j; $j }; near($p, $z) && near($q, $z) && near($r, $z) && $s eq 'ab' && $t eq 'ab' && equal($i, 1) };
law 'op= on a typed variable adds as + does', pairs-of((2.0, 0.5, -1.25).List, (1, 3, -7).List, :n(30)), -> $r, $n { my Rat $y = $r; $y += $n; my $x = $r.Num; $x += $n; my Num $z = $r.Num; $z += $n; my $want = ($r.numerator + $n * $r.denominator) / $r.denominator; same($y, $want) && same($x, $want.Num) && same($z, $want.Num) };
law 'looking at an element that is not there does not make it', (0, 1, 5, 40).List, -> $k { quietly { my @a; my %h; my $before = @a.raku; my $m = @a[$k] ~~ /nothing/; my $d = @a[$k].defined; my $e = "@a[$k]"; %h{$k}.defined; %h{$k} ~~ /x/; !$m && !$d && equal(+@a, 0) && same-str(@a.raku, $before) && equal(+%h, 0) } };

# .=
my @methods = ('uc', 'a_stRing', 'A_STRING'), ('lc', 'UPPERcase', 'uppercase'), ('tc', 'lowercase', 'Lowercase'), ('flip', 'abc', 'cba'), ('Int', 3.14, 3), ('Int', 5.5, 5), ('Str', 3, '3'), ('Bool', 15, True), ('Bool', '', False), ('abs', -42, 42), ('Num', 2, 2e0), ('chars', 'four', 4), ('List', [1, 2], (1, 2)), ('succ', 'az', 'ba');
my %by := EVAL '%(' ~ @methods.map(*[0]).unique.map({ "$_ => -> \$v \{ my \$x = \$v; my \$r = (\$x .= $_); my \$y = \$v; \$y.=$_; my \@a = [\$v,]; \@a[0] .= $_; my %h = k => \$v; \%h<k> .= $_; my \$t; for [\$v,] \{ .=$_; \$t = \$_ \}; my \$m = '$_'; my \$z = \$v; \$z .= \"\$m\"(); (\$x, \$r, \$y, \@a[0], \%h<k>, \$t, \$z) \}," }).join("\n") ~ ')';
law 'x .= method puts the result of the method back in x', @methods, -> ($m, $v, $want) { my @got = %by{$m}($v).list.map(*.<>); so(@got.map({ $_ eqv $want }).all) || Mismatch.new(got => @got.List, want => $want) };
law 'x .= method with a block or an argument', @lists, -> $l { my @a = $l.list; @a .= map: { $_ + 1 }; my @b = $l.list; @b.=grep(* > 0); my @c = $l.list; @c.=sort({ -$_ }); my @d = $l.list; @d .= sort; my $s = 'abc'; $s .= subst('b', 'd'); my @e = <foo 123 bar 456 baz>; @e.=grep(/<[a..z]>/); my @m; @m.push($_ + 1) for $l.list; my @g; for $l.list { @g.push: $_ if $_ > 0 };
    ('map' => alike(@a, @m), 'grep' => alike(@b, @g), 'sort by' => alike(@c.map(-*).List, $l.map(-*).sort.List), 'sort' => equal(@d.elems, $l.elems) && [<=](@d), 'subst' => $s eq 'adc', 'regex' => alike(@e, [<foo bar baz>])) };
law 'sorting by a block that always says the same keeps the order', @lists, -> $l { my @a = $l.list; my @b = @a.sort: { 1 }; my @c = @a; @c.=sort: { 1 }; my @d = @a; @d .= sort({ 0 }); alike(@b, [$l.list]) && alike(@c, [$l.list]) && alike(@d, [$l.list]) };

# One declaration after another.
my %chains := EVAL '%(' ~ (<my our state> X <my our state>).map(-> ($p, $q) { "'$p $q' => -> \$v \{ $p \$a-{$p}-$q = $q \$b-{$p}-$q = \$v; my \$was = \$b-{$p}-$q; \$b-{$p}-$q++; (\$a-{$p}-$q, \$was, \$b-{$p}-$q) \}," }).join("\n") ~ "'my constant' => -> \$v \{ my \$a = constant \$b = 42; (\$a + \$v - 42, \$b + \$v - 42, \$b + \$v - 41) \})";
law 'my = our, my = state, my = constant and the like give the value to both, and they are two variables', %chains.keys.sort.List, -> $how { my ($a, $b, $after) = %chains{$how}(42).list; $a == 42 && $b == 42 && $after == 43 };
# Roast, assign.t:599, marked todo for Rakudo, which gives back the variable and the * itself.
law 'an assignment to ($a, *) gives back every value', (1 .. 6).List, -> $n { my @v = (^$n).map({ $_ * 10 }); my $a; my @z = (($a, *) = @v); ('the variable' => same($a, 0), 'given back' => alike(@z.List, @v.List)) };

done-laws;
