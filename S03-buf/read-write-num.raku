# Laws behind roast/S03-buf/read-num.t and write-num.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub fails(&code) { my $r = try code(); my $e = $!; $e = $r.exception if !$e && $r ~~ Failure; $r.defined; ?$e }
my @f    = nums(:n(120));
my @offs = (0 .. 7).list;
my @ends = BigEndian, LittleEndian;
my @f32  = flat 0e0, 1e0, -1e0, 0.5e0, 42e0, -42e0, 1.5e0, 16777215e0, Inf, -Inf, (^80).map({ (rnd(2 ** 24) - 2 ** 23) / 2 ** rnd(40) + 0e0 });     # exact in 32 bits

law 'a Num written in 64 bits is read back the same', triples-of(@f, @offs, @ends), -> $x, $o, $e { my $buf = buf8.new; $buf.write-num64($o, $x, $e); my $y = $buf.read-num64($o, $e);
    $y === $x && equal($buf.elems, $o + 8) };
law 'NaN and the signed zeros survive',       pairs-of(@offs, @ends), -> $o, $e { my $buf = buf8.new; is-nan($buf.write-num64($o, NaN, $e).read-num64($o, $e)) && is-neg-zero($buf.write-num64($o, -0e0, $e).read-num64($o, $e))
    && !is-neg-zero($buf.write-num64($o, 0e0, $e).read-num64($o, $e)) && is-nan($buf.write-num32($o, NaN, $e).read-num32($o, $e)) && is-neg-zero($buf.write-num32($o, -0e0, $e).read-num32($o, $e)) };
law 'a Num that fits in 32 bits is read back the same', triples-of(@f32, @offs, @ends), -> $x, $o, $e { my $buf = buf8.new; $buf.write-num32($o, $x, $e); equal($buf.read-num32($o, $e), $x) && equal($buf.elems, $o + 4) };
law 'in 32 bits any Num of ordinary size comes back to seven digits', pairs-of(tame-nums(:n(100)), @ends), -> $x, $e { my $y = buf8.new.write-num32(0, $x, $e).read-num32(0, $e); near($y, $x, :tol(1e-6)) && near(-$y, buf8.new.write-num32(0, -$x, $e).read-num32(0, $e)) };
law 'writing a 32-bit result again changes nothing', pairs-of(@f.grep(*.abs < 1e30), @ends), -> $x, $e { my $y = buf8.new.write-num32(0, $x, $e).read-num32(0, $e); my $z = buf8.new.write-num32(0, $y, $e).read-num32(0, $e); $z === $y };
law 'the two byte orders write each other\'s bytes reversed', @f, -> $x { alike(buf8.new.write-num64(0, $x, BigEndian).list.List, buf8.new.write-num64(0, $x, LittleEndian).list.reverse.List)
    && alike(buf8.new.write-num32(0, $x, BigEndian).list.List, buf8.new.write-num32(0, $x, LittleEndian).list.reverse.List) };
law 'without a byte order the order of the machine is used', @f, -> $x { alike(buf8.new.write-num64(0, $x), buf8.new.write-num64(0, $x, Kernel.endian)) && alike(buf8.new.write-num64(0, $x, NativeEndian), buf8.new.write-num64(0, $x, Kernel.endian))
    && buf8.new.write-num64(0, $x).read-num64(0) === $x };
law 'the first bit is the sign',              @f, -> $x { my $top = buf8.new.write-num64(0, $x, BigEndian)[0]; same($top >= 128, $x < 0 || is-neg-zero($x)) && equal(buf8.new.write-num64(0, -$x, BigEndian)[0], $top +^ 128) };
law 'a power of two is its exponent and no fraction', (-1022 .. 1023).list, -> $k { my $x = 2e0 ** $k; equal(buf8.new.write-num64(0, $x, BigEndian).read-uint64(0, BigEndian), (1023 + $k) * 2 ** 52) };
law 'the bits of positive Nums are ordered as the Nums', pairs-of(@f.grep(* > 0), @f.grep(* > 0)), -> $x, $y { my &bits = { buf8.new.write-num64(0, $_, BigEndian).read-uint64(0, BigEndian) }; same(bits($x) <=> bits($y), $x <=> $y) };
law 'the bits are sign, exponent and fraction of the value', @f.grep({ $_ != 0 && .abs != Inf && .abs >= 2.2250738585072014e-308 }).list, -> $x { my $u = buf8.new.write-num64(0, $x, BigEndian).read-uint64(0, BigEndian);
    my ($sign, $exp, $frac) = $u +> 63, ($u +> 52) +& 0x7FF, $u +& (2 ** 52 - 1); my $value = (-1) ** $sign * (2 ** 52 + $frac) * 2 ** ($exp - 1075); equal($value.Num, $x) };
law 'a whole number is written as the Num it becomes', (-300 .. 300).list, -> $n { alike(buf8.new.write-num64(0, $n.Num, BigEndian), buf8.new.write-num64(0, $n + 0e0, BigEndian)) && equal(buf8.new.write-num32(0, $n.Num, BigEndian).read-num32(0, BigEndian), $n) };
law 'a write leaves the other bytes alone, grows the buffer when needed, and returns it', pairs-of(@f, (0 .. 12).list), -> $x, $o { my $buf = buf8.new(9 xx 6); my $r = $buf.write-num64($o, $x, BigEndian);
    $r === $buf && equal($buf.elems, max(6, $o + 8)) && so all((^$o).map({ $buf[$_] == ($_ < 6 ?? 9 !! 0) })) };
