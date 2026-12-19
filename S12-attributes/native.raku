# Laws behind roast/S12-attributes/native.t
# Not covered: the CStruct part, which is NativeCall.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ints  = ints(:n(150)).grep({ -2 ** 63 <= $_ < 2 ** 63 }).list;
my @nums  = nums(:n(80)).list;
my @strs  = strings(:n(80));

class N { has int $.i is rw; has num $.n is rw; has str $.s is rw = 'start'; has int $!pi; method put(int $v) { $!pi = $v; self }; method pi { $!pi }; method all { "$!i $!s" } }
law 'a native int attribute holds every 64-bit integer', @ints, -> $x { my $o = N.new(i => $x); my $p = N.new; $p.i = $x;
    ('new' => same($o.i, $x), 'assign' => same($p.i, $x), 'private' => same(N.new.put($x).pi, $x), 'in a string' => same-str($o.all, "$x start")) };
law 'a native num attribute holds every Num',      @nums, -> $x { my $o = N.new(n => $x); my $p = N.new; $p.n = $x; same($o.n, $x) && same($p.n, $x) };
law 'a native str attribute holds every string',   @strs, -> $x { my $o = N.new(s => $x); my $p = N.new; $p.s = $x; same($o.s, $x) && same($p.s, $x) && same-str($o.all, "0 $x") };
law 'native attributes not given are 0 and 0e0',   @ints, -> $x { my $o = N.new(i => $x); $o.n === 0e0 && $o.s eq 'start' && N.new.i === 0 && N.new.pi === 0 };
class WithDefaults { has int $.i = 7; has num $.n = 7e0; has str $.s = 'seven' }
law 'a native attribute takes its default when no value is given', @ints, -> $x { my $o = WithDefaults.new(i => $x || 1); $o.n === 7e0 && $o.s === 'seven' && WithDefaults.new(s => 'x').i === 7 };
law 'a value given wins over the default of a native attribute, 0 and the empty string too', (0, 1, -1, 7, 2 ** 62), -> $x { my $o = WithDefaults.new(i => $x, n => $x.Num, s => ($x ?? ~$x !! ''));
    ('int' => same($o.i, $x), 'num' => same($o.n, $x.Num), 'str' => same($o.s, $x ?? ~$x !! '')) };
law 'a native attribute refuses a value of another kind', (4.2e0, 'text', 1/2), -> $x { my $o = N.new(i => 5);
    ('int' => throws-a({ $o.i = $x }), 'num from text' => ($x !~~ Str || throws-a({ $o.n = $x })), 'str from a number' => ($x ~~ Str || throws-a({ $o.s = $x })), 'kept' => equal($o.i, 5)) };

# The sized integers keep the low bits.
my @small = (flat (-300 .. 300).grep(* %% 7), 127, 128, 255, 256, 32767, 32768, 65535, 65536, 2 ** 31 - 1, 2 ** 31, (^60).map({ rnd-bits(40) })).list;
sub unsigned($x, $bits) { $x % 2 ** $bits }
sub signed($x, $bits) { my $u = $x % 2 ** $bits; $u >= 2 ** ($bits - 1) ?? $u - 2 ** $bits !! $u }
law 'uint8, uint16 and uint32 attributes keep the value modulo 2 ** bits', @small.grep(* >= 0).list, -> $x { my class U { has uint8 $.a; has uint16 $.b; has uint32 $.c }; my $o = U.new(a => $x, b => $x, c => $x);
    ('uint8' => same($o.a, unsigned($x, 8)), 'uint16' => same($o.b, unsigned($x, 16)), 'uint32' => same($o.c, unsigned($x, 32))) };
law 'int8, int16 and int32 attributes keep the low bits as a signed number', @small, -> $x { my class I { has int8 $.a; has int16 $.b; has int32 $.c }; my $o = I.new(a => $x, b => $x, c => $x);
    ('int8' => same($o.a, signed($x, 8)), 'int16' => same($o.b, signed($x, 16)), 'int32' => same($o.c, signed($x, 32))) };
law 'a uint64 attribute holds 0 .. 2**64 - 1',     (0, 1, 2 ** 31, 2 ** 32, 2 ** 63 - 1, 2 ** 63, 2 ** 64 - 1, |(^40).map({ rnd-bits(64) })), -> $x { my class U { has uint64 $.v is rw; method truth { $!v ?? 1 !! 0 } }; my $o = U.new(v => $x); my $p = U.new; $p.v = $x;
    ('new' => same($o.v, $x), 'assign' => same($p.v, $x), 'truth' => equal($o.truth, $x ?? 1 !! 0)) };

# ++, -- and comparison on native attributes against the same on plain variables.
my @near = pairs-of((-20 .. 20).list, (-20 .. 20).list, :n(200));
law '++, -- and the comparisons on native attributes are those of Ints', @near, -> $a, $b {
    my class Two { has int $.x; has int $.y; method run { my @r; @r.push: --$!x <= ++$!y, $!x-- >= $!y++, $!x < $!y, $!x > $!y, $!x == $!y, $!x != $!y, $!x === $!y, $!x, $!y; $!x += 3; $!y *= 2; @r.push: $!x, $!y, $!x + $!y, $!x * $!y, -$!x; @r } }
    my ($x, $y) = $a, $b; my @r; @r.push: --$x <= ++$y, $x-- >= $y++, $x < $y, $x > $y, $x == $y, $x != $y, $x == $y, $x, $y; $x += 3; $y *= 2; @r.push: $x, $y, $x + $y, $x * $y, -$x;
    alike(Two.new(x => $a, y => $b).run.List, @r.List) };

done-laws;
