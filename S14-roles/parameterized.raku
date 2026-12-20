# Laws behind roast/S14-roles/parameterized-basic.t, parameterized-type.t, parameter-subtyping.t, generic-subtyping.t
# and roast/S14-traits/package.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints   = flat small-ints(:max(10)), ints(:n(40));
my @values = flat @ints, strings(:n(40)), small-rats(:n(20)), True, 2.5e0;

# A class that does the roles given, which are known only when the program runs.
my $made = 0;
sub class-with(*@roles) { my \c = Metamodel::ClassHOW.new_type(name => "Made{++$made}"); c.^add_role($_) for @roles; c.^compose; c }

# A value parameter.
role Holds[$v] { has $.attr = $v; has $.fixed = 'f'; method v { $v }; method nested { { "<$v>" } } }
law 'a value given to a role is there in its methods, blocks and defaults', @values, -> $x { my \C = class-with(Holds[$x]); my $o = C.new; my $p = Holds[$x].new; my $m = 1 but Holds[$x];
    ('method' => same($o.v, $x), 'default' => same($o.attr, $x), 'block' => same-str($o.nested, "<$x>"), 'given' => C.new(attr => 'own').attr eq 'own', 'pun' => same($p.v, $x) && same($p.attr, $x), 'mixin' => same($m.v, $x) && same($m.attr, $x) && $m == 1) };
law 'two classes with two values do not mix them up', (|((1, 'BBQ'), ('BBQ', 1), (42, 100), (1, 'a'), (2, 'b')), |pairs-of(@values, @values)).List, -> $a, $b { my \A = class-with(Holds[$a]); my \B = class-with(Holds[$b]); my ($p, $q) = A.new, B.new; same($p.v, $a) && same($q.v, $b) && same($p.v, $a) && same($q.attr, $b) && same($p.attr, $a) };
law 'a class does the role of its value, and the role without one', pairs-of((1 .. 4).list, (1 .. 4).list), -> $a, $b { my \C = class-with(Holds[$a]); my $o = C.new; my $pun = Holds[$a].new; ('bare' => $o ~~ Holds && $pun ~~ Holds && $o.does(Holds), 'same value' => ($o ~~ Holds[$b]) === ($a == $b) && ($pun ~~ Holds[$b]) === ($a == $b) && ?$o.^does(Holds[$b]) === ($a == $b)) };
law 'the name of a parameterized role shows its arguments', (Int, Str, Array, Holds), -> \t { my role RN[::T] { }; my role Two[::A, ::B] { }; RN[t].^name eq "RN[{t.^name}]" && Two[t, Int].^name eq "Two[{t.^name},Int]" && RN[t] === RN[t] };
law 'a parameterized role as the argument of another', (Int, Str, Array, Holds), -> \t { my role RA[::T] { method t { T } }; my \in = RA[t]; RA[in].^name eq "RA[RA[{t.^name}]]" && RA[in] === RA[in] && RA[in].new.t === in };
law 'the same written in one expression',          (Int, Str, Array), -> \t { my $n = t.^name; my \r = EVAL 'role Nest[::T] { }; sub nest(\t) { Nest[Nest[t]] }; nest(' ~ $n ~ ')'; same-str(r.^name, "Nest[Nest[$n]]") };

# Choosing among roles of one name.
role Pick { method x { 0 } }
role Pick[Int $n where * < 0] { method x { 'negative' } }
role Pick[Int $n] { method x { "Int $n" } }
role Pick[Str $s] { method x { "Str $s" } }
role Pick[$a, $b] { method x { "two $a $b" } }
law 'the role is chosen by the number, type and value of the arguments', @values.grep(* ~~ Int | Str).list, -> $x { my \C = class-with(Pick[$x]); my \Two = class-with(Pick[$x, 1]); my \None = class-with(Pick); ('one argument' => same-str(C.x, $x ~~ Str ?? "Str $x" !! $x < 0 ?? 'negative' !! "Int $x"), 'two' => same-str(Two.x, "two $x 1"), 'none' => same(None.x, 0)) };
law 'no role of that shape is an error',           (1.5, 2e0, Any, [1]), -> $x { throws-a({ Pick[$x].new.x }) && throws-a({ Pick[1, 2, 3].new }) };
law 'by type, narrowest first',                    [1], -> $ { my class A { }; my class B is A { }; my role ByType[Str $] { method x { 'Str' } }; my role ByType[A $] { method x { 'A' } }; my role ByType[B $] { method x { 'B' } }; my role ByType[::T] { method x { 'any' } }; ByType['s'].x eq 'Str' && ByType[A].x eq 'A' && ByType[B].x eq 'B' && ByType[Pair].x eq 'any' };
law 'named parameters and defaults that use the ones before', pairs-of((-5 .. 5).list, (-5 .. 5).list), -> $a, $b { my role N[:$a = 1, :$b = $a * 2] { method foo { "$a/$b" } }; my \P = class-with(N[:$a]); my \Q = class-with(N[:$a, :$b]); my \D = class-with(N); P.foo eq "$a/{$a * 2}" && Q.foo eq "$a/$b" && D.foo eq '1/2' && P.foo eq "$a/{$a * 2}" };

