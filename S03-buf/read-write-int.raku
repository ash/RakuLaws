# Laws behind roast/S03-buf/read-int.t and write-int.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub fails(&code) { my $r = try code(); my $e = $!; $e = $r.exception if !$e && $r ~~ Failure; $r.defined; ?$e }
my @byte  = flat 0, 1, 127, 128, 255, (^40).map({ rnd(256) });
my @bufs  = (^60).map({ [(^(16 + rnd(8))).map({ one-of(@byte) })] });           # at least 16 bytes each
my @offs  = (0 .. 7).list;
my @ends  = BigEndian, LittleEndian;
sub unsigned(@bytes) { my $v = 0; $v = $v * 256 + $_ for @bytes; $v }           # big-endian value of a list of bytes
sub signed($u, $bits) { $u >= 2 ** ($bits - 1) ?? $u - 2 ** $bits !! $u }
sub bytes-of($v, $n) { ($v mod 256 ** $n).polymod(256 xx $n - 1).reverse.List } # the n bytes of v, big end first
sub values-for($bits) { my @v = 0, 1, 2 ** ($bits - 1) - 1, 2 ** ($bits - 1), 2 ** $bits - 1, 255, 256; @v.push: rnd-bits($bits) for ^40; @v.grep(* < 2 ** $bits).List }

# Reading.
law 'read-uint8 and read-int8 are the byte', pairs-of(@bufs, @offs), -> @b, $o { my $buf = buf8.new(@b.list); equal($buf.read-uint8($o), @b[$o]) && equal($buf.read-int8($o), signed(@b[$o], 8)) && equal(blob8.new(@b.list).read-uint8($o), @b[$o]) };
law 'read-uint16 is the two bytes, by the byte order', triples-of(@bufs, @offs, @ends), -> @b, $o, $e { my @part = @b[$o ..^ $o + 2]; @part .= reverse if $e === LittleEndian;
    equal(buf8.new(@b.list).read-uint16($o, $e), unsigned(@part)) && equal(buf8.new(@b.list).read-int16($o, $e), signed(unsigned(@part), 16)) };
law 'read-uint32 is the four bytes, by the byte order', triples-of(@bufs, @offs, @ends), -> @b, $o, $e { my @part = @b[$o ..^ $o + 4]; @part .= reverse if $e === LittleEndian;
    equal(buf8.new(@b.list).read-uint32($o, $e), unsigned(@part)) && equal(buf8.new(@b.list).read-int32($o, $e), signed(unsigned(@part), 32)) };
law 'read-uint64 is the eight bytes, by the byte order', triples-of(@bufs, @offs, @ends), -> @b, $o, $e { my @part = @b[$o ..^ $o + 8]; @part .= reverse if $e === LittleEndian;
    equal(buf8.new(@b.list).read-uint64($o, $e), unsigned(@part)) && equal(buf8.new(@b.list).read-int64($o, $e), signed(unsigned(@part), 64)) };
law 'read-uint128 is the sixteen bytes, by the byte order', pairs-of(@bufs, @ends), -> @b, $e { my @part = @b[0 ..^ 16]; @part .= reverse if $e === LittleEndian;
    equal(buf8.new(@b.list).read-uint128(0, $e), unsigned(@part)) && equal(buf8.new(@b.list).read-int128(0, $e), signed(unsigned(@part), 128)) };
law 'without a byte order, and with NativeEndian, the order of the machine is used', pairs-of(@bufs, @offs), -> @b, $o { my $buf = buf8.new(@b.list); my $k = Kernel.endian;
    equal($buf.read-uint16($o), $buf.read-uint16($o, $k)) && equal($buf.read-uint32($o, NativeEndian), $buf.read-uint32($o, $k)) && equal($buf.read-int64($o), $buf.read-int64($o, $k)) && $k === BigEndian | LittleEndian };
law 'a wider read is made of narrower ones', pairs-of(@bufs, @offs), -> @b, $o { my $buf = buf8.new(@b.list);
    equal($buf.read-uint32($o, BigEndian), $buf.read-uint16($o, BigEndian) * 65536 + $buf.read-uint16($o + 2, BigEndian))
    && equal($buf.read-uint64($o, LittleEndian), $buf.read-uint32($o, LittleEndian) + $buf.read-uint32($o + 4, LittleEndian) * 2 ** 32)
    && equal($buf.read-uint16($o, BigEndian), $buf.read-uint8($o) * 256 + $buf.read-uint8($o + 1)) };
