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

done-laws;
