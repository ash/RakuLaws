# Laws behind roast/S02-types/native.t, int-uint.t, signed-unsigned-native.t, compact.t and declare.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# For every sized integer type: a routine that stores a value in a variable of that type and reads it back,
# and routines that do arithmetic in variables of that type.
my @signed   = (8, 16, 32, 64).map({ "int$_" => $_ });
my @unsigned = (8, 16, 32, 64).map({ "uint$_" => $_ });
my %store = (|@signed, |@unsigned).map({ .key => EVAL('sub ($v) { my ' ~ .key ~ ' $x = $v; $x }') });
my %add   = (|@signed, |@unsigned).map({ .key => EVAL('sub ($a, $b) { my ' ~ .key ~ ' $x = $a; my ' ~ .key ~ ' $y = $b; my ' ~ .key ~ ' $z = $x + $y; $z }') });
my %sub   = (|@signed, |@unsigned).map({ .key => EVAL('sub ($a, $b) { my ' ~ .key ~ ' $x = $a; my ' ~ .key ~ ' $y = $b; my ' ~ .key ~ ' $z = $x - $y; $z }') });
my %mul   = (|@signed, |@unsigned).map({ .key => EVAL('sub ($a, $b) { my ' ~ .key ~ ' $x = $a; my ' ~ .key ~ ' $y = $b; my ' ~ .key ~ ' $z = $x * $y; $z }') });
my %inc   = (|@signed, |@unsigned).map({ .key => EVAL('sub ($a) { my ' ~ .key ~ ' $x = $a; $x++; $x }') });
my %dec   = (|@signed, |@unsigned).map({ .key => EVAL('sub ($a) { my ' ~ .key ~ ' $x = $a; $x--; $x }') });
my %neg   = (|@signed, |@unsigned).map({ .key => EVAL('sub ($a) { my ' ~ .key ~ ' $x = $a; my ' ~ .key ~ ' $z = -$x; $z }') });
my %array = (|@signed, |@unsigned).map({ .key => EVAL('sub ($v) { my ' ~ .key ~ ' @x = $v, $v; @x.push($v); (@x[0], @x[2], @x.elems) }') });
my %type  = (|@signed, |@unsigned).map({ .key => EVAL(.key) });

# What n-bit two's complement and n-bit unsigned storage make of an integer.
sub signed-wrap($v, $bits)   { my $m = $v mod 2 ** $bits; $m >= 2 ** ($bits - 1) ?? $m - 2 ** $bits !! $m }
sub unsigned-wrap($v, $bits) { $v mod 2 ** $bits }
sub wrap($type, $v) { my $bits = +$type.comb(/\d+/)[0]; $type.starts-with('u') ?? unsigned-wrap($v, $bits) !! signed-wrap($v, $bits) }
sub low($type)  { my $bits = +$type.comb(/\d+/)[0]; $type.starts-with('u') ?? 0 !! -(2 ** ($bits - 1)) }
sub high($type) { my $bits = +$type.comb(/\d+/)[0]; $type.starts-with('u') ?? 2 ** $bits - 1 !! 2 ** ($bits - 1) - 1 }

# Values that fit in 64 bits signed: every type can be asked to store them.
my @edges = flat (0, 1, 2, 127, 128, 255, 256, 32767, 32768, 65535, 65536, 2**31 - 1, 2**31, 2**32 - 1, 2**32, 2**63 - 1).map({ $_, -$_ }), -(2**63);
my @fit64 = flat @edges, (^120).map({ my $v = rnd-bits(rnd(64)); rnd(2) ?? $v !! -$v });
my @types = (|@signed, |@unsigned).map(*.key);
# A value inside the range of a type.
sub inside($type) { my ($lo, $hi) = low($type), high($type); one-of(($lo, $lo + 1, $hi, $hi - 1, 0, 1, $lo + rnd-bits(rnd(1 + $hi.msb + ($lo < 0)))  min $hi)) }
my @in1 = (^400).map({ my $t = one-of(@types); ($t, inside($t)) }).List;
my @in2 = (^400).map({ my $t = one-of(@types); ($t, inside($t), inside($t)) }).List;

law 'the range of a sized integer type',       @types, -> $t { alike(%type{$t}.Range.int-bounds, (low($t), high($t))) };
law 'a value inside the range is stored as it is', @in1, -> $t, $v { same(%store{$t}($v), $v) };
# Roast expects an assignment from outside the range to throw, and marks that todo; the coercion methods are the defined way in.
my %coerce = @types.map({ $_ => EVAL('sub ($v) { $v.' ~ $_ ~ ' }') });
my @any-int = pairs-of(@types, ints(:n(100)), :n(500));
law 'the coercion methods wrap any Int modulo 2**n', @any-int, -> $t, $v { equal(%coerce{$t}($v), wrap($t, $v)) };
law 'the coercion methods take numeric strings',     @any-int, -> $t, $v { equal(%coerce{$t}(~$v), wrap($t, $v)) };
law 'coercing is idempotent, and leaves the range alone', @any-int, -> $t, $v { my $once = %coerce{$t}($v);
    equal(%coerce{$t}($once), $once) && low($t) <= $once <= high($t) && ($v < low($t) || $v > high($t) || $once == $v) };
