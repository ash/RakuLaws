# Laws behind roast/S09-typed-arrays/native.t, native-decl.t, native-int.t, native-num.t and native-str.t
# Not covered: the speed of .sum(:wrap); S02-types/native.raku has the laws about the range of each type
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# For each element type: how to make a value of it from a small number, and what a hole holds.
# (int8 and the rest hold -128 .. 127 at least; unsigned types get non-negative numbers.)
my %make = |(<int int8 int16 int32 int64>.map({ $_ => { $_ - 5 } })), |(<uint uint8 uint16 uint32 uint64>.map({ $_ => { $_ + 0 } })), |(<num num32 num64>.map({ $_ => { ($_ - 5) / 4e0 } })), 'str' => { ('', 'a' .. 'z').flat[$_] };
my @types = %make.keys.sort.List;
my %new   = @types.map({ $_ => EVAL('-> *@v { my ' ~ $_ ~ ' @a = @v; @a }') });
my %type  = @types.map({ $_ => EVAL($_) });
my %hole  = @types.map({ $_ => ($_ eq 'str' ?? '' !! .starts-with('num') ?? 0e0 !! 0) });
my @lists = (^280).map({ my $t = @types[$_ % @types]; ($t, (^rnd(8)).map({ %make{$t}(rnd(11)) }).eager.List) }).List;
sub arr($t, $l) { %new{$t}(|$l) }

law 'the type: array[T], Positional of T, and of is T', @types, -> $t { my @a := arr($t, ()); my \T = %type{$t};
    ('is' => @a ~~ array[T], 'Positional' => @a ~~ Positional && @a ~~ Positional[T], 'of' => @a.of === T, 'new' => @a.new.of === T && array[T].new.of === T, 'name' => array[T].raku eq "array[$t]") };
law 'it holds what it was given', @lists, -> $t, $l { my @a := arr($t, $l); my \T = %type{$t};
    ('List' => alike(@a.List, $l), 'new' => alike(array[T].new(|$l).List, $l), 'elems' => equal(@a.elems, $l.elems) && equal(+@a, $l.elems) && equal(@a.end, $l.elems - 1) && equal(@a.Int, $l.elems), 'Bool' => ?@a === ?$l, 'lazy' => @a.is-lazy === False) };
law 'a missing element reads as zero or the empty string, and the array does not grow', @lists, -> $t, $l { my @a := arr($t, $l); my $x = @a[$l.elems + 3]; ('value' => $x === %hole{$t}, 'elems' => equal(@a.elems, $l.elems), 'exists' => !(@a[$l.elems]:exists) && so((^$l.elems).map({ @a[$_]:exists }).all)) };
law 'writing past the end fills the gap with zeros, also after a clear', pairs-of(@lists, (0 .. 12).list, :n(200)), -> $tl, $i { my ($t, $l) = $tl.list; my @a := arr($t, $l); my $v = %make{$t}(6); @a[$i] = $v; my @b := arr($t, $l); @b.unshift($v); @b = (); @b[$i] = $v;
    my @want = $l.list; @want.push(%hole{$t}) while @want.elems <= $i; @want[$i] = $v; ('grown' => alike(@a.List, @want.List), 'cleared first' => alike(@b.List, (|(%hole{$t} xx $i), $v).List)) };

# A run of operations against a plain array.
my @ops = (^200).map({ my $t = @types[$_ % @types]; my &m = %make{$t}; ($t, (^rnd(8)).map({ m(rnd(11)) }).eager.List, (^(1 + rnd(8))).map({ (one-of(<push unshift append prepend pop shift store splice slice>), rnd(9), m(rnd(11)), m(rnd(11))) }).eager.List) }).List;
sub play(@a, $ops) { my @out; for $ops.list -> ($op, $i, $v, $w) { given $op {
    when 'push' { @a.push($v) }; when 'unshift' { @a.unshift($v, $w) }; when 'append' { @a.append($v, $w) }; when 'prepend' { @a.prepend($v, $w) }
    when 'pop' { @out.push(@a.pop) if @a }; when 'shift' { @out.push(@a.shift) if @a }; when 'store' { @a[$i min @a.elems] = $v }; when 'slice' { @a[0, 1] = $v, $w }
    when 'splice' { @out.append(@a.splice($i min @a.elems, 2, $v, $w, $v).List) } } }; (@a.List, @out.List) }
