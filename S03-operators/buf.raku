# Laws behind roast/S03-operators/buf.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub fails($type, &code) { my $r = try code(); my $e = $!; $e = $r.exception if !$e && $r ~~ Failure; $r.defined; $e ~~ $type }
my @byte  = flat 0, 1, 127, 128, 255, (^30).map({ rnd(256) });
my @bytes = lists-of(@byte, :n(120), :max(9));                  # lists of bytes
my @bb  = pairs-of(@bytes, @bytes);
my @bbb = triples-of(@bytes, @bytes, @bytes);
my @s = strings(:n(80));
sub B(@l) { Buf.new(@l.list) }
sub pad(@x, $n) { (flat @x.list, 0 xx ($n - @x)).list }

law 'a Buf holds the bytes it was made from', @bytes, -> @l { my $b = B(@l); alike($b.list.List, @l.List) && equal($b.elems, +@l) && equal($b.bytes, +@l) && equal(+$b, +@l) && same(?$b, ?@l)
    && alike(Blob.new(@l.list).list.List, @l.List) && alike((^@l).map({ $b[$_] }).List, @l.List) };
law 'values are stored modulo 256',          lists-of((-300 .. 600).list, :n(60)), -> @l { alike(B(@l).list.List, @l.map(* mod 256).List) };
law '~ concatenates the bytes',              @bb, -> @p, @q { my $r = B(@p) ~ B(@q); $r ~~ Blob && alike($r.list.List, (flat @p.list, @q.list).List) && equal($r.elems, @p + @q) };
law '~ is associative, with the empty Buf as identity', @bbb, -> @p, @q, @r { alike((B(@p) ~ B(@q)) ~ B(@r), B(@p) ~ (B(@q) ~ B(@r))) && alike(B(@p) ~ Buf.new, B(@p)) && alike(Buf.new ~ B(@p), B(@p)) };
law '~ of Blobs and Bufs joins the bytes whatever the kinds', @bb, -> @p, @q { my @want = flat @p.list, @q.list;
    alike((Blob.new(@p.list) ~ Blob.new(@q.list)).list.List, @want.List) && alike((Blob.new(@p.list) ~ B(@q)).list.List, @want.List) && alike((B(@p) ~ Blob.new(@q.list)).list.List, @want.List)
    && (Blob.new(@p.list) ~ Blob.new(@q.list)) ~~ Blob };
law '~= appends',                            @bb, -> @p, @q { my $b = B(@p); $b ~= B(@q); alike($b.list.List, (flat @p.list, @q.list).List) };
law 'prefix ~^ complements every byte, and twice is the same Buf', @bytes, -> @l { alike((~^B(@l)).list.List, @l.map(255 - *).List) && alike(~^~^B(@l), B(@l)) };
law '~& ~| ~^ work byte by byte, the shorter side padded with zeros', @bb, -> @p, @q { my $n = max(+@p, +@q); my @x = pad(@p, $n); my @y = pad(@q, $n);
    ('~&' => alike((B(@p) ~& B(@q)).list.List, (@x Z+& @y).List), '~|' => alike((B(@p) ~| B(@q)).list.List, (@x Z+| @y).List), '~^' => alike((B(@p) ~^ B(@q)).list.List, (@x Z+^ @y).List)) };
law 'the bitwise operators on Bufs commute, and ~^ undoes itself', @bb, -> @p, @q { my ($a, $b) = B(@p), B(@q);
    alike($a ~& $b, $b ~& $a) && alike($a ~| $b, $b ~| $a) && alike($a ~^ $b, $b ~^ $a) && alike((($a ~^ $b) ~^ $b).subbuf(0, +@p), $a) && alike($a ~| $a, $a) && alike($a ~& $a, $a) };
law 'De Morgan on Bufs of one length',       @bb, -> @p, @q { my $n = min(+@p, +@q); my ($a, $b) = B(@p.head($n)), B(@q.head($n)); alike(~^($a ~& $b), ~^$a ~| ~^$b) && alike(~^($a ~| $b), ~^$a ~& ~^$b) };

# Comparison.
law 'eq and eqv hold iff the bytes are the same', @bb, -> @p, @q { my $t = @p.List eqv @q.List;
    same(B(@p) eq B(@q), $t) && same(B(@p) ne B(@q), !$t) && same(B(@p) eqv B(@q), $t) && same(B(@p) eq Blob.new(@q.list), $t) && same((B(@p) cmp B(@q)) === Same, $t) };
law 'Bufs of one length are ordered by their first different byte', @bb, -> @p, @q { my $n = min(+@p, +@q); my @x = @p.head($n); my @y = @q.head($n); my $o = @x.List cmp @y.List;
    same(B(@x) cmp B(@y), $o) && same(B(@x) lt B(@y), $o === Less) && same(B(@x) gt B(@y), $o === More) && same(B(@x) le B(@y), $o !=== More) && same(B(@x) ge B(@y), $o !=== Less) };
law 'a Buf sorts before any extension of itself', @bb.grep(-> ($p, $q) { +$q }).list, -> @p, @q { my ($a, $b) = B(@p), B(@p) ~ B(@q); ($a cmp $b) === Less && $a lt $b && $b gt $a && !($a eq $b) };
law 'cmp on Bufs is the reverse when swapped', @bb, -> @p, @q { same((B(@p) cmp B(@q)).value, -(B(@q) cmp B(@p)).value) && same(B(@p) lt B(@q), B(@q) gt B(@p)) };
law 'a Buf is not === another with the same bytes, a Blob is', @bytes, -> @l { !(B(@l) === B(@l)) && Blob.new(@l.list) === Blob.new(@l.list) && (my $b = B(@l)) === $b };

