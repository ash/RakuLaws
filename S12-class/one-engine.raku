# Laws behind roast/S12-class/{augment-supersede,open_closed}.t: supersede class, and which classes can be augmented.
# The programs are text, as an implementation without one form cannot compile the file.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

law 'supersede class puts a class in the place of one: the old methods are gone', (1, 42, 'a'), -> $v { alike(EVAL('use MONKEY-TYPING; my class Bar { method c { "called Bar.c" } }; supersede class Bar { method d { $v } }; my $o = Bar.new; ($o.d, ?$o.^can("c"), ?(try { $o.c; 1 }))'), ($v, False, False)) };
law 'a class that is open can be augmented without a pragma', ('is open', 'is open is rw'), -> $t { alike(EVAL("my class Bar $t \{ method c \{ 'Bar.c' } }; augment class Bar \{ method d \{ 'Bar.d' } }; my \$o = Bar.new; (\$o.c, \$o.d)"), ('Bar.c', 'Bar.d')) };
law 'use class :open opens the classes after it, and use class :open<Qux> that one', (':open', ':open<Qux>'), -> $how { alike(EVAL("use class $how; my class Qux \{ method g \{ 'Qux.g' } }; \{ augment class Qux \{ method h \{ 'Qux.h' } } }; my \$o = Qux.new; (\$o.g, \$o.h)"), ('Qux.g', 'Qux.h')) };
law 'use oo :closed :final closes them, even with the pragma for augment', (':closed :final', ':closed'), -> $how { alike(EVAL("use oo $how; my class Foo \{ method a \{ 'Foo.a' } }; my \$died = !(try \{ EVAL q[use MONKEY-TYPING; augment class Foo \{ method b \{ 'Foo.b' } }]; 1 }); (Foo.new.a, \$died, ?Foo.^can('b'))"), ('Foo.a', True, False)) };

done-laws;
