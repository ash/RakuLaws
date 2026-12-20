# Laws behind roast/S06-signature/arity.t, closure-parameters.t, definite-return.t, errors.t, multi-invocant.t, named-parameters.t,
# optional.t, passing-arrays.t, positional.t, shape.t, slurpy-and-interpolation.t, slurpy-params.t, type-capture.t and unpack-array.t
# Not covered: definite-return.t from line 60 (variables as return values), tree-node-parameters.t from line 62 (a signature that
# binds a returned object): Rakudo does not have them.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints  = small-ints(:max(9));
my @words = words-domain(:n(20));

# ---- how many parameters ----

my @with-my = (1 .. 4).map(-> $n { my $used = <$^a $^b $^c $^d>.head($n).join(','); |('my $k', 'my @k', 'my %k', 'my ($k, $l)', 'state $s = 1', 'my sub k { }').map(-> $my { |(("\{ $my; $used \}", $n).item, ("\{ $used; $my \}", $n).item) }) }).eager.List;
my @with-my-made = EVAL('(' ~ @with-my.map(*[0]).join(', ') ~ ')').eager.List;
law 'what a block declares adds nothing to its arity and its count', (^@with-my).List, -> $i { equal(@with-my-made[$i].arity, @with-my[$i][1]) && equal(@with-my-made[$i].count, @with-my[$i][1]) };
my @protos = (^4 X ^3 X (False, True)).map(*.List.item).List;
my @protos-made = EVAL('(' ~ @protos.map(-> ($r, $o, $s) { my $p = (|('$' xx $r), |('$?' xx $o), |('*@' xx $s)).join(', '); "do \{ my proto sub a($p) \{*}; my multi sub a() \{ 1 }; my multi sub a(\$, \$, \$, \$) \{ 2 }; &a }" }).join(', ') ~ ')').eager.List;
law 'the arity and the count of a multi are those of its proto', (^@protos).List, -> $i { my ($r, $o, $s) = @protos[$i].list; equal(@protos-made[$i].arity, $r) && equal(@protos-made[$i].count, $s ?? Inf !! $r + $o) };

# ---- which parameters take part in multi dispatch ----

my @invocants = ('{ @_[0] }', 1), ('{ %_<a> }', 1), ('{ @_[1] ~ %_<b> }', 2), ('{ $^a }', 1), ('{ $^a, $^b }', 2), ('{ $^a, $^b, $^c }', 3);
law 'the parameters a sub gets from its body, slurpies and placeholders, all take part in multi dispatch', @invocants, -> $body, $n { alike((EVAL "sub $body").signature.params.map(?*.multi-invocant).List, (True xx $n).List) };
law 'what stands after ;; takes no part in multi dispatch, positional or named; without ;; all do', (^3 X ^3 X ^3).grep({ .[0] }).map(*.List.item).List, -> $t { my ($front, $behind, $named) = $t.list; my $n = 0; my $sig = (^$front).map({ "\$p{$n++}" }).join(', ') ~ ($behind ?? ';; ' ~ (^$behind).map({ "\$p{$n++}" }).join(', ') !! '') ~ ($named && $front ?? ', ' !! '') ~ (^$named).map({ ":\$n$_" }).join(', '); alike((EVAL "sub ($sig) \{ }").signature.params.map(?*.multi-invocant).List, (|(True xx $front), |(False xx $behind), |(!$behind xx $named)).List) };

# ---- & parameters ----

