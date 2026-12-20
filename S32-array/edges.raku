# Laws behind roast/S32-array/pop.t, push.t, shift.t, unshift.t, splice.t, delete.t, create.t, elems.t, kv.t, perl.t and rotate.t
# (the ends of an array, holes, lazy arrays, arguments of every kind, and what is refused)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @lists = (), (5,), (1, 2), (1 .. 10).List, |(^40).map({ (^rnd(8)).map({ rnd(19) - 9 }).eager.List });

# ---- splice: each argument spelt in every way ----

my %at = 'Int' => -> $n, $len { $n }, 'IntStr' => -> $n, $len { IntStr.new($n, ~$n) }, 'block' => -> $n, $len { { $n } }, 'sub' => -> $n, $len { sub ($got) { $got - ($len - $n) } }, '*-k' => -> $n, $len { * - ($len - $n) };
my @splices = ((|%at.keys.sort, '*') X (|%at.keys.sort, '*', 'none') X <none list arguments>).grep({ .[1] ne 'none' || .[2] eq 'none' }).map(-> $way { |(^2).map({ my $l := one-of(@lists); my $off = rnd($l.elems + 1); (($way.join(' '), <method sub>[$_]).join(' '), $l, $off, rnd($l.elems - $off + 1), one-of(@lists)) }) }).List;
law 'splice takes its offset and its size as a number, a word that is one, a *, or something to call with what there is', @splices, -> $way, $l, $o, $s, $r { my ($off, $size, $with, $form) = $way.words; my $n = +$l; my $from = $off eq '*' ?? $n !! $o; my $take = $size eq '*' | 'none' ?? $n - $from !! $s min $n - $from;
    my @args = $off eq '*' ?? Whatever.new !! %at{$off}($o, $n); @args.push($size eq '*' ?? Whatever.new !! %at{$size}($s min $n - $from, $n - $from)) if $size ne 'none'; @args.append($with eq 'list' ?? ([@$r],) !! @$r) if $with ne 'none';
    my @a = @$l; my $got = $form eq 'sub' ?? splice(@a, |@args) !! @a.splice(|@args); ('taken' => alike($got, [$l[$from ..^ $from + $take]]), 'left' => alike(@a, [|$l.head($from), |($with eq 'none' ?? () !! @$r), |$l.skip($from + $take)])) };
law 'a splice past the end takes what there is, of a lazy array too', pairs-of(@lists, (1, 2, 50).list), -> $l, $more { my @e = @$l; my $off = @e div 2; my @want = @e.skip($off); my $size = @want + $more; my @a = @$l; my @z = |@e.head($off), |lazy @want; my @m = @$l; my @seen;
    my $a = @a.splice($off, $size); my $z = @z.splice($off, $size); my $c = @m.splice(-> $n { @seen.push($n); $off }, -> $n { @seen.push($n); $size min $n });
    ('plain' => alike($a, @want) && alike(@a, [@e.head($off)]), 'lazy' => alike($z.List.eager, @want.List) && alike(@z.List.eager, @e.head($off).List), 'called with' => alike(@seen, [+@e, @e - $off]) && alike($c, @want)) };
law 'an array spliced into itself puts in what it held before', @splices.head(60).map({ .[1, 2, 3] }).List, -> $l, $off, $size { my @a = @$l; my @b = @$l; my @c = @$l; my $s = $size min $l - $off; my @want = |$l.head($off), |@$l, |$l.skip($off + $s);
    my $got = @a.splice($off, $s, @a); splice(@b, $off, $s, @b); @c.splice(*, 0, @c); ('method' => alike(@a, @want), 'sub' => alike(@b, @want), 'taken' => alike($got, [$l.skip($off).head($s)]), 'at the end' => alike(@c, [|@$l, |@$l])) };
law 'splice gives the same Array whatever is done with it', @splices.map({ .[1, 2, 3] }).List, -> $l, $off, $size { my $s = $size min $l - $off; my @want = $l.skip($off).head($s); my &cut = { my @t = @$l; splice @t, $off, $s }; my sub slurp(*@got) { @got };
    my @a = cut(); my @b = slurp(cut()); my $c = item cut(); my @d = item cut(); ('assigned' => alike(@a, @want), 'slurped' => alike(@b, @want), 'item' => alike($c, @want), 'item assigned' => @d == 1 && alike(@d[0]<>, @want), 'truth' => ?cut() === ?@want) };
