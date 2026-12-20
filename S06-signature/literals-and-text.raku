# Laws behind roast/S06-signature/introspection.t, outside-subroutine.t, types.t, named-parameters.t and unspecified.t:
# numeric literals as parameters, what a signature tells about itself, and its text.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints  = small-ints(:max(9));
my @names = <a b foo x y bar-baz n1>;

# ---- numeric literals ----

# A literal as a parameter, and the number it stands for, reached without writing that literal.
my @literals = ('42', 42), ('+42', 42), ('-42', 0 - 42), ('−42', 0 - 42), ('0', 0), ('0x2A', 42), ('1_000', 1000), ('-١', 0 - 1), ('٤٢', 42),
    ('½', 1 / 2), ('+½', 1 / 2), ('-½', 0 - 1 / 2), ('−½', 0 - 1 / 2), ('¾', 3 / 4), ('1.5', 3 / 2), ('-1.5', 0 - 3 / 2), ('−1.5', 0 - 3 / 2), ('<1/2>', 1 / 2), ('<-1/2>', 0 - 1 / 2), ('<−1/2>', 0 - 1 / 2), ('<+1/2>', 1 / 2),
    ('1e2', 100.Num), ('+1e2', 100.Num), ('-1e2', (0 - 100).Num), ('−1e2', (0 - 100).Num), ('1e+2', 100.Num), ('-1e+2', (0 - 100).Num), ('−1e+2', (0 - 100).Num), ('1e-2', (1 / 100).Num), ('1e−2', (1 / 100).Num), ('-1e-2', (0 - 1 / 100).Num), ('−1e−2', (0 - 1 / 100).Num),
    ('<1+2i>', Complex.new(1, 2)), ('<-1+2i>', Complex.new(0 - 1, 2)), ('<−1+2i>', Complex.new(0 - 1, 2)), ('<+1+2i>', Complex.new(1, 2)), ('<1-2i>', Complex.new(1, 0 - 2)), ('<1−2i>', Complex.new(1, 0 - 2)), ('<-1-2i>', Complex.new(0 - 1, 0 - 2)), ('<−1−2i>', Complex.new(0 - 1, 0 - 2)),
    ('Inf', 9e999), ('+Inf', 9e999), ('-Inf', 0 - 9e999), ('−Inf', 0 - 9e999), ('∞', 9e999), ('+∞', 9e999), ('-∞', 0 - 9e999), ('−∞', 0 - 9e999),
    ('π', 4 * atan2(1, 1)), ('pi', 4 * atan2(1, 1)), ('τ', 8 * atan2(1, 1)), ('tau', 8 * atan2(1, 1)), ('𝑒', exp(1)), ('e', exp(1));
law 'a numeric literal as a parameter takes the number it stands for, and no other', @literals, -> $text, $value { my &f = EVAL "sub ($text) \{ 'taken' }"; ('taken' => same-str(f($value), 'taken'), 'another' => throws-a({ f($value.abs == Inf ?? 5 !! $value + 1) }), 'its negative' => $value == 0 || throws-a({ f(0 - $value) })) };
law 'and takes itself, written as an argument', (|@literals.map(*[0]), 'NaN'), -> $text { same-str(EVAL("sub f($text) \{ 'taken' }; f($text)"), 'taken') && same-str(EVAL("sub f( $text ) \{ 'taken' }( $text )"), 'taken') };
law 'NaN as a parameter takes NaN only', [1], -> $ { my sub f(NaN) { 'taken' }; same-str(f(NaN), 'taken') && same-str(f(Inf - Inf), 'taken') && throws-a({ f(1e0) }) };
law 'a parameter written as a literal has the type of the literal', (('3', Int), ('-3', Int), ('"a"', Str), ('2.5', Rat), ('½', Rat), ('1e0', Num), ('<1+2i>', Complex), ('π', Num)), -> $text, $type { (EVAL ":($text)").params[0].type === $type };
my %same-type = strings => ('"foo"', '"bar"', '""'), complex => ('<1+1i>', '<1+2i>', '<0-1i>'), nums => ('1e2', '1e0', '-1e0'), ints => ('1', '2', '-1'), rats => ('<1.2>', '½', '2.5');
my %type-of = strings => 'Str', complex => 'Complex', nums => 'Num', ints => 'Int', rats => 'Rat';
for (('strings, complex numbers, nums and ints', <strings complex nums ints>), ('rats', ('rats',))) -> ($name, @kinds) { my @texts = @kinds.map(-> $k { my @l = %same-type{$k}.list; |(@l X @l).map(-> ($p, $q) { |((":($p) ~~ :($q)", $p eq $q).item, (":($p, $q) ~~ :($q, $q)", $p eq $q).item, (":($p, $q) ~~ :($p, $q)", True).item) }), |@l.map({ (":(%type-of{$k}) ~~ :($_)", False).item }) }).flat.List; law "a signature of literals matches another when its literals are the same, a type never does: $name", @texts, -> $text, $want { ?EVAL($text) === $want } }
law 'a signature with a slurpy hash does not fit one that takes nothing', ((':(*%)', ':()', False), (':()', ':()', True), (':(*%)', ':(*%)', True), (':(Int)', ':()', False), (':()', ':(Int)', False)), -> $p, $q, $want { ?EVAL("$p ~~ $q") === $want };

