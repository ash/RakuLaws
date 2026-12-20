# Laws behind roast/S02-types/subset-6e.t, type.t, nominalizables.t, sigils-and-types.t and is-type.t, the parts
# subset.raku leaves out: subsets of containers, junction arguments, nested coercions, and what does which role.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints  = small-ints(:max(30)).list;
my @words = (|words-domain(:n(30)), 'foo', 'bar').List;
sub accepts(&code) { my $e = exception-of(&code); !$e.defined }

# Subsets with a container, a pair, or no limit for a base.
subset Subhash of Hash;
subset Person of Hash where { .keys.sort ~~ ['firstname', 'lastname'] };
subset Austria of Array;
subset NumArray of Array where { .elems == .grep: { $_ ~~ Num } };
subset Meercat of Pair;
subset Ordered of Pair where { .key < .value };
subset Anything of Mu;
subset Bug::Even of Int where { !.defined || $_ %% 2 };
my @held = ({}, { :a(1) }, { :firstname<Alpha>, :lastname<Bravo> }, { :first<Charlie>, :last<Delta> }, { :firstname<A>, :lastname<B>, :age(3) }, [], [1e0, 2e0], ['Echo', 2], [1e0, 2], (a => 'b'), (23 => 42), (42 => 23), (7 => 7), 42, 'foo', 2e0, True).List;
law 'a variable of a subset of Hash, Array or Pair takes the values that match', @held, -> $x { my $h = $x ~~ Hash; my $a = $x ~~ Array; my $p = $x ~~ Pair;
    ('Subhash' => accepts({ my Subhash $v = $x }) === $h, 'Person' => accepts({ my Person $v = $x }) === ($h && $x.keys.sort.join(',') eq 'firstname,lastname'), 'Austria' => accepts({ my Austria $v = $x }) === $a, 'NumArray' => accepts({ my NumArray $v = $x }) === ($a && $x.list.grep({ .WHAT !=== Num }).elems == 0),
     'Meercat' => accepts({ my Meercat $v = $x }) === $p, 'Ordered' => accepts({ my Ordered $v = $x }) === ($p && $x.key ~~ Int && $x.key < $x.value)) };
law 'what a subset of a container refuses, it refuses with a type check', (1,), -> $ { throws-a({ my Person $p = { :first<Charlie>, :last<Delta> } }, X::TypeCheck::Assignment) && throws-a({ my NumArray $n = <Echo 2> }, X::TypeCheck::Assignment) && throws-a({ my NumArray $n = ['Echo', 2] }, X::TypeCheck::Assignment) && throws-a({ my Ordered $o = 42 => 23 }, X::TypeCheck::Assignment) };
law 'a variable of a subset of Mu takes anything', (|@held, Int, Nil, Any).List, -> $x { my Anything $v = $x; ($v ~~ Anything) && ($x ~~ Anything) === True && ($x === Nil || $v.WHAT === $x.WHAT) };
law 'a subset with :: in its name is a subset', @ints, -> $x { my Bug::Even $v; my $start = !$v.defined; accepts({ $v = $x }) === ($x %% 2) && $start };
law 'a subset may depend on a sub, a variable or a parameter around it', (|((1, 0), (-1, 0), (2, 2), (1, 2)), |pairs-of(@ints, @ints)).List, -> $x, $limit { my sub limit { $limit }; my subset BySub of Int where { $_ > limit() }; my subset ByVar of Int where { $_ > $limit };
    my sub producer($a) { sub ($v where $a) { $v } }; my &only = producer($limit); ('sub' => ($x ~~ BySub) === ($x > $limit), 'variable' => ($x ~~ ByVar) === ($x > $limit), 'parameter' => accepts({ only($x) }) === ($x == $limit) && same(only($limit), $limit)) };
