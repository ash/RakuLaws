# Laws behind roast/S12-introspection/WHAT.t, attributes.t, can.t, definite.t, meta-class.t, methods.t and roles.t
# and roast/S12-methods/what.t and how.t (parents.t is in S12-class/mro.raku)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @values = flat ints(:n(30)), strings(:n(30)), small-rats(:n(15)), 2.5e0, True, 1i, (1, 2), [1, 2], { a => 1 }, (1 .. 3), (a => 1), set(1, 2), { $_ }, / a /;
my @types  = (Int, Str, Num, Rat, Complex, Bool, Array, Hash, List, Map, Range, Pair, Set, Bag, Mix, Sub, Method, Block, Regex, Match, Date, Grammar, Any, Mu, Cool);

# WHAT, DEFINITE, HOW, WHO.
law 'WHAT as a method, as a sub, and of itself',    @values, -> $x { ('sub' => WHAT($x) === $x.WHAT, 'itself' => $x.WHAT.WHAT === $x.WHAT, 'undefined' => !$x.WHAT.defined, 'match' => $x ~~ $x.WHAT, 'name' => same-str($x.WHAT.^name, $x.^name), 'gist' => same-str($x.WHAT.gist, "({$x.^name})")) };
law 'DEFINITE tells an instance from a type object, whatever the class says', @values, -> $x { my class Odd { method DEFINITE { 'own' }; method WHAT { 'own' }; method defined { False } }; my $o = Odd.new;
    ('value' => $x.DEFINITE === True, 'type' => $x.WHAT.DEFINITE === False, 'own methods are for quoted calls' => $o.DEFINITE === True && Odd.DEFINITE === False && $o.WHAT === Odd, 'quoted' => $o."DEFINITE"() eq 'own' && $o."WHAT"() eq 'own', 'defined' => !$o.defined) };
law 'a type object has .DEFINITE false, .defined false', @types, -> \t { t.DEFINITE === False && t.defined === False && t.WHAT === t };
law 'the meta-object called directly is .^',        @types, -> \t { t.HOW.name(t) eq t.^name && t.HOW.can(t, 'gist').elems == t.^can('gist').elems && t.HOW.isa(t, Mu) && t.^isa(t) && HOW(t) =:= t.HOW };
law 'the metamethods of a value are those of its type', @values, -> $x { my \t = $x.WHAT; $x.HOW === t.HOW && $x.^mro eqv t.^mro && $x.^can('raku').elems == t.^can('raku').elems };
law 'a container takes no part: its default is the type it holds', [1], -> $ { my $s; my Int $i; my @a; my Int @i; my %h; my Str %s; my Int %k{Str};
    ('$' => $s.WHAT === Any && $i.WHAT === Int, '@' => @a.WHAT === Array && @a[0].WHAT === Any && @i.WHAT === Array[Int] && @i[3].WHAT === Int, '%' => %h.WHAT === Hash && %h<x>.WHAT === Any && %s.WHAT === Hash[Str] && %s<x>.WHAT === Str, 'keys' => %k.WHAT === Hash[Int, Str] && %k<a>.WHAT === Int, 'new' => Array[Int].new[0].WHAT === Int && Hash[Int].new<a>.WHAT === Int) };
law 'a parameterized child of Array or Hash',       (Int, Str, Rat), -> \t { my class A is Array { }; my class H is Hash { }; A[t].new.WHAT === A[t] && A[t].new[0].WHAT === t && H[t].new.WHAT === H[t] && H[t].new<a>.WHAT === t && A.new.WHAT === A && A.new[0].WHAT === Any };

# A class made of known parts: what introspection lists is what was declared.
class Base { has $.b1; has Str $.b2 = 'two'; has $!b3 = 3; method bm { 'bm' }; method both { 'Base' }; method !secret { }; submethod only-base { } }
class Derived is Base { has Int $.d1 is rw = 10; has @.d2; has %!d3; method dm($x, :$named --> Str) { ~$x }; method both { 'Derived' }; multi method mm(Int $) { }; multi method mm(Str $) { } }
my %attribute = 'b1' => ('$!b1', True, False, Mu), 'b2' => ('$!b2', True, False, Str), 'b3' => ('$!b3', False, False, Mu), 'd1' => ('$!d1', True, True, Int), 'd2' => ('@!d2', True, False, Positional), 'd3' => ('%!d3', False, False, Associative);
law '.^attributes lists the attributes, the class before its parent', [1], -> $ {
    ('all' => alike(Derived.^attributes.map(*.name).List, <$!d1 @!d2 %!d3 $!b1 $!b2 $!b3>), 'local' => alike(Derived.^attributes(:local).map(*.name).List, <$!d1 @!d2 %!d3>), 'instance' => alike(Derived.new.^attributes.map(*.name).List, Derived.^attributes.map(*.name).List)) };
law 'an Attribute tells its name, type, accessor and rw', %attribute.keys.sort.list, -> $n { my ($name, $accessor, $rw, $type) = %attribute{$n}.list; my $a = Derived.^attributes.first(*.name eq $name);
    ('type' => $a.type === $type || $a.type.^name eq $type.^name, 'accessor' => ?$a.has_accessor === $accessor, 'rw' => ?$a.rw === $rw, 'readonly' => ?$a.readonly === !$rw, 'package' => $a.package === ($n.starts-with('b') ?? Base !! Derived), 'ACCEPTS' => $a ~~ Attribute) };
