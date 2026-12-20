# Laws behind roast/S09-typed-arrays/native-int.t, native-num.t, native-str.t, native.t and native-decl.t: with the values these
# files use, and with every expected answer worked out place by place, not by the same method of another class
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints  = <int int8 int16 int32 int64 uint uint8 uint16 uint32 uint64>;
my @nums  = <num num64 num32>;
my @types = |@ints, |@nums, 'str';
my %new   = @types.map({ $_ => EVAL('sub (*@v) { my ' ~ $_ ~ ' @a; @a.push($_) for @v; @a }') });
my %of    = @types.map({ $_ => EVAL($_) });
my %array = @types.map({ $_ => EVAL("array[$_]") });
my %hole  = @types.map({ $_ => ($_ eq 'str' ?? '' !! .starts-with('num') ?? 0e0 !! 0) });
sub kind($t) { $t eq 'str' ?? 'str' !! $t.starts-with('num') ?? 'num' !! 'int' }

# The lists of the Roast files, then random ones.
my %lists = int => ((10, 15, 12, 16), (11, 16, 13, 17), (22, 32, 26, 34), (22, 22, 26, 34), (4, 5, 1, 2, 3), (1, 2), (2, 1), (1,), (), (0, 1, 2, 3, 4), (1 .. 10).List, (42, 10, 15, 6, 21, 25), |(^8).map({ (^rnd(9)).map({ rnd(6) }).eager.List })),
    num => ((1e0, 1.5e0, 1.2e0, 1.6e0), (4e0, 5e0, 4.4e0, 5.2e0), (4e0, 4e0, 4.4e0, 5.2e0), (4e0, 5e0, 1e0, 2e0, 3e0), (1e0, 2e0), (2e0, 1e0), (1e0,), (), (1 .. 10).map(*.Num).List, (4.2e0, 10.1e0, 10.5e0, 6.6e0), |(^8).map({ (^rnd(9)).map({ rnd(6) / 2e0 }).eager.List })),
    str => (<m e a t>, <n f b u>, <nn ff bb uu>, <nn nn bb uu>, <d e a b c>, <a b>, <b a>, ('a',), (), ('a' .. 'j').List, |(^8).map({ (^rnd(9)).map({ <a b c Z é zz>[rnd(6)] }).eager.List }));
# What a num32 holds is the nearest one there is.
my &as32 = EVAL 'sub ($v) { my num32 $x = $v; my num $y = $x; $y }';
my @lists = |(|@ints, 'num', 'num64', 'str').map(-> $t { |%lists{kind($t)}.map(-> $l { ($t, $l.List) }) }), |%lists<num>.map(-> $l { ('num32', $l.map({ as32($_) }).eager.List) });
my @full = @lists.grep({ $_[1].elems }).List;
sub given($t, $l) { %new{$t}(|$l) }

# Written with loops only, so that no list method is trusted twice.
sub take-all(&f) { my @out; f(@out); @out.List }
sub joined($sep, $l) { my $s = ''; my $i = 0; for $l.list { $s = $s ~ $sep if $i++; $s = $s ~ $_ }; $s }

law 'the type and its fresh arrays: Positional, Positional[T], of is T, whichever way they were made', @types, -> $t { my \A = %array{$t}; my \T = %of{$t}; my @mine := EVAL("my $t \@"); my @of := EVAL("my \@x of $t; \@x"); my @new := A.new;
    (('type object' => A, 'new' => @new, 'my T @' => @mine, 'of T' => @of, '.new of it' => @mine.new).map(-> $p { my \v = $p.value; |($p.key ~ ' is Positional' => v ~~ Positional, $p.key ~ ' is Positional[T]' => v ~~ EVAL("Positional[$t]"), $p.key ~ ' of' => v.of =:= T || v.of === T, $p.key ~ ' is array[T]' => v ~~ A) }).List) };

