# Laws behind roast/S06-signature/positional-placeholders.t, named-placeholders.t, mixed-placeholders.t, slurpy-placeholders.t and unspecified.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints  = flat small-ints(:max(9)), ints(:n(30));
my @lists = int-lists;

law 'placeholders take the arguments in the order of their names, not of their use', <a b c d>.permutations.map(*.List.item).eager.List, -> @p {
    my &f = EVAL 'my $b = { (' ~ @p.map({ "\$^$_" }).join(', ') ~ ') }; $b';
    my %value = <a b c d> Z=> 1 .. 4;
    ('values' => alike(f(1, 2, 3, 4).List, @p.map({ %value{$_} }).List), 'arity' => equal(&f.arity, 4), 'count' => equal(&f.count, 4)) };
law 'a placeholder used k times is one parameter', (1 .. 8).list, -> $k {
    my &f = EVAL 'my $b = { ' ~ ('$^x' xx $k).join(' + ') ~ ' }; $b';
    ('sum' => equal(f(5), 5 * $k), 'arity' => equal(&f.arity, 1)) };
law 'after its first use a placeholder is a variable without the ^', @ints, -> $x {
    my &f = { $^v * 2 + $v };
    equal(f($x), $x * 3) };
law 'a block with placeholders is the pointy block with those parameters', pairs-of(@ints, @ints, :n(80)), -> $x, $y {
    my sub f { "$^b $^a" }
    ('block' => equal({ $^a - $^b }($x, $y), (-> $a, $b { $a - $b })($x, $y)), 'sub' => same-str(f($x, $y), "$y $x"), 'too few' => throws-a({ { $^a - $^b }($x) })) };
law 'named placeholders are required named parameters', pairs-of(@ints, @ints, :n(80)), -> $x, $y {
    my sub f { "$:b $:a" }
    ('order' => same-str(f(:a($x), :b($y)), "$y $x") && same-str(f(:b($y), :a($x)), "$y $x"), 'missing' => throws-a({ f(:a($x)) }), 'arity' => equal(&f.arity, 0)) };
law 'all kinds of placeholders together', @lists, -> @l {
    my sub f { ($^b, $^a, $:n, @_.List, %_.keys.sort.List) }
    alike(f(1, 2, :n(3), |@l, :y, :x), (2, 1, 3, @l.List, <x y>)) };
law 'a placeholder in an inner block belongs to the inner block', @ints, -> $x {
    my sub f { { $^v + 1 }($x) }
    my sub g { my @r = (1, 2).map({ $^v * $x }); @r.sum }
    equal(&f.arity, 0) && equal(f(), $x + 1) && equal(g(), 3 * $x) };
law 'sigils of placeholders are types', @ints.head(20), -> $x {
    my &a = { @^v.elems };
    my &h = { %^v.elems };
    my &c = { &^v($x) };
    ('@' => equal(a([$x, $x]), 2) && throws-a({ a($x) }), '%' => equal(h({ k => $x }), 1) && throws-a({ h($x) }), '&' => equal(c(* + 1), $x + 1) && throws-a({ c($x) })) };

# No signature: what the body uses says what may be passed.
law 'a sub without a signature takes exactly what its body mentions', (('', 0, 0), ('@_', 1, 0), ('%_', 0, 1), ('@_, %_', 1, 1), ('"simple"', 0, 0), ('@_[0]', 1, 0), ('%_<bravo>', 0, 1), ('@_[1], %_<delta>', 1, 1)), -> $body, $pos, $named {
    my &f = EVAL 'sub { (' ~ $body ~ ') }';
    ('no arguments' => !exception-of({ f() }).defined, 'a positional' => !exception-of({ f(1) }).defined === ?$pos, 'a name' => !exception-of({ f(:a) }).defined === ?$named,
     'signature' => same-str(&f.signature.raku, ':(' ~ (('*@_' if $pos), ('*%_' if $named)).join(', ') ~ ')'), 'count' => &f.count == ($pos ?? Inf !! 0)) };
