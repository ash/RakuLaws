# Laws behind roast/S03-operators/buf.t, bit.t, boolean-bitwise.t, basic-types.t, composition.t, infixed-function.t and repeat.t:
# buffers of every width and their pieces, bits of strings and of whole Nums, one-argument forms, what things are, composing and repeating.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Buffers.
my @bufs = Buf, buf8, buf16, buf32, buf64;
my @blobs = Blob, blob8, blob16, blob32, blob64;
my @both = |@bufs, |@blobs;
my @widths = 1, 1, 2, 4, 8;
sub bytes-of($n) { (^$n).map({ rnd(256) }).eager.List }
law 'a buffer is true when it holds anything, and counts its bytes by its width', (^10 X (0, 1, 2, 5, 17)).map(-> ($i, $n) { ($i, $n, bytes-of($n)) }).List, -> $i, $n, @v { my $b = @both[$i].new(@v); ('so' => ?$b === ($n > 0) && so($b) === ($n > 0), 'elems' => $b.elems == $n, 'bytes' => $b.bytes == $n * @widths[$i % 5]) };
law 'a new buffer from an empty array is empty', @both, -> \T { my @a; ('array' => T.new(@a).elems == 0, 'nothing' => T.new.elems == 0, 'list' => T.new(()).elems == 0, 'both' => T.new(@a) eqv T.new) };
law '.= new makes a Buf of the declared type', (1, 3, 10).List, -> $n { my Buf $b .= new(0x55 xx $n); my buf8 $c .= new(1, 2); my Blob $d .= new(7 xx $n); ('Buf' => $b ~~ Buf && $b.list eqv (0x55 xx $n).List, 'buf8' => $c ~~ buf8 && $c.list eqv (1, 2), 'Blob' => $d ~~ Blob && $d.elems == $n) };
law 'a piece of a buffer is the buffer of those elements', (^140).map({ my $from = rnd(11); (@both[$_ % 10], bytes-of(10), $from, rnd(11 - $from)) }).List, -> \T, @v, $from, $len { my $b = T.new(@v); my $to = $from + $len; my &t = -> *@x { T.new(@x) }; my @w = @v[$from ..^ $to]; my @rest = @v[$from .. *]; my $back = 10 - $from; my $over = 11 - $to;
    ('from, length' => $b.subbuf($from, $len) eqv t(@w), 'range' => $b.subbuf($from ..^ $to) eqv t(@w), 'closed range' => $len == 0 || $b.subbuf($from .. $to - 1) eqv t(@w), 'open start' => $from == 0 || $b.subbuf($from - 1 ^..^ $to) eqv t(@w), '^n' => $b.subbuf(^$to) eqv t(@v[^$to]), 'last from the end' => $len == 0 || $b.subbuf($from, * - $over) eqv t(@w), 'start from the end' => $from == 10 || $b.subbuf(* - $back, $len) eqv t(@w), 'both from the end' => $len == 0 || $b.subbuf(* - $back, * - $over) eqv t(@w),
     '*' => $b.subbuf($from, *) eqv t(@rest), 'Inf' => $b.subbuf($from, Inf) eqv t(@rest), 'no length' => $b.subbuf($from) eqv t(@rest), 'fraction' => $b.subbuf($from, $len + 0.3) eqv t(@w), 'empty range' => $b.subbuf(5 ..^ 5).elems == 0 && $b.subbuf(5 .. 1).elems == 0) };
law 'a buffer joined to a string is the string of both', (words-domain.List, 'é', 'foo').flat.List, -> $s { ('after' => utf8.new(0x66, 0x6f, 0x6f) ~ $s eq "foo$s", 'nothing before' => (quietly Any ~ $s.encode) eq $s, 'two' => ($s.encode ~ 'bar'.encode) eqv "{$s}bar".encode) };
law 'joining one buffer gives it, joining several their bytes in order', lists-of(('a', 'b', 'é', ''), :n(20), :max(5)).grep(+*).List, -> $l { my @e = $l.map(*.encode); ([~] @e) eqv $l.join.encode && ([~] @e[0]) eqv @e[0] && infix:<~>(@e[0], @e[*-1]) eqv ($l[0] ~ $l[*-1]).encode };
law 'a type of buffer is eqv to itself only', (^10 X ^10).List, -> $i, $j { my $same = @both[$i] === @both[$j]; (@both[$i] eqv @both[$j]) === $same };
law 'the bits of a native number make a Blob', pairs-of((0, 1, 10, 100, 127), (0, 1, 2, 5, 15, 255), :n(40)), -> $v, $m { my int $i; my $s = $m % 3; my &bits = -> $x { (^8).map({ $x +> $_ % 2 }).List }; my &un = -> @b { sum (^8).map({ @b[$_] * 2 ** $_ }) }; my @a = bits($v); my @b = bits($m);
    ('+&' => Blob.new(($i = $v) +& $m)[0] == un((^8).map({ @a[$_] * @b[$_] }).List), '+|' => Blob.new(($i = $v) +| $m)[0] == un((^8).map({ @a[$_] max @b[$_] }).List), '+^' => Blob.new(($i = $v) +^ $m)[0] == un((^8).map({ (@a[$_] + @b[$_]) % 2 }).List), '+<' => Blob.new(($i = $v) +< $s)[0] == $v * 2 ** $s % 256, '+>' => Blob.new(($i = $v) +> $s)[0] == $v div 2 ** $s, 'prefix +^' => Blob.new(+^($i = $v))[0] == 255 - $v, 'raku' => Blob.new(($i = $v) +& 255).raku eq "Blob.new($v)") };