# What is stored.
my %some = int => (42, 100, 69, 70, 1, 22, 0), num => (4.2e0, 1e2, 6.9e0, 7e0, 2.2e0, 0e0), str => <a z b c foo>;
my @stores = (^200).map({ my $t = @types[$_ % (@types - 1)]; my $v = one-of(%some{kind($t)}); ($t, ($t eq 'num32' ?? as32($v) !! $v), (0, 1, 4, 9, 10)[rnd(5)]) }).List;
law 'a value stored past the end is given back, is the last element, and all before it are zeros', @stores, -> $t, $v, $i { my @a := given($t, ()); my $r = (@a[$i] = $v);
    ('given back' => alike($r, $v), 'read' => alike(@a[$i], $v), 'the last' => alike(@a[*-1], $v), 'elems' => equal(@a.elems, $i + 1), 'end' => equal(@a.end, $i), 'Int' => @a.Int === $i + 1, 'number' => +@a === $i + 1, 'Bool' => ?@a === True, 'before' => alike(take-all(-> @o { my $k = 0; while $k < $i { @o.push(@a[$k]); $k++ } }), (%hole{$t} xx $i).List),
     'join' => same-str(@a.join(':'), (~%hole{$t} ~ ':') x $i ~ $v), 'raku' => same-str(@a.raku, "array[$t].new(" ~ (%hole{$t}.raku ~ ', ') x $i ~ $v.raku ~ ')'), 'lazy' => @a.is-lazy === False) };
law 'the same for str: a hole is the empty string, in join, Str, gist and raku', (<a z foo é>.list X (0, 1, 4, 10)).map(*.List).List, -> $v, $i { my str @a; my $r = (@a[$i] = $v); my str @b = 'q', 'r'; @b = (); @b[$i] = $v; my str @c = $v; @c[$i + 1] = $v;
    ('given back' => alike($r, $v), 'the last' => alike(@a[$i], $v) && alike(@a[*-1], $v), 'elems' => equal(@a.elems, $i + 1) && equal(@b.elems, $i + 1), 'join' => same-str(@a.join(':'), ':' x $i ~ $v), 'emptied first' => same-str(@b.join(':'), ':' x $i ~ $v), 'grown' => same-str(@c.join(':'), $v ~ ':' x ($i + 1) ~ $v), 'raku' => same-str(@a.raku, 'array[str].new(' ~ '"", ' x $i ~ $v.raku ~ ')') && same-str(@b.raku, @a.raku), 'gist' => same-str(@a.gist, '[' ~ ' ' x $i ~ $v ~ ']')) };
law 'reading a hole or past the end of a str array gives the empty string', (0, 1, 5), -> $i { my str @a; my $x = @a[$i]; @a[$i + 2] = 'x'; $x === '' && @a[$i] === '' && equal(@a.elems, $i + 3) };
law 'emptied by =, it has no elements, and grows again from nothing', @stores, -> $t, $v, $i { my @a := given($t, ($v, $v, $v)); my $r = (@a = ()); my @sizes = @a.elems, @a.end, @a.Int, +@a, ?@a; @a[$i] = $v;
    ('given back' => equal($r.elems, 0) || equal($r.elems, $i + 1), 'empty' => alike(@sizes.List, (0, -1, 0, 0, False)), 'again' => equal(@a.elems, $i + 1) && alike(@a[$i], $v) && ($i == 0 || alike(@a[0], %hole{$t}))) };
law 'shortened by an assignment, then written far out: what was there before does not come back', (^60).map({ (|@ints, 'num', 'num64', 'num32')[$_ % 13], |((10, 5, 50), (100, 5, 50), (5, 1, 3), (3, 1, 5), (1 + rnd(20), 1 + rnd(5), rnd(30)))[$_ % 5] }).List, -> $t, $n, $m, $i { my $x = %some{kind($t)}[4]; my $v = $t eq 'num32' ?? as32($x) !! $x; my @a := given($t, $v xx $n); my @p = $v xx $m; @a = @p; my $w = %some{kind($t)}[1]; @a[$i] = $w;
    my @want = $v xx $m; my $k = $m; while $k < $i { @want[$k++] = %hole{$t} }; @want[$i] = $w; alike(@a.List, @want.List) };