law 'a signed read and an unsigned read differ by 0 or 2**bits', pairs-of(@bufs, @offs), -> @b, $o { my $buf = buf8.new(@b.list);
    equal(($buf.read-uint16($o) - $buf.read-int16($o)), $buf.read-int16($o) < 0 ?? 65536 !! 0) && equal($buf.read-uint64($o) - $buf.read-int64($o), $buf.read-int64($o) < 0 ?? 2 ** 64 !! 0)
    && -128 <= $buf.read-int8($o) < 128 && -(2 ** 31) <= $buf.read-int32($o) < 2 ** 31 };
law 'reading past the end, or before the start, fails', pairs-of(@bufs, (1 .. 8).list), -> @b, $k { my $buf = buf8.new(@b.list); my $n = +@b;
    fails({ $buf.read-uint8($n) }) && fails({ $buf.read-uint16($n - 1) }) && fails({ $buf.read-uint32($n - 3) }) && fails({ $buf.read-uint64($n - 7) }) && fails({ $buf.read-uint8(-$k) }) && fails({ $buf.read-int32(-$k) })
    && fails({ buf8.new.read-uint8(0) }) };

# Writing.
law 'write-uint16 stores the two bytes, by the byte order', triples-of(values-for(16), @offs, @ends), -> $v, $o, $e { my $buf = buf8.new(0 xx 12); $buf.write-uint16($o, $v, $e); my @want = bytes-of($v, 2); @want .= reverse if $e === LittleEndian;
    alike($buf.list.List, (|(0 xx $o), |@want, |(0 xx 10 - $o))) };
law 'write-uint32 and write-uint64 store their bytes, by the byte order', triples-of(values-for(64), @offs, @ends), -> $v, $o, $e { my $b4 = buf8.new(0 xx 16); my $b8 = buf8.new(0 xx 16); my $w = $v mod 2 ** 32;
    $b4.write-uint32($o, $w, $e); $b8.write-uint64($o, $v, $e); my @w4 = bytes-of($w, 4); my @w8 = bytes-of($v, 8); if $e === LittleEndian { @w4 .= reverse; @w8 .= reverse };
    alike($b4.list.List, (|(0 xx $o), |@w4, |(0 xx 12 - $o))) && alike($b8.list.List, (|(0 xx $o), |@w8, |(0 xx 8 - $o))) };
law 'write-uint128 stores its sixteen bytes', pairs-of(values-for(128), @ends), -> $v, $e { my $buf = buf8.new; $buf.write-uint128(0, $v, $e); my @want = bytes-of($v, 16); @want .= reverse if $e === LittleEndian; alike($buf.list.List, @want.List) };
law 'what is written unsigned is read back',  triples-of(values-for(64), @offs, @ends), -> $v, $o, $e { my $buf = buf8.new(@bufs[0].list);
    ('8' => equal($buf.write-uint8($o, $v mod 256).read-uint8($o), $v mod 256), '16' => equal($buf.write-uint16($o, $v mod 2 ** 16, $e).read-uint16($o, $e), $v mod 2 ** 16),
     '32' => equal($buf.write-uint32($o, $v mod 2 ** 32, $e).read-uint32($o, $e), $v mod 2 ** 32), '64' => equal($buf.write-uint64($o, $v, $e).read-uint64($o, $e), $v)) };
law 'what is written signed is read back',    triples-of(values-for(64), @offs, @ends), -> $u, $o, $e { my $buf = buf8.new(@bufs[1].list);
    my ($v8, $v16, $v32, $v64) = signed($u mod 256, 8), signed($u mod 2 ** 16, 16), signed($u mod 2 ** 32, 32), signed($u, 64);
    ('8' => equal($buf.write-int8($o, $v8).read-int8($o), $v8), '16' => equal($buf.write-int16($o, $v16, $e).read-int16($o, $e), $v16),
     '32' => equal($buf.write-int32($o, $v32, $e).read-int32($o, $e), $v32), '64' => equal($buf.write-int64($o, $v64, $e).read-int64($o, $e), $v64)) };
law 'a 128-bit value is read back, signed and unsigned', pairs-of(values-for(128), @ends), -> $u, $e { my $buf = buf8.new; my $s = signed($u, 128);
    equal($buf.write-uint128(3, $u, $e).read-uint128(3, $e), $u) && equal($buf.write-int128(3, $s, $e).read-int128(3, $e), $s) && equal($buf.elems, 19) };
