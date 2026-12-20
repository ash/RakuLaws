# Laws behind roast/S02-types/list.t, lists.t, lazy-lists.t, flattening.t, hash.t, hash_ref.t and
# catch_type_cast_mismatch.t, the parts list.raku and hash.raku leave out.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @lists = (|int-lists(:n(50)), (5, 7, 8), <a b c d e>.List).List;
my @full  = @lists.grep(*.elems).List;
my @words = (|words-domain(:n(20)).grep(*.chars), 'a', 'b', 'c').List;
my @keys  = lists-of(@words, :n(40)).map({ $_.unique.List }).grep(*.elems).List;

# Lists.
law 'a list as a string is its elements with spaces between', @lists, -> $l { my $s = $l.join(' '); same-str(~$l.List, $s) && same-str($l.List.Str, $s) && same-str(~(5, 7, 8), '5 7 8') && same-str((5, 7, 8).Str, '5 7 8') && same-str(~<5 7 8>, '5 7 8') && same-str(<5 7 8>.Str, '5 7 8') };
law 'an empty list, written out, as a list and as an item', (1,), -> $ { my $item = ().item.raku; same-str(().raku, '()') && same-str($item, '$( )') && alike(EVAL($item), ().item) && ().item.VAR.WHAT === EVAL($item).VAR.WHAT };
law 'rotate by n: element i is element i + n, going round; the list stays as it was', (|(|(1, 2, -2, 0, 5, 15, 7, -8, '2', 2.5).map({ (<a b c d e>.List, $_) })), |pairs-of(@full, (|(-20 .. 20), '2', '-3', 2.5).List)).List, -> $l, $n { my $p = $l.List; my $k = $n.Int; my $want = (^$l.elems).map({ $l[($_ + $k) % $l.elems] }).List; my $r = $p.rotate($n).List; my $s = $n ~~ Int ?? rotate($p, $n) !! $r;
    ('method' => alike($r.List, $want), 'sub' => alike($s.List, $want), 'by one' => alike($p.rotate.List, (|$l.skip(1), $l[0])) && alike(rotate($p).List, (|$l.skip(1), $l[0])), 'unchanged' => alike($p, $l.List)) };
law 'two lists of the same things are not the same list', @lists, -> $l { my $x = |$l, 1; my $a = $l.List; my $b = $l.map({ $_ }).List; my $c := ($a, 1); my $d := ($a, 1); !($a === $b) && ($a eqv $b) && ($a === $a) && !($c === $d) && !((42, 1) === (42, 1)) && !((my $x2 = 42, 1) === (42, 1)) && !((my $x3 = 42, 1) === (my $y = 42, 1)) && !((my $x4 = 42, 1) === (my $y2 := $x4, 1)) };
law 'List.new of one list has one element, of several things all of them', @lists, -> $l { my $one = List.new($l.List); my $all = List.new(|$l); equal($one.elems, 1) && alike($one[0], $l.List) && same-str(~$one, ~$l) && equal($all.elems, $l.elems) && alike($all, $l.List) };
law 'a List made of variables holds their values, and cannot be assigned', @full, -> $l { my $l1 := List.new: $l.elems, 2, my $ = 3; alike($l1, ($l.elems, 2, 3)) && throws-a({ $l1[0] = 42 }, X::Assignment::RO) && alike($l1, ($l.elems, 2, 3)) };
law 'no method changes a List',          (|(|<push pop shift unshift append prepend>.map({ ($_, (1, 2, 3)) })), |pairs-of(<push pop shift unshift append prepend>, @lists, :n(60))).List, -> $m, $l { my $list = $l.List; my $e = exception-of({ $list."$m"(42) }); $e ~~ X::Immutable && $e.method eq $m && $e.typename eq 'List' && alike($list, $l.List) };
law 'nothing can be bound in a List, where it has a variable either', (0 .. 9).list, -> $n { my $s = $n; my $l = (1, 2, $s); throws-a({ $l[0] := 10 }, X::Bind) && throws-a({ $l[2] := 10 }, X::Bind) && alike($l, (1, 2, $n)) };
law 'sum adds up whole numbers, broken ones and numbers written as strings', (|int-lists(:n(40)), (1, 2, 3, 4), (.1, .2, .3, .4), <1 2 3 4>.List, <1.5 -2>.List).List, -> $l { my $s = 0; for $l.list { $s = $s + $_ }; same($l.List.sum, $s) && same(sum($l.List), $s) };
law 'sum of what is not a number throws', (<a b c d>.List, (1, 'x')).List, -> $l { throws-a({ $l.sum }, X::Str::Numeric) && throws-a({ [+] $l.list }, X::Str::Numeric) };
law 'sum of a list with junctions is a junction of all the sums', pairs-of(int-lists(:n(20), :max(4)), pairs-of((1 .. 9).list, (10 .. 19).list, :n(12)).map({ (.[0] | .[1]).item }).List, :n(12)), -> $l, Mu $j { my @a = |$l; @a.push($j); @a.push(6 | 7); my $sum := @a.sum; my $sub := sum(@a); my $red := [+] @a; my $base = $l.sum;
    my @j; $j.THREAD({ @j.push($_) }) if $j.^can('THREAD'); so(($sum, $sub, $red).map(-> Mu $s { so($s == $base + 6 + any(1 .. 19)) }).List.grep(!*).elems == 0) };
