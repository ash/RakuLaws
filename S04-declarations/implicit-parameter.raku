# Laws behind roast/S04-declarations/implicit-parameter.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints = flat small-ints(:max(9)), ints(:n(30));
my @two  = pairs-of(@ints, @ints, :n(150));
my @three = triples-of(@ints, @ints, @ints, :n(150));

# A compile-time error of a class, alone or among those reported together.
sub is-error($e, $type) {
    $e ~~ $type || ($e.^name eq 'X::Comp::Group' && ?($e.panic ~~ $type || $e.sorrows.first($type).defined))
}

law 'a block that uses $_ takes one argument as its topic', @ints, -> $x {
    ('explicit' => equal({ 2 * $_ }($x), 2 * $x), 'method' => equal({ .abs }($x), $x.abs),
     '.()' => equal({ $_ + 1 }.($x), $x + 1)) };
law 'without an argument, the topic of a block is the topic around it', @ints, -> $x {
    my $got;
    given $x { $got = { $_ }() }
    $got === $x };
law 'the argument wins over the topic around the block', @two, -> $a, $b {
    my $got;
    given $a { $got = { $_ }($b) }
    $got === $b };
law 'a block that does not use $_ still takes one argument, and ignores it', @ints, -> $x {
    equal({ 42 }($x), 42) && equal({ 42 }(), 42) };
law 'a bare block has arity 0 and count 1', [1], -> $x {
    ('arity $_' => equal({ $_ }.arity, 0), 'count $_' => equal({ $_ }.count, 1),
     'arity .abs' => equal({ .abs }.arity, 0), 'count .abs' => equal({ .abs }.count, 1),
     'arity none' => equal({ 42 }.arity, 0), 'count none' => equal({ 42 }.count, 1)) };
law 'a pointy block without parameters takes none', @ints, -> $x {
    my $r = try { (-> { 'called' })($x) };
    my $s = try { (-> { $_ })($x) };
    ('dies' => !$r.defined && !$s.defined, 'arity' => equal((-> { }).arity, 0), 'count' => equal((-> { }).count, 0)) };
law 'in a pointy block $_ is the topic around it, unless it is the parameter', @two, -> $a, $b {
    my ($none, $other, $own);
    given $a {
        $none  = (-> { $_ })();
        $other = (-> $p { $_ })($b);
        $own   = (-> $_ { $_ })($b);
    }
    ('no parameter' => $none === $a, 'other parameter' => $other === $a, '$_ parameter' => $own === $b) };
law 'placeholders take the arguments in the alphabetical order of their names', @three, -> $a, $b, $c {
    ('two' => equal({ $^y - $^x }($a, $b), $b - $a), 'three' => same-str({ "$^c $^a $^b" }($a, $b, $c), "$c $a $b"),
     'used twice' => equal({ $^p * $^p + $^q }($a, $b), $a * $a + $b)) };
law 'a block has as many parameters as it has different placeholders', (1 .. 6).list, -> $k {
    my $block = EVAL 'my $b = { ' ~ (1 .. $k).map({ "\$^p$_" }).join(' + ') ~ ' + $^p1 }; $b';
    ('arity' => equal($block.arity, $k), 'count' => equal($block.count, $k), 'sum' => equal($block(|(1 .. $k)), (1 .. $k).sum + 1)) };
law '@_ takes every argument', int-lists, -> @l {
    equal({ @_.elems }(|@l), @l.elems) && equal({ @_.sum }(|@l), @l.sum) };
law 'a named placeholder takes the named argument', @two, -> $a, $b {
    equal({ $:scale * $^v }($a, scale => $b), $a * $b) };
law 'placeholders are not allowed where a signature is given', <pointy sub>, -> $kind {
    my $r = try EVAL ($kind eq 'pointy' ?? 'sub () { -> { $^a }.() }' !! 'sub () { $^foo }.(42)');
    !$r.defined && is-error($!, X::Signature::Placeholder) };
law 'nested blocks without parameters see the topic of the block around them', (1 .. 8).list, -> $n {
    my $s = '';
    given 'Moo' { for 1 .. $n -> $i { $s ~= $_; { $s ~= $_ } } }
    same-str($s, 'Moo' x 2 * $n) };
law 'map with a bare block gives each item as the topic', int-lists, -> @l {
    alike([@l.map({ $_ * 2 })], [@l.map(-> $v { $v * 2 })]) && alike([@l.map({ .abs => .abs })], [@l.map(-> $v { $v.abs => $v.abs })]) };

law 'a block called at once sees the topic assigned to $_ around it, in try, do and other blocks too; an argument wins', pairs-of((flat 'Hello', 'Goodbye', @ints).List, (flat 'Goodbye', 42, @ints).List), -> $a, $b { my (@none, @given, @plain); { $_ = $a; @none = { $_ }.(), { $_ }(), (try { { $_ }.() }), (do { { $_ }() }), { { $_ }.() }.(); @given = { $_ }.($b), { $_ }($b), (try { { $_ }.($b) }), (do { { $_ }($b) }); @plain = { 42 }.(), { 42 }.($b), $_ };
    ('without' => so(@none.map(* === $a).all) && @none == 5, 'with' => so(@given.map(* === $b).all) && @given == 4, 'not used' => @plain[0] === 42 && @plain[1] === 42, 'afterwards' => @plain[2] === $a) };

done-laws;
