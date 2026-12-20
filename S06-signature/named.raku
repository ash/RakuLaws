# Laws behind roast/S06-signature/named-parameters.t and named-renaming.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints  = flat small-ints(:max(9)), ints(:n(40));
my @two   = pairs-of(@ints, @ints, :n(120));
my @lists = int-lists;

law 'every way to write a named argument is the same', @ints, -> $v {
    my sub f(:$v) { $v }
    my %h = v => $v;
    my $pair = v => $v;
    ('=>' => same(f(v => $v), $v), ':v()' => same(f(:v($v)), $v), ':$v' => same(f(:$v), $v), '|%h' => same(f(|%h), $v), '|$pair' => same(f(|$pair), $v),
     '|\()' => same(f(|\(:$v)), $v)) };
law 'a pair in parentheses, in a variable or with a quoted key is a positional', @ints, -> $v {
    my sub f($p = 'none', :$v = 'none') { "{$p.raku} {$v.raku}" }
    my $pair = v => $v;
    my $want = "$pair.raku() \"none\"";
    ('()' => same-str(f((v => $v)), $want), 'variable' => same-str(f($pair), $want), 'quoted' => same-str(f('v' => $v), $want), '(:v)' => same-str(f((:$v)), $want)) };
law 'the order of named arguments, and their place among the positionals, do not matter', @two, -> $a, $b {
    my sub f($p, $q, :$x, :$y) { "$p $q $x $y" }
    [eq] f(1, 2, :x($a), :y($b)), f(1, 2, :y($b), :x($a)), f(:x($a), 1, :y($b), 2), f(:y($b), :x($a), 1, 2), "1 2 $a $b" };
law 'of one name given twice the last counts', @two, -> $a, $b {
    my sub f(:$x) { $x }
    my sub g(*%h) { %h<x> }
    my %a = x => $a; my %b = x => $b;
    ('named' => f(:x($a), :x($b)) === $b, 'slurpy' => g(:x($a), :x($b)) === $b, 'hash first' => f(|%a, :x($b)) === $b && g(|%a, :x($b)) === $b,
     'hash last' => f(:x($a), |%b) === $b && g(:x($a), |%b) === $b) };
law 'a flag is True, with ! False', [1], -> $ {
    my sub f(:$x) { $x }
    f(:x) === True && f(:!x) === False };
law 'a number before the name is the value', (^500).head(60).list, -> $n {
    my &f = -> :$x { $x };
    my sub g(:$x) { $x }
    same(EVAL(":{$n}x").value, $n) && same(g(|EVAL(":{$n}x")), $n) };

# What is not given.
law 'a default counts only when the argument is missing, and may use earlier parameters', @two, -> $a, $b {
    my sub f($p, :$x = $p, :$y = $x) { "$p $x $y" }
    ('none' => same-str(f($a), "$a $a $a"), 'x' => same-str(f($a, x => $b), "$a $b $b"), 'y' => same-str(f($a, y => $b), "$a $a $b")) };
law 'an undefined argument is an argument: the default does not replace it', [Int, Any, Str], -> $t {
    my sub f(:$x = 5) { $x }
    my sub g($x = 5)  { $x }
    f(x => $t) === $t && g($t) === $t };
law 'a missing named parameter is the type object of its type', [1], -> $ {
    my sub f(:$a, Int :$b, Str :$c, :@d, :%e) { ($a, $b, $c, @d, %e) }
    my @r = f();
    ('Any' => @r[0] === Any, 'Int' => @r[1] === Int, 'Str' => @r[2] === Str, 'array' => @r[3] ~~ Array && !@r[3], 'hash' => @r[4] ~~ Hash && !@r[4]) };
law 'a required named argument must be given; is required is the same as !', @ints.head(20), -> $v {
    my sub f(:$x!) { $x }
    my sub g(:$x is required) { $x }
    ('given' => f(x => $v) === $v && g(x => $v) === $v, '!' => throws-a({ f(|()) }) && throws-a({ EVAL 'f()' }), 'is required' => throws-a({ g(|()) }) && throws-a({ EVAL 'g()' }), 'message' => exception-of({ f(|()) }).message.contains("'x'")) };
