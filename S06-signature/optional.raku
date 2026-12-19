# Laws behind roast/S06-signature/optional.t and defaults.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints = flat small-ints(:max(9)), ints(:n(40));
my @two  = pairs-of(@ints, @ints, :n(120));

law 'a missing optional parameter is the type object of its type; arrays and hashes are empty', [1], -> $ {
    my sub f($a?, Int $b?, Str $c?, @d?, %e?, &g?) { ($a, $b, $c, @d, %e, &g) }
    my @r = f();
    ('Any' => @r[0] === Any, 'Int' => @r[1] === Int, 'Str' => @r[2] === Str, 'array' => @r[3] ~~ Array && @r[3].defined && !@r[3], 'hash' => @r[4] ~~ Hash && @r[4].defined && !@r[4], 'code' => @r[5] === Callable) };
law 'a missing array or hash is a new one in each call', @ints, -> $x {
    my sub a(@v?) { @v.push($x); @v.elems }
    my sub h(%v?) { %v<k> = $x; %v.elems }
    my sub t(Int @v?) { @v.push($x); @v }
    ('array' => equal(a(), 1) && equal(a(), 1), 'hash' => equal(h(), 1) && equal(h(), 1), 'typed' => alike(t(), Array[Int].new($x)) && alike(t(), Array[Int].new($x))) };
law 'defaults are worked out from left to right, each time anew', @two, -> $a, $b {
    my $runs = 0;
    my sub f($x, $y = $x + 1, $z = do { $runs++; $x + $y }) { $z }
    ('none' => equal(f($a), 2 * $a + 1), 'one' => equal(f($a, $b), $a + $b), 'both: not run' => equal(f($a, $b, 0), 0), 'runs' => equal($runs, 2)) };
law 'a default sees the variables around the sub as they are at the call', @two, -> $a, $b {
    my $outer = $a;
    my sub f($x = $outer) { $x }
    my $first = f();
    $outer = $b;
    $first === $a && f() === $b };
law 'a default may call a sub, a closure or be code itself', @ints, -> $x {
    my sub twice($v) { 2 * $v }
    my sub f($v, $w = twice($v)) { $w }
    my sub g($v, &code = &twice) { code($v) }
    my sub h($v, &code = { $_ * 3 }) { code($v) }
    ('call' => equal(f($x), 2 * $x), '&sub' => equal(g($x), 2 * $x), 'replaced' => equal(g($x, * + 1), $x + 1), 'block' => equal(h($x), 3 * $x)) };
law 'a default may be a list, a hash, a regex or a pointy block parameter', @ints, -> $x {
    my sub l($v = (1, $x)) { $v[1] }
    my sub a(@v = [1, $x]) { @v[1] }
    my sub h(%v = { k => $x }) { %v<k> }
    my sub r($v = rx/<[0..9]>+/) { ~(~$x ~~ $v) }
    ('list' => l() === $x, 'array' => a() === $x, 'hash' => h() === $x, 'regex' => same-str(r(), ~$x.abs), 'pointy' => (-> $v = $x { $v })() === $x) };
law 'a default must fit the type of the parameter: at compile time for a literal, else at the call', (('Int', '"omg"'), ('Str', '42'), ('Bool', '5'), ('Int', '2.5')), -> $type, $value {
    ('literal' => throws-a({ EVAL "sub f($type \$x = $value) \{ \}" }, X::Parameter::Default::TypeCheck),
     'variable' => throws-a({ EVAL "my \$d = $value; sub f($type \$x = \$d) \{ 1 \}; f()" }),
     'not needed' => equal(EVAL("my \$d = $value; sub f($type \$x = \$d) \{ 1 \}; f($type)"), 1)) };
law 'is copy with a default can be changed without changing the default', @two, -> $a, $b {
    my sub f($x is copy = 5, $y is copy = 10) { $x += $y; $x }
    ('none' => equal(f(), 15) && equal(f(), 15), 'one' => equal(f($a), $a + 10), 'two' => equal(f($a, $b), $a + $b)) };
law 'is rw cannot be optional', ('$x? is rw', '$x is rw = 42', ':$x is rw = 1'), -> $s {
    throws-a({ EVAL "sub f($s) \{ \}" }, X::Trait::Invalid) };
law 'a trailing comma and the arrow of a return type may follow a default', @ints, -> $x {
    my sub f($a = 1 --> Int)  { $a }
    my sub g($a = 1, --> Int) { $a }
    equal(f($x), $x) && equal(g($x), $x) && equal(f(), 1) && equal(g(), 1) };

done-laws;
