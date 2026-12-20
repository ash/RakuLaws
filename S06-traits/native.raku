# Laws behind roast/S06-traits/native-is-copy.t and native-is-rw.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints  = flat small-ints(:max(9)), ints(:n(120)).grep({ -2**63 <= $_ < 2**63 - 1 });
my @nums  = finite-nums(:n(60));
my @words = words-domain(:n(40));

law 'a native is copy parameter is changed in the sub only', pairs-of(@ints, @nums, :n(100)), -> $i, $n {
    my sub int-copy(int $x is copy) { $x = $x + 1; $x }
    my sub num-copy(num $x is copy) { $x = 1e0; $x }
    my sub num-both(num $x is copy) { my $was = $x; $x = 4.2e0; ($was, $x + 0) }
    my sub str-copy(str $x is copy) { $x = $x ~ '!'; $x }
    my int $iv = $i; my num $nv = $n; my str $sv = ~$i;
    ('int' => equal(int-copy($iv), $i + 1) && equal($iv, $i), 'num' => equal(num-copy($nv), 1) && equal($nv, $n), 'str' => same-str(str-copy($sv), "$i!") && same-str($sv, ~$i),
     'variables that are not native' => do { my $io = $i; my $no = $n; my $so = ~$i; my @got = int-copy($io), num-copy($no), str-copy($so); alike(@got, [$i + 1, 1e0, "$i!"]) && equal($io, $i) && equal($no, $n) && same-str($so, ~$i) }, 'what arrived' => alike(num-both($nv), ($n, 4.2e0)) && equal($nv, $n)) };
law 'a native is rw parameter is the variable of the caller', pairs-of(@ints, @nums, :n(100)), -> $i, $n {
    my sub int-rw(int $x is rw) { my $old = $x; $x = $i; $old }
    my sub num-rw(num $x is rw) { my $old = $x; $x = $n; $old }
    my sub str-rw(str $x is rw) { my $old = $x; $x = ~$i; $old }
    my int $iv = 1; my num $nv = 1e0; my str $sv = 'old';
    ('old value' => equal(int-rw($iv), 1) && equal(num-rw($nv), 1) && same-str(str-rw($sv), 'old'), 'int' => equal($iv, $i), 'num' => equal($nv, $n), 'str' => same-str($sv, ~$i)) };
law 'the same in a pointy block and in a method', @ints, -> $i {
    my class C { method set(int $x is rw) { $x = $i } }
    my int $a = 1; my int $b = 1;
    (-> int $x is rw { $x = $i })($a);
    C.set($b);
    equal($a, $i) && equal($b, $i) };
law 'a native parameter passes through a recursion', (0 .. 40).list, -> $n {
    my sub f(int $k, int $sum) { $k == 0 ?? $sum !! f($k - 1, $sum + $k) }
    my sub g(int $k, int $sum is rw) { if $k { $sum = $sum + $k; g($k - 1, $sum) } }
    my int $s = 0;
    g($n, $s);
    equal(f($n, 0), $n * ($n + 1) div 2) && equal($s, $n * ($n + 1) div 2) };

# Every pair of a native type and a value of a type: it binds only to its own.
my %args = int => '1', num => '1e0', str => '"a"';
law 'a native parameter takes values of its own type only; with is rw only variables of it', (<int num str> X <int num str>).map(*.List).eager.List, -> $param, $arg {
    my $value = %args{$arg};
    my $variable = '$v';
    my sub lives($trait, $a) { !exception-of({ EVAL "my $arg \$v = $value; my sub f($param \$x $trait) \{ 1 \}; f($a)" }).defined }
    ('plain' => lives('', $value) === ($param eq $arg), 'is copy' => lives('is copy', $value) === ($param eq $arg), 'is copy, variable' => lives('is copy', $variable) === ($param eq $arg),
     'is rw, variable' => lives('is rw', $variable) === ($param eq $arg), 'is rw, value' => !lives('is rw', $value), 'is rw, declared in the call' => lives('is rw', "my $arg \$w") === ($param eq $arg)) };
law 'assigning to a plain native parameter is refused when compiled', (<int num str> X ('sub (PARAM) { $x = VALUE }', '-> PARAM { $x = VALUE }', 'my class C { method m(PARAM) { $x = VALUE } }')).map(*.List).eager.List, -> $type, $code {
    throws-a({ EVAL $code.subst('PARAM', "$type \$x").subst('VALUE', %args{$type}) }, X::Assignment::RO::Comp) };
law 'an Int too large for a native int does not bind', (2**63, 2**64, -(2**63) - 1, 10**30), -> $big {
    my sub f(int $x) { $x }
    throws-a({ f($big) }) };

done-laws;
