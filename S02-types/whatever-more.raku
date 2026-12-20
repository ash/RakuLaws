# Laws behind roast/S02-types/whatever.t and hyperwhatever.t, the parts whatever.raku leaves out: stars in subscripts,
# calls, regexes, metaoperators, writable places, where clauses and long expressions.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @x     = small-ints(:max(60)).list;
my @two   = (|((22, 27), (2, 3), (3, 3), (4, 3), (1, 2), (2, 1), (8, 5), (1, 2)), |pairs-of(@x, @x, :n(120))).List;
my @three = (|((1, 2, 3),), |triples-of(@x, @x, @x, :n(150))).List;
my @words = (|words-domain(:n(40)), 'foo', 'bar', 'lovelorn', '01').List;
my @lists = (|int-lists(:n(40)), (1, 2, 3, 4)).List;

# Subscripts.
law 'a star with a subscript after it takes the thing to be subscripted', pairs-of(@lists.grep(*.elems), (0 .. 9).list, :n(60)), -> $l, $i { my @a = |$l; my $n = $i % @a; my %h = a => $i, b => 2, $n => 'n';
    ('*[0]' => (my $first = *[0]) ~~ WhateverCode && same(*[0](@a), @a.head), '*[n]' => same((*[$n])(@a), @a.head($n + 1)[*-1]), '*.[n]' => (*.[1]) ~~ Code && same((*.[$n])(@a), @a[$n]), '*.<a>' => (*.<a>) ~~ Code && same((*.<a>)(%h), $i), '*<b>' => same((*<b>)(%h), 2), '*.{}' => (*.{1}) ~~ Code && same((*.{$n})(%h), 'n')) };
law 'a star inside the subscript of a star is a block of its own', @lists.grep(*.elems).List, -> $l { my $n = $l.elems; my @a = |$l; my sub back($k) { (*.[* - $k])(@a) }; my sub turn($k) { my $x = $k; (*.[* - $x])(<a b c>) };
    alike((1 .. $n).map({ back($_) }).List, $l.reverse.List) && alike([turn(1), turn(2), turn(3)], [<c b a>]) };
law 'a slice from n to a star takes the rest, and changes nothing', pairs-of(@lists, (0 .. 5).list), -> $l, $n { my @a = |$l; my @rest = @a[$n .. *]; alike(@rest.List, $l.skip($n).List) && alike(@a.List, $l.List) };
law 'a plus before a star in a subscript is the number of elements, so that assigning there appends', @lists, -> $l { my @a; for $l.list { @a[+*] = $_ }; alike(@a.List, $l.List) && same-str(@a.join('|'), $l.join('|')) };
law 'an index taken modulo a star goes round the array', pairs-of(@lists.grep(*.elems), (0 .. 12).list), -> $l, $n { my @a = |$l; alike((^$n).map({ @a[$_ % *] }).List, (@a.List xx $n).flat.head($n).List) };

# Calls and their arguments.
law 'the arguments of a starred call are worked out when the block is called, each time', @words, -> $w { my $called = 0; my sub from { $called++; 1 }; my $x = *.substr(from());
    my $before = $called; my $one = $x($w); my $once = $called; my $two = $x($w); ('not yet' => $before == 0, 'callable' => $x ~~ Callable, 'result' => same-str($one, $w.comb.skip(1).join) && same-str($two, $one), 'once a call' => $once == 1 && $called == 2) };
law '.& with a block or a sub, in a chain with a star', @words, -> $w { my sub back($s) { $s.comb.reverse.join }; my $r = $w.comb.reverse.join;
    ('block' => same-str((*.&{ $_ ~ 'one' })($w), $w ~ 'one'), 'after a method' => same-str((*.uc.&{ $_ ~ 'one' })($w), $w.uc ~ 'one'), 'then a method' => same-str((*.uc.&{ $_ ~ 'one' }.flip)($w), 'eno' ~ $w.uc.comb.reverse.join),
     'a star inside' => same-str((*.uc.&{ $_ ~ 'one' }.flip.&(*.tc))($w), 'Eno' ~ $w.uc.comb.reverse.join), 'arguments' => same-str((*.uc.&{ $^a ~ $^b }('one').flip.&(*.tc).&back)($w), $w.uc ~ 'onE'),
     'two arguments' => same-str((*.uc.&{ $^a ~ $^b ~ $^c }('one', 'two').flip.&(*.tc).&back)($w), $w.uc ~ 'onetwO')) };
