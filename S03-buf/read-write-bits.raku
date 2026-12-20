# Laws behind roast/S03-buf/read-write-bits.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub fails(&code) { my $r = try code(); my $e = $!; $e = $r.exception if !$e && $r ~~ Failure; $r.defined; ?$e }
my @byte = flat 0, 255, 0x12, 0x80, 0x01, 0xAA, (^40).map({ rnd(256) });
my @rows = (^60).map({ [(^10).map({ one-of(@byte) })] });
my @bufs = [0 xx 10], [255 xx 10], [0x12, 0x34, 0x56, 0x78, 0x9a, 0xbc, 0xde, 0xf0, 0x12, 0x34], |@rows;           # 80 bits each
my @from = (0 .. 15).list;
my @bits = (1 .. 64).list;
sub bit-string(@b) { @b.map({ .fmt('%08b') }).join }
sub from-bits($s) { $s.chars ?? :2($s) !! 0 }
# A value of n bits to write, made from the case itself, so that a law draws no random numbers while it runs.
sub value-for(@b, $from, $n) { (((from-bits(bit-string(@b)) + $from) * 6364136223846793005 + 1442695040888963407) +> 7) mod 2 ** $n }
my @cases = triples-of(@bufs, @from, @bits);

law 'read-ubits is the number written by those bits', @cases, -> @b, $from, $n { equal(buf8.new(@b.list).read-ubits($from, $n), from-bits(bit-string(@b).substr($from, $n))) };
law 'read-bits is the same, with the first bit as the sign', @cases, -> @b, $from, $n { my $u = from-bits(bit-string(@b).substr($from, $n)); my $s = buf8.new(@b.list).read-bits($from, $n);
    equal($s, $u >= 2 ** ($n - 1) ?? $u - 2 ** $n !! $u) && same($s < 0, bit-string(@b).substr($from, 1) eq '1') };
law 'a Blob reads the same as a Buf',        @cases, -> @b, $from, $n { equal(blob8.new(@b.list).read-ubits($from, $n), buf8.new(@b.list).read-ubits($from, $n)) && equal(blob8.new(@b.list).read-bits($from, $n), buf8.new(@b.list).read-bits($from, $n)) };
law 'eight bits at a byte boundary are the byte', pairs-of(@bufs, (0 .. 9).list), -> @b, $k { my $buf = buf8.new(@b.list); equal($buf.read-ubits($k * 8, 8), @b[$k]) && equal($buf.read-bits($k * 8, 8), $buf.read-int8($k)) };
law 'whole bytes read as bits are the big-endian integer', pairs-of(@bufs, (0 .. 2).list), -> @b, $k { my $buf = buf8.new(@b.list);
    equal($buf.read-ubits($k * 8, 16), $buf.read-uint16($k, BigEndian)) && equal($buf.read-ubits($k * 8, 32), $buf.read-uint32($k, BigEndian)) && equal($buf.read-ubits($k * 8, 64), $buf.read-uint64($k, BigEndian))
    && equal($buf.read-bits($k * 8, 32), $buf.read-int32($k, BigEndian)) };
law 'a read splits into two reads',          triples-of(@bufs, @from, pairs-of((1 .. 30).list, (1 .. 30).list)), -> @b, $from, ($m, $n) { my $buf = buf8.new(@b.list);
    equal($buf.read-ubits($from, $m + $n), $buf.read-ubits($from, $m) * 2 ** $n + $buf.read-ubits($from + $m, $n)) };
law 'read-ubits is below 2**n, read-bits between -2**(n-1) and 2**(n-1)', @cases, -> @b, $from, $n { my $buf = buf8.new(@b.list); 0 <= $buf.read-ubits($from, $n) < 2 ** $n && -(2 ** ($n - 1)) <= $buf.read-bits($from, $n) < 2 ** ($n - 1) };
law 'more than 64 bits can be read',         pairs-of(@bufs, (0 .. 8).list), -> @b, $from { equal(buf8.new(@b.list).read-ubits($from, 72), from-bits(bit-string(@b).substr($from, 72))) };