my @outside = |(@lists X (1, 2, 7)).map({ my $n = .[0].elems; my $k = .[1]; |(('Offset', .[0], $n + $k, Any, $n + $k), ('Offset', .[0], -$k, Any, -$k), ('Offset', .[0], *-($n + $k), Any, -$k), ('Size', .[0], $n div 2, -$k, -$k), ('Size', .[0], $n div 2, *-($n - $n div 2 + $k), -$k)) });
law 'splice outside the array names the argument, what it got and the range there is', @outside, -> $which, $l, $off, $size, $bad { my @a = @$l; my $n = +@a; my @args = $size.defined ?? ($off, $size) !! ($off, 1); my $want = $which eq 'Offset' ?? "0..$n" !! "0..^{$n - $n div 2}";
    my &fields = -> $e { $e ~~ X::OutOfRange ?? ($e.what, $e.got, $e.range.gist) !! $e.^name }; my $m = fields(exception-of({ @a.splice(|@args) })); my $s = fields(exception-of({ splice(@a, |@args) })); my $expected = ("$which argument to splice", $bad, $want);
    ('method' => alike($m, $expected), 'sub' => alike($s, $expected), 'unchanged' => alike(@a, [@$l])) };
law 'a typed array refuses to splice in what is not of its type, and stays as it was', (<Int Str Num> X ('foo', 42, 1e0, 2.5, Any, Rat)).grep(-> $x { $x[1] !~~ ::($x[0]) }).map({ (.[0], [.[1]]) }).List, -> $type, $bad { my %new = Int => { my Int @ = 1, 2, 3 }, Str => { my Str @ = <a b c> }, Num => { my Num @ = 1e0, 2e0, 3e0 }; my @a := %new{$type}(); my @was = @a; my $v := $bad[0];
    my $of = @a.of; my &is-it = -> $e { $e ~~ X::TypeCheck::Splice && $e.action eqv 'splice' && $e.got === $v.WHAT && $e.expected === $of || Mismatch.new(got => ($e.^name, $e.?action, $e.?got), want => ('X::TypeCheck::Splice', 'splice', $v.WHAT)) }; my $m = exception-of({ @a.splice(1, 1, $v) }); my $s = exception-of({ splice @a, 1, 1, $v }); my $l = exception-of({ @a.splice(1, 1, [$v,]) }); ('method' => is-it($m), 'sub' => is-it($s), 'list' => is-it($l), 'unchanged' => alike(@a.List, @was.List)) };

# ---- an array, its holes and its ends, against a hash of what is there ----

# Operations: p(op), s(hift), dN (delete), aNvV (assign V at N), uV (push), fV (unshift). V may be Any, which is no hole.
my @scripts = 'p a3v42', 's a3v42', 'd2 a3v42', 'd0 s', 'd2 d1', 'a1vAny a2v5 d2', 'd1 s s', |(^250).map({ (^(1 + rnd(8))).map({ my $v = rnd(6) ?? rnd(50) !! 'Any'; given rnd(8) { when 0 { 'p' }; when 1 { 's' }; when 2 | 3 { 'd' ~ rnd(6) }; when 4 | 5 { 'a' ~ rnd(8) ~ 'v' ~ $v }; when 6 { "u$v" }; default { "f$v" } } }).join(' ') });
my %new = 'Array' => { my @ = @$_ }, 'Array[Int]' => { my Int @ = @$_ }, 'is default' => { my @a is default(42) = @$_; @a }; my %none = 'Array' => Any, 'Array[Int]' => Int, 'is default' => 42;
law 'pop, shift, push, unshift, :delete and assigning past the end keep the holes and the length right', (@scripts X %new.keys.sort).map({ (.[0], .[1], one-of(<method sub>)) }).List, -> $script, $kind, $form { my @a := %new{$kind}((10, 20, 30)); my $sub = $form eq 'sub'; my @m = (10,), (20,), (30,); my @bad; my $none := %none{$kind}; my &val = { $_ eq 'Any' ?? ($kind eq 'Array[Int]' ?? Int !! Any) !! .Int };
    for $script.words { my $got; my $want; my $op = .substr(0, 1); my $rest = .substr(1);
        if $op eq 'p' | 's' { next unless @m; $got = $op eq 'p' ?? ($sub ?? pop(@a) !! @a.pop) !! $sub ?? shift(@a) !! @a.shift; my $c = $op eq 'p' ?? @m.pop !! @m.shift; $want = $c.elems ?? $c[0] !! $none }
        elsif $op eq 'd' { my $n = +$rest; $got = @a[$n]:delete; $want = $n < @m && @m[$n].elems ?? @m[$n][0] !! $none; if $n < @m { @m[$n] = (); if $n == @m.end { @m.pop while @m && !@m[*-1].elems } } }
        elsif $op eq 'a' { my ($n, $v) = $rest.split('v'); $got = $want = val($v); @a[$n] = $got; @m.push(()) while @m < $n; @m[$n] = ($want,) }
        elsif $op eq 'u' { my $v := val($rest); $sub ?? push(@a, $v) !! @a.push($v); @m.push(($v,)) }
        else { my $v := val($rest); $sub ?? unshift(@a, $v) !! @a.unshift($v); @m.unshift(($v,)) };
        @bad.push($_) unless $got === $want };
    my $is = (^@a.elems).map({ @a[$_]:exists ?? @a[$_].raku !! @a[$_] === $none ?? '-' !! 'not a hole' }).join(' '); my $to = @m.map({ .elems ?? .[0].raku !! '-' }).join(' ');
    ('answers' => alike(@bad.List, ()), 'array' => same-str($is, $to)) };