law 'a subset made from others matches what they all match', @held, -> $x { my class A is Array {}; my subset B of Array; my subset C of Array; my subset D of Array where B & C; ($x ~~ D) === ($x ~~ Array) && ([] ~~ D) && ([] ~~ B) };
law 'a subset that asks about the arity of code', (1,), -> $ { my subset Two of Code where { .arity == 2 }; my subset One of Code where { .arity == 1 }; my multi f(Two $c) { $c(3, 5) }; my multi f(One $c) { $c(3) };
    f(* <=> *) === Less && f(* + *) == 8 && f(* + 1) == 4 && f({ $^a - $^b }) == -2 && throws-a({ f({ $^a + $^b + $^c }) }) };
law 'a subset conforms to its base and all above it, nothing above conforms to it', (Int, Str, Rat, Bool, Array, Pair).List, -> $T { my $S = EVAL "my subset Sub{$T.^name} of {$T.^name}; Sub{$T.^name}"; ($S ~~ Mu) === True && ($S ~~ Any) === True && ($S ~~ $T) === True && (Mu ~~ $S) === False && (Any ~~ $S) === False };
law 'isa of a subset: its base and the subset it was made from, not an unrelated one', (1,), -> $ { my subset S-Int of Int; my subset S-Str of Str; my subset SI2 of S-Int; my subset S of Int; my subset S3 of S; my subset S2 of S;
    ('base' => ?S-Int.isa(Int), 'other type' => !S-Int.isa(Str), 'other subset' => !S-Int.isa(S-Str), 'the subset above' => ?SI2.isa(S-Int) && ?SI2.isa(Int), 'side by side' => !S2.isa(S3) && ?S2.isa(S)) };

# A where with a junction of types, given values and junctions.
subset IntOrBool of Mu where Int|Bool;
my @junctions = ((one True), True), ((none True), False), ((none 42e0), True), ((all True, 42e0), False), ((any True, 42e0), True), ((all True, 42), True), ((one 42, True), False), ((any 'a', 'b'), False), ((none 'a', 2e0), True), (42, True), (True, True), (0, True), (2e0, False), ('x', False), (1.5, False);
law 'a block whose parameter is Mu or a subset of it takes a junction whole and asks it', @junctions, -> Mu $x, $want {
    ('where' => accepts({ (-> $ where Int|Bool { })($x) }) === $want, 'subset' => accepts({ (-> IntOrBool $ { })($x) }) === $want, 'both' => accepts({ (-> IntOrBool $ where Int|Bool { })($x) }) === $want, 'match' => so($x ~~ IntOrBool) === $want) };
law 'a sub whose parameter is a subset of Mu does the same', @junctions, -> Mu $x, $want { accepts({ (sub (IntOrBool $) { })($x) }) === $want && accepts({ (sub (IntOrBool $ where Int|Bool) { })($x) }) === $want };
law 'a sub whose parameter has no type threads the junction, so that each member is asked', ((42, True), (2e0, False), ('x', False), ((one True), True), ((none 42e0), False), ((all True, 42), True), ((all True, 42e0), False), ((any 'a', 'b'), False)).List, -> Mu $x, $want { accepts({ (sub ($ where Int|Bool) { })($x) }) === $want };
law 'the refusals are type checks of a parameter', (1,), -> $ { throws-a({ (-> $ where Int|Bool { })(2e0) }, X::TypeCheck::Binding::Parameter) && throws-a({ (-> IntOrBool $ { })(none True) }, X::TypeCheck::Binding::Parameter) && throws-a({ (sub ($ where Int|Bool) { })(none 42e0) }, X::TypeCheck::Binding::Parameter) && throws-a({ (sub (IntOrBool $) { })(2e0) }, X::TypeCheck::Binding::Parameter) };

