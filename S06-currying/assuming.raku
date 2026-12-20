# Laws behind roast/S06-currying/positional.t, named.t, slurpy.t, misc.t and assuming-and-mmd.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Each assuming may compile a sub, so the domains are small.
my @ints  = flat small-ints(:max(4)), ints(:n(40));
my @two   = pairs-of(@ints, @ints, :n(24));
my @three = triples-of(@ints, @ints, @ints, :n(24));

sub three($a, $b, $c) { "$a,$b,$c" }
law 'f.assuming(a) is the closure that puts a first', @three, -> $a, $b, $c {
    my $want = three($a, $b, $c);
    ('one' => same-str(&three.assuming($a)($b, $c), $want), 'two' => same-str(&three.assuming($a, $b)($c), $want),
     'all' => same-str(&three.assuming($a, $b, $c)(), $want), 'none' => same-str(&three.assuming()($a, $b, $c), $want)) };
law 'assuming twice is assuming once with both', @three, -> $a, $b, $c {
    same-str(&three.assuming($a).assuming($b)($c), &three.assuming($a, $b)($c)) };
law 'a Whatever keeps its place open', @three, -> $a, $b, $c {
    my $want = three($a, $b, $c);
    ('(*, b)' => same-str(&three.assuming(*, $b)($a, $c), $want), '(*, *, c)' => same-str(&three.assuming(*, *, $c)($a, $b), $want),
     '(a, *, c)' => same-str(&three.assuming($a, *, $c)($b), $want), '(*)' => same-str(&three.assuming(*)($a, $b, $c), $want)) };

# Any choice of places filled beforehand, for a sub of six parameters.
sub six($a, $b, $c, $d, $e, $f) { "$a $b $c $d $e $f" }
my @masks = (^64).map({ [(^6).map(-> $i { ?($_ +& 1 +< $i) })].item }).eager.List;
law 'whichever places are filled, the rest are filled in order', @masks, -> @filled {
    my @all  = <u v w x y z>;
    my &part = &six.assuming(|(^6).map({ @filled[$_] ?? @all[$_] !! * }));
    my @rest = (^6).grep({ !@filled[$_] }).map({ @all[$_] });
    ('call' => same-str(part(|@rest), @all.join(' ')), 'arity' => equal(&part.arity, +@rest), 'count' => equal(&part.count, +@rest)) };

law 'assuming leaves the sub itself as it was', @three, -> $a, $b, $c {
    my &part = &three.assuming($a);
    part($b, $c);
    ('call' => same-str(three($c, $b, $a), "$c,$b,$a"), 'arity' => equal(&three.arity, 3), 'again' => same-str(part($c, $b), "$a,$c,$b")) };

# Optional parameters and defaults.
sub opt($a, $b = 10, $c = $b + 1) { "$a $b $c" }
law 'defaults still hold after assuming', @two, -> $x, $y {
    ('none given' => same-str(&opt.assuming($x)(), opt($x)), 'one given' => same-str(&opt.assuming($x)($y), opt($x, $y)),
     'both filled' => same-str(&opt.assuming($x, $y)(), opt($x, $y))) };
law 'arity and count go down by what was filled', (0 .. 3).list, -> $k {
    my &part = &opt.assuming(|(1 .. $k));
    ('arity' => equal(&part.arity, max(0, 1 - $k)), 'count' => equal(&part.count, 3 - $k)) };

# Named arguments.
sub named(:$a = 'a0', :$b = 'b0', :$c = 'c0') { "$a $b $c" }
my @names = (^8).map(-> $m { <a b c>.kv.map(-> $i, $n { $m +& 1 +< $i ?? $n !! Empty }).List.item }).eager.List;
law 'a named argument filled beforehand is as if given, and a later one replaces it', pairs-of(@names, @names, :n(24)), -> @before, @after {
    my %before = @before.map({ $_ => $_.uc });
    my %after  = @after.map({ $_ => $_ ~ '2' });
    same-str(&named.assuming(|%before)(|%after), named(|%(|%before, |%after))) };
law 'positional and named may be filled together', @three, -> $x, $y, $z {
    my sub f($p, $q, :$n = 0) { "$p $q $n" }
    ('both' => same-str(&f.assuming($x, :n($z))($y), "$x $y $z"), 'named first' => same-str(&f.assuming(:n($z))($x, $y), "$x $y $z"),
     'in two steps' => same-str(&f.assuming(:n($z)).assuming($x)($y), "$x $y $z")) };

# Slurpy parameters.
my @splits = pairs-of(int-lists, int-lists, :n(24));
law 'what a slurpy gets: the filled ones, then the given ones', @splits, -> @p, @q {
    my sub flat-slurpy(*@x) { @x.raku }
    my sub lol(**@x)        { @x.raku }
    my sub rest($h, *@x)    { $h.raku ~ @x.raku }
    ('*@'  => same-str(&flat-slurpy.assuming(|@p)(|@q), flat-slurpy(|@p, |@q)),
     '**@' => same-str(&lol.assuming(|@p)(|@q), lol(|@p, |@q)),
     'after a positional' => same-str(&rest.assuming(0, |@p)(|@q), rest(0, |@p, |@q))) };
