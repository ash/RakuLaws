# Laws behind roast/S06-multi/positional-vs-named.t, subsignature.t and syntax.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints  = flat small-ints(:max(9)), ints(:n(30));
my @lists = int-lists;

# Candidates told apart by how many positionals and which named arguments they need.
# With the candidate that needs the most names first, the model is: the same number of
# positionals, every needed name given, no name given that the candidate does not know.
my @earth = (0, <me him her>), (0, <me him>), (1, ('her',)), (1, ('you',)), (2, ('her',)), (0, ('me',)), (0, ('him',)), (1, ()), (2, ());
sub declare($open, $close) {
    EVAL 'my proto earth(|) {*}; ' ~ @earth.map(-> ($n, @names) {
        'my multi earth(' ~ $open ~ (|(1 .. $n).map({ "\$p$_" }), |@names.map({ ":\$$_!" })).join(', ') ~ $close ~ ') { "' ~ (|(1 .. $n).map({ "pos \$p$_" }), |@names.map({ "$_ \$$_" })).join(' ') ~ '" }; '
    }).join ~ '&earth'
}
my &plain    = declare('', '');
my &captured = declare('|c(', ')');
my @calls = (^120).map({ (rnd(3), <me him her you>.grep({ !rnd(3) }).eager.List) }).eager.List;
sub earth-model($n, @given) {
    my $c = @earth.first(-> ($k, @need) { $k == $n && @need.Set eqv @given.Set });
    $c.defined ?? (|(1 .. $n).map({ "pos $_" }), |$c[1].map({ "$_ v-$_" })).join(' ') !! 'X::Multi::NoMatch'
}
sub attempt(&f, $n, @given) {
    my %named = @given.map({ $_ => "v-$_" });
    my $r;
    my $e = exception-of({ $r = f(|(1 .. $n), |%named) });
    $e.defined ?? $e.^name !! $r
}
law 'candidates are told apart by positionals and required names', @calls, -> $n, @given {
    ('plain' => same-str(attempt(&plain, $n, @given), earth-model($n, @given)),
     'in a subsignature of a capture' => same-str(attempt(&captured, $n, @given), earth-model($n, @given))) };
law 'the order of named arguments does not matter', pairs-of(@ints, @ints, :n(60)), -> $a, $b {
    ('two' => same-str(plain(me => $a, him => $b), plain(him => $b, me => $a)), 'before a positional' => same-str(plain(:you($a), $b), plain($b, :you($a)))) };

law 'a required name makes a candidate narrower than a slurpy one', @lists, -> @l {
    my multi catch(*@all)           { 'all '  ~ @all.elems }
    my multi catch(*@all, :$named!) { "named " ~ @all.elems }
    ('without' => same-str(catch(|@l), "all {+@l}"), 'with' => same-str(catch(|@l, :named), "named {+@l}"), 'with a false value' => same-str(catch(|@l, :!named), "named {+@l}")) };
law 'a slurpy hash takes the names no candidate asks for', <key other b c unknown>, -> $name {
    my multi f(:$key!) { 'key' }
    my multi f(*%)     { 'unknown' }
    same-str(f(|($name => 1)), $name eq 'key' ?? 'key' !! 'unknown') && same-str(EVAL("f(:$name)"), $name eq 'key' ?? 'key' !! 'unknown') };
law 'of candidates that all take the names, the first declared', [1], -> $ {
    my multi f(:$a!, *%) { 'first' }
    my multi f(:$b!, *%) { 'second' }
    ('both' => same-str(f(:a, :b), 'first') && same-str(f(:b, :a), 'first'), 'one' => same-str(f(:b), 'second')) };

# By number.
law 'the candidate with as many parameters as there are arguments', @lists.grep(*.elems <= 4).list, -> @l {
    my multi f()               { 0 }
    my multi f($)              { 1 }
    my multi f($, $)           { 2 }
    my multi f($, $, $)        { 3 }
    my multi f($, $, $, $)     { 4 }
    equal(f(|@l), +@l) };
law 'an exact number wins over a slurpy, a slurpy takes the rest', @lists, -> @l {
    my multi f()          { 'none' }
    my multi f($)         { 'one' }
    my multi f(*@x)       { "many {+@x}" }
    my multi g()          { 'none' }
    my multi g(*@x)       { "many {+@x}" }
    same-str(f(|@l), @l.elems == 0 ?? 'none' !! @l.elems == 1 ?? 'one' !! "many {+@l}") && same-str(g(|@l), @l.elems == 0 ?? 'none' !! "many {+@l}") };
law 'an exact number wins over optional parameters', @ints, -> $x {
    my multi f()          { 'none' }
    my multi f(Int $v?)   { 'Int' }
    my multi f(Str $v?)   { 'Str' }
    ('none' => same-str(f(), 'none'), 'Int' => same-str(f($x), 'Int'), 'Str' => same-str(f(~$x), 'Str')) };
law 'a capture parameter hands the rest on: sum by recursion', @lists.grep(*.elems).list, -> @l {
    my multi add-up($a)              { $a }
    my multi add-up($a, $b, |rest)   { add-up($a + $b, |rest) }
    equal(add-up(|@l), @l.sum) };
law 'the same candidates with every signature inside a capture', @lists, -> @l {
    my multi f(|c())           { 'none' }
    my multi f(|c(Int $x))     { "Int $x" }
    my multi f(|c(*@x))        { "many {+@x}" }
    same-str(f(|@l), @l.elems == 0 ?? 'none' !! @l.elems == 1 ?? "Int @l[0]" !! "many {+@l}") };

law 'multi, multi sub and an earlier proto declare the same thing', @ints, -> $x {
    my multi a(Int $v) { "i$v" }
    my multi a(Str $v) { "s$v" }
    my multi sub b(Int $v) { "i$v" }
    my multi sub b(Str $v) { "s$v" }
    my proto c($) {*}
    my multi c(Int $v) { "i$v" }
    my multi c(Str $v) { "s$v" }
    ('Int' => [eq] (a($x), b($x), c($x), "i$x")) && ([eq] (a(~$x), b(~$x), c(~$x), "s$x")) };
law 'the value of a multi declaration is that candidate alone', @ints, -> $x {
    my multi k(Int $v) { $v * 2 }
    my $only = my multi sub k(Str $v) { "42$v" };
    ('one candidate' => equal($only.candidates.elems, 1), 'called' => same-str($only(~$x), "42$x"), 'not the others' => throws-a({ $only($x) })) };
law 'multi, proto and only need a name', (<multi proto only> X (' sub', '')).map(*.List).eager.List, -> $how, $sub {
    throws-a({ EVAL "$how$sub \{\}" }, X::Anon::Multi) };
law 'a multi is Callable and is called through a variable or a &parameter like any sub', @ints, -> $x {
    my multi f()  { 'none' }
    my multi f($v) { "one $v" }
    my sub call(&g, |c) { g(|c) }
    my &alias = &f;
    ('Callable' => &f ~~ Callable, 'parameter' => same-str(call(&f), 'none') && same-str(call(&f, $x), "one $x"), 'variable' => same-str(alias($x), "one $x"),
     'map' => same-str(($x, $x).map(&f).join(','), "one $x,one $x")) };

law 'the type of the first of two arguments chooses, the second may be anything', (('a_str', 42), (23, 42), ('', 'x'), (0, 'x'), ('7', Any), (-1, Any)), -> $x, $y {
    my multi f(Str $v, $w) { 'Str' }
    my multi f(Int $v, $w) { 'Int' }
    same-str(f($x, $y), $x.^name) };

done-laws;