# Typed variables.
law 'a typed variable without a value is its type', (Int, Str, Rat, Num, Bool, Array, Hash, Any).List, -> $T { my $v = EVAL "my {$T.^name} \$v; \$v"; $v === $T && ($v ~~ $T) === True && !$v.defined };
law 'an untyped variable starts as Any, and what it holds is an Any', (|@held).List, -> $x { my $v; my $start = $v.WHAT === Any; $v = $x; $start && ($v ~~ Any) === True && ($v ~~ Mu) === True };
law 'a typed variable refuses Mu, and Any, and stays as it was', (1,), -> $ { my Int $i = 5; my Str $s = 'a'; throws-a({ $i = Mu }, X::TypeCheck::Assignment) && throws-a({ $s = Mu }, X::TypeCheck::Assignment) && throws-a({ $i = Any }, X::TypeCheck::Assignment) && $i === 5 && $s === 'a' };
law 'Nil makes a typed variable its type again', (('Int', 42), ('Num', 4e0), ('Str', 'x'), ('Rat', 1.5), ('Bool', True)).List, -> $T, $x { my ($fresh, $reset) = EVAL "my $T \$a = Nil; my $T \$b = \$x; \$b = Nil; (\$a, \$b)"; $fresh.^name eq $T && !$fresh.defined && $reset === $fresh };
law 'a typed variable in a list declaration with nothing to take is its type', (1,), -> $ { my Str ($a) = (); my Int ($i, $j) = 5,; $a === Str && $i === 5 && $j === Int };
law 'every native type name declares a variable', <int int8 int16 int32 int64 uint uint8 uint16 uint32 uint64 byte num num32 num64 str>, -> $t { my $x = $t.starts-with('num') ?? 1e0 !! $t eq 'str' ?? 'a' !! 1; same(EVAL("my $t \$alpha = {$x.raku}; \$alpha"), $x) };
law 'recursion through a typed parameter', (0 .. 20).list, -> $n { my sub fact(Int $k) { $k < 2 ?? 1 !! $k * fact($k - 1) }; same(fact($n), ([*] 1 .. $n)) };

# Which type is which. Each line: the type, what it is, what it is not.
my @tree = ((Any, (Mu,), (Int, Str, Cool)), (Mu, (), (Any, Int)), (Int, (Numeric, Real, Cool, Any, Mu), (Str, Rat)), (Numeric, (Mu,), (Int, Num)), (Rat, (Numeric, Real, Cool), (Int,)), (Array, (List, Positional, Iterable, Cool), (Hash, Associative)), (List, (Positional, Iterable, Cool), (Array,)),
    (Str, (Stringy, Cool), (Numeric,)), (Hash, (Map, Associative, Iterable), (Array, Positional)), (Bool, (Int, Numeric), (Str,)), (Sub, (Routine, Code, Block, Callable), (Method,)), (Range, (Positional, Iterable), (List,)), (Buf, (Blob, Positional, Stringy), (Array,)), (Pair, (Associative,), (Hash, Positional))).List;
law 'a type matches the types and roles it is made of, not the ones made of it', @tree, -> Mu $T, $is, $not { ('is' => $is.grep({ !($T ~~ $_) }).elems == 0, 'is not' => $not.grep({ $T ~~ $_ }).elems == 0, '!~~' => $not.grep({ !($T !~~ $_) }).elems == 0) };
law 'arrays, lists, ranges and buffers do Positional', (do { my @a; @a }, do { my @a = []; @a }, do { my @a = 1; @a }, List, Array, Range, Buf, Blob, Seq.new(().iterator).cache, (1, 2), 1 .. 3, Buf.new(1)).List, -> $x { $x.does(Positional) && $x ~~ Positional && $x !~~ Associative };
law 'hashes, pairs, sets and bags do Associative', (do { my %h; %h }, do { my %h = a => 1; %h }, Hash, Map, Pair, Set, SetHash, Bag, BagHash, Mix, MixHash, QuantHash, (a => 1), {}, <a b>.Set).List, -> $x { $x.does(Associative) && $x ~~ Associative && $x !~~ Positional };
law 'a Capture does Positional', (1,), -> $ { Capture.does(Positional) && \(1).does(Positional) };
law 'a Capture does Associative', (1,), -> $ { Capture.does(Associative) && \(:a).does(Associative) };
law 'routines, blocks and regexes of every kind do Callable', (1,), -> $ { my sub foo {}; my method meth {}; my proto mul(|) {*}; my multi mul($a) {}; my proto pro {}; my token bar {<?>}; my rule baz {<?>}; my regex qux {<?>}; my &c = { 1 };
    my @all = &foo, &meth, &mul, &pro, &bar, &baz, &qux, &c, -> $x { $x }, * + 1, &infix:<+>, /a/; @all.grep({ !(.does(Callable) && $_ ~~ Callable) }).elems == 0 };