law 'a run of operations gives what it gives on a plain array', @ops, -> $t, $l, $ops { my @n := arr($t, $l); my @p = $l.list; alike(play(@n, $ops), play(@p, $ops)) };
law 'list methods give what they give on the list', @lists, -> $t, $l { my @a := arr($t, $l); my $x = %make{$t}(6);
    ('map' => alike(@a.map({ ($_, 1) }).List, $l.map({ ($_, 1) }).List), 'grep' => alike(@a.grep($x).List, $l.grep($x).List), 'grep :k' => alike(@a.grep($x, :k).List, $l.grep($x, :k).List), 'grep :p' => alike(@a.grep($x, :p).List, $l.grep($x, :p).List),
     'first' => alike(@a.first($x), $l.first($x)), 'first :k' => alike(@a.first($x, :k), $l.first($x, :k)), 'sort' => alike(@a.sort.List, $l.sort.List), 'reverse' => alike(@a.reverse.List, $l.reverse.List), 'rotate' => alike(@a.rotate(2).List, $l.rotate(2).List),
     'unique' => alike(@a.unique.List, $l.unique.List), 'repeated' => alike(@a.repeated.List, $l.repeated.List), 'squish' => alike(@a.squish.List, $l.squish.List), 'join' => same-str(@a.join(':'), $l.join(':')), 'min' => alike(@a.min, $l.min), 'max' => alike(@a.max, $l.max)) };
law 'keys, values, kv, pairs, antipairs and pairup', @lists, -> $t, $l { my @a := arr($t, $l);
    ('keys' => alike(@a.keys.List, $l.keys.List), 'values' => alike(@a.values.List, $l.values.List), 'kv' => alike(@a.kv.List, $l.kv.List), 'pairs' => alike(@a.pairs.List, $l.pairs.List), 'antipairs' => alike(@a.antipairs.List, $l.antipairs.List),
     'pairup' => !($l.elems %% 2) || alike(@a.pairup.List, $l.pairup.List), 'flat' => @a.flat ~~ Seq && alike(@a.flat.List, $l), 'eager' => @a.eager === @a) };
law 'sum and [+] of the numeric ones', @lists.grep({ $_[0] ne 'str' }).List, -> $t, $l { my @a := arr($t, $l); my $want = $l.sum; ('sum' => equal(@a.sum, $want), ':wrap' => equal(@a.sum(:wrap), $want), '[+]' => equal(([+] @a), $want)) };
law 'a loop and a map can change the elements', @lists.grep({ $_[0] ne 'str' }).List, -> $t, $l { my @a := arr($t, $l); $_++ for @a; my $one = @a.map(* + 0).eager.List; @a.map({ $_ += 1 }).sink; alike($one, $l.map(* + 1).List) && alike(@a.List, $l.map(* + 2).List) };
law 'head, tail and first give places that can be assigned to', (<int num str> X (1 .. 5)).map(*.List).List, -> $t, $n { my &m = %make{$t}; my @a := arr($t, (^$n).map(&m).List); my ($x, $y, $z) = m(7), m(8), m(9); my $f = (@a.first = $x); my $a = @a[0]; my $h = (@a.head = $y); my $b = @a[0]; my $l = (@a.tail = $z);
    ('first' => $f === $x && $a === $x, 'head' => $h === $y && $b === $y, 'tail' => $l === $z && @a[*-1] === $z, 'size' => equal(@a.elems, $n)) };

# Text.
law 'Str, gist and raku', @lists, -> $t, $l { my @a := arr($t, $l); ('Str' => same-str(@a.Str, $l.join(' ')), 'gist' => same-str(@a.gist, '[' ~ $l.join(' ') ~ ']'), 'raku' => same-str(@a.raku, "array[$t].new(" ~ $l.map(*.raku).join(', ') ~ ')')) };
law '.raku evaluates to an equal array', @lists.head(42).List, -> $t, $l { my @a := arr($t, $l); my \b = EVAL(@a.raku); b ~~ array[%type{$t}] && alike(b.List, $l) };

# Assignment.
law 'an assignment replaces everything that was there', pairs-of(@lists, @lists, :n(200)), -> $x, $y { my ($t, $l) = $x.list; my $m = $y[1].map({ %make{$t}($y[1].first($_, :k)) }).List; my @a := arr($t, $l); my @b := arr($t, $l); my @c := arr($t, $l); my @plain = $m.list; my @native := arr($t, $m);
    @a = @plain; @b = @native; @c = $m.Seq; my @d := arr($t, $l); @d = %make{$t}(6); ('plain' => alike(@a.List, $m), 'native' => alike(@b.List, $m), 'Seq' => alike(@c.List, $m), 'one value' => alike(@d.List, (%make{$t}(6),))) };