law 'coercing is a ring homomorphism: wrap(a + b) is wrap(wrap(a) + wrap(b))', triples-of(@types, ints(:n(60)), ints(:n(60)), :n(400)), -> $t, $a, $b { my &c = %coerce{$t};
    ('+' => equal(c($a + $b), c(c($a) + c($b))), '*' => equal(c($a * $b), c(c($a) * c($b))), '-' => equal(c($a - $b), c(c($a) - c($b)))) };
# Arithmetic in variables of a type, on values inside its range.
law 'addition wraps around',                   @in2, -> $t, $a, $b { equal(%add{$t}($a, $b), wrap($t, $a + $b)) };
law 'subtraction wraps around',                @in2, -> $t, $a, $b { equal(%sub{$t}($a, $b), wrap($t, $a - $b)) };
law 'multiplication wraps around',             @in2, -> $t, $a, $b { equal(%mul{$t}($a, $b), wrap($t, $a * $b)) };
law 'negation wraps around',                   @in1, -> $t, $a { equal(%neg{$t}($a), wrap($t, -$a)) };
law '++ and -- wrap around',                   @in1, -> $t, $a { equal(%inc{$t}($a), wrap($t, $a + 1)) && equal(%dec{$t}($a), wrap($t, $a - 1)) };
law 'the largest value ++ is the smallest, the smallest -- the largest', @types, -> $t { equal(%inc{$t}(high($t)), low($t)) && equal(%dec{$t}(low($t)), high($t)) };
law 'a native array stores as a native variable does', @in1, -> $t, $v { alike(%array{$t}($v), ($v, $v, 3)) };
law 'what is read from a native variable is an Int', @in1, -> $t, $v { %store{$t}($v) ~~ Int:D };

# int, num and str.
law 'int holds 64 bits, and arithmetic wraps',  pairs-of(@fit64, @fit64, :n(300)), -> $a, $b { my int $x = $a; my int $y = $b; my int $s = $x + $y; my int $p = $x * $y; my int $d = $x - $y;
    ('+' => equal($s, signed-wrap($a + $b, 64)), '*' => equal($p, signed-wrap($a * $b, 64)), '-' => equal($d, signed-wrap($a - $b, 64)), 'kept' => $x == $a && $y == $b) };
law 'native and boxed integers mix exactly',    pairs-of(@fit64, ints(:n(60))), -> $a, $b { my int $x = $a; my Int $y = $b;
    equal($x + $y, $a + $b) && equal($x * $y, $a * $b) && ($x + $y) ~~ Int };
law 'int comparisons and integer operators agree with Int', pairs-of(@fit64, @fit64, :n(300)), -> $a, $b { my int $x = $a; my int $y = $b;
    ('<' => ($x < $y) === ($a < $b), '==' => ($x == $y) === ($a == $b), '<=>' => ($x <=> $y) === ($a <=> $b), '+&' => equal($x +& $y, $a +& $b),
     '+|' => equal($x +| $y, $a +| $b), '+^' => equal($x +^ $y, $a +^ $b), 'div' => ($b == 0 || $a == -(2**63) || equal($x div $y, $a div $b)),
     'mod' => ($b == 0 || $a == -(2**63) || equal($x mod $y, $a mod $b))) };
law 'a value too large for 64 bits cannot be stored in an int', positives(:n(40)).map(* + 2 ** 64).list, -> $v { !(try { my int $x = $v; 1 }) };
law 'num holds a Num exactly',                  nums, -> $v { my num $x = $v; my num64 $y = $v; same($x, $v) && $x == $v && $y == $v && $x ~~ Num };
law 'num arithmetic is Num arithmetic',         pairs-of(finite-nums, finite-nums, :n(300)), -> $a, $b { my num $x = $a; my num $y = $b; my num $s = $x + $y; my num $p = $x * $y;
    same($s, $a + $b) && same($p, $a * $b) };
law 'num32 rounds to single precision, once',   tame-nums, -> $v { my num32 $x = $v; my num32 $y = $x; my $r = $x + 0e0;
    ($r - $v).abs <= $v.abs * 2e0 ** -24 && $y == $x && $r == FatRat.new(($r * 2 ** 40).Int, 2 ** 40).Num };
law 'a num32 that is a small integer or a dyadic fraction is exact', (-1000 .. 1000).list, -> $k { my num32 $x = $k / 8e0; $x == $k / 8 };
law 'str holds a string',                       strings, -> $s { my str $x = $s; my str $y = $x ~ $x; same-str($x, $s) && same-str($y, $s ~ $s) && $x ~~ Str && equal($x.chars, $s.chars) };
law 'native variables start at zero, and cannot be undefined', [1], -> $ { my int $i; my num $n; my str $s; my uint8 $u; my int @a; my num @b;
    ('int' => $i === 0, 'num' => $n === 0e0, 'str' => $s === '', 'uint8' => $u == 0, 'arrays' => @a.elems == 0 && @b.elems == 0,
     'Nil' => !(try { EVAL 'my int $z = Nil; 1' }), 'Int' => !(try { EVAL 'my int $z = Int; 1' }), 'string' => !(try { EVAL 'my int $z = "a"; 1' })) };
