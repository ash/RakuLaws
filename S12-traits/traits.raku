# Laws behind roast/S12-traits/basic.t and parameterized.t
# Not covered: precomp.t (a module of its own) and the old trait_auxiliary form that basic.t keeps for pugs.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @values = flat ints(:n(60)), strings(:n(60)), small-rats(:n(30)), True, 2.5e0;

role cool { has $.cool is rw = 42 }
role Marked[$mark] { method mark { $mark } }
our @seen;
multi sub trait_mod:<is>(Mu:U $type, :$noticed!) { @seen.push(($type.^name, $noticed)) }
multi sub trait_mod:<is>(Mu:U $type, :$stamped!) { $type.^add_method('stamp', method { $stamped }) }
multi sub trait_mod:<is>(Mu:U $type, :$rolled!) { $type.^add_role(cool) }

law 'does R(value) in place sets the attribute and keeps the value', @values, -> $x { my $v = 42; my $obj = class { has $.n = 1 }.new; $obj does cool($x); my $but = $v but cool($x); same($obj.cool, $x) && $obj.n == 1 && same($but.cool, $x) && $but == 42 && $v !~~ cool };
law 'a trait on a class is called once with the class and its argument', words-domain(:n(20)), -> $w { @seen = (); my $name = "T{++$}x$w"; EVAL "my class {$name} is noticed('$w') \{ \}; {$name}.new; {$name}.new"; alike(@seen.List, (($name, $w),)) || (@seen.elems == 1 && same-str(@seen[0][1], $w)) };
law 'a trait without an argument gets True',       [1], -> $ { @seen = (); my class Plain is noticed { }; @seen = (); EVAL 'my class Bare is noticed { }'; @seen.elems == 1 && @seen[0][1] === True };
law 'a trait can add a method or a role to the class', words-domain(:n(20)), -> $w { my \c = EVAL "my class Stamped{++$} is stamped('$w') \{ \}"; my \r = EVAL "my class Rolled{++$} is rolled \{ \}"; same-str(c.stamp, $w) && same-str(c.new.stamp, $w) && r ~~ cool && r.new.cool == 42 && r.new(cool => $w).cool eq $w };
law 'traits are applied in the order written',     (2 .. 6).list, -> $n { @seen = (); EVAL "my class Many{++$} " ~ (^$n).map({ "is noticed($_)" }).join(' ') ~ ' { }'; alike(@seen.map(*[1]).List, (^$n).List) };
law 'is, does and a parameterized role in one declaration', @values, -> $x { my class P { method p { 'p' } }; my class C is P does cool does Marked['red'] { }; my $o = C.new(cool => $x); $o.p eq 'p' && same($o.cool, $x) && $o.mark eq 'red' && $o ~~ P && $o ~~ cool && $o ~~ Marked };
law 'a trait nobody has defined is an error that names it', words-domain(:n(15)), -> $w { my $e = exception-of({ EVAL "my class X \{ \}; my sub f is no-$w \{ \}" }); $e.defined && $e.message.contains("no-$w") && throws-a({ EVAL "my class K is no-$w \{ \}" }) };
law 'is with the name of a role mixes it into a variable and into a class', @values.grep(Int).List, -> $n { my $r = "Trait{++$}"; my @got = EVAL "my role $r \{ has \$.held = $n \}; my \$a is $r; my class K is $r \{ \}; (\$a.held, K.new.held, K.new(held => 'own').held, K ~~ $r)"; ('variable' => same(@got[0], $n), 'class' => same(@got[1], $n), 'by new' => same-str(@got[2], 'own'), 'does it' => @got[3] === True) };

done-laws;