law 'get_value and set_value read and write through the attribute', pairs-of(@values, @values), -> $x, $y { my $o = Derived.new(b1 => $x); my $a = Derived.^attributes.first(*.name eq '$!b1'); my $was = $a.get_value($o); $a.set_value($o, $y); $was === $x && $o.b1 === $y };
law '.^methods lists the methods, the class before its parent', [1], -> $ { my $names = -> @m { @m.map(*.name).grep(* ne 'BUILDALL' | 'POPULATE' | 'only-base').List };
    ('local' => alike($names(Derived.^methods(:local)).sort.List, <both d1 d2 dm mm>.sort.List), 'all' => alike($names(Derived.^methods).sort.List, <both d1 d2 dm mm b1 b2 bm both>.sort.List), 'child first' => Derived.^methods.first(*.name eq 'both')(Derived) eq 'Derived', 'private' => !Base.^methods(:local).map(*.name).grep('!secret'), 'dispatcher' => Derived.^lookup('mm').is_dispatcher && !Derived.^lookup('dm').is_dispatcher && Derived.^lookup('mm').candidates.elems == 2) };
law 'every method listed can be found by its name', (Derived, Base, Int, Str, List, Pair, Range), -> \t { my @names = t.^methods(:local).map(*.name).grep({ !.starts-with('!') && .chars }); alike(@names.grep({ !t.^can($_) || !t.^lookup($_).defined }).List, ()) };
law '.can, .^can, .^lookup and .^find_method agree on a name', pairs-of((Derived, Base, Int, Str, Array, Hash), <dm bm both b1 b3 only-base abs chars push keys gist nosuch>), -> \t, $n { my $has = ?t.^can($n);
    ('can' => ?t.can($n) === $has, 'instance' => t === Derived | Base ?? ?t.new.can($n) === $has !! True, 'find_method' => t.^find_method($n).defined === $has, 'lookup' => !$has || t.^lookup($n).defined, 'type' => t.can($n) ~~ Positional) };
law 'what .^can returns can be called with the invocant', strings(:n(40)), -> $s { my $o = Derived.new; same-str($s.^can('flip')[0]($s), $s.flip) && same-str(Derived.^can('both').map({ $_($o) }).join(' '), 'Derived Base') && same-str($o.^lookup('dm')($o, $s), $s) };
law 'a Method tells its name, signature and return type', [1], -> $ { my $m = Derived.^lookup('dm'); ('name' => $m.name eq 'dm', 'type' => $m ~~ Method, 'returns' => $m.returns === Str, 'parameters' => alike($m.signature.params.map(*.name).grep(*.defined).grep(*.chars)[^3].List, ('$x', '$named', '%_')) || $m.signature.params.elems == 4, 'arity' => $m.arity == 2 && $m.count == 2) };
law 'a submethod is found on its class and not on the child', [1], -> $ { ?Base.^can('only-base') && !Derived.^can('only-base') && ?Base.can('only-base') && !Derived.new.can('only-base') };

# Version, authority, name.
law 'the name, version and authority given are the ones told', (^20).map({ (rnd(9), rnd(20), rnd(5)).join('.') }).list, -> $v { use MONKEY-SEE-NO-EVAL; my $c = EVAL "my class Versioned{$v.trans('.' => '_')}:ver<$v>:auth<me:$v> \{ \}; Versioned{$v.trans('.' => '_')}"; $c.^ver === Version.new($v) && $c.^auth eq "me:$v" && $c.^name eq "Versioned{$v.trans('.' => '_')}" };

# Roles.
role R1 { method r1 { 1 } }
role R2 does R1 { method r2 { 2 } }
role R3[::T] { method r3 { T } }
class C1 does R2 { }
class C2 is C1 does R3[Int] { }
law '.^roles lists the roles done, also through a role or a parent', [1], -> $ { my $names = -> @r { @r.map(*.^name).sort.List };
    ('direct and through R2' => alike($names(C1.^roles), <R1 R2>), 'not transitive' => alike($names(C1.^roles(:!transitive)), ('R2',)), 'inherited' => alike($names(C2.^roles), ('R1', 'R2', 'R3[Int]')), 'local' => alike($names(C2.^roles(:local)), ('R3[Int]',)), 'of a role' => alike($names(R2.^roles), ('R1',)) && !R1.^roles, 'of a pun' => alike($names(R2.new.^roles), <R1 R2>)) };
law 'does, ~~ and .^does hold for every role listed, and no other', pairs-of((C1, C2), (R1, R2, R3, R3[Int], R3[Str], Positional), :n(60)), -> \t, \r { my $want = r === R1 || r === R2 || (t === C2 && (r === R3 || r === R3[Int])); ('~~' => (t ~~ r) === $want, '.^does' => ?t.^does(r) === $want, '.does' => ?t.does(r) === $want, 'instance' => (t.new ~~ r) === $want && ?t.new.does(r) === $want, 'isa' => !t.isa(r)) };

table 'core-attributes-roles', (Int, Str, Num, Rat, Array, Hash, List, Map, Range, Pair, Set, Bag, Mix, Seq, Bool, Buf, IO::Path, Date, DateTime), -> \t { t.^roles.map(*.^name).sort.join(' ') };
done-laws;