law 'native to plain and back', @lists, -> $t, $l { my @n := arr($t, $l); my @p = @n; my @m := arr($t, ()); @m = @p; my $v = %make{$t}(6); my @f = flat $v, @n, $v; ('plain' => alike(@p.List, $l) && @p.WHAT === Array, 'native' => alike(@m.List, $l), 'surrounded' => alike(@f.List, ($v, |$l, $v))) };
law 'a hole in a plain array becomes a zero', (0 .. 6).list, -> $i { my @p; @p[$i] = 1; my int @a = @p; alike(@a.List, (|(0 xx $i), 1).List) };
law 'smartmatch of native arrays compares their elements', pairs-of(@lists, @lists, :n(150)), -> $x, $y { my ($t, $l) = $x.list; my @a := arr($t, $l); my @b := arr($t, $l); my @c := arr($t, (|$l, %make{$t}(6))); ?(@a ~~ @b) === True && ?(@a ~~ @c) === False };
law 'a slice is the list of its elements', pairs-of(@lists.grep({ $_[1].elems > 2 }).List, (0 .. 2).list, :n(100)), -> $x, $i { my ($t, $l) = $x.list; my @a := arr($t, $l); alike(@a[$i, 0].List, ($l[$i], $l[0])) && alike(@a[*-1, *-2].List, $l[*-1, *-2].List) && alike(@a[^2].List, $l[^2].List) };
law 'a slice by a range is an array of the same type', @types, -> $t { my @a := arr($t, (6, 7, 8).map(%make{$t}).List); @a[^2] ~~ array[%type{$t}] && equal(@a[^2].elems, 2) };
law 'a native array spreads over the parameters of a call', pairs-of((^11).list, (^11).list, :n(50)), -> $x, $y { my int @a = $x, $y; my sub f(int $p, int $q) { $p * 100 + $q }; equal(f(|@a), $x * 100 + $y) };

# What is refused.
my @misfit = ('int', 'a'), ('int', 1e0), ('int', 2 ** 65), ('num', 'a'), ('num', 1), ('str', 1), ('str', 1e0);
law 'a value of another type is refused, and what was there stays', @misfit, -> $t, $x { my $v = %make{$t}(6); my @a := arr($t, ($v, $v));
    ('list' => throws-a({ arr($t, ($v, $x)) }), 'push' => throws-a({ @a.push($x) }), 'push many' => throws-a({ @a.push($x, $x) }), 'append' => throws-a({ @a.append($x) }), 'append many' => throws-a({ @a.append($x, $x) }),
     'unshift' => throws-a({ @a.unshift($x) }), 'prepend' => throws-a({ @a.prepend($x) }), 'store' => throws-a({ @a[0] = $x }), 'elements' => @a[0] === $v && @a[1] === $v) };
law 'pop and shift of an empty array fail, and say so', @types, -> $t { my @a := arr($t, ()); my $p = exception-of { @a.pop }; my $s = exception-of { @a.shift };
    ('pop' => $p ~~ X::Cannot::Empty && $p.action eq 'pop' && $p.what eq "array[$t]", 'shift' => $s ~~ X::Cannot::Empty && $s.action eq 'shift' && $s.what eq "array[$t]") };
law 'an element cannot be bound or deleted', @types, -> $t { my @a := arr($t, (%make{$t}(6),)); my $x = %make{$t}(6); throws-a({ @a[0] := $x }) && throws-a({ @a[0]:delete }) };
law 'a lazy list is refused, by assignment and by splice', ('int' => '1 .. 100', 'int' => '2, 4, 8 ... *', 'num' => '1e0 .. 100e0', 'str' => '"a" ... *'), -> $p { my $t = $p.key; my $e = $p.value;
    ('store' => throws-a({ EVAL "my $t \@a = lazy ($e); \@a[1]" }, X::Cannot::Lazy), 'splice' => throws-a({ EVAL "my $t \@a; \@a.splice(0, 0, (lazy ($e)))" }, X::Cannot::Lazy)) };
law 'array without a type cannot be made', [(), (1,), (1, 2)], -> $l { throws-a({ array.new(|$l) }) };