# ---- the text of a signature ----

my @as-written = '', '|c', '|', '\x', '$a;; $b', '$a, $b;; $c', 'Callable $a', 'Int $a, Str $b', ':$a', ':$a!', ':f($foo)', ':f(:g($foo))', ':$', '$, $, $, $', '$a?', '*@a', '**@a', '+@a', '*%h', '$a, $b?, *@c, *%d', '@a', '%h', '&c', '$', '@', 'Int:D $a', '$a, :$b!, :$c';
law 'the text of a signature: .raku is what was written with a colon, .gist the same without it', @as-written, -> $text { my $s = EVAL ":($text)"; my $sub = EVAL("sub ($text) \{ }").signature; same-str($s.raku, ":($text)") && same-str($s.gist, "($text)") && same-str($sub.raku, ":($text)") && same-str($sub.gist, "($text)") };
law 'the text of a signature with a type alone has a nameless parameter, and the type in its full form', (('Callable', 'Callable $'), ('Int', 'Int $'), ('Array of Callable', 'Array[Callable] $'), ('Hash of Callable', 'Hash[Callable] $'), ('Array of Int', 'Array[Int] $')), -> $text, $want { same-str((EVAL ":($text)").raku, ":($want)") };
law 'the text of a signature, evaluated, is that signature', (|@as-written, 'Int', 'Int() $a', 'Int(Cool) $', 'Callable $', 'Array[Int] $', 'Array of Int', 'Hash of Int', 'Str(Any) $x', 'Rat(Int) $, Int(Str) :$n', '%h ($a, $b)', '@a [$x, *@y]', 'Int @a', 'Str %h'), -> $text { my $s = EVAL ":($text)"; alike($s.raku.EVAL, $s) };
law 'the text of a signature inside a signature names its variables', pairs-of(@names, @names, :n(20)).grep({ .[0] ne .[1] }).eager.List, -> $p, $q { so(("%h (\$$p, \$$q)", "@a [\$$p, \$$q]", "\$ (:\$$p, :\$$q)", "@a [\$$p, [\$$q, \*@]]").map(-> $text { my $r = (EVAL ":($text)").raku; $r ~~ / '$' $p >> / && $r ~~ / '$' $q >> / }).all) };
law 'the text of a capture shows the pairs in it as they are: names apart from positionals', (('1, 2, "a" => 3', 3, 0), ('1, :b(2)', 1, 1), ('"a" => 3', 1, 0), ('a => 3', 0, 1), ('(a => 3), 2, :c(5)', 2, 1), ('', 0, 0), ('1, "x", 2.5', 3, 0)), -> $text, $positionals, $named { my $c = EVAL "\\($text)"; my $back = $c.raku.EVAL; ('counts' => equal($c.list.elems, $positionals) && equal($c.hash.elems, $named), 'read back' => alike($back, $c) && equal($back.list.elems, $positionals), 'text' => !($text eq '1, 2, "a" => 3') || same-str($c.raku, '\(1, 2, "a" => 3)')) };