my @holey = |(^20).map({ my @w = (^(1 + rnd(7))).map({ rnd(3) ?? ~rnd(50) !! '-' }); @w.push('7'); @w.join(' ') }), '1 2 3', '- 5';
law 'an array with holes as a list has Nil there, as a Slip the default, and maps and writes itself', (@holey X ('Array', 'is default')).List, -> $row, $kind { my @a := %new{$kind}(()); for $row.words.kv -> $i, $w { @a[$i] = $w.Int unless $w eq '-' }; my $none := %none{$kind}; my @w = $row.words;
    my \l = @a.List; my \s = @a.Slip; my @b is default(99) = @a.List; my @back = EVAL @a.raku; my &right = -> \got, &hole { [&&] (^@w).map(-> $i { @w[$i] eq '-' ?? so hole(got, $i) !! got[$i] === @w[$i].Int }) };
    ('List' => l.elems == @w && right(l, -> \g, $i { g[$i] =:= Nil }), 'Slip' => s.elems == @w && right(s, -> \g, $i { g[$i] === $none }), 'List assigned' => right(@b, -> \g, $i { g[$i] === 99 }), 'map' => alike(@a.map({ 1 }).List, (1 xx @w).List) && alike((map { 1 }, @a).List, (1 xx @w).List), 'raku' => right(@back, -> \g, $i { g[$i] === $none })) };
law 'a string of an array is its elements with a space between', lists-of(<a b cd 7 0 x-y>, :max(6)), -> $l { my @a = @$l; my $s = ''; for @$l.kv -> $i, $w { $s ~= ' ' if $i; $s ~= $w }; ('~' => same-str(~@a, $s), 'Str' => same-str(@a.Str, $s), 'in a string' => same-str("@a[]", $s)) };

# ---- lazy arrays ----

law 'shift takes the first elements off an endless array', (|(^12), 100).List, -> $n { my @a = 1 .. Inf; my @b = 5, 7 ... *; my @x = (^$n).map({ @a.shift }); my @y = (^$n).map({ shift @b }); ('range' => alike(@x, [1 .. $n]) && @a[0] == $n + 1, 'sequence' => alike(@y, [(^$n).map({ 5 + 2 * $_ })]) && @b[0] == 5 + 2 * $n) };
law 'an element deleted from an endless array gives the default', (0, 1, 2, 5, 40).list, -> $i { my @a is default(99) = 1 ... *; my @b = 1 .. Inf; @a[$i]:delete; my $got = @b[$i]:delete; ('gone' => !(@a[$i]:exists) && !(@b[$i]:exists), 'default' => @a[$i] === 99 && @b[$i] === Any, 'given back' => $got === $i + 1, 'next' => @a[$i + 1] === $i + 2 && @b[$i + 1] === $i + 2) };
law 'a clone of an array, partly read and endless or whole, goes its own way', ((True, False) X (0, 1, 3, 20) X (^6)).List, -> $endless, $read, $at { my @a = $endless ?? (1, * * 3 + 1 ... *) !! (1, * * 3 + 1 ... *).head(25); @a[^$read].eager if $read; my @b = @a.clone; my @e = 1; @e.push(@e[*-1] * 3 + 1) for ^24; my $same = alike(@a[^20].List, @b[^20].List) && alike(@b[^20].List, @e[^20].List);
    @b[$at] = 'b'; @a[$at + 1] = 'a'; my $apart = @a[$at] eqv @e[$at] && @b[$at + 1] eqv @e[$at + 1] && @b[$at] eq 'b' && @a[$at + 1] eq 'a'; @a.unshift(100); my $one = @b[$at] eq 'b' && @a[0] == 100; @b.shift; @b.shift; my $two = @a[0] == 100 && @a[1] eqv ($at == 0 ?? 1 !! 1); @b.push('end') if !$endless;
    ('same at first' => $same, 'changed apart' => $apart, 'unshift' => $one, 'shift' => $two, 'length' => $endless || @a == 26 && @b == 24) };