# Parts.
law 'subbuf is the slice of the list',       triples-of(@bytes, (0 .. 10).list, (0 .. 10).list), -> @l, $from, $len { my $b = B(@l);
    $from > @l ?? fails(X::OutOfRange, { $b.subbuf($from, $len) })
               !! alike($b.subbuf($from, $len).list.List, @l[$from ..^ min(+@l, $from + $len)].List) && alike($b.subbuf($from).list.List, @l[$from .. *].List)
                  && alike($b.subbuf($from ..^ $from + $len).list.List, @l[$from ..^ min(+@l, $from + $len)].List) };
law 'subbuf from the end, and a negative start fails', pairs-of(@bytes.grep(*.elems), (1 .. 9).list), -> @l, $k { my $b = B(@l);
    ($k > @l || alike($b.subbuf(*-$k).list.List, @l.tail($k).List)) && fails(X::OutOfRange, { $b.subbuf(-$k) }) };
law 'the pieces of a Buf join back to it',   pairs-of(@bytes, (0 .. 9).list), -> @l, $k { my $b = B(@l); my $c = min($k, +@l); alike($b.subbuf(0, $c) ~ $b.subbuf($c), $b) };
law 'subbuf-rw assigns as splice does on the list', triples-of(@bytes, @bytes, pairs-of((0 .. 9).list, (0 .. 4).list)), -> @l, @new, ($from, $len) { my $b = B(@l); my @copy = @l.list;
    $from > @l || do { $b.subbuf-rw($from, $len) = B(@new); @copy.splice($from, min($len, @copy - $from), @new.list); alike($b.list.List, @copy.List) } };
law 'push, append, unshift, prepend, pop and shift work as on an array', @bb, -> @p, @q { my $b = B(@p); my @a = @p.list;
    $b.push(7); @a.push(7); $b.append(@q.list); @a.append(@q.list); $b.unshift(9); @a.unshift(9); $b.prepend(@q.list); @a.prepend(@q.list);
    my $x = $b.pop; my $y = @a.pop; my $u = $b.shift; my $v = @a.shift;
    alike($b.list.List, @a.List) && equal($x, $y) && equal($u, $v) && $b ~~ Buf };
law 'assigning beyond the end fills with zeros', pairs-of(@bytes, (0 .. 12).list), -> @l, $i { my $b = B(@l); $b[$i] = 200; my @a = @l.list; @a[$i] = 200;
    alike($b.list.List, @a.map({ $_ // 0 }).List) };
law 'reverse, allocate and reallocate',      pairs-of(@bytes, (0 .. 12).list), -> @l, $n { my $b = B(@l); $b.reallocate($n);
    alike(B(@l).reverse.list.List, @l.reverse.List) && alike(Buf.allocate($n).list.List, (0 xx $n).List) && alike($b.list.List, pad(@l.head($n), $n).List)
    && (!@l || alike(Buf.allocate($n, @l.list).list.List, (flat @l.list xx *).head($n).List)) };
law 'a Blob cannot be changed',              @bytes.grep(*.elems).list, -> @l { my $b = Blob.new(@l.list); !defined(try { $b[0] = 1 }) && !defined(try { $b.push(1) }) && alike($b.list.List, @l.List) };

# Strings to bytes and back.
law 'encode then decode gives the string back', @s, -> $s { same-str($s.encode.decode, $s.NFC.Str) && same-str($s.encode('utf-8').decode('utf-8'), $s) && same-str($s.encode('utf-16').decode('utf-16'), $s)
    && $s.encode ~~ Blob && $s.encode ~~ utf8 };
law 'the UTF-8 length of a string is the sum over its code points', @s, -> $s { equal($s.encode.bytes, $s.NFC.list.map({ $_ < 0x80 ?? 1 !! $_ < 0x800 ?? 2 !! $_ < 0x10000 ?? 3 !! 4 }).sum) };
law 'an ASCII string encodes to its code points, in any of the encodings', ascii-strings(:n(80)), -> $s {
    alike($s.encode.list.List, $s.ords.List) && alike($s.encode('ascii').list.List, $s.ords.List) && alike($s.encode('latin-1').list.List, $s.ords.List) && alike($s.encode('utf-16').list.List, $s.ords.List)
    && same-str(Buf.new($s.ords).decode, $s) && same-str(Blob.new($s.ords).decode('latin-1'), $s) };
law 'encoding a concatenation concatenates the encodings', pairs-of(@s.grep({ $_ !~~ /<:M>/ }), @s.grep({ $_ !~~ /^<:M>/ })), -> $a, $b { alike(($a ~ $b).encode.list.List, ($a.encode ~ $b.encode).list.List) };
law 'bytes decoded as latin-1 are the code points', @bytes, -> @l { alike(B(@l).decode('latin-1').ords.List, @l.List) && alike(B(@l).decode('latin-1').encode('latin-1').list.List, @l.List) };

table 'cmp of Bufs of different lengths', pairs-of(((1,), (1, 2), (2,), (255,), (0, 0, 0), (), (1, 2, 3), (3,)), ((1,), (1, 2), (2,), (255,), (0, 0, 0), (), (1, 3)), :n(56)), -> @p, @q { Buf.new(@p) cmp Buf.new(@q) };

done-laws;
