# Laws behind roast/S06-traits/is-copy.t, is-rw.t, is-readonly.t, slurpy-is-rw.t and misc.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints  = flat small-ints(:max(9)), ints(:n(40));
my @two   = pairs-of(@ints, @ints, :n(100));
my @lists = int-lists;

# What assigning to a parameter does, for each trait: to the parameter and to the caller.
my %subs = plain => sub ($x) { $x = 'new'; $x }, readonly => sub ($x is readonly) { $x = 'new'; $x }, copy => sub ($x is copy) { $x = 'new'; $x },
    rw => sub ($x is rw) { $x = 'new'; $x }, raw => sub ($x is raw) { $x = 'new'; $x }, sigilless => sub (\x) { x = 'new'; x };
law 'assigning to a parameter: refused, kept inside, or seen by the caller', pairs-of(%subs.keys.sort, @ints, :n(120)), -> $trait, $v {
    my $var = $v;
    my @array = $v, $v;
    my %hash = k => $v;
    my &f = %subs{$trait};
    my $refused = exception-of({ f($var) }).defined;
    try f(@array[1]);
    try f(%hash<k>);
    my $changes = $trait eq 'rw' | 'raw' | 'sigilless';
    ('refused' => $refused === ?($trait eq 'plain' | 'readonly'), 'variable' => same-str($var, $changes ?? 'new' !! ~$v), 'element' => same-str(@array.join(' '), $changes ?? "$v new" !! "$v $v"),
     'hash value' => same-str(%hash<k>, $changes ?? 'new' !! ~$v)) };
law 'given a value and not a variable, only is copy can assign; is rw does not even bind', @ints, -> $v {
    my $bound = 0;
    my sub rw($x is rw)   { $bound++; $x }
    my sub raw($x is raw) { $bound++; $x }
    ('copy' => same-str(%subs<copy>($v + 0), 'new'), 'rw' => throws-a({ rw($v + 0) }, X::Parameter::RW), 'raw binds' => equal(raw($v + 0), $v), 'raw does not assign' => throws-a({ %subs<raw>($v + 0) }), 'bound' => equal($bound, 1)) };
law 'is rw passed on from sub to sub reaches the first variable', pairs-of((0 .. 10).list, @ints, :n(60)), -> $k, $v {
    my sub down($x is rw, $n) { $n ?? down($x, $n - 1) !! ($x = $v) }
    my $var = 'old';
    down($var, $k);
    $var === $v };
law 'two is rw parameters given one variable are one variable', @ints, -> $v {
    my sub f($a is rw, $b is rw) { $a = $v; $b }
    my $x = 'old';
    f($x, $x) === $v && $x === $v };
law 'swap by is rw', @two, -> $a, $b {
    my sub swap($x is rw, $y is rw) { ($x, $y) = ($y, $x) }
    my ($p, $q) = $a, $b;
    swap($p, $q);
    $p === $b && $q === $a };

# Arrays and hashes.
law 'an array is passed itself, with is copy a copy of it', @lists, -> @l {
    my sub f(@a)         { @a.push(1); @a.elems }
    my sub g(@a is copy) { @a.push(1); @a[0] = 99; @a.elems }
    my @x = @l;
    my $g = g(@x);
    my $after-copy = [|@x];
    my $f = f(@x);
    ('copy' => equal($g, @l + 1) && alike($after-copy, [|@l]), 'itself' => equal($f, @l + 1) && alike(@x, [|@l, 1])) };
law 'is copy of an array makes a changeable array of any list', @lists, -> @l {
    my sub f(@a is copy) { @a.push(1); @a ||= 0; @a.List }
    my $want = (|@l, 1);
    alike(f(@l.List), $want) && alike(f(@l.map(*.self)), $want) && alike(f($[|@l]), $want) };
law 'is copy of a hash leaves the hash alone; without it the hash changes', @lists, -> @l {
    my %h = @l.kv.map(-> $i, $v { "k$i" => $v });
    my sub f(%p is copy) { %p<new> = 1; %p.elems }
    my sub g(%p)         { %p<new> = 1; %p.elems }
    equal(f(%h), @l + 1) && equal(+%h, +@l) && equal(g(%h), @l + 1) && equal(+%h, @l + 1) };
law 'is copy is as deep as assignment: an array inside is shared', @ints, -> $v {
    my sub f(@a is copy) { @a[0][0] = $v; @a[1] = 'mine' }
    my @x = [0, 1], 'theirs';
    f(@x);
    @x[0][0] === $v && same-str(@x[1], 'theirs') };
law 'a slurpy array that is raw holds the variables themselves', pairs-of(@lists, @ints, :n(80)), -> @l, $v {
    my sub f(*@a is raw) { $_ = 'new' for @a }
    my @x = @l;
    my $y = $v;
    f(@x, $y);
    alike(@x, ['new' xx @l]) && same-str($y, 'new') };
law 'a slurpy array without it holds copies', @lists, -> @l {
    my sub f(*@a) { @a[0] = 'new'; $_ = 'new' for @a }
    my @x = @l;
    f(@x);
    alike(@x, [|@l]) };

law 'a default that depends on an is copy parameter uses what was passed', @lists, -> @l {
    my sub f(@a is copy, $n = @a.elems) { @a.push(1); "{@a.elems} $n" }
    same-str(f(@l), "{@l + 1} {+@l}") };
law 'a constant passed to is copy stays the constant', [5], -> $ {
    my constant C = 5;
    my sub f($x is copy) { $x++; $x }
    my sub n(:$x is copy) { $x++; $x }
    my sub d($x is copy = C) { $x++; $x }
    equal(f(C), 6) && equal(n(x => C), 6) && equal(d(), 6) && equal(C, 5) };
law '<-> makes its parameters rw, except those with a trait of their own', @ints, -> $v {
    my $x = $v;
    my $y = $v;
    (<-> $a, $b is readonly { $a = $b + 1 })($x, $y);
    my $refused = exception-of({ (<-> $a, $b is readonly { $b = 0 })($x, $y) }).defined;
    equal($x, $v + 1) && $y === $v && $refused };
law 'an unknown trait is an error that names it', <nonesuch blue re-write>, -> $t {
    my $e = exception-of({ EVAL "sub (\$x is $t) \{ \}" });
    ('error' => $e.defined, 'names it' => $e.defined && $e.message.contains($t)) };
law 'by default dispatch between is rw and a plain parameter goes by the argument', @ints, -> $v {
    my multi f($x is rw) { 'rw' }
    my multi f($x)       { 'ro' }
    my $var = $v;
    my constant C = 1;
    same-str(f($var), 'rw') && same-str(f($v + 1), 'ro') && same-str(f(C), 'ro') };

done-laws;