law 'buffers match if they hold the same', (^40).map({ (one-of(@both[1, 2, 3, 6, 7, 8]), bytes-of(rnd(4)), rnd(3)) }).List, -> \T, @v, $k { my $a = T.new(@v); my $b = T.new(@v); my $c = $k == 0 ?? T.new(|@v, 42) !! $k == 1 ?? T.new(@v.map({ ($_ + 1) % 256 })) !! T.new(|@v, 0); ('same' => ($a ~~ $b) === True, 'other' => ($a ~~ $c) === ($k == 1 && !@v)) };
my @is = EVAL('(' ~ @both.map({ my $t = .^name.subst(/'['.*/, ''); "('{.^name}', (sub \{ my \@a is {.^name} = ^10; \@a \})(), (try \{ my \@a is {.^name}; \@a = ^10; \@a \}))" }).join(', ') ~ ')').list;
law 'an array may be a buffer, and only a Buf may be assigned to again', @is.keys.List, -> $i { my ($name, $got, $again) = @is[$i].list; my \T = @both[$i]; ('declared' => $got eqv T.new(^10), 'assigned' => $i < 5 ?? $again eqv T.new(^10) !! !$again.defined) };
law 'the gist of a buffer is its elements in hexadecimal, as wide as they are', (^40).map({ my $i = rnd(5); my $w = @widths[$i]; ($i, (^(1 + rnd(5))).map({ one-of((0, 1, 3, 2 ** (8 * $w) - 1, 2 ** (8 * $w - 1))) }).eager.List) }).List, -> $i, $v { my $w = 2 * @widths[$i]; my $hex = $v.map(-> $n { my $x = $n.base(16); '0' x ($w - $x.chars) ~ $x }).join(' '); @bufs[$i].new($v).gist.ends-with(":0x<$hex>") };