law 'one sub cannot be assigned to another', (1,), -> $ { my sub a { 'a' }; my sub b { 'b' }; my $e = exception-of({ EVAL '&a = &b' }); $e.defined && a() eq 'a' && b() eq 'b' };
law '&$x() calls what is in $x', @words, -> $w { my $x = { $w }; my sub f { $w.uc }; my $y = &f; same-str(&$x(), $w) && same-str(&$y(), $w.uc) };
law 'a type object of a collection counts as one element', (Bag, BagHash, Capture, Channel, Hash, IterationBuffer, Map, Mix, MixHash, PseudoStash, Range, Seq, Set, SetHash, Uni, Array, List, Int, Any).List, -> $T { same($T.elems, 1) };

# Attributes made from the parameter of a role.
law 'an attribute that is the type a role was given', (('Array[Str:D]', '@'), ('Array[Int]', '@'), ('Hash[Num:D, Str:D]', '%'), ('Hash[Int, Str]', '%'), ('Hash[Any, Int]', '%')).List, -> $type, $sigil { my ($v, $T) = EVAL "my role R[::T] \{ has {$sigil}.x is T }; my class C does R[$type] \{}; (C.new.x, $type)"; $v.defined && $v.isa($T) && $v.WHAT === $T && equal($v.elems, 0) };
law 'an attribute that is an Array or a Hash of the types a role was given', (1,), -> $ { my role R[::TV] { has @.a is Array[TV] }; my role S[::TV, ::TK] { has %.h is Hash[TV, TK] }; my class C does R[Rat:D] {}; my class D does S[Num:D, Str:D] {}; my $a = C.new.a; my $h = D.new.h;
    $a.defined && $a.isa(Array[Rat:D]) && $h.defined && $h.isa(Hash[Num:D, Str:D]) && equal($a.elems + $h.elems, 0) };

# Coercions.
law 'a subset of a coercion type matches the type it makes and the type it takes', (Str, Num, '42', 42e0, Int, 42, Rat, Array).List, -> $x { my subset NumStr of Num(Str); ($x ~~ NumStr) === ($x ~~ Num || $x ~~ Str) };
law 'a subset of a definite coercion type coerces, and refuses a coercion that gives a type object', (|small-rats(:n(30)), 3.14, 0.5).List, -> $x { my subset OfDef of Str:D(Any); my sub f(OfDef $s) { $s }; my class Bad { method Str { Str } }; my subset Def of Str:D(Rat); my sub g(Def $s) { $s };
    same-str(f($x), ~$x) && same(g($x), ~$x) && same(g('as it is'), 'as it is') && throws-a({ f(Bad.new) }) && throws-a({ g(Bad.new) }, X::TypeCheck::Binding::Parameter) };
law 'a coercion type inside a coercion type: the value goes through both', (3.1415926, 0.5, 2.25).List, -> $r { my class Source { has $.r; method Num { $!r.Num }; method Rat { $!r }; method Str { die 'no Str here' } }; my $s = Source.new(:$r); my Str(Num(Source)) $v; my sub f(Str(Rat(Source)) $p) { $p };
    my $refused = exception-of({ $v = 42 }); $v = 1e0 * $r; my $middle = $v; $v = $s; my $through = $v; $v = 'text';
    ('straight to Str fails' => throws-a({ my Str(Source) $e = $s }, X::AdHoc), 'a stranger is refused' => $refused ~~ X::TypeCheck::Assignment, 'the middle type is taken' => same($middle, $r.Num.Str), 'both steps' => same($through, $r.Num.Str), 'the last type is taken' => $v eq 'text', 'a parameter' => same(f($s), ~$r)) };
# More about subsets.
law 'a subset without a name', (|@ints, 'a', 2.5).List, -> $x { my $S = EVAL 'my subset :: of Int where * > 3'; ($x ~~ $S) === ($x ~~ Int && $x > 3) };

done-laws;