law 'sum of junctions, case by case',    (1,), -> $ { my @a = 2, 3|4, 5, 6|7; my Mu $s = @a.sum; my Mu $t = sum(@a); my Mu $u = [+] @a; my $ok = True; for 16, 17, 18 -> $n { $ok &&= so($s == $n) && so($t == $n) && so($u == $n) }; $ok && !so($s == 42) && !so($t == 15) && $s ~~ Junction && same-str($s.gist, $t.gist) && same-str($s.gist, $u.gist) };
law 'first and grep with a regex on a pair', @words, -> $w { my $p = 'key-' ~ $w => 2; alike($p.first(/key/), $p) && alike($p.grep(/key/).List, ($p,)) && alike((a => 2).grep(/a/), ((a => 2),).Seq) && alike($p.grep(/zzzz/).List, ()) && !$p.first(/zzzz/).defined };

# Lists on the left of an assignment.
law 'a list of variables takes values in order, and may name itself on the right', (|((23, 24, 19), (23, 42, 5), (1, 2, 3)), |triples-of((0 .. 9).list, (0 .. 9).list, (0 .. 9).list, :n(60))).List, -> $x, $y, $z { my ($a, $b, $c) = $x, $y, $z; my $all = alike(($a, $b, $c), ($x, $y, $z)); ($a, $b) = ($b, $a); my $two = alike(($a, $b, $c), ($y, $x, $z)); ($a, $b, $c) = ($c, $a, $b); my $three = alike(($a, $b, $c), ($z, $y, $x)); my $only = 42; ($only, *) = ($x, $y); ('assigned' => $all, 'two swapped' => $two, 'three swapped' => $three, 'with a star' => same($only, $x)) };
law 'a slice of a list of variables can be assigned, where it has variables', (|((23, 24),), |pairs-of((0 .. 9).list, (0 .. 9).list, :n(40))).List, -> $x, $y { my $foo = -1; my $bar = -2; try { ($foo, 42, $bar, 19)[0, 2] = ($x, $y) }; my $set = $foo == $x && $bar == $y; $set && throws-a({ ($foo, 42, $bar, 19)[1, 3] = (23, 24) }) && $foo == $x && $bar == $y };

# Infinite and lazy lists.
law 'an array without an end can be spliced and assigned to', pairs-of((0 .. 6).list, (0 .. 6).list), -> $at, $n { my @a = 1 .. Inf; my @cut = @a.splice($at, $n); my @b = 1 .. Inf; @b[$at] = 99; my @c = 1 .. Inf; @c[$at, $at + 1] = (98, 99);
    ('cut' => alike(@cut.List, ($at + 1 .. $at + $n).List), 'left' => alike(@a[^10].List, (|(1 .. $at), |($at + $n + 1 .. 10 + $n)).List), 'one' => alike(@b[^8].List, (1 .. 8).map({ $_ == $at + 1 ?? 99 !! $_ }).List), 'two' => @c[$at] == 98 && @c[$at + 1] == 99 && @c[$at + 2] == $at + 3) };