my proto kind(&) {*}; my multi kind(&c:(Int)) { 'Int' }; my multi kind(&c:(Str)) { 'Str' }; my multi kind(&c:(Int, Int)) { 'Int, Int' };
law 'multi dispatch on the signature of the code finds the candidate, or dies when there is none', ((-> Int $a { }, 'Int'), (-> Str $a { }, 'Str'), (-> Int $a, Int $b { }, 'Int, Int'), (-> { 3 }, Nil), (-> Num $a { }, Nil), (-> Str $a, Str $b { }, Nil), (-> Int $a, Int $b, Int $c { }, Nil), (sub (Int $a) { }, 'Int'), (sub () { }, Nil)), -> &c, $want { $want.defined ?? same-str(kind(&c), $want) !! throws-a({ kind(&c) }, X::Multi::NoMatch) };
law ':&name takes code by name and passes it on by name', pairs-of(@ints, @ints), -> $x, $y { my sub last-one(:&a) { a($x) }; my sub middle(:&a) { last-one(:&a) }; my sub names(*%h) { %h.keys.join(' ') }; my sub shown(:&a) { names(:&a) }; my sub a($v) { $v * $y }; ('called' => equal(middle(:&a), $x * $y) && equal(middle(a => * + $y), $x + $y), 'the name' => same-str(shown(:&a), 'a') && same-str(shown(), 'a')) };
law 'the code for a & parameter must fit its signature: nameless, by name, with a captured type or the type of a role', @ints, -> $x { my sub int(Int $v) { $v * 2 }; my sub str(Str $v) { "$v is OK" }; my sub named(Int $v, :&fn:(Int)) { fn($v) }; my sub captured(::T $v, &fn:(T)) { fn($v) }; my role R[::T] { method run(T $v, &fn:(T)) { fn($v) } };
    ('nameless' => equal((-> &:(Str), $y { $y + 1 })(&str, $x), $x + 1) && throws-a({ (-> &:(Str), $y { $y })(&int, $x) }, X::TypeCheck::Binding::Parameter) && throws-a({ (-> &:(Int) { 1 })({;}) }, X::TypeCheck::Binding::Parameter), 'by name' => equal(named($x, fn => &int), 2 * $x) && throws-a({ named($x, fn => &str) }), 'captured' => equal(captured($x, &int), 2 * $x) && same-str(captured("$x", &str), "$x is OK") && throws-a({ captured($x, &str) }) && throws-a({ captured("$x", &int) }), 'role' => equal(R[Int].run($x, &int), 2 * $x) && same-str(R[Str].run("$x", &str), "$x is OK") && throws-a({ R[Str].run("$x", &int) }) && throws-a({ R[Int].run($x, &str) })) };

# ---- named parameters ----

