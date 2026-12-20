# Laws behind roast/S02-names-vars/names.t, S02-names/{our,pseudo-6d,pseudo-6e,symbolic-deref}.t and S02-magicals/env.t:
# $::{...}, OUR::c(), $?MY::q, packages with a computed name, DYNAMIC::, and a variable imported from PROCESS.
# The programs are text, as an implementation without one form cannot compile the file.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @few = (-3, 0, 1, 2.16, 42, 'a text');
law '$::{"bear"} and $::<bear> are $bear, as ::<$bear> is', @few, -> $v { alike(EVAL('my $bear = $v; ($::{"bear"}, $::<bear>, ::{q[$bear]}, ::<$bear>)'), ($v xx 4).List) };
law 'a variable declared as $::<...> may have any characters in its name', (('!@#$', '+-*', 'two words', '1') X @few).map(*.List).List, -> $name, $v { alike(EVAL("my \$::<$name> = \$v; (\$::\{'$name'}, ::\{'\$$name'}, \$::<$name>, ::<\$$name>)"), ($v xx 4).List) };
law 'OUR::c() is the sub of the package, whatever c is in the scope', <a b c>, -> $c { alike(EVAL("my enum LookA <a b c>; EVAL 'our sub $c \{ \"sub $c\" }'; (OUR::$c\(), +$c)"), ("sub $c", <a b c>.first($c, :k))) };
law 'a constant with the twigil ? is found as $?MY::q and by its key', (<MY LEXICAL> X @few).map(*.List).List, -> $p, $v { my $w = $v.raku; alike(EVAL("my constant \$?q = $w; (\$?{$p}::q, {$p}::.\{'\$?q'}, \$?q)"), ($v xx 3).List) };
law '&MY::say is the built-in sub as well', <say put print sin>, -> $n { EVAL("\&MY::$n === \&$n") };
law 'a package behind a computed name is made by an assignment and by a binding', (<= :=> X @few).map(*.List).List, -> $op, $v { state $n = 0; $n++; alike(EVAL("my \$our = 'OUR'; \$::(\$our)::LookB{$n}::x $op \$v; (::(\$our)::LookB{$n}.WHO.<\$x>, \$OUR::LookB{$n}::x)"), ($v, $v)) };
law 'and can be bound to a class, whose variables it then has', @few, -> $v { state $n = 0; $n++; my $w = $v.raku; alike(EVAL("my \$our = 'OUR'; ::(\$our)::LookC$n := class \{ our \$x = $w; }; \$::(\$our)::LookC{$n}::x"), $v) };
law '$*DYNAMIC::x is $*x, wherever it was declared, and undefined when it was not', @few, -> $v { alike(EVAL('my $*x80 = $v; my sub inner { $*DYNAMIC::x80 }; $GLOBAL::x86 = $v; (inner(), $*DYNAMIC::x86, $*DYNAMIC::x82.defined)'), ($v, $v, False)) };
law 'a dynamic variable can be bound through DYNAMIC::, by name and by a computed package', (('$*DYNAMIC::x80 := $y', '::("DYNAMIC")::(q[$*x80]) := $y', 'DYNAMIC::.{q[$*x80]} := $y') X @few).map(*.List).List, -> $way, $v { alike(EVAL("my \$*x80 = 82; my \$y = \$v; $way; my \$is = \$*x80 =:= \$y; \$y = 7; (\$is, \$*x80)"), (True, 7)) };
law 'a sub declared in GLOBAL is found by ::("&*name")', @few, -> $v { state $n = 0; $n++; my $w = $v.raku; alike(EVAL("sub GLOBAL::look-d$n \{ $w }; ::('&*look-d$n')()"), $v) };
law 'import PROCESS <%ENV> brings the environment in under its plain name', [1], -> $ { alike(EVAL('import PROCESS <%ENV>; (%ENV.elems, %ENV<PATH>)'), (%*ENV.elems, %*ENV<PATH>)) };
# the version 6.d: MY:: there looks outwards; under 6.e it stays in the block, and LEXICAL:: looks outwards
law 'under 6.d MY:: in a block finds the variables and classes around it, by name and by key', @few, -> $v { my $w = $v.raku;
    my $p = run $*EXECUTABLE, '-e', "use v6.d; my \$x = $w; my class A1 \{ method pies \{ } }; \{ my \$y = 1; say \$MY::x eqv \$x; say MY::.\{q[\$x]} eqv \$x; say ?MY::A1.^can('pies'); say ?MY::.\{'A1'}.^can('pies') }", :out, :err;
    $p.err.slurp(:close); alike($p.out.slurp(:close).lines.List, ('True' xx 4).List) };
law 'and MY::.{q[$*k]} finds and binds the dynamic variable of the caller', @few, -> $v { my $w = $v.raku;
    my $p = run $*EXECUTABLE, '-e', "use v6.d; my sub see \{ MY::.\{q[\$*k]} }; my sub set(\$f is rw) \{ MY::.\{q[\$*k]} := \$f }; my \$*k = $w; my \$z = 17; say see() eqv \$*k; set(\$z); say \$*k =:= \$z", :out, :err;
    $p.err.slurp(:close); alike($p.out.slurp(:close).lines.List, ('True' xx 2).List) };

done-laws;
