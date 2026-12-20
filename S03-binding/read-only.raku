# Laws behind roast/S03-binding/{ro,closure}.t, S02-names/{caller,pseudo-6d,pseudo-6e}.t, S04-declarations/my-6e.t and
# S13-syntax/aliasing.t: the operator ::=, which binds and makes the variable read-only.
# The programs are text, as an implementation without the operator cannot compile the file.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @few = (-3, 0, 1, 3, 5, 42);
law '$x ::= $y takes the value, and $x cannot be assigned to any more', pairs-of(@few, @few), -> $a, $b { alike(EVAL('my $x = $a; my $y = $b; $x ::= $y; my $took = $x; my $died = !(try { $x = 5; 1 }); ($took, $died, $x)'), ($b, True, $b)) };
law 'the same in a declaration', @few, -> $b { alike(EVAL('my $x ::= $b; my $died = !(try { $x = 5; 1 }); ($died, $x)'), (True, $b)) };
law 'the type of the variable still counts', @few, -> $a { alike(EVAL('my Int $x = $a; my Str $s; my Int $t ::= $x; (!(try { $s ::= $x; 1 }), $t)'), (True, $a)) };
law '@x ::= @y: the array cannot be bound again, its elements can be assigned', (<d e>, <a b c>, (1,), (3, 2, 1)), -> @l { alike(EVAL('my @x = <a b c>; my @y = @l; @x ::= @y; my $took = @x.join("|"); my $died = !(try { EVAL q[@x := <3 4 foo>]; 1 }); my $after = @x.join("|"); @x[@l.elems] = "k"; ($took, $died, $after, @x.join("|"))'), (@l.join('|'), True, @l.join('|'), (|@l, 'k').join('|'))) };
law 'a block bound with ::= to a name with & is called by that name', @few, -> $n { alike(EVAL('my &foo ::= { "foo" }; my &one ::= { $^a }; my &plus ::= { $^a + 5 }; (foo, foo(), one($n), (one $n), plus($n))'), ('foo', 'foo', $n, $n, $n + 5)) };
law 'names without a sigil can be bound this way', pairs-of(@few, @few), -> $a, $b { alike(EVAL('my \a ::= $a; my (\b, \c) ::= $a, $b; (a, b, c, !(try { EVAL q[a = 1]; 1 }))'), ($a, $a, $b, True)) };
law 'a variable of the caller bound with ::= cannot be changed from the sub', @few, -> $n { alike(EVAL('my sub modify { $CALLER::foo++; "success" }; my $foo is dynamic ::= $n; my $r = try modify(); ($r // "refused", $foo)'), ('refused', $n)) };
my @ways = ('$MY::z ::= $y', 'MY::.{q[$z]} ::= $y', '$LEXICAL::z ::= $y', 'LEXICAL::.{q[$z]} ::= $y');
law 'so through MY:: and LEXICAL::, by name and by key', (@ways X @few).map(*.List).List, -> $way, $n { alike(EVAL("my \$z = 1; my \$y = \$n; $way; my \$took = \$z; (\$took, !(try \{ \$z = 5; 1 }), \$z)"), ($n, True, $n)) };
law '&bar in a class is its method bar, which ::= gives another name', @few, -> $n { alike(EVAL('my class Foo { has $.n; method bar { $!n }; method bar-ref { &bar }; our &baz ::= &bar }; my $o = Foo.new(:$n); my &m = $o.bar-ref; ($o.&m, $o.baz)'), ($n, $n)) };

done-laws;