# What the methods give back, and the adverbs of grep and first.
sub other-type($t) { $t eq 'str' ?? 42 !! 'C-C-C-C-Combo Breaker!' }
my @eight = @types.map(-> $t { ($t, (^8).map({ %make{$t}($_) }).List) }).List;
law 'grep and first with each adverb name the places and the values that are equal', @lists, -> $t, $l { my @a := arr($t, $l); my $x = $l ?? $l[* div 2] !! %make{$t}(6); my @at = (^$l.elems).grep({ $l[$_] eqv $x }); my $f = @at[0];
    ('grep' => alike(@a.grep($x).List, ($x xx @at).List), 'grep :k' => alike(@a.grep($x, :k).List, @at.List), 'grep :kv' => alike(@a.grep($x, :kv).List, @at.map({ |($_, $x) }).List), 'grep :p' => alike(@a.grep($x, :p).List, @at.map({ $_ => $x }).List), 'grep :v' => alike(@a.grep($x, :v).List, ($x xx @at).List),
     (!@at ?? ('none' => !@a.first($x).defined) !! ('first' => alike(@a.first($x), $x), 'first :k' => alike(@a.first($x, :k), $f), 'first :kv' => alike(@a.first($x, :kv).List, ($f, $x)), 'first :p' => alike(@a.first($x, :p), $f => $x), 'first :v' => alike(@a.first($x, :v), $x)))).flat.List };
law 'pick and roll give its elements', @lists.grep({ $_[1].elems }).List, -> $t, $l { my @a := arr($t, $l); my @some = @a.pick, @a.roll, |@a.roll(5), |@a.pick(2); ('each is there' => so(@some.map(-> $x { $l.first({ $_ eqv $x }).defined }).all), 'pick(*) is all of them' => alike(@a.pick(*).sort.List, $l.sort.List)) };
law 'push, append, unshift and prepend give back the array itself', @lists, -> $t, $l { my $x = %make{$t}(6); my $y = %make{$t}(7); my sub does($name, @with, $want) { my @a := arr($t, $l); my $r := @a."$name"(|@with); "$name of { +@with }" => $r === @a && alike(@a.List, $want.List) }
    (does('push', [$x], (|$l, $x)), does('push', [$x, $y], (|$l, $x, $y)), does('append', [$x], (|$l, $x)), does('append', [$x, $y], (|$l, $x, $y)), does('unshift', [$x], ($x, |$l)), does('unshift', [$x, $y], ($x, $y, |$l)), does('prepend', [$x], ($x, |$l)), does('prepend', [$x, $y], ($x, $y, |$l))) };
law 'an assignment gives back what was assigned: a list, nothing, a range, a slice', @lists, -> $t, $l { my @a := arr($t, (%make{$t}(6),)); my $n = $l.elems + 1; my $x = %make{$t}(8); my $y = %make{$t}(9); my $r = $t eq 'str' ?? ('a' .. 'h') !! $t.starts-with('num') ?? (1e0 .. 5e0) !! (1 .. 50);
    ('a list' => alike((@a = $l.list).List, $l), 'nothing' => alike((@a = ()).List, ()) && equal(@a.elems, 0), 'a range' => alike((@a = $r<>).List, $r.List) && alike(@a.List, $r.List), 'a slice' => alike((@a[1, 2] = $x, $y).List, ($x, $y)) && alike(@a.head(4).List, ($r[0], $x, $y, $r[3]))) };
law 'a range in a scalar is one index, the number of its elements', pairs-of(@eight, (0 .. 7).list), -> $tl, $k { my ($t, $l) = $tl.list; my @a := arr($t, $l); my $r = ^$k; my $s = 11 .. 10 + $k; ('$r' => alike(@a[$r], $l[$k]), 'my $ =' => alike(@a[my $ = ^$k], $l[$k]), 'from 11' => alike(@a[$s], $l[$k])) };
law 'a plain array with one value of another type is refused, wherever it stands', @lists, -> $t, $l { my @p = |$l, other-type($t); my @q = other-type($t), |$l; my @a := arr($t, ()); ('last' => throws-a({ @a = @p; 1 }), 'first' => throws-a({ @a = @q; 1 }), 'by itself' => do { my @r = $l.list; alike((@a = @r).List, $l) }) };
law 'a hole in a plain array becomes zero or the empty string in each type', pairs-of(@types, (0 .. 4).list), -> $t, $i { my $v = %make{$t}(7); my @p; @p[$i] = $v; my @a := arr($t, ()); @a = @p; alike(@a.List, (|(%hole{$t} xx $i), $v).List) };
law 'NaN and the infinities are held as given', pairs-of(<num num32 num64>.list, ((NaN, -Inf, Inf), (Inf, NaN), (-Inf,), (NaN, NaN, 0e0)), :n(12)), -> $t, $l { my @a := arr($t, $l); my @b := arr($t, ()); my $r = (@b[^$l.elems] = $l.list).List; alike(@a.List, $l) && alike(@b.List, $l) && alike($r, $l) };
law '[~] joins the elements', @lists, -> $t, $l { my @a := arr($t, $l); same-str(([~] @a), $l.join) };

done-laws;