law 'a starred call whose argument is a regex', (|@words.grep(*.chars), 42, 1234).List, -> $w { same-str((*.match(/.+/).flip)($w), ~$w.comb.reverse.join) && same-str((*.match(/./).Str)($w), $w.comb.head) };
law 'assuming fixes the first stars, of calls and of sums', @three.head(12).List, -> $a, $b, $c {
    ('a call' => same-str(((*.flip)).assuming($a)(), $a.flip), 'one of two' => same(((* + *)).assuming($a)($b), $a + $b), 'both' => same(((* + *)).assuming($a, $b)(), $a + $b), 'two of four' => same(((* + * + *.flip.Int + *.abs)).assuming($a, $b)($c.abs, $a), $a + $b + $c.abs.flip.Int + $a.abs)) };
law 'a starred expression has a signature with a parameter for each star', (1,), -> $ { my @f = *.uc, * + 3, * + *, * + * + *; alike(@f.map({ .signature.params.elems }).List, (1, 1, 2, 3)) && so(@f.map({ .signature ~~ Signature:D && ?.signature }).all) };

# Operators.
law 'every operator that curries: code that does what the operator does', @two, -> $a, $b { my $less = * !< $b; my $min = * min $b; my $max = * max $b; my $most = * max *; my $odd = !(* % 2);
    ('kind' => so(($less, $min, $max, $most, $odd, * + 2).all ~~ Code), '!<' => $less($a) === ($a >= $b), 'min' => same($min($a), ($a, $b).sort[0]), 'max' => same($max($a), ($a, $b).sort[1]), 'max, two stars' => same($most($a, $b), ($a, $b).sort[1]), '!' => $odd($a) === ($a %% 2)) };
law 'an enum value beside a star', (1,), -> $ { my enum Some <b c>; my $f = (b < *); $f ~~ Code && $f(c) === True && $f(b) === False && (* eq 'c')(c) === True };
law 'an operator of your own with stars on the left, the right, both and nested', (|((5, 3, 1), (3, 7, 'a'), (1, 2, 3), (2, 3, 'a')), |triples-of(@words, @words, @words, :n(60))).List, -> $a, $b, $c { my sub infix:<quack>($x, $y) { "$x|$y" };
    ('kind' => so((* quack 5, 5 quack *, * quack *).all ~~ Code), 'left' => same-str((* quack $b)($a), "$a|$b"), 'right' => same-str(($a quack *)($b), "$a|$b"), 'both' => same-str((* quack *)($a, $b), "$a|$b"), 'three' => same-str(((* quack *) quack *)($a, $b, $c), "$a|$b|$c"), 'last is a value' => same-str(((* quack *) quack $c)($a, $b), "$a|$b|$c")) };
law 'X and Z with two stars, or a star between two lists', (|(((1, 2), (3, 4)), ((-1,), (1,)), ((41,), (43,))), |pairs-of(@lists, @lists, :n(80))).List, -> $k, $l { my $cross = (* X+ *); my $zip = (* Z+ *); my $x = ($k.list X~ * X~ $l.list); my $z = ($k.list Z~ * Z~ $l.list); my $n = min($k.elems, $l.elems, 2);
    ('kind' => so(($cross, $zip, $x, $z).all ~~ Code), 'X+' => alike($cross($k.list, $l.list).List, (for $k.list -> $i { |(for $l.list -> $j { $i + $j }) }).List), 'Z+' => alike($zip($k.list, $l.list).List, (^min($k.elems, $l.elems)).map({ $k[$_] + $l[$_] }).List), 'numbers' => $k.elems == 0 || alike($cross($k[0], 2).List, ($k[0] + 2,)) && alike($zip($k[0], 2).List, ($k[0] + 2,)),
     'X~ * X~' => alike($x(<a b>).List, (for $k.list -> $i { |(for <a b> -> $m { |(for $l.list -> $j { "$i$m$j" }) }) }).List), 'Z~ * Z~' => alike($z(<a b>).List, (^$n).map({ $k[$_] ~ <a b>[$_] ~ $l[$_] }).List)) };