law 'num arrays hold fractions, as near as the type can', pairs-of(@nums, (4.2e0, 6.9e0, 7e0, 1.5e0, 1.2e0, 1.6e0, 2.4e0, 4.4e0, 5.2e0, 10.1e0, 66.6e0, 1e2, 0.1e0)), -> $t, $v { my @a := given($t, ($v, $v)); my $r = (@a[1] = $v); my $s = [+] @a; near($r, $v, :tol(1e-6)) && near(@a[0], $v, :tol(1e-6)) && near($s, 2 * $v, :tol(1e-6)) };
law 'the whole list goes in by new, by = and by push, one value or many', @lists, -> $t, $l { my \A = %array{$t}; my @n := A.new(|$l); my @e := A.new; @e = $l.list; my @f := A.new($l.list); my $i = 0; my $same = True; for $l.list { $same = False unless @n[$i] eqv $_ && @e[$i] eqv $_; $i++ };
    ('each' => $same, 'sizes' => equal(@n.elems, $i) && equal(@e.elems, $i) && equal(@n.end, $i - 1) && equal(+@n, $i) && equal(@n.Int, $i), 'a list as the argument' => equal(@f.elems, $i), 'Bool' => ?@n === ($i > 0), 'lazy' => @n.is-lazy === False && @e.is-lazy === False) };

# Loops.
my %sum-up = @types.map({ $_ => EVAL('sub (@a) { my ' ~ $_ ~ ' $s = ' ~ %hole{$_}.raku ~ '; for @a { $s ' ~ ($_ eq 'str' ?? '~' !! '+') ~ '= $_ }; $s }') });
law 'a loop meets each element once, in order, also when it adds up in a native variable', @lists, -> $t, $l { my @a := given($t, $l); my $want = %hole{$t}; for $l.list { $want = $t eq 'str' ?? $want ~ $_ !! $want + $_ }; my @seen; for @a { @seen.push($_) }; ('seen' => alike(@seen.List, $l), 'total' => $t eq 'str' ?? same-str(%sum-up{$t}(@a), $want) !! near(%sum-up{$t}(@a), $want, :tol(1e-6))) };
law 'what a loop or a map does to $_ it does to the element, and the map gives the new values', @lists, -> $t, $l { my @a := given($t, $l); my @b := given($t, $l); my @c := given($t, $l); my $str = $t eq 'str';
    my &double = $str ?? { $_ ~ $_ } !! { $_ + $_ }; my @up; my @twice; for $l.list { @up.push($t eq 'num32' ?? as32($_.succ) !! $_.succ); @twice.push(double($_)) }; $_++ for @a; my @gave = $str ?? @b.map({ $_ ~= $_ }) !! @b.map(* *= 2);
    ('$_++' => alike(@a.List, @up.List), 'map gives' => alike(@gave.List, @twice.List), 'map changes' => alike(@b.List, @twice.List)) };

# The methods of a list, against loops.
law 'values, keys, kv, pairs, antipairs and pairup', @lists, -> $t, $l { my @a := given($t, $l); my (@k, @kv, @p, @ap, @pu); my $i = 0; for $l.list { @k.push($i); @kv.push($i); @kv.push($_); @p.push(Pair.new($i + 0, $_)); @ap.push(Pair.new($_, $i + 0)); @pu.push(Pair.new($l[$i - 1], $_)) if $i % 2; $i++ };
    ('values' => alike(@a.values.List, $l), 'keys' => alike(@a.keys.List, @k.List), 'kv' => alike(@a.kv.List, @kv.List), 'pairs' => alike(@a.pairs.List, @p.List), 'antipairs' => alike(@a.antipairs.List, @ap.List), 'pairup' => $i % 2 == 1 || alike(@a.pairup.List, @pu.List)) };
law 'flat is a Seq of the elements, eager the array itself, *-1 and *-2 count from the end', @lists, -> $t, $l { my @a := given($t, $l); my $n = $l.elems; ('flat' => @a.flat ~~ Seq && alike(@a.flat.List, $l), 'eager' => @a.eager === @a, 'the last two' => $n < 2 || alike(@a[*-1, *-2].List, ($l[$n - 1], $l[$n - 2]))) };
law 'sort: in order, with the same elements', @lists, -> $t, $l { my @a := given($t, $l); my @s = @a.sort; my $ordered = True; my $i = 1; while $i < @s.elems { $ordered = False if $t eq 'str' ?? @s[$i - 1] gt @s[$i] !! @s[$i - 1] > @s[$i]; $i++ }; my %n; %n{$_}++ for $l.list; %n{$_}-- for @s; my $left = 0; $left++ if $_ for %n.values;
    ('order' => $ordered, 'elements' => equal(@s.elems, $l.elems) && equal($left, 0), 'the array stays' => alike(@a.List, $l)) };