my %lazy = 'pop @a' => { my @a = 1 .. Inf; pop @a }, '@a.pop' => { my @a = 1 .. Inf; @a.pop }, 'splice in, sub' => { my @a = ^3; splice @a, 0, 0, 1 .. Inf }, 'splice in, method' => { my @a = ^3; @a.splice(0, 0, 1 .. Inf) }, 'splice in, typed' => { my Int @a = ^3; @a.splice(0, 0, 1 .. Inf) }, '.elems' => { my @a = 1 .. Inf; @a.elems }, '.reverse' => { my @a = 1 .. Inf; @a.reverse }, '.rotate' => { my @a = 1 .. Inf; @a.rotate };
law 'what needs the end of an endless array throws X::Cannot::Lazy', %lazy.keys.sort.List, -> $what { throws-a(%lazy{$what}, X::Cannot::Lazy) };
law 'counting from the end of an endless array dies', <untyped Int sequence>, -> $kind { my %c = untyped => { my @a = 1 .. Inf; @a[*-1] }, Int => { my Int @a = 1 .. Inf; @a[*-1] }, sequence => { my @a = 1, 2 ... *; @a[*-1] }; exception-of(%c{$kind}).defined };

# ---- what goes in ----

law 'a list put in front or behind is one element, however it is written', (@lists X <List Array Range Hash>).List, -> $l, $as { my $v := $as eq 'List' ?? $l<> !! $as eq 'Array' ?? [@$l] !! $as eq 'Range' ?? (1 .. $l.elems) !! %( $l.map({ $_ => 1 }) ); my @e = $v.list; my @a = 7, 8; my @b = 7, 8; my @c = 7, 8; unshift @a, $v<>; @b.unshift: $v<>; push @c, $v<>;
    ('unshift' => @a == 3 && alike(@a[0].list.List, @e.List) && alike(@a[1, 2], (7, 8)), 'method' => alike(@b, @a), 'push' => @c == 3 && alike(@c[2].list.List, @e.List) && alike(@c[0, 1], (7, 8))) };