law 'a negative value is written as its two\'s complement', triples-of(values-for(32), @offs, @ends), -> $u, $o, $e { my $s = signed($u, 32); my $a = buf8.new(0 xx 12); my $b = buf8.new(0 xx 12);
    $a.write-int32($o, $s, $e); $b.write-uint32($o, $u, $e); alike($a, $b) && equal($a.read-uint32($o, $e), $u) };
law 'the two byte orders write each other\'s bytes reversed', pairs-of(values-for(64), @offs), -> $v, $o { my $big = buf8.new; my $little = buf8.new; $big.write-uint64(0, $v, BigEndian); $little.write-uint64(0, $v, LittleEndian);
    alike($big.list.List, $little.list.reverse.List) && equal($big.read-uint64(0, LittleEndian), $little.read-uint64(0, BigEndian)) };
law 'a write leaves every other byte alone',  triples-of(@bufs, @offs, values-for(32)), -> @b, $o, $v { my $buf = buf8.new(@b.list); $buf.write-uint32($o, $v, BigEndian);
    alike($buf.list.head($o).List, @b.head($o).List) && alike($buf.list.skip($o + 4).List, @b.skip($o + 4).List) && equal($buf.elems, +@b) };
law 'a write past the end grows the buffer, filling with zeros', triples-of((0 .. 6).list, (0 .. 20).list, values-for(16)), -> $len, $o, $v { my $buf = buf8.new(7 xx $len); $buf.write-uint16($o, $v, BigEndian);
    equal($buf.elems, max($len, $o + 2)) && equal($buf.read-uint16($o, BigEndian), $v) && so all((^$buf.elems).grep({ $_ != $o && $_ != $o + 1 }).map({ $buf[$_] == ($_ < $len ?? 7 !! 0) })) };
law 'a write returns the buffer it wrote to',  pairs-of(values-for(16), @offs), -> $v, $o { my $buf = buf8.new(0 xx 4); my $r = $buf.write-uint16($o, $v); $r === $buf && $buf.write-int8(0, -1) === $buf };
law 'a write on the type makes a new buffer',  triples-of(values-for(32), @offs, @ends), -> $v, $o, $e { my $new = buf8.write-uint32($o, $v, $e); $new ~~ buf8 && equal($new.elems, $o + 4) && equal($new.read-uint32($o, $e), $v)
    && alike($new.list.head($o).List, (0 xx $o).List) };
law 'writes narrower than the value keep its low bits', triples-of(values-for(64), @offs, @ends), -> $v, $o, $e { my $buf = buf8.new(0 xx 12); $buf.write-uint16($o, $v mod 2 ** 32, $e); my $b8 = buf8.new(0 xx 12); $b8.write-uint8($o, $v mod 2 ** 16);
    equal($buf.read-uint16($o, $e), $v mod 2 ** 16) && equal($b8.read-uint8($o), $v mod 256) };
law 'a write before the start fails, and a Blob cannot be written', pairs-of(values-for(16), (1 .. 6).list), -> $v, $k { fails({ buf8.new(0 xx 4).write-uint16(-$k, $v) }) && fails({ blob8.new(0 xx 4).write-uint16(0, $v) }) };

# What is refused: every width, signed or not, with and without a byte order.
my @widths = (8, 16, 32, 64, 128);
my @int-methods = (@widths X <int uint>).map(-> ($w, $t) { "$t$w" }).List;
my @orders = ((), (NativeEndian,), (LittleEndian,), (BigEndian,));
law 'a write before the start is refused for every width and byte order, on the type, on an empty buffer and on a full one', triples-of(@int-methods, @orders, (-1, -2, -16, -100), :n(160)), -> $m, $e, $o { my $v = $m.starts-with('u') ?? 42 !! -42; my $w = "write-$m"; my $empty = buf8.new; my $full = buf8.new(255); my $long = buf8.new(7 xx 40);
    ('type' => fails({ buf8."$w"($o, $v, |$e) }), 'empty' => fails({ $empty."$w"($o, $v, |$e) }), 'one byte' => fails({ $full."$w"($o, $v, |$e) }), 'forty bytes' => fails({ $long."$w"($o, $v, |$e) }), 'unchanged' => alike(($empty, $full, $long).map(*.list.List).List, ((), (255,), (7 xx 40).List))) };