law 'multi dispatch tells native from boxed',   (-50 .. 50).list, -> $k { my multi f(int $x) { 'int' }; my multi f(Int $x) { 'Int' }; my multi f(num $x) { 'num' }; my multi f(Num $x) { 'Num' };
    my multi f(str $x) { 'str' }; my multi f(Str $x) { 'Str' };
    my int $i = $k; my Int $I = $k; my num $n = $k.Num; my Num $N = $k.Num; my str $s = ~$k; my Str $S = ~$k;
    alike((f($i), f($I), f($n), f($N), f($s), f($S)), <int Int num Num str Str>) };
law 'native arguments are boxed and unboxed at a call', @fit64, -> $v { my sub boxed(Int $x) { $x * 2 }; my sub unboxed(int $x) { $x + 0 }; my int $i = $v; my Int $I = $v;
    equal(boxed($i), 2 * $v) && equal(unboxed($I), $v) };
law 'a native array holds what a list holds',   int-lists(:n(80)), -> $l { my int @a = $l.list; my num @n = $l.map(*.Num); my str @s = $l.map(~*);
    ('elems' => equal(@a.elems, $l.elems), 'values' => alike(@a.List, $l.List), 'sum' => equal(@a.sum, $l.sum), 'push/pop' => do { @a.push(7); @a.pop == 7 && @a.elems == $l.elems },
     'reverse' => alike(@a.reverse.List, $l.reverse.List), 'sort' => alike(@a.sort.List, $l.sort.List), 'num' => alike(@n.List, $l.map(*.Num).List), 'str' => alike(@s.join(','), $l.join(',')),
     'type' => @a ~~ array[int] && @a.of === int, 'refuses' => !(try { @a.push('x'); 1 }), 'holes are 0' => do { my int @h; @h[3] = 1; @h[1] == 0 && @h.elems == 4 }) };
law 'a native array has no undefined elements: growing fills with zero', (1 .. 20).list, -> $n { my int @a; @a[$n] = 5; my num @b; @b[$n] = 1e0;
    equal(@a.elems, $n + 1) && so(@a[^$n].all === 0) && so(@b[^$n].all === 0e0) };

# Typed declarations (declare.t).
law 'a typed variable holds its type object until set, and takes only its type', [1], -> $ {
    my Int $i; my Str $s; my Num $n; my Rat $r; my Complex $c; my Bool $b; my Array $a; my Hash $h; my Pair $p; my Code $k; my Range $g; my Set $set; my Bag $bag; my Regex $rx;
    ('holds' => $i === Int && $s === Str && $n === Num && $r === Rat && $c === Complex && $b === Bool && $a === Array && $h === Hash && $p === Pair && $k === Code
                && $g === Range && $set === Set && $bag === Bag && $rx === Regex,
     'refuses' => do { my ($one, $str, $num) = 1, 'a', 1e0;
                !(try { $i = $str; 1 }) && !(try { $s = $one; 1 }) && !(try { $n = $one; 1 }) && !(try { $r = $num; 1 }) && !(try { $b = $one; 1 }) && !(try { $p = $one; 1 }) },
     'accepts' => do { $i = 1; $s = 'a'; $n = 1e0; $r = 1.5; $c = 1+2i; $b = True; $a = [1]; $h = { a => 1 }; $p = a => 1; $k = { 1 }; $g = 1 .. 2; $set = set(1); True }) };

# Bufs (compact.t).
law 'a Buf stores bytes modulo 256',            int-lists(:n(60)), -> $l { my $big = $l.map(* * 100).List; my $b = buf8.new($big);
    alike($b.list.List, $big.map(* mod 256).List) && equal($b.elems, $l.elems) && equal($b.bytes, $l.elems) && $b ~~ Buf && $b ~~ Blob && $b ~~ Positional };
law 'buf16 and buf32 store 2 and 4 bytes an element', int-lists(:n(60)), -> $l { my $big = $l.map(* * 70000).List; my $b16 = buf16.new($big); my $b32 = buf32.new($big);
    alike($b16.list.List, $big.map(* mod 65536).List) && alike($b32.list.List, $big.map(* mod 2 ** 32).List) && equal($b16.bytes, 2 * $l.elems) && equal($b32.bytes, 4 * $l.elems)
    && equal($b16.elems, $l.elems) };
law 'a uint8 array of code points is the Latin-1 encoding', ascii-strings(:n(60)), -> $s { my uint8 @b = $s.ords; alike(@b.List, $s.encode('latin-1').list.List) && same-str(@b.map(*.chr).join, $s) };

table 'native-store', (@types X (300, -1, -129, 65536, 2**31, -(2**31) - 1, 2**32 + 5, 2**63 - 1, -(2**63))).map({ .List }), -> $t, $v { %store{$t}($v) };

done-laws;