law 'a pair from a placeholder, :$^g, is a named argument and makes a parameter', @ints, -> $x { my sub add(:$g, :@l, :%h) { ($g // 0) + @l.sum + %h.values.sum }; my sub scalar { add(:$^g) }; my sub list { add(:@^l) }; my sub names { add(:%^h) }; my &both = { add(:$^g, :@^l) }; ('scalar' => equal(scalar($x), $x), 'array' => equal(list([$x, 2]), $x + 2), 'hash' => equal(names({ a => $x, b => 3 }), $x + 3), 'both' => equal(both($x, [1, 2]), $x + 3), 'arity' => equal(&scalar.arity, 1) && equal(&both.arity, 2)) };
law 'parameters that clash are refused, each with the error of its kind', (('sub a(:$a, :@a) { }', X::Signature::NameClash), ('sub a(:$a, :%a) { }', X::Signature::NameClash), ('sub a(:@a, :%a) { }', X::Signature::NameClash), ('sub a(:x($a), :x($b)) { }', X::Signature::NameClash), ('sub a(:$x, :foo($x) = $x) { }', X::Redeclaration), ('sub a($x, :foo($x)) { }', X::Redeclaration), ('sub a($a, $a) { }', X::Redeclaration), ('sub a(@a, :@a) { }', X::Redeclaration), ('sub a(Int *@a) { }', X::Parameter::TypedSlurpy), ('sub a(Str *%h) { }', X::Parameter::TypedSlurpy), ('sub a(Int **@a) { }', X::Parameter::TypedSlurpy), ('sub a(Int +@a) { }', X::Parameter::TypedSlurpy), ('{ my $foo; $^foo }', X::Redeclaration)), -> $program, $type { throws-a({ EVAL $program }, $type) };
law 'a magical variable is no name for a parameter', <$?VERSION $?LINE $?FILE>, -> $n { my $e = exception-of({ EVAL "sub a($n) \{ \}" }); ($e, $e.?panic).first(X::Parameter::Twigil).defined || Mismatch.new(got => $e.^name, want => 'X::Parameter::Twigil') };
law 'the error of a typed slurpy says which kind it was', (('*@a', 'positional'), ('**@a', 'positional'), ('*%h', 'named')), -> $p, $kind { same-str(exception-of({ EVAL "sub a(Int $p) \{ \}" }).kind, $kind) };
law 'parameters of one name and different sigils are different', pairs-of(int-lists(:n(20)), @ints, :n(20)), -> $l, $x { my sub all($a, @a, %a, &a) { ($a, @a.elems, %a<k>, a(1)) }; alike(all($x, $l, { k => $x + 1 }, * + $x), ($x, $l.elems, $x + 1, $x + 1)) };
law 'an argument given directly goes before the default from another parameter', pairs-of(@ints, @ints), -> $x, $y { my sub a(:$x, :foo($y) = $x) { $y }; equal(a(:$x), $x) && equal(a(foo => $y), $y) && equal(a(:$x, foo => $y), $y) && equal(a(foo => $y, :$x), $y) && !a().defined };
law 'the empty name is a name: a nameless named parameter or a slurpy hash takes it, others refuse it', @ints, -> $x { my sub empty(:$) { 42 }; my sub slurpy(*%h) { %h{''} }; my sub none() { 42 }; my sub other(:$a) { 42 }; my %h = '' => $x; equal(empty(|%h), 42) && equal(empty(), 42) && equal(slurpy(|%h), $x) && throws-a({ none(|%h) }) && throws-a({ other(|%h) }) };

# ---- positional parameters ----

my @places = (1 .. 5).map(-> $n { |(^$n).map({ ($n, $_).item }) }).eager.List;
my @places-made = EVAL('(' ~ @places.map(-> ($n, $k) { "sub ({(^$n).map({ $_ == $k ?? '$x' !! '$' }).join(', ')}) \{ \$x }" }).join(', ') ~ ')').eager.List;
law 'a nameless parameter keeps its place', (^@places).List, -> $i { my ($n, $k) = @places[$i].list; equal(@places-made[$i](|(10 ..^ 10 + $n)), 10 + $k) && throws-a({ @places-made[$i](|(1 .. $n + 1)) }) };
law '$_, $/ and $! may be parameters', triples-of(@ints, @ints, @ints, :n(20)), -> $a, $b, $c { my sub topic($x, $_, $y) { "$x $_ $y" ~ .succ }; my sub match($x, $/, $y) { "$x $<b> $y" }; my sub error($x, $!, $y) { "$x $! $y" }; $_ = 'mine'; ('$_' => same-str(topic($a, $b, $c), "$a $b $c" ~ $b.succ), '$/' => same-str(match($a, { :$b }, $c), "$a $b $c"), '$!' => same-str(error($a, $b, $c), "$a $b $c"), 'the own one' => same-str($_, 'mine')) };
# A random tree of arrays together with the text that f has to give for it.
sub a-tree($level, $deep) { my @kids = $deep ?? (^rnd(4)).map({ a-tree($level + 1, $deep - 1) }).eager !! (); my @tree = @kids.map(*[0]); ($@tree, $level ~ '[' ~ @kids.map(*[1]).join(' ') ~ ']') }
law 'a sub that calls itself from map keeps the parameters of each call', (^20).map({ a-tree(0, $_ % 5).item }).eager.List, -> @tree, $want { my sub f(@a, $i) { $i ~ "[{map { f($_, $i + 1) }, @a}]" }; same-str(f(@tree, 0), $want) };

# ---- arrays and hashes as arguments ----

law 'a scalar parameter holds the very array that was passed, and .list gives its items', int-lists(:n(40)), -> @l { my $ref; my sub keep($in) { $ref = $in }; my sub count($a) { my $n = 0; $n++ for $a.list; $n }; my $array = [|@l]; keep($array); $array.push(5); my $seen = $ref.elems; $ref[0] = 'new'; ('the same' => $ref === $array && equal($seen, @l + 1) && same-str($array[0], 'new'), '.list' => equal(count(@l.List), +@l) && equal(count([|@l]), +@l) && equal(count(@l.item), +@l)) };
law 'an array handed from sub to sub is the array of the caller, still writable', int-lists(:n(40)), -> @l { my sub three(@a) { @a.push: 1 }; my sub two(@a) { three(@a); @a.elems }; my sub one(@a) { two(@a) }; my @x = @l; my $n = one(@x); my $after = @x.elems; @x = 5, 6; @x.push: 7; equal($n, @l + 1) && equal($after, @l + 1) && alike(@x, [5, 6, 7]) };
law 'a typed array or hash passed to an optional parameter is used as it is', int-lists(:n(30)), -> @l { my sub list(Int @a?) { @a.push(42); @a }; my sub names(Int %h?) { %h<bar> = 42; %h }; my Int @a = @l; my Int %h = @l.map({ "k$_" => $_ }); my $n = %h.elems; my $same = list(@a) =:= @a && names(%h) =:= %h; ('the same' => $same, 'array' => alike(@a, Array[Int].new(|@l, 42)), 'hash' => equal(%h.elems, $n + 1) && equal(%h<bar>, 42), 'missing' => alike(list(), Array[Int].new(42)) && equal(names().elems, 1), 'of another type' => throws-a({ list(['a']) })) };
law 'a sequence, hyper or race too, is taken by an @ and by a Positional parameter as a list', (|int-lists(:n(8)), (1 .. 10).List, (1 .. 200).List).map(*.item).List, -> $l { my sub list(@a) { @a.List }; my sub positional(Positional $p) { $p.List }; my @all = |$l.list; so((&list, &positional).map(-> &f { alike(f(@all.Seq), @all.List) && alike(f(@all.hyper), @all.List) && alike(f(@all.race.map({ $_ }).hyper.map({ $_ }).Seq).sort.List, @all.sort.List) && alike(f(@all.race), @all.List) && alike(f(@all.map(* + 0)), @all.List) }).all) };
law 'a hash flattened with | gives names, whatever kind of hash', lists-of(<a b c d e>, :n(40), :max(5)), -> @k { my sub f(*%h) { %h }; my sub a(:$a, *%) { $a // 'none' }; my %plain = @k.map({ $_ => .ord }); my Int %typed = %plain; my %objects := :{ %plain }; my %of-str{Str} = %plain; my $a = %plain<a> // 'none'; my @all = (:%plain, :%typed, :%objects, :%of-str, map => Map.new(%plain)).map(-> $p { $p.key => alike(f(|$p.value), %plain) && alike(a(|$p.value), $a) }); @all.List };
my @enums = (1 .. 5).map(-> $n { EVAL "my enum E$n <{<a b c d e>.head($n)}>; ($n, (my \@x[E$n]), E$n.enums.elems)" }).eager.List;
law 'an enum as the shape of an array means as many elements as it has values', (|@enums.map({ (.[0], .[1].shape).item }), (2, (my @b[Bool]).shape).item).List, -> $n, $shape { equal($shape.elems, 1) && equal($shape[0], $n) };

# ---- slurpy parameters ----

law 'a slurpy array that is raw or copy holds the arguments; a change to the copy stays inside', int-lists(:n(40)), -> @l { my sub raw(*@a is raw) { @a.List }; my sub copy(*@a is copy) { @a.List }; my sub change(*@a is copy) { @a.push: 1; @a[0] = 'x'; @a = 7, |@a; @a.elems }; my @x = @l; ('raw' => alike(raw(|@l), @l.List) && alike(raw(@x), @l.List), 'copy' => alike(copy(|@l), @l.List) && alike(copy(@x), @l.List), 'changed' => equal(change(@x), @l + 2 - (@l ?? 0 !! 0)) && alike(@x, [|@l])) };
law 'a one-argument slurpy given an endless range stays lazy, alone or last', (0 .. 12).list, -> $n { my sub raw(+a) { a }; my sub list(+@a) { @a }; my sub after($x, :$y, +a) { a }; my sub flat-one(*@a) { @a }; my @want = 1 .. $n; ('alone' => alike(raw(1 .. *)[^$n].List, @want.List) && alike(list(1 .. *)[^$n].List, @want.List), 'last' => alike(after(0, :y, 1 .. *)[^$n].List, @want.List), 'lazy' => raw(1 .. *).is-lazy && list(1 .. *).is-lazy && flat-one(1 .. *).is-lazy) };
law 'the .gist of @_ with an endless list comes back, and shows its beginning', (0 .. 5).list, -> $k { my $g = { @_.gist }($k .. Inf); my $s = (sub (*@a) { @a.gist })($k .. Inf); $g.starts-with('[') && same-str($g, $s) && ($g.contains('...') || Mismatch.new(got => $g, want => 'a gist that ends in ...')) };
law 'a Seq through +a is gone after it was read once: X::Seq::Consumed', int-lists(:n(30)), -> @l { my sub f(+a) { a }; my @got; my $e = exception-of({ my \seq = f(@l.Seq); @got.push: $_ for seq; @got.push: $_ for seq }); ('the first time' => alike(@got, [|@l]), 'the second' => $e ~~ X::Seq::Consumed) };

# ---- captured types, return values ----

law 'a variable of a captured type has that type as its default, also when a value brought the type', (1, 'a', 2.5, 1e0, Int, Rat, True, Date, 1 .. 2, :a(1)).map(*.item).List, -> $v { my sub default(::T $x) { my T $t; $t.VAR.default }; my sub reset(::T \x) { my T $t; $t = x; $t = Nil; $t }; default($v) === $v.WHAT && reset($v) === $v.WHAT };
my subset Bar of Str:D where *.contains('Bar');
my class Foo { method Str { "Give the 'Bar'" } }
my sub ret(::T \t, $v --> T) { $v }
my sub coerced(::T \t, $v --> T:D()) { $v }
law 'a captured type as the return type may have a smiley, be a subset or coerce', (('ret', Int, 42, 42), ('ret', Int:D, 42, 42), ('ret', Int:U, Int, Int), ('ret', Rat(), '42.12', 42.12), ('ret', Int(), '7', 7), ('ret', Bar, 'A Barrish', 'A Barrish'), ('coerced', Int, '12', 12), ('coerced', Bar, Foo.new, "Give the 'Bar'")), -> $sub, \type, $v, $want { alike($sub eq 'ret' ?? ret(type, $v) !! coerced(type, $v), $want) };
law 'and refuses what does not fit', (('ret', Str, 42, X::TypeCheck::Return), ('ret', Rat:D, Rat, X::TypeCheck::Return), ('ret', Rat:U, 1.3, X::TypeCheck::Return), ('ret', Bar, 'something different', X::TypeCheck::Return), ('coerced', Bar, 13, X::Coerce::Impossible)), -> $sub, \type, $v, $error { throws-a({ $sub eq 'ret' ?? ret(type, $v) !! coerced(type, $v) }, $error) };
my @definite = '6', '"six"', '2.5', '0', 'True', 'Nil', 'pi';
my @definite-made = EVAL('(' ~ @definite.map({ "(sub (--> $_) \{ return }, sub (\$x --> $_) \{ return if \$x; 99 }, ($_,))" }).join(', ') ~ ')').eager.List;
law 'a bare return gives the value that the signature names', (^@definite).List, -> $i { my (&f, &g, $want) := @definite-made[$i]; f() === $want[0] && g(1) === $want[0] && g(0) === $want[0] };
law 'an array taken apart in a for loop is still in a container of its own', pairs-of(@ints, @ints), -> $p, $q { my @seen; for [$p, $q], [$q, $p] -> $a [$x, $y] { @seen.push: $a.VAR ~~ Scalar, $a.elems, $x, $y }; alike(@seen, [True, 2, $p, $q, True, 2, $q, $p]) };

done-laws;