# Bits of strings.
my @strings = "\c[united states]", "\c[canada, semicolon]", 'P' ~ ("\c[BRAHMI VOWEL SIGN VOCALIC RR]" x 5), 'zzzzzzz', "ok \xFF\xFF\n", "ok 19\n", "ok 20\n", "ok \0\0\n", '', 'aé', "\0";
sub bitwise($a, $b, &f, $short) { my @p = $a.ords; my @q = $b.ords; my $n = $short ?? min(+@p, +@q) !! max(+@p, +@q); (^$n).map({ f(@p[$_] // 0, @q[$_] // 0) }).List.chrs }
law 'the bits of strings go code point by code point', (@strings X @strings).List, -> $a, $b { ('~&' => same-str($a ~& $b, bitwise($a, $b, * +& *, True)), '~|' => same-str($a ~| $b, bitwise($a, $b, * +| *, False)), '~^' => same-str($a ~^ $b, bitwise($a, $b, * +^ *, False))) };
my @falls-apart = (2908, 2909, 0xC5, 0xE9, 0x1E9B, 0xF75, 0x958).map(-> $c { |(^14).map({ my $p = 2 ** rnd(12); ($c, $c +& +^$p, $c +& $p, $c +^ $p, $p, $c +| $p, $c +| (2 ** 12 + rnd(99)) +& +^$p) }) }).grep({ .skip.map({ .chr.ords.List eqv ($_,) }).all.so }).List;
law 'the result of a bitwise operator on strings is normalized', @falls-apart, -> $c, $a, $b, $x, $p, $m, $n { my $want = $c.chr; ('~|' => same-str($a.chr ~| $b.chr, $want), '~^' => same-str($x.chr ~^ $p.chr, $want), '~&' => ($m +& $n) != $c || same-str($m.chr ~& $n.chr, $want), 'in pieces' => $want.ords.List eqv $c.chr.NFC.list.map(*.Int).List && ($c != 2908 || $want.ords.List eqv (2849, 2876))) };
law 'the bits of a whole Num are those of the Int', (|ints(:n(20)), 0, -1, -7, 7, 2 ** 40).List, -> $n { my $f = $n.Num; next-true($f, $n) };
sub next-true($f, $n) { $f.Int != $n || ('+^' => same(+^$f, -$n - 1) && +^$f == -1 - $n, '+&' => $f +& 255 == $n % 256, '+|' => ($f +| 0) === $n, '+<' => ($f +< 2) === $n * 4, '+>' => ($f +> 1) === $n div 2) }
law '+< and +> bind tighter than + and looser than **', (|((48, 0, 8), (2, 3, 3), (2, 5, 2)), |triples-of((1, 2, 3, 48), (0, 1, 2, 3, 5), (0, 1, 2, 8), :n(60))).List, -> $a, $b, $c { ('+<' => $a + $b +< $c == $a + $b * 2 ** $c, '+>' => $a + $b +> $c == $a + $b div 2 ** $c, '** +<' => $a ** $b +< $c == $a ** $b * 2 ** $c, '** +>' => $a ** $b +> $c == $a ** $b div 2 ** $c) };
law '?| ?& ?^ of one thing are whether it is true', (True, False, 0, 1, '', 'a', 42, (), (0,), Int, 0e0).List, -> $x { my $want = $x ?? True !! False; ('?|' => infix:<?|>($x) === $want, '?&' => infix:<?&>($x) === $want, '?^' => infix:<?^>($x) === $want, 'none' => infix:<?|>() === False && infix:<?&>() === True && infix:<?^>() === False) };

# What things are.
my @things = EVAL(q:to/END/).list;
    my @a; my %a; my $b1 = []; my %b2 = ('one', 1); my $b2 = %b2; my $s1 = sub {}; my $s2 = {}; my $s2a = { $^aaa }; my $s3 = -> {}; my $empty = '';
    ((@a, (Array, List, Positional, Iterable)), (%a, (Hash, Map, Associative)), ($b1, (Array, Positional)), ($b2, (Hash, Associative)), ($s1, (Sub, Routine, Block, Code, Callable)), ($s2, (Hash, Associative)), ($s2a, (Block, Code, Callable)), ($s3, (Block, Code, Callable)), (0, (Int, Real, Numeric, Cool)), (+$empty, (Int, Real, Numeric)), (0.5e0, (Num, Real, Numeric)), (1 / 4, (Rat, Rational, Real)),
     ('Hello World', (Str, Stringy, Cool)), ((0 == 0), (Bool, Int)), (('foo' => 'bar'), (Pair, Associative)), (rx/^hello\sworld$/, (Regex, Method, Code)), (1i, (Complex, Numeric)), (1 .. 2, (Range, Positional)), (set(), (Set, Setty, Associative)), ((1, 2), (List, Positional)))
    END
my @types = Array, List, Positional, Iterable, Hash, Map, Associative, Sub, Routine, Block, Code, Callable, Int, Real, Numeric, Cool, Num, Rat, Rational, Str, Stringy, Bool, Pair, Regex, Method, Complex, Range, Set, Setty;
law 'each literal and container has its types', @things.keys.List, -> $i { my $x := @things[$i][0]; my @yes = @things[$i][1].list; my @not = $x ~~ Numeric ?? (Str, Positional, Associative, Callable) !! $x ~~ Callable ?? (Numeric, Str, Positional) !! $x ~~ Associative ?? (Numeric, Str, Callable) !! $x ~~ Positional ?? (Numeric, Str, Callable) !! (Numeric, Positional, Associative, Callable); ('is' => so(@yes.map(-> \T { $x ~~ T }).all), 'isa' => so(@yes.grep({ .HOW.^name !~~ /Role|Curry/ }).map(-> \T { $x.isa(T) }).all), 'is not' => !@not.map(-> \T { $x ~~ T }).any) };

# Composing.
law 'a composition with a Whatever waits for the missing function', triples-of((1, 2, -3), (2, 5, 0), (3, 0, 7), :n(27)), -> $p, $m, $x { my $want = $x * $m + $p; ('both given' => ((* + $p) o (* * $m))($x) == $want, 'left missing' => (* o (* * $m))(* + $p)($x) == $want, 'right missing' => ((* + $p) o *)(* * $m)($x) == $want, 'both missing' => (* o *)(* + $p, * * $m)($x) == $want, '∘' => (* ∘ (* * $m))(* + $p)($x) == $want) };
law 'a composition returns what its left function says it returns', [1], -> $ { my &s = sub ($a --> Str) { $a.uc } ∘ sub { "$^a:$^b" }; my &i = sub ($a --> Int) { $a.chars } o sub { "$^a" }; my &n = { $_ } o sub ($a --> Str) { "$a" }; ('Str' => &s.of === Str && s('a', 'b') eq 'A:B', 'Int' => &i.of === Int && i('abc') == 3, 'none said' => &n.of === Mu) };
law 'a function in brackets between its operands', triples-of((1, 4, 7, 10), (0, 7, 11, 42, 255), (0, 3, 99), :n(20)), -> $w, $a, $b { my $f = '%0' ~ $w ~ 'x'; my &hex = -> $n { my $h = $n.base(16).lc; '0' x ($w - $h.chars max 0) ~ $h }; ('one' => ('%' ~ $w ~ 's') [&sprintf] 'step' eq ' ' x ($w - 4 max 0) ~ 'step', 'X' => ($f X[&sprintf] $a, $b).List eqv (hex($a), hex($b)), 'number' => $f [&sprintf] $a eq hex($a)) };

# Repeating.
law 'no number of times is none', ('str', '', 'é').List, -> $s { quietly { ('x Int' => ($s x Int) === '', 'xx 0' => ($s xx 0).elems == 0, 'x 0' => ($s x 0) === '', 'x -1' => ($s x -1) === '') } };
law 'repeating Whatever times is a function of the times', pairs-of(('a', 'ab', ''), (0, 1, 2, 7), :n(12)), -> $s, $n { my $f = $s x *; $f ~~ WhateverCode && $f($n) eq (^$n).map({ $s }).join };
law 'the count of xx may be a list, and what is repeated anything', pairs-of((Mu, Any, Int, 'a', (1, 2)), (0, 1, 2, 5), :n(20)), -> Mu $x, $n { my @times = 1 .. $n; my $r = $x xx @times; $r.elems == $n && so($r.map(-> Mu $y { $y =:= $x || $y === $x }).all) && do { my @m = Mu xx 2; +@m == 2 } };
law 'xx without an end is lazy and gives as many as are taken', (0, 1, 5, 8, 30).List, -> $n { ('Inf' => ('foo' xx Inf)[^$n] eqv (^$n).map({ 'foo' }).List, 'one' => ('foo' xx Inf)[$n] eq 'foo', 'is-lazy' => (42 xx *).is-lazy && (42 xx Inf).is-lazy && !(42 xx 3).is-lazy, 'a list' => ((2, 4, 6) xx *)[^$n] eqv (^$n).map({ (2, 4, 6) }).List, 'a Seq' => ((2, 4, 6).Seq xx *)[^$n].map(*.List).List eqv (^$n).map({ (2, 4, 6) }).List) };
law 'the function form of xx calls a block each time', (0, 1, 4, 20, 200).List, -> $n { my &l = -> \s { s.map(*.Int).List }; my $want = (^$n).List; ('*' => l(infix:<xx>({ $++ }, *)[^$n]) eqv $want, 'Inf' => l(infix:<xx>({ $++ }, Inf)[^$n]) eqv $want, 'Num' => l(infix:<xx>({ $++ }, $n.Num)) eqv $want, 'Int' => l(infix:<xx>({ $++ }, $n)) eqv $want) };
law 'nothing without an end gives Nil at every place', (1, 2, 5).List, -> $n { (|() xx *)[^$n] eqv (Nil xx $n).List };
law 'a string repeated is normalized', (0x0F75, 0x1100, 0xC5, 0x0301, 0x0F73).map(-> $c { |(1, 2, 3).map({ ($c, $_) }) }).List, -> $c, $n { my @d = (^$n).map({ |$c.chr.NFD.list }); my $want = Uni.new(@d.map(*.Int)).Str; ($c.chr x $n) eq $want && ($c.chr x $n).ords eqv $want.ords && ($c != 0x0F75 || $n != 2 || ($c.chr x 2).ords.List eqv (0xF71, 0xF71, 0xF74, 0xF74)) };
law 'xx takes the value, and not the variable', (0, 1, 5, 25).List, -> $n { my $y = 'a'; my @z = $y xx $n; my $l = ($y xx $n).List; $y = 'b'; @z.grep('a') == $n && +@z.grep('b') == 0 && $l.elems == $n };
law 'a long repetition has the length it should', (0, 1, 1000, 32767, 32768, 65535, 65536, 66666, 200_000).List, -> $n { my $b = 'a' x $n; ($b.chars == $n, ('a' ~ $b).chars == $n + 1, ('ab' x $n).chars == 2 * $n).all.so };

done-laws;