law 'what write-ubits writes, read-ubits reads back', @cases, -> @b, $from, $n { my $buf = buf8.new(@b.list); my $v = value-for(@b, $from, $n); my $r = $buf.write-ubits($from, $n, $v); equal($buf.read-ubits($from, $n), $v) && $r === $buf };
law 'what write-bits writes, read-bits reads back', @cases, -> @b, $from, $n { my $buf = buf8.new(@b.list); my $v = value-for(@b, $from, $n) - 2 ** ($n - 1); $buf.write-bits($from, $n, $v); equal($buf.read-bits($from, $n), $v) };
law 'a write changes only its own bits',     @cases, -> @b, $from, $n { my $buf = buf8.new(@b.list); my $v = value-for(@b, $from, $n); $buf.write-ubits($from, $n, $v); my ($old, $new) = bit-string(@b), bit-string($buf.list);
    same-str($new, $old.substr(0, $from) ~ $v.fmt('%0' ~ $n ~ 'b') ~ $old.substr($from + $n)) && equal($buf.elems, +@b) };
law 'writing back what was read changes nothing', @cases, -> @b, $from, $n { my $buf = buf8.new(@b.list); $buf.write-ubits($from, $n, $buf.read-ubits($from, $n)); my $signed = buf8.new(@b.list); $signed.write-bits($from, $n, $signed.read-bits($from, $n));
    alike($buf.list.List, @b.List) && alike($signed.list.List, @b.List) };
law 'write-bits of a negative value writes its low bits', @cases, -> @b, $from, $n { my $v = value-for(@b, $from, $n) - 2 ** ($n - 1); my $p = buf8.new(@b.list); my $q = buf8.new(@b.list);
    $p.write-bits($from, $n, $v); $q.write-ubits($from, $n, $v mod 2 ** $n); alike($p, $q) };
law 'a write of all ones then all zeros',    @cases, -> @b, $from, $n { my $buf = buf8.new(@b.list); $buf.write-ubits($from, $n, 2 ** $n - 1); my $ones = $buf.read-ubits($from, $n); my $minus = $buf.read-bits($from, $n);
    $buf.write-ubits($from, $n, 0); equal($ones, 2 ** $n - 1) && equal($minus, -1) && equal($buf.read-ubits($from, $n), 0) };
law 'a write past the end grows the buffer by whole bytes', triples-of((0 .. 4).list, (0 .. 40).list, (1 .. 24).list), -> $len, $from, $n { my $buf = buf8.new(0 xx $len); $buf.write-ubits($from, $n, 2 ** $n - 1);
    equal($buf.elems, max($len, ($from + $n + 7) div 8)) && equal($buf.read-ubits($from, $n), 2 ** $n - 1) && equal(bit-string($buf.list).comb('1').elems, $n) };
law 'a write on the type makes a new buffer', pairs-of((0 .. 20).list, (1 .. 24).list), -> $from, $n { my $new = buf8.write-ubits($from, $n, 1); $new ~~ buf8 && equal($new.elems, ($from + $n + 7) div 8) && equal($new.read-ubits($from, $n), 1) };
law 'reading outside the buffer fails; a Blob cannot be written', pairs-of(@bufs, (1 .. 24).list), -> @b, $n { my $buf = buf8.new(@b.list);
    fails({ $buf.read-ubits(-1, $n) }) && fails({ $buf.read-bits(-1, $n) }) && fails({ $buf.read-ubits(80, $n) }) && fails({ $buf.read-ubits(80 - $n + 1, $n) }) && fails({ $buf.write-ubits(-1, $n, 1) })
    && fails({ blob8.new(@b.list).write-ubits(0, $n, 1) }) };

law 'write-bits and write-ubits before the start are refused', triples-of(@bufs, (-1, -8, -80), (1, 8, 24)), -> @b, $from, $n { my $buf = buf8.new(@b.list); fails({ $buf.write-bits($from, $n, 1) }) && fails({ $buf.write-ubits($from, $n, 1) }) && fails({ buf8.write-bits($from, $n, 1) }) && alike($buf.list.List, @b.List) };

