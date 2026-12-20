# Laws behind roast/S06-operator-overloading/infix.t, sub.t and methods.t: builtin operators with new candidates,
# and declarations that are refused
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# ---- builtin operators with new candidates, and replaced ----

my role Held { has $.v }
law 'a new == for a role, the old one for numbers', ((3, 3), (2, 3), (3, 4), (0, 0)), -> $x, $y {
    multi sub infix:<==>(Held $a, Held $b) { $a.v == $b.v }
    ('objects' => (Held.new(v => $x) == Held.new(v => $y)) === ($x eq $y), 'numbers' => ($x == $y) === ($x eq $y)) };
law 'a candidate of + without parameters leaves the sum of two', ((5, 5), (2, 2)), -> $x, $y {
    multi sub infix:<+>() { 42 }
    ('here' => equal($x + $y, 2 * $x), 'in EVAL' => equal(EVAL('multi sub infix:<+>() { 42 }; 5 + 5'), 10)) };
law 'the comma and + may be replaced', (('sub infix:<,>($a, $b) { 42 }; 5, 5', 42), ('sub infix:<+>($a, $b) { 42 }; 5 + 5', 42)), -> $program, $want { alike(EVAL($program), $want) };
law 'the longest operator is read: *+ and ~eq', (('a', 'A'), ('a', 'b'), ('straße', 'STRASSE')), -> $x, $y {
    my sub infix:<*+>($a, $b) { $a * $b + $b }
    my sub infix:<~eq>(Str $a, Str $b) { uc($a) eq uc($b) }
    ('*+' => equal(2 *+ 5, 15), '~eq' => ($x ~eq $y) === (uc($x) eq uc($y))) };

# ---- objects that bring their operators ----

my class Into { has $.x is rw }
my class Brings {
    method prefix:<~> is export { 'hi' }
    method prefix:<+> is export { 42 }
    method infix:<as>($self: Into $to) is export { my $o = $to.new; $o.x = 23; $o }
}
law 'methods exported as operators', [1], -> $ {
    import Brings;
    my $o = Brings.new;
    ('~' => same-str(~$o, 'hi'), '+' => equal(+$o, 42), 'as' => equal(($o as Into).x, 23), 'as, in EVAL' => equal(EVAL('($o as Into).x'), 23)) };
law 'a string of an object by its own ~, also in quotes and for a list of them', <software pugs x>, -> $w {
    my class Bar { has $.bar is rw; method Stringy() { ~self } }
    multi sub prefix:<~>(Bar $self) { $self.bar }
    multi sub infix:<+>(Bar $a, Bar $b) { "$a $b" }
    my $o = Bar.new; $o.bar = $w;
    my @three = $o, $o, $o;
    ('quotes' => same-str("$o", $w), '+' => same-str($o + $o, "$w $w"), 'hyper' => same-str((~<<@three).join(' '), "$w $w $w"), 'elements' => equal((~<<@three).elems, 3)) };
law 'a string in quotes is joined by the ~ that is in scope', [1], -> $ {
    my class A { method Str { self } }
    multi infix:<~>(Str() $a, A $b) { 'B' }
    my $a = A.new;
    same-str("A: $a", 'B') };

# ---- declarations that are refused or must compile ----

law 'the exception says what is wrong with the symbols', (
    ('multi sub circumfix:<⌊⌋>($a) { }', 'X::Syntax::AddCategorical::TooFewParts', 'Not enough symbols provided for categorical of type circumfix; needs 2'),
    ('multi sub circumfix:< ⌊ | ⌋ >($a) { }', 'X::Syntax::AddCategorical::TooManyParts', 'Too many symbols provided for categorical of type circumfix; needs only 2'),
    ('multi sub infix:< ⌊ ⌋ >($a) { }', 'X::Syntax::AddCategorical::TooManyParts', 'Too many symbols provided for categorical of type infix; needs only 1'),
    ('multi sub term:< foo bar >() { }', 'X::Syntax::AddCategorical::TooManyParts', 'Too many symbols provided for categorical of type term; needs only 1'),
    ('sub infix:[/./] { 42 }', 'X::Syntax::Extension::TooComplex', "Colon pair value '/./' too complex to use in name")), -> $program, $type, $says {
    my $e = exception-of({ EVAL $program });
    ('type' => same-str($e.^name, $type), 'message' => same-str($e.?message // '', $says)) };
law 'operators and subscripts whose declaration must compile', (
    ('sub prefix:<\o/>($) {}; 5', 5), ('sub postfix:<\\\\>($) {}; 5', 5), ('sub infix:["@"] ($a, $b) { 42 }; 5', 5), ('sub circumfix:["@", "@"] ($a) { $a }; 5', 5),
    ('sub meow:foo<bar> {42}; meow:foo<bar>()', 42), ("class B \{\nmethod postcircumfix:<\{ \}>(\$table) \{\n\}\n\}\n\n\{\n1;\n\}\n5", 5)), -> $program, $want { alike((try EVAL $program) // $!.^name, $want) };

done-laws;