law 'the type object has nothing to read',   pairs-of(@int-methods, @orders), -> $m, $e { my $r = "read-$m"; fails({ buf8."$r"(0, |$e) }) && fails({ blob8."$r"(0, |$e) }) };
law 'a read of any width that does not lie inside the buffer fails, and the last one that does is read', triples-of(@widths, <int uint>, @orders), -> $w, $t, $e { my $n = $w div 8; my $r = "read-$t$w"; my $buf = buf8.new(1 xx 20); my $blob = blob8.new(1 xx 20); my $ones = unsigned(1 xx $n);
    ('before' => fails({ $buf."$r"(-1, |$e) }) && fails({ $blob."$r"(-1, |$e) }), 'one too far' => fails({ $buf."$r"(21 - $n, |$e) }) && fails({ $blob."$r"(21 - $n, |$e) }), 'last' => equal($buf."$r"(20 - $n, |$e), $ones) && equal($blob."$r"(20 - $n, |$e), $ones)) };

# Added in the recheck: every width, signed or not, with every byte order or none, at every place, on a Buf and on a Blob; and Roast's own buffers and values.
my @sources = (|@bufs, [1 .. 19], [255 xx 19], [0 xx 19], [0x7F, |(255 xx 18)], [0x80, |(0 xx 18)]).List;
my $here = Kernel.endian;
sub in-order(@bytes, $e) { (($e ?? $e[0] === NativeEndian ?? $here !! $e[0] !! $here) === LittleEndian) ?? @bytes.reverse.List !! @bytes.List }
law 'a read of every width, signed or not, with every byte order or none, at every place that fits, is the number its bytes make', triples-of(@sources, @int-methods, @orders, :n(900)).map(-> ($b, $m, $e) { ($b, $m, $e, rnd(2) ?? 0 !! rnd(+$b)) }).List, -> @b, $m, $e, $at { my $bits = +$m.subst(/\D+/); my $n = $bits div 8; my $o = $at % (@b - $n + 1); my $u = unsigned(in-order(@b[$o ..^ $o + $n].List, $e)); my $want = $m.starts-with('u') ?? $u !! signed($u, $bits); my $r = "read-$m";
    ('Buf' => equal(buf8.new(@b.list)."$r"($o, |$e), $want), 'Blob' => equal(blob8.new(@b.list)."$r"($o, |$e), $want), 'typed' => equal(Buf[uint8].new(@b.list)."$r"($o, |$e), $want) && equal(Blob[uint8].new(@b.list)."$r"($o, |$e), $want), 'last place' => do { my $l = @b - $n; my $v = unsigned(in-order(@b[$l ..^ $l + $n].List, $e)); equal(buf8.new(@b.list)."$r"($l, |$e), $m.starts-with('u') ?? $v !! signed($v, $bits)) }) };
sub own-values($bits) { my @v = 0, 1, 42, 666, 2 ** $bits - 1, 2 ** ($bits - 1) - 1, 2 ** ($bits - 1), |(1, 2, 4, 8, 16).map(-> $k { |(unsigned(1 .. $k), unsigned((1 .. $k).reverse)) }); @v.push: rnd-bits($bits) for ^8; @v.map(* % 2 ** $bits).unique.List }
my @writes = (@int-methods X @orders).map(-> ($m, $e) { my $bits = +$m.subst(/\D+/); |own-values($bits).map(-> $u { ($m, $e, $m.starts-with('u') ?? $u !! signed($u, $bits), rnd(8)) }) }).List;
law 'a write of every width, signed or not, with every byte order or none: into a buffer, on the type, into an empty one', @writes, -> $m, $e, $v, $o { my ($w, $r) = "write-$m", "read-$m"; my $n = +$m.subst(/\D+/) div 8; my $old = buf8.new(0 xx 24); my $new = buf8.new; my $back = $old."$w"($o, $v, |$e); my $made = buf8."$w"($o, $v, |$e); my $grown = $new."$w"($o, $v, |$e); my @want = |(0 xx $o), |in-order(bytes-of($v, $n), $e);
    ('existing' => same($back =:= $old || $back === $old, True) && equal($old.elems, 24) && equal($old."$r"($o, |$e), $v) && alike($old.list.List, (|@want, |(0 xx 24 - @want)).List), 'on the type' => same($made ~~ buf8, True) && equal($made.elems, $o + $n) && equal($made."$r"($o, |$e), $v) && alike($made.list.List, @want.List),
     'into an empty one' => same($grown === $new, True) && equal($new.elems, $o + $n) && equal($new."$r"($o, |$e), $v) && alike($new.list.List, @want.List)) };

done-laws;