# Added in the recheck: Roast's own buffers, up to 65 bits, read and written by both methods, on a Blob, a Buf and an empty Buf.
my @nine = ((0x12, 0x34, 0x56, 0x78, 0x9a, 0xbc, 0xde, 0xf0, 0x12), (0 xx 9).List, (255 xx 9).List, (0x80, |(0 xx 8)).List, |(^8).map({ (^9).map({ rnd(256) }).eager.List })).List;
my @field = triples-of(@nine, (0 .. 7).list, (|(1 .. 65), 8, 32, 33, 63, 64, 65, 65), :n(500));
law 'a field of 1 to 65 bits: read signed and unsigned, written back, and written into an empty buffer', @field, -> @b, $from, $n { my $e = bit-string(@b).substr($from, $n); my $u = from-bits($e); my $s = $e.starts-with('1') ?? $u - 2 ** $n !! $u; my $buf = buf8.new(@b.list); my $blob = blob8.new(@b.list); my $w = buf8.new(@b.list); my $x = buf8.new(@b.list); my $p = buf8.new; my $q = buf8.new; my $size = ($from + $n + 7) div 8; my $left = '0' x $from ~ $e ~ '0' x ($size * 8 - $from - $n);
    ('read' => equal($buf.read-ubits($from, $n), $u) && equal($blob.read-ubits($from, $n), $u) && equal($buf.read-bits($from, $n), $s) && equal($blob.read-bits($from, $n), $s), 'returns the buffer' => same($w.write-ubits($from, $n, $u) === $w, True) && same($x.write-bits($from, $n, $s) === $x, True) && same($p.write-ubits($from, $n, $u) === $p, True) && same($q.write-bits($from, $n, $s) === $q, True),
     'written back' => alike($w.list.List, @b.List) && alike($x.list.List, @b.List), 'into an empty one' => same-str(bit-string($p.list), $left) && same-str(bit-string($q.list), $left) && equal($p.read-ubits($from, $n), $u) && equal($q.read-bits($from, $n), $s), 'masked' => equal($s +& (1 +< $n - 1), $u)) };
law 'a bit past the last, or before the first, cannot be read by either method, on a Buf or a Blob', (|(|(@nine.head(2) X <read-ubits read-bits> X (1, 24)),), |triples-of(@nine, <read-ubits read-bits>, (1, 8, 24), :n(60))).List, -> @b, $m, $n { fails({ buf8.new(@b.list)."$m"(-1, $n) }) && fails({ blob8.new(@b.list)."$m"(-1, $n) }) && fails({ buf8.new(@b.list)."$m"(72, $n) }) && fails({ blob8.new(@b.list)."$m"(72, $n) }) };

# The same rule over every field that Roast tries. Rakudo's writes spoil the bits beside the field (the law above
# and #11, #12); this one asks about the field alone, as Roast does, so that it holds there and can notice other faults.
my @plain = (@nine.head(3) X (0 .. 7) X (1 .. 65)).map({ .list.List }).List;
law 'every field of 1 to 65 bits in nine bytes that count up, are all 0 or all 1: read, read back after a write, written into an empty buffer', @plain, -> @b, $from, $n { my $e = bit-string(@b).substr($from, $n); my $u = from-bits($e); my $s = $e.starts-with('1') ?? $u - 2 ** $n !! $u; my $buf = buf8.new(@b.list); my $blob = blob8.new(@b.list); my $w = buf8.new(@b.list); my $x = buf8.new(@b.list); my $p = buf8.new; my $q = buf8.new; my $size = ($from + $n + 7) div 8; my $left = '0' x $from ~ $e ~ '0' x ($size * 8 - $from - $n);
    ('read' => equal($buf.read-ubits($from, $n), $u) && equal($blob.read-ubits($from, $n), $u) && equal($buf.read-bits($from, $n), $s) && equal($blob.read-bits($from, $n), $s), 'returns the buffer' => same($w.write-ubits($from, $n, $u) === $w, True) && same($x.write-bits($from, $n, $s) === $x, True) && same($p.write-ubits($from, $n, $u) === $p, True) && same($q.write-bits($from, $n, $s) === $q, True),
     'read back after a write' => equal($w.read-ubits($from, $n), $u) && equal($x.read-bits($from, $n), $s) && equal($w.elems, 9) && equal($x.elems, 9), 'into an empty one' => same-str(bit-string($p.list), $left) && same-str(bit-string($q.list), $left) && equal($p.read-ubits($from, $n), $u) && equal($q.read-bits($from, $n), $s), 'masked' => equal($s +& (1 +< $n - 1), $u)) };

done-laws;