law 'a hyper operator with a list that never ends goes as far as the other one', (|((6, 1),), |pairs-of((0 .. 9).list, @x)).List, -> $n, $a { alike(((0 xx $n).List >>+>> (Slip.new($a, $a + 1) xx *)).List, (^$n).map({ $a + $_ % 2 }).List) };
law 'called by its name an operator does not curry', (1,), -> $ { throws-a({ &infix:<+>(*, 42) }) && throws-a({ &infix:<R+>(*, 42) }) };
law 'called by its name, without the ampersand, it does not either', (1,), -> $ { throws-a({ infix:<+>(*, 42).sink }) };
law 'the type objects Whatever and WhateverCode are values like any other, and make no block', (1,), -> $ { (Whatever eqv 42) === False && (WhateverCode eqv 42) === False && (Whatever === Whatever) === True && *.WHAT === Whatever && (my Whatever $y).WHAT === Whatever };
law 'a variable that holds a star can be given something else', (|@x, |@words).List, -> $v { my $star = *; my $was = $star ~~ Whatever:D; $star = $v; $was && same($star, $v) };
law 'the stars of a long expression are taken from left to right', (|((23, 45, 67),), |triples-of((1 .. 99).list, (1 .. 99).list, (1 .. 99).list, :n(150))).List, -> $a, $b, $c { my sub back($n) { $n.comb.reverse.join.Int }; my $v = 42; my $big = 100000; my $s = sub (Whatever) { 100 }; my $t = sub (|) { 4200 };
    ('call, power, sum' => same((22 + *.flip + *² + *.flip²)($a, $b, $c), 22 + back($a) + $b * $b + back($c) * back($c)), 'comparison' => (22 + *.flip < *² + *.flip² < *)($a, $b, $c, 1000) === (22 + back($a) < $b * $b + back($c) * back($c) && $b * $b + back($c) * back($c) < 1000),
     'a sub given a star' => same((* + $v + $s(*) + *.flip + *.flip²)($a, $b, $c), $a + 142 + back($b) + back($c) ** 2), 'less' => (* + $v + $s(*) < *.flip + *.flip² < 2000)($a, $b, $c) === ($a + 142 < back($b) + back($c) ** 2 && back($b) + back($c) ** 2 < 2000),
     'more' => (* + $v > $s(*) + *.flip + *.flip² > 2000)($a, $b, $c) === ($a + 42 > 100 + back($b) + back($c) ** 2 && 100 + back($b) + back($c) ** 2 > 2000), 'more, then less' => (* + $big > $t(*) + *.flip + *.flip² < 2000)($a, $b, $c) === ($a + $big > 4200 + back($b) + back($c) ** 2 && 4200 + back($b) + back($c) ** 2 < 2000),
     'both more' => (* + $big > $t(*) + *.flip + *.flip² > 2000)($a, $b, $c) === ($a + $big > 4200 + back($b) + back($c) ** 2)) };
law 'a chained comparison with a call in the middle', (|@words.grep(/^\d+$/), |^60, '01').List, -> $x { my $f = $x.Str.comb.reverse.join; (11 < *.flip < 50)($x) === (11 < +$f && +$f < 50) };

# What a starred block sees.
law 'a declaration in a starred expression belongs to the scope around it', @two, -> $a, $b { my $x = 3; my $sum; my $inner; { $sum = (* + (my $x = $b)).($a); $inner = $x }; same($sum, $a + $b) && same($inner, $b) && same($x, 3) };
law 'a star is a writable place: ++, --, two at once, and the same container', @two, -> $a, $b { my $f = $a; my $g = $b; my $up = (*++); my $down = (*--); my $was = $up($f); $down($g); my $both = (*++ + *--); my $sum = $both($f, $g); my $pre = (++*)($f);
    ('kind' => so((*++, ++*).all ~~ Code), '*++' => same($was, $a), 'both' => same($sum, $a + 1 + $b - 1), 'changed' => same($f, $a + 3) && same($g, $b - 2), '++*' => same($pre, $f), 'container' => ($f ~~ (* =:= $f)) === True && ($f ~~ (* =:= $g)) === False) };
law 'the topic in a starred block is the topic where the block was written', (|(('foo', 'bar'), ('x' x 42, 'bar')), |pairs-of(@words, @words)).List, -> $a, $b { my sub twice($x) { (* ~ $x)($_) given $x };
    ('each time' => same-str(twice($a) ~ twice($b), $a ~ $a ~ $b ~ $b), 'as an argument' => alike(do { $_ = $a.chars; (Int).map(*.new($_)).List }, ($a.chars,))) };
