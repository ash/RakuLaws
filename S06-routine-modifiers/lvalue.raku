# Laws behind roast/S06-routine-modifiers/lvalue-subroutines.t, native-lvalue-subroutines.t and scoped-named-subs.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints = flat small-ints(:max(9)), ints(:n(40));
my @two  = pairs-of(@ints, @ints, :n(100));

law 'assigning to a call of an is rw sub assigns to what it ends with', @two, -> $a, $b {
    my $v = $a;
    my sub named is rw { $v }
    my $anon = sub () is rw { $v };
    named() = $b;
    my $one = $v;
    $anon() = $a;
    ('named' => $one === $b, 'anonymous' => $v === $a, 'read' => named() === $a) };
law 'through any number of is rw subs', pairs-of((1 .. 10).list, @ints, :n(60)), -> $k, $x {
    my $v = 'old';
    my &f = sub () is rw { $v };
    for 1 .. $k { my &g = &f; &f = do { my &inner = &g; sub () is rw { inner() } } }
    f() = $x;
    $v === $x };
law 'a sub that is not rw gives a value', @two, -> $a, $b {
    my $v = $a;
    my sub f { $v }
    my $g = sub () { $v };
    throws-a({ f() = $b }) && throws-a({ $g() = $b }) && $v === $a };
law 'an is rw sub may choose its variable: an element, a hash value, one of two', pairs-of(int-lists.grep(*.elems).list, @ints, :n(80)), -> @l, $x {
    my @a = @l;
    my %h;
    my ($p, $q) = 0, 0;
    my sub at($i) is rw { @a[$i] }
    my sub key($k) is rw { %h{$k} }
    my sub which($first) is rw { $first ?? $p !! $q }
    at($_) = $x for ^@l;
    key('new') = $x;
    which($x > 0) = 1;
    ('elements' => alike(@a, [$x xx @l]), 'hash' => %h<new> === $x, 'chosen' => equal($p, $x > 0 ?? 1 !! 0) && equal($q, 1 - $p)) };
law 'op= and ++ work on the call, which runs once', @two, -> $a, $b {
    my $v = $a;
    my $calls = 0;
    my sub f is rw { $calls++; $v }
    f() += $b;
    my $sum = $v;
    f()++;
    equal($sum, $a + $b) && equal($v, $a + $b + 1) && equal($calls, 2) };
law 'an is rw method gives the attribute', @two, -> $a, $b {
    my class C { has $!v = $a; method v is rw { $!v } }
    my $o = C.new;
    $o.v = $b;
    $o.v === $b && C.new.v === $a };
law 'native variables too, typed or not', @ints.grep({ -2**63 <= $_ < 2**63 }).list, -> $x {
    my int $i = 1; my num $n = 1e0; my str $s = 'old';
    my sub iu is rw { $i }
    my sub nu is rw { $n }
    my sub su is rw { $s }
    my sub it returns int is rw { $i }
    iu() = $x; nu() = $x.Num; su() = ~$x;
    my $untyped = $i == $x && $n == $x.Num && $s eq ~$x;
    it() = 5;
    ('untyped' => $untyped, 'typed' => equal($i, 5)) };
law 'a sub that is not rw gives the value of a native variable', <int num str>, -> $type {
    my $value = %( int => '1', num => '1e0', str => '"a"' ){$type};
    ('untyped' => throws-a({ EVAL "my $type \$v = $value; my sub f \{ \$v \}; f() = $value" }), 'typed' => throws-a({ EVAL "my $type \$v = $value; my sub f returns $type \{ \$v \}; f() = $value" })) };

# my and our.
law 'a my sub is seen in its block, an our sub through our &name elsewhere', <five int-val a'b>, -> $name {
    ('my' => throws-a({ EVAL "\{ my sub $name\() \{ 5 \} \}; $name\()" }, X::Undeclared::Symbols),
     'our' => equal(EVAL("my class P-$name \{ \{ our sub $name\() \{ 5 \} \}; method m \{ our &$name; $name\() \} \}; P-$name.m"), 5),
     'our Int' => equal(EVAL("my class Q-$name \{ our Int sub $name\() \{ 5 \} \}; &Q-$name\::$name\()"), 5)) };
law 'anon sub has a name and declares nothing', <foo bar-baz>, -> $name {
    ('name' => same-str(EVAL("(anon sub $name \{ 1 \}).name"), $name), 'twice' => equal(EVAL("sub $name \{ 1 \}; anon sub $name \{ 2 \}; $name\()"), 1), 'undeclared' => throws-a({ EVAL "anon sub $name \{ 1 \}; $name\()" }, X::Undeclared::Symbols)) };

law 'a sub with the return type List gives any list, the empty one too', int-lists(:n(40)), -> @l {
    my List sub f($l) { return $l.List }
    my List sub none { return () }
    ('list' => alike(f(@l), @l.List), 'empty' => alike(none(), ()) && alike((none(), 'a'), ((), 'a')), 'another type' => throws-a({ my List sub g { return 5 }; g() })) };

done-laws;
