# Laws behind roast/S12-introspection/walk.t
# Not covered: the orders :super, :breadth, :ascendant, :descendant and :preorder, and :roles.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

class A { method m { 'A' }; submethod s { 'a' }; method args(|c) { 'A' ~ c.list.join(',') } }
class B { method m { 'B' }; submethod s { 'b' } }
class C is A is B { method m { 'C' }; submethod s { 'c' }; method only { 'only C' } }
class D is A { method m { 'D' }; method args(|c) { 'D' ~ c.list.join(',') } }
class E is C is D { method m { 'E' }; submethod s { 'e' } }
my @classes = (A, B, C, D, E);

law 'WALK finds the methods of a name in the order of the mro', @classes, -> \t { my $o = t.new; my @order = t.^mro.map(*.^name).grep({ $_ ne 'Any' && $_ ne 'Mu' });
    ('canonical' => alike($o.WALK(:name<m>, :canonical).map({ $_($o) }).List, @order.List), 'default' => alike($o.WALK(:name<m>).map({ $_($o) }).List, @order.List), 'submethods' => alike($o.WALK(:name<s>).map({ $_($o) }).List, @order.grep({ $_ ne 'D' }).map(*.lc).List), 'positional' => alike($o.WALK('m').map({ $_($o) }).List, @order.List)) };
law 'invoking the list calls each method with the arguments', pairs-of(@classes, int-lists(:n(40))), -> \t, $l { my $o = t.new; my @who = t.^mro.map(*.^name).grep({ $_ eq 'A' | 'D' });
    ('invoke' => alike($o.WALK('args').invoke(|$l).List, @who.map({ $_ ~ $l.join(',') }).List), 'call' => alike($o.WALK('args')(|$l).List, $o.WALK('args').invoke(|$l).List), 'reverse' => alike($o.WALK('args').reverse.invoke(|$l).List, @who.reverse.map({ $_ ~ $l.join(',') }).List)) };
law ':omit leaves classes out, :include keeps only those asked for', @classes, -> \t { my $o = t.new; my @all = $o.WALK('m').map({ $_($o) }).List;
    ('omit' => alike($o.WALK(:name<m>, :omit({ .^can('only') })).map({ $_($o) }).List, @all.grep({ $_ ne 'C' && $_ ne 'E' }).List), 'include' => alike($o.WALK(:name<m>, :include({ .^name eq 'A' | 'D' })).map({ $_($o) }).List, @all.grep('A' | 'D').List)) };
law 'a name nobody has gives an empty list',         @classes, -> \t { t.new.WALK('nosuch').elems == 0 && t.new.WALK('nosuch').invoke.elems == 0 };
law 'WALK of a name, then called, is .*',                    @classes, -> \t { my $o = t.new; alike($o.WALK('m')().List, $o.*m.List) };

# The other orders, from the parents that each class names.
sub parents-of(\t) { t.^parents(:local).grep({ .^name.chars == 1 }).List }
sub preorder(\t)  { (t.^name, |parents-of(t).map({ |preorder($_) })).unique.List }
sub postorder(\t) { (|parents-of(t).map({ |postorder($_) }), t.^name).unique.List }
sub breadth(\t)   { my @q = t; my @out; while @q { my \c = @q.shift; @out.push(c.^name); @q.append(parents-of(c)) }; @out.unique.List }
law 'WALK in the orders :super, :breadth, :descendant, :ascendant and :preorder', @classes, -> \t { my $o = t.new; my &order = -> @c { @c.map({ $_($o) }).List };
    (':super' => alike(order($o.WALK(:name<m>, :super)), parents-of(t).map(*.^name).List), ':breadth' => alike(order($o.WALK(:name<m>, :breadth)), breadth(t)), ':descendant' => alike(order($o.WALK(:name<m>, :descendant)), postorder(t)),
     ':ascendant' => alike(order($o.WALK(:name<m>, :ascendant)), preorder(t)), ':preorder' => alike(order($o.WALK(:name<m>, :preorder)), preorder(t))) };