law 'unique, repeated and squish', @lists, -> $t, $l { my @a := given($t, $l); my (@u, @r, @q); my %seen; my $last; for $l.list { if %seen{$_.raku}++ { @r.push($_) } else { @u.push($_) }; @q.push($_) unless $last.defined && $last eqv $_; $last = $_ };
    ('unique' => alike(@a.unique.List, @u.List), 'repeated' => alike(@a.repeated.List, @r.List), 'squish' => alike(@a.squish.List, @q.List)) };
law 'join, Str, gist and raku', @lists, -> $t, $l { my @a := given($t, $l); my @r; for $l.list { @r.push($_.raku) }; ('join' => same-str(@a.join(':'), joined(':', $l)), 'Str' => same-str(@a.Str, joined(' ', $l)), 'gist' => same-str(@a.gist, '[' ~ joined(' ', $l) ~ ']'), 'raku' => same-str(@a.raku, "array[$t].new(" ~ joined(', ', @r) ~ ')')) };
law 'grep and first by a value and by a test, with every adverb', @full, -> $t, $l { my @a := given($t, $l); my $x = $l[$l.elems div 2]; my (@k, @kv, @p, @v, @less); my $i = 0; for $l.list { if $_ eqv $x { @k.push($i); @kv.push($i); @kv.push($_); @p.push(Pair.new($i, $_)); @v.push($_) }; @less.push($_) if $t eq 'str' ?? $_ le $x !! $_ < $x; $i++ };
    my @found = $t eq 'str' ?? @a.grep(* le $x) !! @a.grep(* < $x); my $f = @k[0];
    ('a test' => alike(@found.List, @less.List), 'grep' => alike(@a.grep($x).List, @v.List), 'grep :k' => alike(@a.grep($x, :k).List, @k.List), 'grep :kv' => alike(@a.grep($x, :kv).List, @kv.List), 'grep :p' => alike(@a.grep($x, :p).List, @p.List), 'grep :v' => alike(@a.grep($x, :v).List, @v.List),
     'first' => alike(@a.first($x), $x), 'first :k' => alike(@a.first($x, :k), $f), 'first :kv' => alike(@a.first($x, :kv).List, ($f, $x)), 'first :p' => alike(@a.first($x, :p), Pair.new($f, $x)), 'first :v' => alike(@a.first($x, :v), $x)) };
law 'reduced by + or ~ it is the total', @full, -> $t, $l { my @a := given($t, $l); my $want; for $l.list { $want = $want.defined ?? ($t eq 'str' ?? $want ~ $_ !! $want + $_) !! $_ }; $t eq 'str' ?? same-str(([~] @a), $want) !! equal(([+] @a), $want) && equal(@a.sum, $want) };
law 'sum, with and without :wrap, of more than 32 bits', ((^200000), (1 .. 65536), (2**31 .. 2**31 + 40), (0 .. 1), (-70000 .. 10)), -> $r { my int @a = $r.list; my ($low, $high) = $r.int-bounds; my $want = ($low + $high) * ($high - $low + 1) div 2; ('sum' => equal(@a.sum, $want), ':wrap' => equal(@a.sum(:wrap), $want)) };
law 'equal element by element, two arrays match; one value more, and they do not', @lists, -> $t, $l { my @a := given($t, $l); my @b := given($t, $l); my $before = @a ~~ @b; @b.push(%some{kind($t)}[0]); my $after = @a ~~ @b; $before === True && $after === False };

# Between native and plain.
law 'assigned to a plain array, and from it, every element in its place', @lists, -> $t, $l { my @n := given($t, $l); my @p = @n; my $x = %some{kind($t)}[4]; my $y = %some{kind($t)}[1]; my @f = flat $x, @n, $y; my @m := given($t, ()); my @u = $l.list; @m = @u; my $ok = @p.elems == $l.elems && @f.elems == $l.elems + 2 && @m.elems == $l.elems; my $i = 0; for $l.list { $ok = False unless @p[$i] eqv $_ && @f[$i + 1] eqv $_ && @m[$i] eqv $_; $i++ };
    ('elements' => $ok, 'ends' => alike(@f[0], $x) && alike(@f[$i + 1], $y)) };