law 'a name nobody asked for is an error, unless a slurpy hash is there', <y xx X>, -> $name {
    my sub f(:$x) { 'called' }
    my sub g(:$x, *%h) { %h.keys.sort.join(',') }
    ('error' => throws-a({ f(|($name => 1)) }), 'message' => exception-of({ f(|($name => 1)) }).message.contains("'$name'"), 'slurpy' => same-str(g(|($name => 1)), $name)) };
law 'a typed named parameter checks its argument', @ints, -> $v {
    my sub f(Int :$x) { $x }
    ('Int' => f(x => $v) === $v, 'Str' => throws-a({ f(x => ~$v) }), 'Rat' => throws-a({ f(x => $v + 0.5) })) };

# Other names.
law 'a renamed parameter is called by the outer name; one with two colons by both', @ints, -> $v {
    my sub f(:a(:$b)) { $b }
    my sub g(:a($b))  { $b }
    my sub h(:a(:b(:c($d)))) { $d }
    ('f' => f(a => $v) === $v && f(b => $v) === $v, 'g' => g(a => $v) === $v, 'g by the inner name' => throws-a({ g(b => $v) }) && throws-a({ EVAL 'g(b => $v)' }),
     'h' => h(a => $v) === $v && h(b => $v) === $v && h(c => $v) === $v, 'h by the variable' => throws-a({ h(d => $v) })) };
law 'a required renamed parameter takes either name', @ints, -> $v {
    my sub f(:x(:$y)!) { $y }
    f(x => $v) === $v && f(y => $v) === $v && throws-a({ f(|()) }) && throws-a({ EVAL 'f()' }) };

# Arrays, hashes and slurpy hashes.
law 'an array given by name: as a list, in brackets or as a variable', @lists.grep(*.elems > 1).list, -> @l {
    my sub f(:@a) { @a.List }
    ('a => @l' => alike(f(a => @l), @l.List), ':a[...]' => alike(f(a => [|@l]), @l.List), ':@a' => alike(do { my @a = @l; f(:@a) }, @l.List),
     ':a(1, 2)' => alike(f(:a(@l[0], @l[1])), (@l[0], @l[1]))) };
law 'a slurpy hash gets every name no other parameter took', pairs-of((^32).list, (^4).list, :n(80)), -> $mask, $n {
    my sub f(:$a, :$b, *%rest) { ($a, $b, %rest.keys.sort.join(',')) }
    my @names = <a b c d e>.kv.map(-> $i, $k { $mask +& 1 +< $i ?? $k !! Empty });
    my ($a, $b, $rest) = f(|%( @names.map({ $_ => $n }) ));
    ('a' => $a.defined === ?('a' (elem) @names), 'b' => $b.defined === ?('b' (elem) @names), 'rest' => same-str($rest, @names.grep(* ge 'c').join(','))) };
law 'a slurpy hash passes through any number of subs with |', (0 .. 6).list, -> $k {
    my sub last(*%h) { %h }
    my sub through($n, *%h) { $n ?? through($n - 1, |%h) !! last(|%h) }
    my %h = (^5).map({ "k$_" => $_ });
    alike(through($k, |%h), %h) };
law 'where clauses of named parameters run in the order of the signature', (<a b c>.permutations).map(*.List).eager.List, -> $p, $q, $r {
    my $t = '';
    my sub f(:$a where { $t ~= 'a' }, :$b where { $t ~= 'b' }, :$c where { $t ~= 'c' }) { 8 }
    equal(f(|($p => 1), |($q => 1), |($r => 1)), 8) && so $t ~~ /a .* b/ && $t ~~ /a .* c/ && $t ~~ /b .* c/ };
law ':$!attribute and :$.attribute pass an attribute under its name', @ints, -> $v {
    my sub f(:$g) { $g }
    my class C { has $.g; method private { f(:$!g) }; method public { f(:$.g) } }
    my $c = C.new(g => $v);
    $c.private === $v && $c.public === $v };

done-laws;
