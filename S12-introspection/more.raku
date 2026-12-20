# Laws behind roast/S12-introspection/WHAT.t, attributes.t, methods.t, parents.t and meta-class.t: containers written with `of`,
# the trees of parents, and what the core types list.
# Not covered: .^attributes(:tree), .^methods(:tree) and .^methods(:private), which Rakudo does not have.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @types = <Int Str Rat Num Bool Date Any Pair>;

my $before = 'my T $s; my T @a; my T %h; my T %k{Str}; ($s.WHAT, @a.WHAT, @a[0].WHAT, %h.WHAT, %h<a>.WHAT, %k.WHAT, %k<a>.WHAT)';
my $after  = 'my $s of T; my @a of T; my %h of T; my %k{Str} of T; ($s.WHAT, @a.WHAT, @a[0].WHAT, %h.WHAT, %h<a>.WHAT, %k.WHAT, %k<a>.WHAT)';
law 'T $x and $x of T declare the same container, and an element not set is T', @types, -> $t { my \t = ::($t); my @before = EVAL $before.subst('T ', "$t ", :g); my @after = EVAL $after.subst(/ 'T' <?before ';'> /, $t, :g); my @want = t, Array[t], t, Hash[t], t, Hash[t, Str], t;
    ('before' => so((^7).map({ @before[$_] === @want[$_] }).all), 'after' => so((^7).map({ @after[$_] === @want[$_] }).all), 'same' => so((^7).map({ @after[$_] === @before[$_] }).all)) };
law 'Array.new, Hash.new and List.new are of that type, and what they do not hold is Any', (0 .. 9).list, -> $i { my $a = Array.new; my $h = Hash.new; ('types' => $a.WHAT === Array && $h.WHAT === Hash && List.new.WHAT === List, 'elements' => $a[$i].WHAT === Any && $h{$i}.WHAT === Any, 'still empty' => !$a && !$h) };
law 'a child of Hash with a value and a key type', (@types X <Int Str Rat>).List, -> ($v, $k) { my class H is Hash { }; my \v = ::($v); my \k = ::($k); my $h = H[v, k].new; my %want = Int => 5, Str => 's', Rat => 1.5;
    ('type' => $h.WHAT === H[v, k] && $h ~~ H, 'element' => $h{%want{$k}}.WHAT === v, 'key' => $h.keyof === k && $h.of === v) };
law 'a shaped array attribute keeps its shape',    (1 .. 9).list, -> $n { my ($a, $b) = EVAL "(class \{ has \@.a[$n]; has \@.m[$n;3] \}).new(a => (1 .. $n)) andthen (.a.shape, .m.shape)"; alike($a.List, ($n,)) && alike($b.List, ($n, 3)) };
law 'name, version, authority and api of a module, a class, a role and a grammar', (<module class role grammar> X ('1.2.3', '0.1', '6')).List, -> ($kind, $v) { my $n = "Named{$kind}{$v.trans('.' => '_')}"; my \m = EVAL "my $kind {$n}:ver<$v>:auth<me:$kind>:api<2> \{ \}; $n";
    ('name' => same-str(m.^name, $n), 'ver' => alike(m.^ver, Version.new($v)), 'auth' => same-str(m.^auth, "me:$kind"), 'api' => same-str(~m.^api, '2')) };

# A hierarchy of classes, and what its trees are.
class A { method ma { } }
class B is A { method mb { } }
class B2 { }
class C is A is B2 { method mc { } }
class D is B is C { method md { } }
class E is D { }
class M is Mu { }
# A type and the tree of its parents, worked out from :local; one parent may stand alone or in a list of one.
sub tree(Mu \t) { t.^parents(:local).map(-> Mu \p { (p.^name, tree(p)) }).List }
sub plain(Mu $x) { $x.defined && $x ~~ Positional ?? do { my @p = $x.list.map({ plain($_) }).grep(*.chars); @p == 1 ?? @p[0] !! @p ?? "({@p.join(' ')})" !! '' } !! $x ~~ Str ?? $x !! $x.^name }
law '.^parents(:tree) nests the parents of each parent', (A, B, C, D, E, Int, Str, Array, Grammar, Exception), -> \t { my @given = t.^parents(:tree); my @again = (try t.new.^parents(:tree)) // @given;
    ('the tree' => same-str(plain(t.^parents(:tree)), plain(tree(t))), 'an instance' => same-str(plain(@again), plain(@given)), 'two parents, two lists' => t !=:= C && t !=:= D || @given.elems == 2 && so(@given.map(*[0].^name).List eqv t.^parents(:local).map(*.^name).List)) };
law 'D is B is C: written out',                    (1,), -> $ { same-str(plain(D.^parents(:tree)), '((B (A (Any Mu))) (C ((A (Any Mu)) (B2 (Any Mu)))))') };
law 'Mu has no parents, in any form; a class that is Mu has one', (1,), -> $ { ('Mu' => equal(Mu.^parents.elems, 0) && equal(Mu.^parents(:local).elems, 0) && equal(Mu.^parents(:all).elems, 0) && equal(Mu.^parents(:tree).elems, 0), 'is Mu' => equal(M.^parents(:local).elems, 1) && M.^parents(:local)[0] =:= Mu) };
law 'the core types and their values list methods, and more of them further up', (List => (1, 2), Str => 'x', Int => 5, Hash => %(), Rat => 1.5, Array => [1]).map({ (::(.key), .value) }).List, -> \t, $v {
    ('type' => t.^methods.elems > 0, 'value' => equal($v.^methods.elems, t.^methods.elems), ':all' => t.^methods(:all).elems > Any.^methods(:all).elems > Mu.^methods.elems, 'names' => so(t.^methods.map(*.name.chars).all) || t.^methods.grep(*.name).elems > 0, '.raku' => D.^methods.raku.chars > 0) };
law 'accessors and methods are listed in the order of the declaration', lists-of(<bar baz antler quux dog cat>, :n(8), :max(6)).map({ .unique.List }).grep(*.elems).List, -> $l { my $has = $l.map({ "has \$.$_;" }).join(' '); my $methods = $l.map({ "method $_ \{ \}" }).join('; ');
    my &names = -> \c { c.^methods(:local).map(*.name).grep($l.any).List }; ('accessors' => alike(names(EVAL "my class \{ $has \}"), $l.List), 'methods' => alike(names(EVAL "my class \{ $methods \}"), $l.List)) };

done-laws;