law 'a long slice of an endless array can be moved inside it', (1, 9, 100, 5000).List, -> $by { my @a = 1 .. Inf; @a[1 .. 10002] = @a[1 + $by .. 10002 + $by]; @a[0] == 1 && @a[1] == 2 + $by && @a[2] == 3 + $by && @a[10002] == 10003 + $by && @a[10003] == 10004 };
law 'the number of elements of a list without an end is a Failure', ('(1 ... Inf)', '(1 ... *)', '(1, 2, 4 ... *)', '(1 .. *).list', '(1 xx *)').List, -> $p { my $f = EVAL("$p.elems"); my $is = $f ~~ Failure; my $e = $f.exception; $f.so; $is && $e ~~ X::Cannot::Lazy };
law 'Z, X and X~ ask a lazy list only for what is taken', (1 .. 5).list, -> $k { my $done; my sub lazy-list($n) { $done = False; (gather { take $_ for 0 ..^ $n; $done = True }).lazy }; my @e = <a b c d e f>; my @ran;
    my \a = lazy-list(10); my @a = (a Z @e)[^$k]; @ran.push($done); my \b = lazy-list(10); my @b = (@e Z b)[^$k]; @ran.push($done); my \c = lazy-list(10); my @c = (c X @e)[^($k * 4)]; @ran.push($done); my \d = lazy-list(10); my @d = (d X~ @e)[^($k * 4)]; @ran.push($done);
    my @same = (^10 Z @e)[^$k]; my @cross = (^10 X~ @e)[^($k * 4)]; alike(@ran.List, (False, False, False, False)) && alike(@a, @same) && alike(@d, @cross) };
law 'kv, pairs and antipairs of a lazy list are lazy', (2 .. 10).list, -> $n { my $done; my sub lazy-list { $done = False; (gather { take $_ for 0 ..^ $n; $done = True }).lazy }; my @ran; my \a = lazy-list(); my @a = a.kv; @ran.push($done); my \b = lazy-list(); my @b = b.pairs; @ran.push($done); my \c = lazy-list(); my @c = c.antipairs; @ran.push($done);
    alike(@ran.List, (False, False, False)) && alike(@a[^4].List, (0, 0, 1, 1)) && alike(@b[^2].List, (0 => 0, 1 => 1)) && alike(@c[^2].List, (0 => 0, 1 => 1)) };
law 'flat before a list and a sequence without an end takes the array apart', @full, -> $l { my @wat = flat [|$l], 10, 11 ... *; alike(@wat[^($l.elems + 4)].List, (|$l, 10, 11, 12, 13)) };

# What is flattened.
law 'push adds a hash or an array as one thing, append adds what is in it', @keys, -> $k { my @foo = |$k; my %foo = $k.map({ $_ => 1 }); my @a = 0,; push @a, {}; push @a, %foo; push @a, []; push @a, @foo; my $five = @a.elems; my @b = 0,; append @b, %foo; @b.append: %foo; my @c = 0,; append @c, (my %empty); @c.append: %empty; @c.push: |%empty; @c.push: |(my @none);
    ('push' => $five == 5 && @a[2] ~~ Hash && @a[2].elems == %foo.elems && @a[4].elems == @foo.elems, 'append' => equal(@b.elems, 1 + 2 * %foo.elems) && so(@b.skip(1).map({ $_ ~~ Pair }).all), 'empty' => equal(@c.elems, 1)) };