law 'a list given to a slurpy through assuming is treated as it would be without', @splits.head(60).list, -> @p, @q {
    my sub flat-slurpy(*@x) { @x.elems }
    my sub lol(**@x)        { @x.elems }
    ('*@' => equal(&flat-slurpy.assuming(0)((@p.List, @q.List)), 1 + @p + @q), '**@' => equal(&lol.assuming(0)((@p.List, @q.List)), 2)) };
law 'a slurpy hash gets the filled and the given names', pairs-of(@names, @names, :n(24)), -> @before, @after {
    my sub f(*%h) { %h.pairs.sort(*.key).map({ .key ~ .value }).join(' ') }
    my %before = @before.map({ $_ => 1 });
    my %after  = @after.map({ $_ => 2 });
    same-str(&f.assuming(|%before)(|%after), f(|%(|%before, |%after))) };
law 'a capture parameter gets everything', @splits.head(60).list, -> @p, @q {
    my sub f(|c) { c.list.join(',') ~ ' ' ~ c.hash.keys.sort.join(',') }
    same-str(&f.assuming(|@p, :x)(|@q, :y), (|@p, |@q).join(',') ~ ' x,y') };

# Multis, builtins, operators, blocks and methods.
my multi choose(Str $x, $y) { "Str $x $y" }
my multi choose(Int $x, $y) { "Int $x $y" }
my multi choose($x)         { "one $x" }
law 'assuming on a multi chooses the candidate when it is called', @two, -> $x, $y {
    ('Int' => same-str(&choose.assuming($x)($y), "Int $x $y"), 'Str' => same-str(&choose.assuming(~$x)($y), "Str $x $y"),
     'by count' => same-str(&choose.assuming($x)(), "one $x"),
     'no such' => throws-a({ &choose.assuming($x)($y, $y) }, X::Multi::NoMatch)) };
my proto chosen($, $) {*}
my multi chosen(Str $x, $y) { "Str $x $y" }
my multi chosen(Int $x, $y) { "Int $x $y" }
law 'a Whatever keeps its place open in a multi with a proto of its own', @two, -> $x, $y { same-str(&chosen.assuming(*, $y)(~$x), "Str $x $y") };
law 'and in a multi without one', @two, -> $x, $y { same-str(&choose.assuming(*, $y)(~$x), "Str $x $y") };
law 'assuming on an operator', @two, -> $x, $y {
    ('first' => equal(&infix:<->.assuming($x)($y), $x - $y), 'second' => equal(&infix:<->.assuming(*, $y)($x), $x - $y), 'all' => equal(&[+].assuming($x, $y)(), $x + $y)) };
law 'assuming on atan2, by either argument', (|@two, (1, 2)), -> $x, $y { near(&atan2.assuming($x)($y), atan2($x, $y)) && near(&atan2.assuming(*, $y)($x), atan2($x, $y)) };
law 'assuming on substr: the optional length stays optional', pairs-of(ascii-strings, (0 .. 5).list, :n(24)), -> $s, $n {
    my $from = $n min $s.chars;
    ('with a length' => same-str(&substr.assuming($s)($from, 2), $s.substr($from, 2)), 'without' => same-str(&substr.assuming($s)($from), $s.substr($from))) };
law 'assuming on a block and on a pointy block', @two, -> $x, $y {
    ('placeholders' => equal({ $^a - $^b }.assuming($x)($y), $x - $y), 'pointy' => equal((-> $a, $b { $a - $b }).assuming($x)($y), $x - $y)) };
law 'assuming on a method fills the invocant', @two, -> $x, $y {
    my class C { has $.v; method plus($w) { $!v + $w } }
    my &m = C.^find_method('plus');
    equal(&m.assuming(C.new(v => $x))($y), $x + $y) };

law 'too many arguments, a wrong name and a wrong type do not bind', @ints.head(20), -> $x {
    my sub one($a) { $a }
    my sub str(Str $a) { $a }
    ('too many' => throws-a({ my &f = &one.assuming($x, $x); f() }), 'too many later' => throws-a({ &one.assuming($x)($x) }),
     'name' => throws-a({ my &f = &one.assuming(:nosuch($x)); f() }), 'type' => throws-a({ my &f = &str.assuming($x); f() })) };
law 'the parameters left over keep their types', @two, -> $x, $y {
    my sub f(Int $a, Int $b) { $a + $b }
    my &part = &f.assuming($x);
    ('Int' => equal(part($y), $x + $y), 'Str' => throws-a({ part(~$y) }), 'type' => &part.signature.params[0].type === Int) };
law 'a type captured by a filled argument binds the rest', @two, -> $x, $y {
    my sub same-type(::T $a, T $b) { True }
    my &part = &same-type.assuming($x);
    ('same' => ?part($y), 'other' => throws-a({ part(~$y) })) };

done-laws;
