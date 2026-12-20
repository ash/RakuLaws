# Laws behind roast/S06-currying/positional.t, named.t, slurpy.t, misc.t and assuming-and-mmd.t:
# the calls those files make, each with the value or the exception it must give
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# What a primed call gives is put into an Array, as Roast does, so that one value and a list compare alike.
sub gives(&got, @want) { my @got = got(); alike(@got, [@want.List]) }

my multi counted($x)         { $x ~ 'a' }
my multi counted($x, $y)     { $x ~ $y ~ 'b' }
my multi counted($x, $y, $z) { $x ~ $y ~ $z ~ 'c' }
my proto by-type($x, $y) {*}
my multi by-type(Str $x, $y) { "Str + $y" }
my multi by-type(Int $x, $y) { "Int + $y" }
sub six($a, $b, $c, $o, $t, $th)            { $a, $b, $c, $o, $t, $th }
sub six-in(| ($a, $b, $c, $o, $t, $th))     { $a, $b, $c, $o, $t, $th }
sub anonymous-slurpies($a, $b, *@, *%)      { "a$a b$b" }
sub tester(:$a, :$b, :$c)                   { "a$a b$b c$c" }
sub flat-one(*@x) { @x.raku }
sub lol-one(**@x) { @x.raku }
sub arg-one(+@x)  { @x.raku }

my @calls =
    ('a block of one placeholder, filled' , { { $^a }.assuming(123)() }, (123,)),
    ('a multi with nothing filled, one'   , { &counted.assuming()(1) }, ('1a',)),
    ('a multi with one filled, two'       , { &counted.assuming(1)(2) }, ('12b',)),
    ('a multi with one filled, three'     , { &counted.assuming(1)(2, 3) }, ('123c',)),
    ('a proto, Int'                       , { &by-type.assuming(42)(43) }, ('Int + 43',)),
    ('a proto, Str'                       , { &by-type.assuming('a Str')(44) }, ('Str + 44',)),
    ('three of six'                       , { &six.assuming('a', 'b', 'c')(1, 2, 3) }, ('a', 'b', 'c', 1, 2, 3)),
    ('three of six in an anonymous capture', { &six-in.assuming('a', 'b', 'c')(1, 2, 3) }, ('a', 'b', 'c', 1, 2, 3)),
    ('substr of a string'                 , { &substr.assuming('hello world')(0, 2) }, ('he',)),
    ('*@'                                 , { &flat-one.assuming('a', 'b')('c', 'd', 'e') }, ('["a", "b", "c", "d", "e"]',)),
    ('**@'                                , { &lol-one.assuming('a', 'b')('c', 'd', 'e') }, ('["a", "b", "c", "d", "e"]',)),
    ('+@'                                 , { &arg-one.assuming('a', 'b')('c', 'd', 'e') }, ('["a", "b", "c", "d", "e"]',)),
    ('anonymous slurpies, nothing filled' , { &anonymous-slurpies.assuming()(1, 2, :a, 'c', :d) }, ('a1 b2',)),
    ('one filled'                         , { &anonymous-slurpies.assuming(1)(2, :a, 'c', :d) }, ('a1 b2',)),
    ('two filled'                         , { &anonymous-slurpies.assuming(1, 2)(:a, 'c', :d) }, ('a1 b2',)),
    ('and a name'                         , { &anonymous-slurpies.assuming(1, 2, :a)('c', :d) }, ('a1 b2',)),
    ('and a third'                        , { &anonymous-slurpies.assuming(1, 2, :a, 'c')(:d) }, ('a1 b2',)),
    ('and everything'                     , { &anonymous-slurpies.assuming(1, 2, :a, 'c', :d)() }, ('a1 b2',)),
    ('a name in the middle'               , { &tester.assuming(b => 'x')(a => 'w', c => 'y') }, ('aw bx cy',)),
    ('names in two steps, the old one too', { my $w = &tester.assuming(b => 'b'); my $v = $w.assuming(c => 'c');
                                              $v(a => 'x'), $w(a => 'x', c => 'd') }, ('ax bb cc', 'ax bb cd')),
;
law 'a primed call gives what the whole call would', @calls, -> $name, &got, @want { gives(&got, @want) };

# A list of one item, (1, 2, (3, 4)), given to a sub with a name filled from a capture.
law 'the kind of the slurpy decides what a nested list becomes after assuming', (('*@', [1, 2, 3, 4]), ('**@', [(1, 2, (3, 4)),]), ('+@', [1, 2, (3, 4)])), -> $kind, @want {
    my $c := \(:!b);
    my %subs = '*@' => sub (*@a, :$b) { @a, $b }, '**@' => sub (**@a, :$b) { @a, $b }, '+@' => sub (+@a, :$b) { @a, $b };
    my &primed = %subs{$kind}.assuming(|$c);
    my $a := (1, 2, (3, 4));
    alike(primed($a), (@want, False)) };

# What cannot be filled is refused when it is filled (Rakudo lets the result carry a Failure, or throws).
sub refusal(&code, |filling) {
    my $r = try &code.assuming(|filling);
    $! // ($r.^can('Failure') ?? $r.Failure.exception !! exception-of({ $r() }))
}
my @types =
    ('Str for an Int',      { refusal(sub (Str $a) { }, 1) }, Str),
    ('Int(Str) for a Rat',  { refusal(sub (Int(Str) $a) { }, 1.1) }, Int(Str)),
;
law 'a positional of the wrong type is refused by name and type', @types, -> $what, &get, $type {
    my $e = get();
    ('type' => $e ~~ X::TypeCheck::Binding || Mismatch.new(got => $e.^name, want => 'X::TypeCheck::Binding'),
     'symbol' => same-str(~($e.?symbol // ''), '$a'), 'expected' => $e.?expected === $type) };
# Roast asks here for an exception whose .expected is X::TypeCheck::Assignment, which no implementation gives;
# what it is about is that a name of the wrong type is refused.
law 'a named argument of the wrong type is refused by name and type', (True, 1, 2.5), -> $v {
    my $e = refusal(sub (Str :$a!) { }, :a($v));
    ('type' => $e ~~ X::TypeCheck::Binding || Mismatch.new(got => $e.^name, want => 'X::TypeCheck::Binding'),
     'symbol' => same-str(~($e.?symbol // ''), '$a'), 'expected' => $e.?expected === Str) };
my @surplus =
    ('a name for no parameters',      { refusal(sub { }, :a) }, 'Unexpected'),
    ('a name that is not there',      { refusal(sub (:b(:c($a))!) { }, :d) }, 'Unexpected'),
    ('two positionals for one',       { refusal(sub ($a) { }, 1, 2) }, 'Too many positionals'),
;
law 'what has no parameter is refused', @surplus, -> $what, &get, $says {
    my $e = get();
    ('type' => $e ~~ X::AdHoc || Mismatch.new(got => $e.^name, want => 'X::AdHoc'), 'says what' => $e.message.contains($says)) };

law 'no candidate for what was filled and what is given', ((2, 3, 4), (2, 3, 4, 5)), -> @rest {
    throws-a({ &counted.assuming(1)(|@rest) }, X::Multi::NoMatch) };
law 'a type filled in binds the parameters of that type', (1, 42, -100), -> $x {
    my sub of-type(::T, T $a, T $b) { $a.WHAT === $b.WHAT }
    my &infix:<same-in-Int> = &of-type.assuming(Int);
    ('the same' => ($x same-in-Int 42), 'another' => throws-a({ $x same-in-Int ~$x }, X::TypeCheck::Binding)) };

done-laws;