law 'a write on the type makes a new buffer',  pairs-of(@f, @offs), -> $x, $o { my $new = buf8.write-num64($o, $x, BigEndian); $new ~~ buf8 && equal($new.elems, $o + 8) && $new.read-num64($o, BigEndian) === $x };
law 'reading past the end or before the start fails', (1 .. 8).list, -> $k { my $buf = buf8.new(0 xx 8); fails({ $buf.read-num64($k) }) && fails({ $buf.read-num32(4 + $k) }) && fails({ $buf.read-num64(-$k) }) && fails({ buf8.new(0 xx 8).write-num64(-$k, 1e0) })
    && fails({ blob8.new(0 xx 8).write-num64(0, 1e0) }) };

my @orders = ((), (NativeEndian,), (LittleEndian,), (BigEndian,));
law 'the type object has nothing to read, and no write starts before the beginning', triples-of(<num32 num64>, @orders, (-1, -4, -8)), -> $m, $e, $o { my ($r, $w) = "read-$m", "write-$m"; my $empty = buf8.new; my $full = buf8.new(255);
    ('read' => fails({ buf8."$r"(0, |$e) }) && fails({ blob8."$r"(0, |$e) }), 'type' => fails({ buf8."$w"($o, 42e0, |$e) }), 'empty' => fails({ $empty."$w"($o, 42e0, |$e) }), 'one byte' => fails({ $full."$w"($o, 42e0, |$e) }), 'unchanged' => alike(($empty.list.List, $full.list.List), ((), (255,)))) };

# Added in the recheck: both widths, every byte order or none, into a buffer, on the type and into an empty one; Roast's values and buffers.
my $here = Kernel.endian;
my @own = 0e0, 1e0, -1e0, 42e0, -42e0, 0.5e0, -1.5e0, 16777215e0, Inf, -Inf;
law 'a write of a Num of either width with every byte order or none: into a buffer, on the type, into an empty one', triples-of(@own, <num32 num64>, @orders, :n(500)).map(-> ($v, $m, $e) { ($v, $m, $e, rnd(8)) }).List, -> $v, $m, $e, $o { my ($w, $r) = "write-$m", "read-$m"; my $n = $m eq 'num32' ?? 4 !! 8; my $old = buf8.new(0 xx 16); my $new = buf8.new; my $back = $old."$w"($o, $v, |$e); my $made = buf8."$w"($o, $v, |$e); my $grown = $new."$w"($o, $v, |$e);
    ('existing' => same($back === $old, True) && equal($old.elems, 16) && same($old."$r"($o, |$e), $v), 'on the type' => same($made ~~ buf8, True) && equal($made.elems, $o + $n) && same($made."$r"($o, |$e), $v), 'into an empty one' => same($grown === $new, True) && equal($new.elems, $o + $n) && same($new."$r"($o, |$e), $v),
     'the bytes' => equal($old.list.grep(* != 0).elems, $new.list.grep(* != 0).elems) && alike($new.list.skip($o).List, do { my $big = buf8.new."$w"(0, $v, BigEndian).list.List; my $end = $e ?? $e[0] === NativeEndian ?? $here !! $e[0] !! $here; $end === BigEndian ?? $big !! $big.reverse.List })) };
# The value of the bytes, worked out from sign, exponent and fraction.
sub by-hand(@bytes, $eb, $fb) { my $u = 0; $u = $u * 256 + $_ for @bytes; my $f = $u % 2 ** $fb; my $x = ($u div 2 ** $fb) % 2 ** $eb; my $s = $u div 2 ** ($fb + $eb) ?? -1 !! 1; my $bias = 2 ** ($eb - 1) - 1; return $f ?? NaN !! $s * Inf if $x == 2 ** $eb - 1; ($s * ($x ?? (2 ** $fb + $f) * 2 ** ($x - $bias - $fb) !! $f * 2 ** (1 - $bias - $fb))).Num }
my @raw = ((1 .. 9).List, (255, 1, 2, 3, 4, 5, 6, 7, 8).List, |(^60).map({ (^9).map({ rnd(256) }).eager.List })).List;
law 'a Num read from any bytes, at every place, is what its sign, exponent and fraction say, and only all zeros are 0', pairs-of(@raw, @orders, :n(240)), -> @b, $e { my $end = $e ?? $e[0] === NativeEndian ?? $here !! $e[0] !! $here; my &want = -> $o, $n { my @p = @b[$o ..^ $o + $n]; @p = @p.reverse if $end === LittleEndian; $n == 4 ?? by-hand(@p, 8, 23) !! by-hand(@p, 11, 52) }; my &like = -> $x, $y { $y != $y ?? same($x != $x, True) !! same($x == $y, True) };
    ('num32' => (^6).map(-> $o { like(buf8.new(@b.list).read-num32($o, |$e), want($o, 4)) && like(blob8.new(@b.list).read-num32($o, |$e), want($o, 4)) }).first(!*) // True, 'num64' => (^2).map(-> $o { like(buf8.new(@b.list).read-num64($o, |$e), want($o, 8)) && like(Blob[uint8].new(@b.list).read-num64($o, |$e), want($o, 8)) }).first(!*) // True) };
law 'a Num read that starts before the buffer or ends after it fails, for either width and every byte order, on a Buf and a Blob', triples-of(<num32 num64>, @orders, (8, 9, 12), :n(80)), -> $m, $e, $len { my $n = $m eq 'num32' ?? 4 !! 8; my $r = "read-$m"; my $buf = buf8.new(1 xx $len); my $blob = blob8.new(1 xx $len); fails({ $buf."$r"(-1, |$e) }) && fails({ $blob."$r"(-1, |$e) }) && fails({ $buf."$r"($len - $n + 1, |$e) }) && fails({ $blob."$r"($len - $n + 1, |$e) }) && !fails({ $buf."$r"($len - $n, |$e) }) };

done-laws;
