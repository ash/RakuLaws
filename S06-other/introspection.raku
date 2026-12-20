# Laws behind roast/S06-other/introspection.t and misc.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints  = flat small-ints(:max(9)), ints(:n(30));
my @lists = int-lists;

my multi m()               { 'none' }
my multi m(Int $)          { 'Int' }
my multi m(Str $)          { 'Str' }
my multi m(Int $, Int $)   { 'Int Int' }
my multi m(Any $, Any $)   { 'Any Any' }
my @captures = (\(), \(1), \('a'), \(1, 2), \(1, 'a'), \('a', 'b'), \(1.5), \(1, 2, 3)).eager.List;

law 'the first candidate that cando gives is the one that is called', @captures, -> $c {
    my @can = &m.cando($c);
    my $e = exception-of({ m(|$c) });
    @can ?? same-str(@can[0](|$c), m(|$c)) !! $e.defined && $e ~~ X::Multi::NoMatch };
law 'cando gives no candidate when there is a named argument too many', (@captures.map({ Capture.new(list => .list, hash => %(:x)) })).eager.List, -> $c { throws-a({ m(|$c) }) && equal(+&m.cando($c), 0) };
law 'cando finds a candidate exactly when the capture matches the signature of one', @captures, -> $c {
    ?&m.cando($c) === ?&m.candidates.first(-> $m { ?($c ~~ $m.signature) }) };
law 'candidates are as many as were declared', (1 .. 8).list, -> $n {
    my &f = EVAL 'my proto f(|) {*}; ' ~ (1 .. $n).map({ 'my multi f(' ~ ('$' xx $_).join(', ') ~ ") \{ $_ \}; " }).join ~ '&f';
    equal(+&f.candidates, $n) && alike(&f.candidates.map(*.arity).sort.List, (1 .. $n).List) && alike(&f.candidates.map({ $_(|(1 .. .arity)) }).sort.List, (1 .. $n).List) };
law 'an only sub is its own only candidate', @ints, -> $x {
    my sub f($v) { $v + 1 }
    ('candidates' => equal(+&f.candidates, 1) && equal(&f.candidates[0]($x), $x + 1), 'cando' => equal(+&f.cando(\($x)), 1) && equal(+&f.cando(\($x, $x)), 0)) };
law 'cando for every kind of code', (0 .. 3).list, -> $n {
    my $c = Capture.new(list => (1 xx $n).List);
    my &star = * + 1;
    ('WhateverCode' => equal(+&star.cando($c), +($n == 1)), 'pointy' => equal(+(-> $ { }).cando($c), +($n == 1)), 'two' => equal(+(-> $, $ { }).cando($c), +($n == 2))) };
law 'the name of a sub is what it was called', <a foo-bar it's x1 Ж>, -> $name {
    my &f = EVAL "my sub $name \{ \&?ROUTINE.name \}; &$name";
    same-str(&f.name, $name) && same-str(f(), $name) };
law 'names may have hyphens and begin as an operator does', <not-foo so-what m-bar not-a so-b m-c s-d y-e x-f q-g if-h my-i or-j>, -> $name { equal(EVAL("my sub $name\(\$v) \{ \$v + 1 \}; $name\(41)"), 42) };
law 'a sub without parameters takes no argument; constants are no subs', <e pi tau i>, -> $c {
    throws-a({ EVAL "$c\('wtz')" }) && throws-a({ EVAL 'sub f() { }; f(3)' }) };
law 'a where clause may be followed by the arrow, by more parameters, and hold && and ||', @ints, -> $x {
    my sub f($v where * > 0 --> Int)         { 1 }
    my sub g($v where 1 | 2, $w --> Int)     { 1 }
    my sub h($v where ($v > 0) && ($v < 5 || $v > 100)) { 1 }
    ('arrow' => !exception-of({ f($x) }).defined === ($x > 0), 'more' => !exception-of({ g($x, 0) }).defined === ?($x == 1 | 2), '&& ||' => !exception-of({ h($x) }).defined === ($x > 0 && ($x < 5 || $x > 100))) };

done-laws;