law 'push, unshift, append, prepend and assignment copy a scalar', (<push unshift append prepend assign> X (1, 5, 'a', 2.5)).List, -> $how, $v { my &put = -> $x { my @t; if $how eq 'assign' { @t[0] = $x } else { @t."$how"($x) }; @t }; my $x = $v; my @a := put($x); my @b; push @b, $x; my @c; unshift @c, $x; $x = 'other'; my $kept = all(@a[0], @b[0], @c[0]) === $v; @a[0] = @b[0] = @c[0] = 'new'; ('element' => so $kept, 'variable' => $x eq 'other') };
law 'the subs with no values change nothing', (@lists X <push unshift append prepend>).List, -> $l, $how { my @a = @$l; my $got := do given $how { when 'push' { push(@a) }; when 'unshift' { unshift(@a) }; when 'append' { append(@a) }; default { prepend(@a) } }; ('left' => alike(@a, [@$l]), 'gives the array' => $got =:= @a) };
law 'a sequence up to n has n + 1 elements, each in its place, and fills an array as assigning one by one does', (|(^12), 50).List, -> $n { my @a = 0 ... $n; my @b; my $i = 0; @b[$i++] = $_ for 0 .. $n; my Int @c; @c[$_] = $_ for 0 .. $n; ('elems' => equal(+@a, $n + 1), 'one by one' => equal(+@b, $n + 1) && alike(@a, @b), 'typed' => equal(+@c, $n + 1) && alike(@c.List, @a.List), 'Array' => @a ~~ Array && @a.WHAT === Array && @c ~~ Array) };
my class Shelf { has Int @.ints; has Str @.strs; has Method @.slots }
law 'an array that is an attribute refuses what is not of its type', (<ints strs slots> X <push unshift> X ('a', 1, 2.5, [1, 2])).grep({ !(.[0] eq 'ints' && .[2] ~~ Int) && !(.[0] eq 'strs' && .[2] ~~ Str) }).List, -> $which, $how, $v { my $s = Shelf.new; my $e = exception-of({ $s."$which"()."$how"($v) }); ('refused' => $e ~~ X::TypeCheck::Assignment, 'empty' => $s."$which"().elems == 0) };
my @refused = ('pop', X::TypeCheck::Argument), ('shift()', X::TypeCheck::Argument), ('push()', X::TypeCheck::Argument), ('unshift()', X::TypeCheck::Argument), ('42.pop', X::Method::NotFound), ('42.shift', X::Method::NotFound), ('42.push(3)', X::Multi::NoMatch), ('42.unshift(3)', X::Multi::NoMatch), |('pop(@a, 10)', '@a.pop(10)', '@a.pop = 3', 'pop(@a) = 3', 'shift(@a, 10)', '@a.shift(10)', 'push @a, a => 52', 'append @a, a => 52', 'unshift @a, a => 52', 'prepend @a, a => 52').map({ ($_, Exception) });
law 'calls of pop, shift, push and unshift that make no sense are refused', @refused, -> $code, $type { my $e = exception-of({ EVAL 'my @a = 1 .. 5; ' ~ $code }); $e ~~ $type || Mismatch.new(got => $e.^name, want => $type.^name) };

# ---- odds and ends ----

my %empty = List => { () }, Array => { [] }, Slip => { ().Slip }, 'cached Seq' => { ().Seq.cache };
law 'an empty list of any kind rotates to the empty list', (%empty.keys.sort X (Any, 0, 1, -1, 5, -7)).List, -> $kind, $n { my \l = %empty{$kind}(); alike(($n.defined ?? l.rotate($n) !! l.rotate).List, ()) };
law 'the kv of a Pair is its key and its value, a list in the value staying one', ((1, 'x', [1, 2], (3, 4, 5), [baz => 42, sloth => 43], [], %( :1a )).map({ [$_,] }) X ('bar', 0, '')).List, -> $box, $k { my $v := $box[0]; my $p = Pair.new($k, $v); ('method' => $p.kv.elems == 2 && $p.kv[0] === $k && alike($p.kv[1]<>, $v<>), 'sub' => kv($p).elems == 2 && kv($p)[0] === $k && alike(kv($p)[1]<>, $v<>)) };
law 'an array and a hash that hold each other come back from .raku holding each other', (^6).List, -> $depth { my %h; my @b; %h = :b(%h), :c(@b); @b = %h, @b, 42; my @t = EVAL @b.raku; my $at := @t; $at := $at[1] for ^$depth; my $in := $at[0]; $in := $in<b> for ^$depth; my @c; @c = 7, @c; my $r := EVAL @c.raku; $r := $r[1] for ^$depth; ('array' => $at[2] === 42, 'through the hash' => $in<c>[2] === 42, 'alone' => $r[0] === 7) };
law '[$_] holds the elements of a list or an array that a loop or a map goes over, and one that is in a scalar whole', pairs-of(int-lists(:n(40)), int-lists(:n(40)), :n(60)), -> $k, $l { my $n = $k.elems; my $m = $l.elems; my @a = $k.list; my @b = $l.list;
    my @loop; for @a, @b { @loop.push: [$_].elems }; my @scalar; for $k, $l { @scalar.push: [$_].elems };
    ('map' => alike((@a, @b).map({ [$_].elems }).List, ($n, $m)), 'for' => alike(@loop, [$n, $m]), 'List' => alike((@a.List, @b.List).map({ [$_].elems }).List, ($n, $m)), 'in a scalar' => alike(@scalar, [1, 1]), 'with a comma' => alike((@a, @b).map({ [$_,].elems }).List, (1, 1))) };

done-laws;