# A type parameter.
role Box[::T] { has T $.v is rw; has T @.list is rw; method take(T $x) { $x }; method type { T }; method make { T.new }; method same-kind { Box[T] }; method ret($x --> T) { $x } }
law 'a type parameter is checked wherever it is used', (|((Int, 42), (Int, 'OH HAI'), (Str, 'OH HAI'), (Str, 42)), |pairs-of((Int, Str, Rat, Numeric, Cool, Bool, Num), @values)).List, -> \t, $x { my $ok = $x ~~ t; my $o = Box[t].new;
    ('parameter' => ?(try { $o.take($x); 1 }) === $ok, 'attribute' => ?(try { $o.v = $x; 1 }) === $ok, 'new' => ?(try { Box[t].new(v => $x); 1 }) === $ok, 'array' => ?(try { $o.list = $x, $x; 1 }) === $ok, 'return' => ?(try { $o.ret($x); 1 }) === $ok, 'itself' => $o.type === t, 'inside' => $o.same-kind === Box[t]) };
law 'two applications of one role give both sets of candidates', @values.grep(* ~~ Int | Str).list, -> $x { my role Both[::T] { multi method foo(T $v) { T.^name } }; my class C does Both[Str] does Both[Int] { }; same-str(C.foo($x), $x ~~ Str ?? 'Str' !! 'Int') };
law 'a role that passes its type on to another role', (Int, Str, Array), -> \t { my role In[::T] { method in { T } }; my role Out[::T] does In[T] { method out { T } }; my \C = class-with(Out[t]); C.in === t && C.out === t && C ~~ In[t] && C ~~ Out[t] && (t === Int || C !~~ In[Int]) };
law 'a type parameter can be done or inherited',   @values, -> $x { my role A { method a { $x } }; my class B { method b { $x } }; my role D[::T] does T { }; my role I[::T] is T { }; my class C does D[A] { }; my class E does I[B] { }; C ~~ A && same(C.a, $x) && E ~~ B && same(E.b, $x) && A !~~ D[A] };
law 'a default for a type parameter',              [1], -> $ { my role RD[::T = Int] { method t { T } }; RD.new.t === Int && RD[Str].new.t === Str };

# R[A] ~~ R[B] follows A ~~ B.
class C1 { }
class C2 is C1 { }
class C3 is C2 { }
class Other { }
my @types = (C1, C2, C3, Other, Any);
role V[::T] { }
role V[::T, ::U] { }
law 'R[A] ~~ R[B] exactly when A ~~ B',            (@types X @types).list, -> $p { my ($a, $b) = $p.list; my $want = $a ~~ $b; my \va = V[$a]; my \vb = V[$b]; ('one' => (V[$a] ~~ V[$b]) === $want, 'nested' => (V[va] ~~ V[vb]) === $want, 'bare' => V[$a] ~~ V && V[$a, $b] ~~ V && V[va] ~~ V, 'instance' => (V[$a].new ~~ V[$b]) === $want) };
law 'with two parameters both must match',         (|triples-of(@types, @types, (@types X @types).list, :n(150)), |((C1, C2, Other) X (C1, C2, Other) X ((C1, C2, Other) X (C1, C2, Other)))).list, -> $a, $b, $p { my ($c, $d) = $p.list; (V[$a, $b] ~~ V[$c, $d]) === ($a ~~ $c && $b ~~ $d) };
law 'typed arrays as arguments follow the type of their elements', [1], -> $ { my C2 @x; my C1 @y; my Other @z; my sub f(C1 @a) { 1 }; my $f = &f; my multi m(C1 @a) { 2 }; my multi m(@a) { 3 }; f(@x) == 1 && f(@y) == 1 && !(try $f(@z)) && m(@x) == 2 && m(@z) == 3 && !(try $f([])) };
law 'R of T is R[T]',                              (C1, C2, Other), -> \t { my sub one(V of C1 $x) { 1 }; my \in = V[t]; my $o = in.new; my $ok = t ~~ C1; ?(try one($o)) === $ok && ?(try { my V of C1 $v = $o; 1 }) === $ok && ?(try { my V of V of C1 $v = V[in].new; 1 }) === $ok };
law 'a narrower role may build on a wider one',    [1], -> $ { my role W[::T] { }; my role N[Cool ::T] does W[T] { }; N[Cool] ~~ W[Any] && N[Int] ~~ N[Cool] && N[Int] ~~ W[Int] };
law 'the same when the wider one has a bound too', [1], -> $ { EVAL 'my role W[Any ::T] { }; my role N[Cool ::T] does W[T] { }; N[Cool] ~~ W[Any] && N[Int] ~~ N[Cool] && N[Int] ~~ W[Int]' };

# A tree typed by its data.
role Tree[::T] { has T $.data; has @.kids; method sum { $!data + [+] @!kids.map(*.sum) }; method size { 1 + [+] @!kids.map(*.size) } }
law 'a recursive parameterized type',              int-lists(:n(40)).grep(*.elems).list, -> $l { my $t = Tree[Int].new(data => $l[0], kids => $l[1 .. *].map({ Tree[Int].new(data => $_) })); equal($t.sum, $l.sum) && equal($t.size, $l.elems) && throws-a({ Tree[Int].new(data => 'x') }) };
role Typed[::T] { has T $.data; has Typed[T] @.kids; method d { $!data } }
law 'a role that names itself with its parameter',  @ints, -> $x { my $t = Typed[Int].new(data => $x, kids => (Typed[Int].new(data => 1),)); equal($t.d, $x) && equal($t.kids[0].d, 1) && throws-a({ Typed[Int].new(data => 1, kids => (Typed[Str].new(data => 'x'),)) }) };

law 'a typed array chooses the candidate for the type of its elements or of their parent', [1], -> $ { my C2 @x; my C1 @y; my Other @z; my sub f(C1 @a) { 1 }; my multi m(C1 @a) { 2 }; my multi m(@a) { 3 }; ('one sub' => f(@x) == 1 && f(@y) == 1, 'child' => m(@x) == 2, 'same' => m(@y) == 2, 'other' => m(@z) == 3, 'no type' => m([]) == 3) };

done-laws;