law 'push and unshift of several things do the same as subs and as methods', (|(((1, 2), ()),), |pairs-of(@lists, @lists, :n(60))).List, -> $k, $l { my \values = $k.List; my @a = |$l; my @b = |$l; push @a, values, 3; @b.push: values, 3; my @c = |$l; my @d = |$l; unshift @c, values, 3; @d.unshift: values, 3; alike(@a, @b) && equal(@a.elems, $l.elems + 2) && alike(@a[$l.elems], values) && alike(@c, @d) && alike(@c[0], values) && @c[1] == 3 };
law 'an item in a subscript is one subscript: a number of elements, or a string', @full, -> $l { my @a = ^20; my %h = a => 1, b => 2, 'a b' => 3; my $key = ~$l; %h{$key} = 'whole'; same(@a[$[|$l]], $l.elems) && alike(@a[$[|$l], 0].List, ($l.elems, 0)) && same(%h{$[|$l]}, 'whole') && same(%h{$[<a b>]}, 3) && alike(%h{<a b>}.List, (1, 2)) };
law '@$x and %$x take an itemized array or hash apart', @keys, -> $k { my $a = [ $k.map({ $_ => 1 }) ]; my $h = $k.map({ $_ => 1 }).Hash; my @aa = @$a; my %ha = %$a; my @ah = @$h; my %hh = %$h; equal(+@aa, $k.elems) && equal(+%ha, $k.elems) && equal(+@ah, $k.elems) && equal(+%hh, $k.elems) };
law 'flat of a type object is that type in a list', (Array, List, Range, Supply, Iterable.^pun, Hash, Int, array).List, -> $T { my $f = $T.flat.List; equal($f.elems, 1) && $f[0] === $T };

# Hashes.
law 'a % variable is a Hash from the start, and when it is made from anything', @keys, -> $k { my %none; my %flat = |$k.map({ |($_, 1) }); my %pairs = $k.map({ $_ => 1 }); my sub made { my %h = a => 1; %h }; my sub given(%h) { %h ~~ Hash && %h.does(Hash) }; my %h := made(); %none ~~ Hash && %none.does(Hash) && %flat ~~ Hash && %flat.does(Hash) && alike(%flat, %pairs) && %h ~~ Hash && given(%h) && given(%none) };
law 'map over an itemized hash gets the hash, over a hash its pairs', @keys, -> $k { my %h = $k.map({ $_ => 1 }); my $item = %h; alike((map { .WHAT }, $item).List, (Hash,)) && alike((map { .WHAT }, ${ a => 1, b => 2 }).List, (Hash,)) && equal((map { .WHAT }, %h).elems, $k.elems) && so((map { $_ ~~ Pair }, %h).all) };
law 'a slice of a hash can be assigned, in a scalar too', (|((<1st 3rd>.List, 2), (<one three>.List, 5)), |pairs-of(@keys, (0 .. 9).list, :n(60))).List, -> $k, $x { my %h = other => 'o'; my $r = { other => 'o' }; my @v = $k.map({ .chars + $x }); %h{$k.list} = @v; $r{$k.list} = @v; my %g = a => 1; %g<one three> = (3, 1); %g{'one', 'two'} = (5, 10); %g<foo> = [3, 1];
    ('each value' => so($k.kv.map(-> $i, $n { %h{$n} === @v[$i] && $r{$n} === @v[$i] }).all), 'the rest' => %h<other> eq 'o' && %h.elems == $k.elems + 1, 'angle brackets' => %g<one> == 5 && %g<three> == 1 && %g<two> == 10, 'an array as a value' => %g<foo>[0] == 3 && %g<foo>[1] == 1 && %g<foo>.elems == 2) };
