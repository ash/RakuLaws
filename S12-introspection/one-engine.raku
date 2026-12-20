# Laws behind roast/S12-introspection/{attributes,methods}.t: .^attributes(:tree), .^methods(:tree) and .^methods(:private).
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my class A { has Str $.a = 'x'; method foo($p) { }; multi method bar($x) { }; multi method bar($x, $y) { }; method !pa { } }
my class B is A { has Int $!b = 42; method foo($p) of Num { }; method !pb { } }
my class C is A { }
my class D is B is C { has $.c is rw; multi method bar($a, $b, $c) { }; method foo($p) { }; method !pd { } }
my class E is D { }
my @own = (A, ('$!a',), <a bar foo>, ('!pa',)), (B, ('$!b',), ('foo',), ('!pb',)), (C, (), (), ()), (D, ('$!c',), <bar c foo>, ('!pd',)), (E, (), (), ());
my @private = @own.map({ |.[3] });
my sub visible(@m) { @m.grep({ $_ !~~ Positional }).map(*.name).grep(* !(elem) <BUILDALL POPULATE>).sort.List }
law '.^attributes(:tree): the attributes of the class itself, then an Array for each parent, made the same way', @own, -> \c, @a, @m, @p { my @t = c.^attributes(:tree); my @parents = c.^parents(:local).grep(* !=== Any);
    ('its own' => alike(@t.grep({ $_ !~~ Positional }).map(*.name).List, @a), 'parents' => !@parents || @t.grep(Array).elems == @parents && so (@t.grep(Array) Z @parents).map(-> ($x, $p) { $x.gist eq $p.^attributes(:tree).Array.gist }).all) };
law '.^methods(:tree) does the same with the methods', @own, -> \c, @a, @m, @p { my @t = c.^methods(:tree); my @parents = c.^parents(:local).grep(* !=== Any);
    ('its own' => alike(visible(@t), @m), 'parents' => !@parents || @t.grep(Array).elems == @parents && so (@t.grep(Array) Z @parents).map(-> ($x, $p) { $x.gist eq $p.^methods(:tree).Array.gist }).all) };
law '.^methods(:private) has the private methods too, those of the class with :local, those of its parents without', @own, -> \c, @a, @m, @p { my @all = c.^mro.map(-> \k { |@own.grep({ .[0] === k }).map({ |.[3] }) }).sort.List;
    (':local' => alike(c.^methods(:local, :private).map(*.name).grep(*.starts-with('!')).sort.List, @p), 'all' => alike(c.^methods(:private).map(*.name).grep(* (elem) @private).sort.List, @all.List)) };

done-laws;