my %ranges = int => ((1 .. 50), (1 .. 10), ^5), num => ((1e0 .. 5e0), (1e0 .. 10e0), (21e0 .. 30e0)), str => (('a' .. 'z'), ('a' .. 'j'), ('k' .. 't'));
law 'a range fills it, and :exists ends with it', @types.map(-> $t { |%ranges{kind($t)}.map(-> $r { ($t, $r.item) }) }).List, -> $t, $r { my @a := given($t, ()); my $gave = (@a = $r<>).List; my @want; my $x = $r.list[0]; my $n = $r.list.elems; my $last = $r.list[$n - 1]; while @want.elems < $n { @want.push($x); $x = $x.succ };
    ('given back' => alike($gave, @want.List), 'elements' => alike(@a.List, @want.List) && alike(@a[$n - 1], $last), ':exists' => (@a[0]:exists) === True && (@a[$n - 1]:exists) === True && (@a[$n]:exists) === False, 'reading further' => $t eq 'str' || alike(@a[$n + 4], %hole{$t}) && equal(@a.elems, $n)) };
law 'a slice by a range has the type of the array', @lists.grep({ $_[1].elems > 1 }).List, -> $t, $l { my @a := given($t, $l); my $s = @a[^2]; my $whole := %array{$t}.new($l[0], $l[1]); ($s.WHAT === %array{$t}) && alike($s.List, ($l[0], $l[1])) && ($s eqv $whole) };
my %both = @types.map({ $_ => EVAL('sub (' ~ $_ ~ ' $a, ' ~ $_ ~ ' $b) { $a ' ~ ($_ eq 'str' ?? '~' !! '+') ~ ' $b }') });
law 'spread over the native parameters of a call', (|@types.map({ ($_, |(kind($_) eq 'str' ?? <a h> !! kind($_) eq 'num' ?? (39e0, 3e0) !! (39, 3))) }), |@types.map({ ($_, |(kind($_) eq 'str' ?? <x y> !! kind($_) eq 'num' ?? (0.5e0, 2e0) !! (7, 11))) })).List, -> $t, $x, $y { my @a := given($t, ($x, $y)); alike(%both{$t}(|@a), $t eq 'str' ?? $x ~ $y !! $x + $y) };
law 'where a Real is asked for with a coercion, a native array is the number of its elements', @lists, -> $t, $l { my @a := given($t, $l); my sub f(Real(Cool) $n) { $n }; my sub g(Int(Cool) $n) { $n }; ('Real(Cool)' => f(@a) === $l.elems, 'Int(Cool)' => g(@a) === $l.elems) };
law 'what is assigned through first, head and tail lands in the array', (('int', (1, 2, 3), (42, 666, 137)), ('num', (1e0, 2e0, 3e0), (42e0, 666e0, 137e0)), ('str', <a b c>, <foo bar baz>), ('int', (7, 8), (1, 2, 3)), ('str', <q r s t>, <x y z>)), -> $t, $l, $v { my @a := given($t, $l); my $f = (@a.first = $v[0]); my $f2 = @a.first; my $h = (@a.head = $v[1]); my $h2 = @a.head; my $e = (@a.tail = $v[2]); my $e2 = @a.tail; my @want = $l.list; @want[0] = $v[1]; @want[$l.elems - 1] = $v[2];
    ('first' => alike($f, $v[0]) && alike($f2, $v[0]), 'head' => alike($h, $v[1]) && alike($h2, $v[1]), 'tail' => alike($e, $v[2]) && alike($e2, $v[2]), 'array' => alike(@a.List, @want.List)) };

# What is refused.
my %bad = int => ('it real good', 'omg', 'wtf'), num => ('it real good', 'omg', 'wtf'), str => (42, 66, 666);
law 'a value of another type is refused by each method, one or several, and the array stays', (@types X <push append unshift prepend>).map(*.List).List, -> $t, $m { my ($x, $y, $z) = %bad{kind($t)}.list; my $v = %some{kind($t)}[4]; my @a := given($t, ()); @a.push($v); my $one = exception-of { @a."$m"($x) }; my $two = exception-of { @a."$m"($y, $z) };
    ('one' => $one.defined, 'the type' => $m eq 'append' | 'prepend' || ($one ~~ X::TypeCheck && $one.got ~~ $x.WHAT), 'two' => $two.defined, 'still usable' => do { my $n = @a.elems; @a.push($v); equal(@a.elems, $n + 1) }) };
