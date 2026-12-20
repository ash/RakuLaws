# Laws behind roast/S32-container/buf.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @bytes = lists-of((flat 0, 1, 2, 3, 13, 42, 72, 127, 128, 255, (^40).map({ rnd(256) })), :max(10));
my @some  = @bytes.grep(*.elems).list;          # not empty
my @two   = (|(((42, 72, 13), (2,)), ((42, 72, 13), (7, 1, 3))), |pairs-of(@bytes, @bytes)).List;

law 'a Blob holds the bytes it was made of', @bytes, -> @l { my $b = Blob.new(@l);
    ('list' => $b.list eqv @l.List, 'elems' => same($b.elems, @l.elems), 'bytes' => same($b.bytes, @l.elems),
     'Numeric' => same($b.Numeric, @l.elems) && same($b.Int, @l.elems) && same(+$b, @l.elems), 'Bool' => same(?$b, ?@l.elems),
     'index' => so (^@l).map({ $b[$_] === @l[$_] }).all, 'type' => $b ~~ Blob && $b !~~ Buf && Buf.new(@l) ~~ Buf) };
law 'however it is made, it is the same Blob', @bytes, -> @l { my $b = Blob.new(@l);
    ('slurpy' => alike(Blob.new(|@l), $b), 'native array' => alike(Blob.new(array[int].new(@l)), $b), 'Blob' => alike(Blob.new($b), $b),
     'allomorphs' => alike(Blob.new(@l.map({ IntStr.new($_, ~$_) })), $b), 'Buf' => Buf.new(@l).list eqv $b.list, 'blob8' => blob8.new(@l).list eqv $b.list,
     'eqv' => $b eqv Blob.new(@l) && !($b eqv Blob.new(|@l, 0)), 'cmp' => ($b cmp Blob.new(@l)) === Same && ($b eq Blob.new(@l))) };
law 'a byte is kept modulo 256',           naturals(:n(100)).grep({ $_ < 2 ** 63 }).list, -> $n { equal(Buf.new($n)[0], $n mod 256) };
law 'reverse gives the bytes in reverse, and twice gives them back', @bytes, -> @l { my $b = Blob.new(@l);
    alike($b.reverse, Blob.new(@l.reverse)) && alike($b.reverse.reverse, $b) && $b.list eqv @l.List };
law 'subbuf is the slice',                 triples-of(@bytes, (0 .. 6).list, (0 .. 12).list), -> @l, $from, $n { my $b = Blob.new(@l);
    $from > @l || (alike($b.subbuf($from, $n), Blob.new(@l[$from ..^ min($from + $n, +@l)])) && alike($b.subbuf($from), Blob.new(@l[$from .. *]))) };
law 'gist shows at most the first 100 bytes, in hex', (flat 0, 1, 3, 99, 100, 101, 102, 250, 1000, (^20).map({ rnd(300) })), -> $n {
    my @l = (1 .. $n).map(* mod 256);
    same-str(Blob.new(@l).gist, 'Blob:0x<' ~ (flat @l.head(100).map(*.fmt('%02X')), ($n > 100 ?? '...' !! Empty)).join(' ') ~ '>') };
law 'a Blob is not a string: chars throws', @bytes, -> @l { my $r = try Blob.new(@l).chars; $! ~~ X::Buf::AsStr && $!.method eq 'chars' };

# ---- joining ----

law 'a ~ b holds the bytes of a, then of b', @two, -> @a, @b { my ($x, $y) = Blob.new(@a), Blob.new(@b);
    ('bytes' => ($x ~ $y).list eqv (flat @a, @b).List, 'elems' => equal(($x ~ $y).elems, @a + @b), 'empty' => alike($x ~ Blob.new, $x) && alike(Blob.new ~ $x, $x),
     'unchanged' => $x.list eqv @a.List && $y.list eqv @b.List) };
law '~ is associative, and [~] joins a list of Blobs', triples-of(@bytes, @bytes, @bytes), -> @a, @b, @c { my ($x, $y, $z) = Blob.new(@a), Blob.new(@b), Blob.new(@c);
    alike(($x ~ $y) ~ $z, $x ~ ($y ~ $z)) && ([~] $x, $y, $z).list eqv (flat @a, @b, @c).List };