law 'WALK(...).quiet gives a Failure where a method refuses the arguments, without it the error is thrown', ints(:n(20)), -> $x { my class P { submethod s(Str:D $v) { "[$v]" } }; my class K is P { submethod s(Int:D $v) { $v * 2 } }; my $o = K.new; my @r = $o.WALK('s').quiet.invoke($x); my @s = $o.WALK('s').quiet.invoke("$x"); my @e = (@r[1], @s[0]).map({ $_ ~~ Failure ?? .exception !! $_ }); .so for |@r, |@s;
    ('thrown' => throws-a({ $o.WALK('s')($x).raku }, X::TypeCheck::Binding), 'elems' => equal(@r.elems, 2), 'values' => equal(@r[0], 2 * $x) && same-str(@s[1], "[$x]"), 'failures' => @r[1] ~~ Failure && @s[0] ~~ Failure, 'of the binding' => so(@e.all ~~ X::TypeCheck::Binding)) };
role WR1 { submethod sm { 'R1' }; method m { 'r1' } }
role WR2 { submethod sm { 'R2' }; method m { 'r2' } }
class WC1 does WR1 { submethod sm { 'C1' }; method m { 'c1' } }
class WC2 is WC1 does WR2 { submethod sm { 'C2' }; method m { 'c2' } }
law 'WALK with :roles also finds the submethods of the roles, but not their methods', (1,), -> $ { my $o = WC2.new; ('submethods' => alike($o.WALK('sm', :roles)().List, <C2 R2 C1 R1>), 'methods' => alike($o.WALK('m', :roles)().List, <c2 c1>), 'without :roles' => alike($o.WALK('sm')().List, <C2 C1>)) };
law 'the methods of a walk are called one at a time, as their results are asked for', (2 .. 7).list, -> $n { my @called; my \c = Metamodel::ClassHOW.new_type(name => "W0-$n"); c.^add_method('foo', method { @called.push(0); 0 }); c.^compose; my $top := c;
    for 1 ..^ $n -> $i { my \k = Metamodel::ClassHOW.new_type(name => "W$i-$n"); k.^add_parent($top); k.^add_method('foo', method { @called.push($i); $i }); k.^compose; $top := k }
    my $steps = 0; my $right = True; for $top.new.WALK('foo')() -> $r { $steps++; $right &&= @called.elems == $steps && $r == $n - $steps }; $right && equal($steps, $n) && alike(@called.List, (^$n).reverse.List) };

class MA { }; class MB { method mix(|c) { 'B' ~ c.raku } }; class MC is MA is MB { }; class MD is MA { submethod mix(|c) { 'D' ~ c.raku } }; class ME is MC is MD { }
law 'invoke and the direct call give the result of every method, or of every submethod, in the order of the mro, and reversed', @classes, -> \t { my $o = t.new; my @m = t.^mro.map(*.^name).grep(@classes.map(*.^name).any); my @s = @m.grep(* ne 'D').map(*.lc);
    ('methods' => alike($o.WALK(:name<m>).invoke.List, @m.List) && alike($o.WALK(:name<m>)().List, @m.List), 'submethods' => alike($o.WALK(:name<s>).invoke.List, @s.List) && alike($o.WALK(:name<s>)().List, @s.List), 'reverse' => alike($o.WALK(:name<s>).reverse.invoke.List, @s.reverse.List) && alike($o.WALK(:name<m>).reverse.invoke.List, @m.reverse.List), 'the list' => $o.WALK(:name<m>).^name eq 'WalkList') };
law 'a walk over a method of one class and a submethod of another gives the arguments to both', (\(42, 'the answer'), \(), \(1, :named), \('x', 2.5)), -> $c { my $want = $c.raku; alike(ME.new.WALK('mix')(|$c).List, ("D$want", "B$want")) && alike(MD.new.WALK('mix')(|$c).List, ("D$want",)) && alike(MC.new.WALK('mix')(|$c).List, ("B$want",)) };

done-laws;