law 'no element can be bound or deleted, and the message names the kind of array', @types, -> $t { my $v = %some{kind($t)}[4]; my @a := given($t, ($v, $v)); my $b = exception-of { @a[0] := my $z }; my $c = exception-of { @a[0] := $v }; my $d = exception-of { @a[0]:delete }; my $k = $t.subst(/\d+/, '');
    ('bind' => $b.defined && same-str($b.message, "Cannot bind to a native $k array"), 'bind a value' => $c.defined, 'delete' => $d.defined && same-str($d.message, "Cannot delete from a native $k array"), 'unchanged' => equal(@a.elems, 2)) };
my @endless = |@types.grep({ kind($_) eq 'int' }).map({ |(($_, '0 .. Inf'), ($_, '^Inf'), ($_, '2, 4, 8 ... *'), ($_, 'lazy 1 .. 100')) }), |@nums.map({ |(($_, '0e0 .. Inf'), ($_, '-Inf .. 0e0'), ($_, '2e0, 4e0, 8e0 ... *'), ($_, 'lazy 1e0 .. 100e0')) }), ('str', 'lazy "a" .. "z"'), ('str', '"a" ... *');
law 'a lazy or endless list is refused, and the exception says for which array', @endless, -> $t, $e { my $s = exception-of { EVAL "my $t \@a; (\@a = $e)" }; my $p = $e ~~ /'Inf'/ ?? Nil !! exception-of { EVAL "my $t \@a; \@a.splice(0, 0, ($e))" };    # (Rakudo takes -Inf .. 0e0 for ever there)
    ('=' => $s.defined, 'says which' => so($e ~~ /'Inf'/ && kind($t) eq 'int') || ($s ~~ X::Cannot::Lazy && same-str($s.what, "array[$t]") && ($e !~~ /'Inf'/ || same-str($s.action, 'initialize'))), 'splice' => so($e ~~ /'Inf'/) || ($p ~~ X::Cannot::Lazy && $p.defined)) };
my @wrong = 'my int @a = 1, "a"', 'my int @a = 1, 1e0', 'my int @a = 1, 2**65', 'my str $a = "a"; my int @a = 1, $a', 'my num $a = 1e0; my int @a = 1, $a', 'my $a = 2**65; my int @a = 1, $a', 'my str @a = "a", 1', 'my str @a = "a", 1e0', 'my int $a = 1; my str @a = "a", $a', 'my num $a = 1e0; my str @a = "a", $a',
    'my num @a = 1e0, 1', 'my num @a = 1e0, "a"', 'my int $a = 1; my num @a = 1e0, $a', 'my str $a = "a"; my num @a = 1e0, $a', 'my $p = [1, "a"]; my int @a = $p.list', 'my int @a; @a = "a", 1';
my @right = 'my int @a = 1, 2', 'my int @a = 1, 2**62', 'my int $a = 1; my int @a = 1, $a', 'my str @a = "a", "b"', 'my str $a = "a"; my str @a = "a", $a', 'my num @a = 1e0, 2e0', 'my num $a = 1e0; my num @a = 1e0, $a';
law 'a list with one value of another type cannot be assigned: a literal or a variable', (|@wrong.map({ ($_, True) }), |@right.map({ ($_, False) })).List, -> $program, $dies { (exception-of { EVAL "$program; \@a.elems" }).defined === $dies };
law 'array without a type in brackets makes nothing', (('array.new', True), ('array.new(1)', True), ('array.new(1, 2)', True), ('array[int].new(1, 2)', False), ('array[int].new', False)), -> $program, $dies { (exception-of { EVAL $program }).defined === $dies };
law 'a hole in a plain array is a zero in a native one: the arrays are equal', (0 .. 5).list, -> $i { my @p; @p[$i] = 1; my int @a = @p; my int @w = |(0 xx $i), 1; (@a eqv @w) && equal(@a.elems, $i + 1) };

# native-int.t: -1 in an array of an unsigned type.
law 'a number below zero in an array of an unsigned type: the assignment gives it back, the array holds it counted from the top', (<uint uint8 uint16 uint32 uint64> X (-1, -2, -100)).List, -> $t, $v { my @a := %array{$t}.new; my $bits = +($t.comb(/\d+/)[0] // 64); my $said = (@a[0] = $v) + 0;
    ('given back' => equal($said, $v), 'positive' => @a[0] > 0, 'kept' => equal(@a[0] + 0, 2 ** $bits + $v), 'elems' => equal(@a.elems, 1)) };

done-laws;