law '~ with one Blob is that Blob',        @bytes, -> @l { my $b = Buf.new(@l); alike(infix:<~>($b), $b) && alike(([~] [$b]), $b) };

# ---- a Buf as a queue of bytes ----

law 'push and append add at the end, and return the Buf', @two, -> @a, @b { my $want = Buf.new(flat @a, @b);
    my ($p, $q, $r, $s) = Buf.new(@a) xx 4;
    ('push bytes' => alike($p.push(|@b), $want) && alike($p, $want), 'append list' => alike($q.append(@b), $want) && alike($q, $want),
     'push Blob' => alike($r.push(Blob.new(@b)), $want) && alike($r, $want), 'append native' => alike($s.append(array[int].new(@b)), $want) && alike($s, $want)) };
law 'unshift and prepend add at the front, and return the Buf', @two, -> @a, @b { my $want = Buf.new(flat @b, @a);
    my ($p, $q, $r, $s) = Buf.new(@a) xx 4;
    ('unshift bytes' => alike($p.unshift(|@b), $want) && alike($p, $want), 'prepend list' => alike($q.prepend(@b), $want) && alike($q, $want),
     'unshift Blob' => alike($r.unshift(Blob.new(@b)), $want) && alike($r, $want), 'prepend native' => alike($s.prepend(array[int].new(@b)), $want) && alike($s, $want)) };
law 'one native int is pushed, appended, unshifted and prepended as one byte', (|(((42, 72, 13), 2),), |pairs-of(@bytes, (0 .. 255).list)).List, -> @a, $v { my int $i = $v;
    alike(Buf.new(@a).push($i), Buf.new(|@a, $v)) && alike(Buf.new(@a).append($i), Buf.new(|@a, $v))
        && alike(Buf.new(@a).unshift($i), Buf.new($v, |@a)) && alike(Buf.new(@a).prepend($i), Buf.new($v, |@a)) };
law 'pop takes the last byte and shift the first', @some, -> @l { my ($p, $s) = Buf.new(@l), Buf.new(@l);
    ('pop' => $p.pop === @l[*-1] && alike($p, Buf.new(@l[0 ..^ *-1])), 'shift' => $s.shift === @l[0] && alike($s, Buf.new(@l[1 .. *]))) };
law 'popping or shifting until empty gives every byte', @bytes, -> @l { my ($p, $s) = Buf.new(@l), Buf.new(@l);
    (^@l).map({ $p.pop }).List eqv @l.reverse.List && (^@l).map({ $s.shift }).List eqv @l.List && $p.elems == 0 && $s.elems == 0 };
law 'an empty Buf cannot be popped or shifted', [1], -> $ {
    my $p = try Buf.new.pop; my $e1 = $!; my $s = try Buf.new.shift; my $e2 = $!;
    $e1 ~~ X::Cannot::Empty && $e1.action eq 'pop' && $e1.what eq 'Buf' && $e2 ~~ X::Cannot::Empty && $e2.action eq 'shift' && $e2.what eq 'Buf' };
law 'what is not a byte cannot be added', @bytes, -> @l {
    so <push append unshift prepend>.map(-> $m { my $b = Buf.new(@l); (try $b."$m"('you shall not pass!')); $! ~~ X::TypeCheck && $b.list eqv @l.List }).all };
law 'splice with no arguments takes everything', @bytes, -> @l { my $b = Buf.new(@l);
    alike($b.splice, Buf.new(@l)) && alike($b, Buf.new) };
law 'splice takes n bytes at a position and puts others there', triples-of(@bytes, (0 .. 6).list, @bytes), -> @l, $at, @new { my $b = Buf.new(@l);
    my $n = +@new % 3; my @a = @l;
    $at > @l || do { my @took = @a.splice($at, $n, @new); alike($b.splice($at, $n, @new), Buf.new(@took)) && alike($b, Buf.new(@a)) } };
law 'a Blob cannot be changed',            @some, -> @l { my $b = Blob.new(@l);
    (try $b[0] = 1); my $e = $!; (try $b.push(1)); $e.defined && $!.defined && $b.list eqv @l.List };

# ---- allocate ----