law 'a hash as a string is a line for each pair, with a tab between key and value', @keys, -> $k { my %h = $k.map({ $_ => .chars }); same-str((~%h).lines.sort.join('|'), $k.map({ "$_\t{.chars}" }).sort.join('|')) };
law 'a value that is an array keeps its elements', (|((<k1 k2>.List, 11), (<k1 k2>.List, 21)), |pairs-of(@keys, (1 .. 20).list, :n(40))).List, -> $k, $n { my %h = $k.map({ $_ => [$n .. $n + 4] }); so($k.map({ %h{$_}.elems == 5 && %h{$_}[0] == $n && %h{$_}[*-1] == $n + 4 && %h{$_} ~~ Array }).all) && !%h<no-such-key>.defined };
law 'a missing element assigned to itself is undefined', @words, -> $w { my %h; %h{$w} = %h{$w}; !defined(%h{$w}) };
law 'a variable with nothing in it can be subscripted, and has nothing there', @words, -> $w { my $x; my $y = $x{$w}; my $z = $x[3]; !$y.defined && !$z.defined && !$x.defined };
law 'empty curlies after a scalar take the hash in it apart', @keys, -> $k { my $h = $k.map({ $_ => 1 }).Hash; my @r; @r.push($_) for $h{}; my $b := { a => 1, b => 2, c => 3 }; my @s; @s.push($_) for $b{}; equal(@r.elems, $k.elems) && so(@r.map({ $_ ~~ Pair }).all) && equal(@s.elems, 3) };
law 'a match is a key like its text',    (1,), -> $ { my %h = ab => 'x', a => 'y'; 'abc' ~~ /^(.)./; same(%h{$/}, 'x') && same(%h{$0}, 'y') };
law 'a hash has no places from its end', @keys, -> $k { my $f = {}[*-1]; my $is = $f ~~ Failure; $f.so; $is };
law 'item of a hash, written out, is the hash with a dollar', @keys, -> $k { my %h = $k[0] => 1; my $s = item(%h).raku; same-str($s, '$' ~ %h.raku) && same-str(item(my %a = a => 1).raku, (${ a => 1 }).raku) };
law 'list and cache of a hash or a Map are its pairs, as a List', @keys, -> $k { my %h = $k[0] => 42; my %m := Map.new(($k[0] => 42)); my $want = ($k[0] => 42,); alike(%h.list, $want) && alike(%h.cache, $want) && alike(%m.list, $want) && alike(%m.cache, $want) && %h.list.WHAT === List };
law 'the of of Hash and of a new Hash is Mu', (1,), -> $ { Hash.of === Mu && Hash.new.of === Mu && same-str(Hash.of.^name, 'Mu') };
law 'a clone of a hash is another hash', @keys, -> $k { my %a = $k.map({ $_ => 1 }); my %b := %a.clone; %b{$k[0]} = 256; %b<brand-new> = 1; alike(%a, $k.map({ $_ => 1 }).Hash) && %b{$k[0]} == 256 && equal(%b.elems, $k.elems + 1) };
law 'Hash.new of named arguments is Hash.new of pairs', @keys, -> $k { my %n = $k.map({ $_ => .chars }); alike(Hash.new(|%n), Hash.new((%n.pairs))) && alike(Hash.new(:42a, :666b), Hash.new((:42a, :666b))) && equal(Hash.new(:42a).elems, 1) };
law 'hash(...) makes a Hash of keys and values', @keys, -> $k { my $c = hash($k.map({ |($_, 1) })); my $d = hash 'a', 1, "b", 2; $c.isa(Hash) && $d.isa(Hash) && alike($c, $k.map({ $_ => 1 }).Hash) && alike($d, { a => 1, b => 2 }) };
law 'a hash that holds itself goes on for ever', @words, -> $w { my %h = val => $w; %h<ref> = %h; %h.isa(Hash) && %h<ref>.isa(Hash) && %h<ref><ref>.isa(Hash) && same(%h<ref><val>, $w) && same(%h<ref><ref><val>, $w) && same(%h<ref><ref><ref><ref><val>, $w) };

# A scalar can hold an array, then a hash, then a number.
my @held = (2, 'text', [0], [0, 1], {a => 1}, {b => 34}, (1, 2), :a(1)).List;
law 'a scalar takes a container in place of a value, and a value in place of a container', pairs-of(@held, @held), -> $a, $b { my $x = $a; my $is = $x.WHAT === $a.WHAT; $x = $b; $is && $x.WHAT === $b.WHAT && alike($x, $b) && ($x ~~ Hash) === ($b ~~ Hash) && ($x ~~ Array) === ($b ~~ Array) };

# More.
law 'grep with a regex that has a variable of the block around it', pairs-of(@words, @words), -> $w, $v { my $p = $w => 2; alike(($w, "x$w", 'ZZ').grep(/$w/).List, ($w, "x$w")) && alike($p.grep(/$w/).List, ($p,)) && alike($p.first(/$w/), $p) };
law 'a hash slice by a slipped list', @keys, -> $k { my %h; %h{|$k} = |$k.map({ .uc }); my %g = $k.map({ $_ => .chars }); alike(%h, $k.map({ $_ => .uc }).Hash) && alike(%g{|$k}.List, $k.map({ .chars }).List) };
law 'a slipped hash in a method call is named arguments, so that push adds nothing', @keys, -> $k { my %h = $k.map({ $_ => 1 }); my @b = 0, 1; @b.push: |%h; equal(@b.elems, 2) };

done-laws;