# ---- what a parameter tells ----

law 'a capture parameter has a name without a sigil and is neither positional nor named', @names, -> $n { my $p = (EVAL ":(|$n)").params[0]; same-str($p.name, $n) && alike((?$p.capture, ?$p.positional, ?$p.named), (True, False, False)) && same-str($p.sigil, '|') };
my class Attributes { has $!a; has $.b; method private($!a) { }; method public($.c) { }; method told { (:($!a), :($.b)).map(*.params[0]).map({ (.name, .twigil) }).List } }
law 'the twigil of a parameter: * for a dynamic one, ! and . for an attribute, which is part of its name', [1], -> $ { ('dynamic' => same-str(:(:$*a).params[0].twigil, '*') && same-str(:($*a).params[0].twigil, '*'), 'none' => same-str(:($a).params[0].twigil, ''), 'methods' => same-str(Attributes.^find_method('private').signature.params[1].twigil, '!') && same-str(Attributes.^find_method('public').signature.params[1].twigil, '.'), 'names' => alike(Attributes.told, (('$!a', '!'), ('$.b', '.')))) };
law 'a parameter with a default has no suffix, positional or named', (('$a', '@a', '%a', 'Int $a') X (':', '')).map(*.List.item).List, -> $t { my ($p, $colon) = $t.list; my $text = $colon ?? $p.subst(/<?before <[$@%]>>/, ':') !! $p; my $default = $p.contains('@') ?? '[1, 2, 3]' !! $p.contains('%') ?? '{ :1a }' !! '5'; my $x = (EVAL ":($text = $default)").params[0]; same-str($x.suffix, '') && $x.optional && same-str((EVAL ":($text)").params[0].suffix, '') };
law 'a nameless parameter keeps its sigil under traits and constraints', (<$ @ % &> X ('', ' is raw', ' is copy', ' is raw where 42', ' where 42', ' is copy where { True }')).map(*.List.item).List, -> $t { my ($sigil, $more) = $t.list; same-str((EVAL ":($sigil$more)").params.head.sigil, $sigil) };
my @shapes = '([])', '(@)', '([$a])', '([$a, *@])', '([$a, $b])', '([$a, [$b]])', '(%)', '(% (:$a))';
law 'signatures that take an array apart are the same when they do it in the same way', (@shapes X @shapes).map(*.List.item).List, -> $t { my ($p, $q) = $t.list; (EVAL(":$p") eqv EVAL(":$q")) === ($p eq $q) };
my subset Any-of where True;
law '.of is the type after the arrow, Mu without one', ((-> --> Int { }, Int), (-> --> Str:D { }, Str:D), (-> --> Int:U { }, Int:U), (-> --> Any-of { }, Any-of), ({;}, Mu), (-> { }, Mu), (-> $x { }, Mu), (sub { }, Mu), (sub (--> Str) { }, Str), (sub (--> Any-of) { }, Any-of), (sub (--> Array[Int]) { }, Array[Int])), -> &code, \type { &code.of =:= type };

my @constants = <π pi τ tau 𝑒 e>;
law 'the same for the literals that are no constants of the language', @literals.grep({ .[0] ∉ @constants }).List, -> $text, $value { my &f = EVAL "sub ($text) \{ 'taken' }"; ('taken' => same-str(f($value), 'taken'), 'another' => throws-a({ f($value.abs == Inf ?? 5 !! $value + 1) }), 'its negative' => $value == 0 || throws-a({ f(0 - $value) })) };
law 'a constant as a parameter takes its number', @literals.grep({ .[0] ∈ @constants }).List, -> $text, $value { my &f = EVAL "sub ($text) \{ 'taken' }"; same-str(f($value), 'taken') };

done-laws;