law 'allocate(n) is n zero bytes',         (0 .. 40).list, -> $n { alike(Buf.allocate($n), Buf.new(0 xx $n)) && alike(Blob.allocate($n), Blob.new(0 xx $n)) };
law 'allocate(n, pattern) repeats the pattern to n bytes', (|((10, (1, 2, 3)),), |pairs-of((0 .. 30).list, @some)).List, -> $n, @l { my $want = Blob.new((^$n).map({ @l[$_ % @l] }));
    ('list' => alike(Blob.allocate($n, @l), $want), 'Blob' => alike(Blob.allocate($n, Blob.new(@l)), $want),
     'native' => alike(Blob.allocate($n, array[int].new(@l)), $want), 'one' => alike(Blob.allocate($n, @l[0]), Blob.new(@l[0] xx $n))) };
law 'reallocate keeps the bytes that fit and fills the rest with zeros', (|(((1, 2, 3, 1, 2, 3, 1, 2, 3, 1), 0, 5),), |triples-of(@bytes, (0 .. 15).list, (0 .. 15).list)).List, -> @l, $n, $m {
    my $b = Buf.new(@l);
    my $r = $b.reallocate($n);
    my @want = (^$n).map({ @l[$_] // 0 });
    ('returns' => alike($r, Buf.new(@want)), 'in place' => alike($b, Buf.new(@want)),
     'twice' => alike($b.reallocate(0).reallocate($m), Buf.new(0 xx $m))) };
law 'allocate with what is not a byte is a type error', (0 .. 10).list, -> $n { (try Blob.allocate($n, 'you shall not pass!')); $! ~~ X::TypeCheck };

# ---- with strings ----

law 'encode then decode is the string',    strings, -> $s {
    ('utf8' => same-str($s.encode.decode, $s) && same-str($s.encode('utf8').decode('utf8'), $s), 'utf16' => same-str($s.encode('utf16').decode('utf16'), $s),
     'type' => $s.encode ~~ Blob && $s.encode ~~ utf8) };
law 'an encoded string knows its encoding', strings(:n(20)), -> $s { same-str($s.encode.encoding, 'utf-8') && same-str($s.encode('utf16').encoding, 'utf-16') };
law 'UTF-8 takes 1 to 4 bytes for a code point, by its size', strings.grep({ .NFC.elems == .ords.elems }).list, -> $s {
    equal($s.encode.bytes, $s.ords.map({ $_ < 0x80 ?? 1 !! $_ < 0x800 ?? 2 !! $_ < 0x10000 ?? 3 !! 4 }).sum) };
law 'ASCII text is its code points',       ascii-strings, -> $s {
    $s.encode.list eqv $s.ords.List && same-str(Blob.new($s.ords).decode, $s) && $s.encode('ascii').list eqv $s.encode('latin-1').list };
law 'the string of a joined Blob is the joined strings', pairs-of(strings, strings), -> $a, $b { same-str(($a.encode ~ $b.encode).decode, $a ~ $b) };
law 'hyper over a Blob sees each byte',    @bytes, -> @l { ('method' => Buf.new(@l)».Str.List eqv @l.map(~*).List, 'join' => Buf.new(@l)».join.List eqv @l.map(~*).List, 'operator' => (Buf.new(@l) »+» 0).list eqv @l.List) };

table 'Blob.new', (0, 255, 256, -1, 300, 2 ** 64 + 5, -(2 ** 70) - 3, 1.5, '12', 3e0), -> $v { Blob.new($v).list.join(' ') };
table 'Blob type object', <elems encoding gist raku Str>, -> $m { Blob."$m"() };

law 'the type objects Blob and Buf have one element and no encoding, and neither has a Blob made of bytes', (Blob, Buf, blob8, buf8, blob16).list, -> \T { ('elems' => equal(T.elems, 1), 'encoding' => !T.encoding.defined, 'of bytes' => !T.new(1, 2).encoding.defined && T.new(1, 2).elems == 2) };
law 'what an operation on a native int gives is a byte modulo 256', pairs-of((0, 1, 3, 127, 128, 255, 256, 300, -1, -128, 70000).list, (0, 1, 6, 255, 1000, -5).list), -> $m, $n { my int $i = $m; my int $j = $n; ('+&' => alike(Buf.new($i +& $n), Buf.new(($m +& $n) mod 256)), '+' => alike(Buf.new($i + $j), Buf.new(($m + $n) mod 256)), '*' => alike(Blob.new($i * $j, $i), Blob.new(($m * $n) mod 256, $m mod 256)), 'at once' => equal(Buf.new((my int $k = $m) +& $n)[0], ($m +& $n) mod 256)) };

# The bytes as Roast writes them: lists of Ints and lists of allomorphs, <42 72 13>, which are Lists and not Arrays.
my @as-lists = ((1, 2, 3), (3, 2, 1), (42, 72, 13), (42, 72), (72, 13), (7, 1, 3), (2,), (1, 1), (), |@bytes.head(40).map(*.List)).List;
sub words(@l) { @l.map({ IntStr.new($_, ~$_) }).List }
law 'a List of numbers or of allomorphs makes the Blob that an Array makes', @as-lists, -> $l { my $want = Blob.new($l.Array); my $b = Blob.new(words($l));
    ('numbers' => alike(Blob.new($l.List), $want), 'allomorphs' => alike($b, $want), 'Seq' => alike(Blob.new($l.map(* + 0)), $want), 'native' => alike(Blob.new(array[int].new(|$l)), $want), 'Numeric and Int' => $b.Numeric === +$l && $b.Int === +$l,
     'reverse' => alike($b.reverse, Blob.new(words($l.reverse.List))), 'gist' => same-str($b.gist, 'Blob:0x<' ~ $l.map(*.fmt('%02X')).join(' ') ~ '>'), 'join' => alike(Buf.new(words($l))».join.List, $l.map(~*).List), '~ and [~]' => alike(infix:<~>($b), $want) && alike(([~] [$b]), $want)) };
law 'what is added to a Buf may be a Buf, a Blob, a List, words or native ints', (@as-lists.head(10) X @as-lists.head(10)).map({ (.[0], .[1]) }).List, -> $a, $b { my $end = Buf.new(|$a, |$b); my $front = Buf.new(|$b, |$a); my @wrong;
    for 'Buf' => Buf.new(words($b)), 'Blob' => Blob.new($b.List), 'List' => $b.List, 'words' => words($b), 'native' => array[int].new(|$b) -> $p { for (append => $end, prepend => $front, |((push => $end, unshift => $front) if $p.key eq 'Buf' | 'Blob')) -> $m { my $x = Buf.new(words($a)); my $r = $x."$m.key()"($p.value); @wrong.push("$m.key() $p.key()") unless $r eqv $m.value && $x eqv $m.value } }
    for (push => (|$a, 2), append => (|$a, 2), unshift => (2, |$a), prepend => (2, |$a)) -> $m { my int $i = 2; my $want = Buf.new(|$m.value); my $x = Buf.new(words($a)); my $r = $x."$m.key()"($i); @wrong.push("$m.key() int") unless $r eqv $want && $x eqv $want }
    alike(@wrong.List, ()) };
law 'pop, shift and splice of a Buf made of words', @as-lists.grep(+*).List, -> $l { my ($p, $s, $t) = Buf.new(words($l)) xx 3;
    ('pop' => $p.pop === $l[*-1] && alike($p, Buf.new(|$l.head(*-1))), 'shift' => $s.shift === $l[0] && alike($s, Buf.new(|$l.skip)), 'splice' => alike($t.splice, Buf.new(|$l)) && alike($t, Buf.new)) };
law 'a pattern for allocate may be a List, words, a Blob or native ints', (@as-lists.grep(+*).head(12) X (0, 1, 5, 10)).map({ (.[0], .[1]) }).List, -> $l, $n { my $want = Blob.new(|(^$n).map({ $l[$_ % $l] }));
    ('List' => alike(Blob.allocate($n, $l.List), $want), 'words' => alike(Blob.allocate($n, words($l)), $want), 'Blob' => alike(Blob.allocate($n, Blob.new(|$l)), $want), 'native' => alike(Blob.allocate($n, array[int].new(|$l)), $want),
     'and again' => alike(Buf.allocate($n, $l.List).reallocate(0).reallocate(5), Buf.new(0, 0, 0, 0, 0))) };

done-laws;