law 'a starred block in a loop: the primes found with //= and a closure', (10, 30, 60).List, -> $n { my @p = False, False; alike((for 1 .. $n -> $i { if @p[$i] //= so $i %% none(2 ..^ $i) { $i } }).List, (2 .. $n).grep(*.is-prime).List) };
law 'a starred block inside use fatal throws', (1,), -> $ { throws-a({ use fatal; "a".map: *.Int }, X::Str::Numeric) };
law 'a regex on a star that is the topic finds it, and runs its blocks and assertions', @words.grep(/^\w+$/).List, -> $p { my $w = $p; my @ran;
    my @a = ($p, 'zzz').map: { * ~~ /<$_>/ }; my @b = ($p, 'zzz').map: { * ~~ /<$_> { @ran.push: 'block' }/ }; my @c = ($p, 'zzz').map: { * ~~ /<$_> { my &z := { @ran.push: 'inner' }; z }/ }; my @d = ($p, 'zzz').map: { * ~~ /<$_> <?{ @ran.push: 'yes'; True }> <!{ @ran.push: 'no'; False }>/ };
    my @all = (@a, @b, @c, @d).map({ .head.($w).so }); ('matches' => alike(@all.List, (True, True, True, True)), 'ran' => alike(@ran.List, <block inner yes no>)) };
law 'a regex on a star uses the parameter of the block around it', (<foo fie>, <a b c>, <one two>).List, -> $l { my @rx = $l.map(-> $r { * ~~ /<$r>/ }); my @in = 'x' ~ $l[0], 'zzz', |$l; alike(@in.map(-> $f { (^@rx).grep({ @rx[$_]($f).so }).List }).List, @in.map(-> $f { (^$l).grep({ $f.contains($l[$_]) }).List }).List) };
law 'a regex on a star leaves its match in $/', (<foo fie>,).List, -> $l { my @rx = $l.map(-> $r { * ~~ /<$r>/ }); my @m = (for <fee foo fie fum> -> $f { @rx.grep({ $_($f) }).map({ ~$/ }).list }); same-str(@m.map({ '(' ~ .join(' ') ~ ')' }).join, '()(foo)(fie)()') };
law 'a string used in a regex is the same string afterwards', (1,), -> $ { my $s = 'qux' ~ ''; my $t = 'quux'; my $hit = 'quux' ~~ /<$t>/ && 'qux' ~~ /<$s>/; $hit.so && 'qux' eqv $s && $s.WHICH eq ('qu' ~ 'x').WHICH && $t eqv ('quu' ~ 'x') && 'quux' === ('quu' ~ 'x') };

# Sorting, choosing, skipping.
law 'sort by a block that makes a number, or by a plus and a star', @lists, -> $l { my @t = $l.map(~*); my @want = $l.sort.map(~*); my $x = +*; $x ~~ Code && alike(sort(-> $key { +$key }, @t).List, @want.List) && alike(sort($x, @t).List, @want.List) && alike(@t.sort($x).List, @want.List) };
law 'grep by a starred .defined, with type objects in the list', @lists, -> $l { alike((|$l, Mu, |$l, Any, Int).grep(*.defined).List, (|$l, |$l).List) };
law 'a star on the left of a list assignment passes a value over', @three, -> $a, $b, $c { my $x; my $y; (*, *, $x) = $a, $b, $c, 4, 5; my $one = $x; ($y, *, $x) = $c, $b, $a; same($one, $c) && same($y, $c) && same($x, $a) };
law 'combinations from a number up to a star', (0 .. 5).map({ ($_ .. 5).list.List }).List, -> $l { my $n = $l.elems; alike($l.combinations(2 .. *).List, (2 .. $n).map({ |$l.combinations($_) }).List) && alike((1, 2, 3).combinations(2 .. *).List, ((1, 2), (1, 3), (2, 3), (1, 2, 3))) };
law 'anything matches a star, Mu too', (Mu, Any, Int, Nil, 42, 'a', Whatever).List, -> Mu \v { my $one = v ~~ (*); my $two = Mu ~~ (*); same($one, True) && same($two, True) };

# In a where clause and at compile time.
law 'a starred where clause or a junction, with a default', ('* == 42', '42|3', '{ $_ == 42 }', '* > 41', '1|42').List, -> $w { my ($a, $b, $c, $bad) = EVAL "my class C \{ has \$.z is default(42) where $w }; my \$a is default(42) where $w; my subset Foo where $w; my Foo \$b is default(42); (C.new.z, \$a, \$b, (try \{ my Foo \$d = 2; 1 }))"; same($a, 42) && same($b, 42) && same($c, 42) && !$bad.defined };
law 'a starred block called in BEGIN', (1,), -> $ { (BEGIN (* == 42)(42)) === True && same((BEGIN (15, 16)[*-1]), 16) };
law 'no new HyperWhatever can be made',   (1,), -> $ { throws-a({ HyperWhatever.new }, X::Cannot::New) };
law 'a star given a variable is that variable, not another one with the same value', (|@x, |@words).List, -> $v { my $f = $v; my $g = $v; ($f ~~ (* =:= $f)) === True && ($f ~~ (* =:= $g)) === False && (* =:= $g)($f) === False && ($f =:= $g) === False };

done-laws;