law '@_ holds the arguments, as *@_ in a signature would', @lists, -> @l {
    my sub f { @_.List }
    my sub g(*@_) { @_.List }
    alike(f(|@l), @l.List) && alike(g(|@l), @l.List) && alike(f(@l), g(@l)) };
law 'a change to @_ stays in the sub', @ints, -> $x {
    my sub f { @_[0] = 'changed'; @_[0] }
    my $mine = $x;
    same-str(f($mine), 'changed') && $mine === $x };
law '%_ holds the names', (^32).list, -> $mask {
    my sub f { %_.keys.sort.join(',') }
    my @names = <a b c d e>.kv.map(-> $i, $k { $mask +& 1 +< $i ?? $k !! Empty });
    same-str(f(|%( @names.map({ $_ => 1 }) )), @names.join(',')) };
law '@_ belongs to the innermost block', @lists, -> @l {
    my sub f { return { @_.elems } }
    my sub joined { return { @_.join } }
    equal(f().(|@l), +@l) && same-str(joined().(|@l), @l.join) };
law 'a variable used before the placeholder of its name is an error', ('$a; $^a', 'my $a; $^a', 'my $a = 1; $^a + 1'), -> $body {
    throws-a({ EVAL '{ ' ~ $body ~ ' }(1)' }) };

law 'placeholders of a sub: each has its place by name, in a string and without the ^ afterwards', (('bla',), ('foo',), |<a b>.permutations, |<a b c>.permutations).map(*.List.item).List, -> @p {
    my @place = @p.map(-> $n { 1 + @p.grep(* lt $n) });
    my @args = 1 .. @p;
    my &in-a-string = EVAL 'sub { "' ~ @p.map({ "\$^$_" }).join(' and ') ~ '" }';
    my &twice = EVAL 'sub { my @seen = ' ~ @p.map({ "\$^$_" }).join(', ') ~ '; @seen.push: ' ~ @p.map({ "\$$_" }).join(', ') ~ '; @seen }';
    same-str(in-a-string(|@args), @place.join(' and ')) && alike(twice(|@args), [|@place, |@place]) };

law 'a sub with a name and without a signature takes exactly what its body mentions', (('', 0, 0), ('@_', 1, 0), ('%_', 0, 1), ('@_, %_', 1, 1), ('"simple"', 0, 0), ('@_[0]', 1, 0), ('%_<bravo>', 0, 1), ('@_[1], %_<delta>', 1, 1)), -> $body, $pos, $named {
    my &f = EVAL 'my sub with-name { (' ~ $body ~ ') }; &with-name';
    ('no arguments' => !exception-of({ f() }).defined, 'a positional' => !exception-of({ f(1) }).defined === ?$pos, 'a name' => !exception-of({ f(:a) }).defined === ?$named,
     'signature' => same-str(&f.signature.raku, ':(' ~ (('*@_' if $pos), ('*%_' if $named)).join(', ') ~ ')'), 'count' => ?$pos || &f.count == 0) };
law 'a sub with neither name nor signature takes the positionals its body mentions', (('', 0, 0), ('@_', 1, 0), ('%_', 0, 1), ('@_, %_', 1, 1), ('"simple"', 0, 0), ('@_[0]', 1, 0), ('%_<bravo>', 0, 1), ('@_[1], %_<delta>', 1, 1)), -> $body, $pos, $named {
    my &f = EVAL 'sub { (' ~ $body ~ ') }';
    ('no arguments' => !exception-of({ f() }).defined, 'a positional' => ?(!$pos && $named) || !exception-of({ f(1) }).defined === ?$pos, 'signature' => same-str(&f.signature.raku, ':(' ~ (('*@_' if $pos), ('*%_' if $named)).join(', ') ~ ')'), 'count' => ?$pos || &f.count == 0) };

law 'the count of a sub that mentions @_ has no end', ('@_', '@_, %_', '@_[0]', '@_[1], %_<delta>'), -> $body { my &f = EVAL 'my sub with-name { (' ~ $body ~ ') }; &with-name'; my &g = EVAL 'sub { (' ~ $body ~ ') }'; ('with a name' => &f.count == Inf, 'without' => &g.count == Inf, 'arity' => &f.arity == 0 && &g.arity == 0) };

done-laws;
