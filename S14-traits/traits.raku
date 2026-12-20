# Laws behind roast/S14-traits/attributes.t, routines.t and variables.t (package.t is in S14-roles/parameterized.raku)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints   = ints(:n(60));
my @values = flat @ints, strings(:n(60)), small-rats(:n(30)), True, 2.5e0;

role description { has $.description is rw }
role Doc[$doc]   { has $.doc is rw = $doc }
our @noted;
our @calls;

# Routines.
multi trait_mod:<is>(Routine $r, description, $arg)  { $r does description($arg) }
multi trait_mod:<is>(Routine $r, description)        { $r does description('none') }
multi trait_mod:<is>(Routine $r, Str :$described!)   { $r does description($described) }
multi trait_mod:<is>(Routine $r, Bool :$described!)  { $r does description('none') }
multi trait_mod:<is>(Routine $r, :$times!)           { $r.wrap(-> |c { $times * callsame }) }
multi trait_mod:<is>(Routine $r, :$logged!)          { $r.wrap(-> |c { @calls.push($r.name); callsame }) }
multi trait_mod:<is>(Routine $r, :$replaced!)        { $r.wrap: sub { $replaced } }
sub empty-one is replaced('the wrapper')   { }
sub by-role($x) is description('computes') { $x }
sub no-arg($x) is description              { $x }
sub by-name($x) is described('tasty')      { $x }
sub by-flag($x) is described               { $x }
sub doubled($x) is times(2)                { $x }
sub twice($x) is times(2) is times(5)      { $x }
sub logged($x) is logged                   { $x }
sub both($x) is described('both') is times(3) { $x }
class Traited { method m($x) is described('a method') { $x }; submethod s($x) is described('a submethod') { $x }; method w($x) is times(4) { $x } }
class TraitedKid is Traited { }

law 'a trait that mixes a role into a routine leaves its work alone', @values, -> $x {
    ('role with an argument' => same(by-role($x), $x) && &by-role.description eq 'computes', 'role without' => same(no-arg($x), $x) && &no-arg.description eq 'none', 'named with a string' => same(by-name($x), $x) && &by-name.description eq 'tasty', 'named without' => same(by-flag($x), $x) && &by-flag.description eq 'none', 'still a sub' => &by-name ~~ Sub && &by-name.name eq 'by-name' && &by-name.arity == 1) };
law 'a trait that wraps a routine changes every call', @ints, -> $x { equal(doubled($x), 2 * $x) && equal(&doubled($x), 2 * $x) && equal(twice($x), 10 * $x) && equal(both($x), 3 * $x) && &both.description eq 'both' && equal(Traited.w($x), 4 * $x) && equal(TraitedKid.w($x), 4 * $x) && empty-one() eq 'the wrapper' && &empty-one() eq 'the wrapper' };
law 'a wrapper put on by a trait runs once for each call', (0 .. 8).list, -> $n { @calls = (); logged($_) for ^$n; alike(@calls.List, ('logged' xx $n).List) };
law 'a trait on a method and on a submethod', @values, -> $x { same(Traited.m($x), $x) && Traited.^lookup('m').description eq 'a method' && same(Traited.s($x), $x) && Traited.^lookup('s').description eq 'a submethod' && same(TraitedKid.m($x), $x) && throws-a({ TraitedKid.s($x) }, X::Method::NotFound) };
law 'a trait is applied when the routine is compiled, not when it is called', words-domain(:n(10)), -> $w { my $got = EVAL "my sub f is described('$w') \{ die \}; \&f.description"; same-str($got, $w) };

# Attributes.
multi trait_mod:<is>(Attribute $a, :$noted!) { @noted.push($a.name) }
multi trait_mod:<is>(Attribute $a, :$labelled!) { $a does Doc[$labelled] }
law 'a trait on attributes is applied once to each, and not by new', words-domain(:n(8)), -> $w { @noted = (); my \c = EVAL "my class N{++$} \{ has \$!a-$w is noted; has \@!b-$w is noted; has \%!c-$w is noted; has \$.plain \}"; c.new for ^3; alike(@noted.sort.List, ("\$!a-$w", "\@!b-$w", "\%!c-$w").sort.List) };
class Labelled { has $.dog is labelled('barks'); has @.birds is labelled('tweet'); has %.cows is labelled('moo'); has $.fish }
law 'a role mixed into an attribute stays with it', @values, -> $x { my $o = Labelled.new(dog => $x, birds => ($x,), fish => $x); my %doc = Labelled.^attributes.grep(Doc).map({ .name => .doc }); same($o.dog, $x) && same($o.birds[0], $x) && same($o.fish, $x) && alike(%doc, %('$!dog' => 'barks', '@!birds' => 'tweet', '%!cows' => 'moo')) };

# Variables.
multi trait_mod:<is>(Variable:D $v, :$noted!) { @noted.push($v.name) }
multi trait_mod:<is>(Variable:D $v, Str:D :$doc!) { $v.var.VAR does Doc[$doc] }
law 'a trait on a variable gets the variable with its name', words-domain(:n(8)), -> $w { @noted = (); EVAL "my \$a-$w is noted; my \@b-$w is noted; my \%c-$w is noted; 1"; alike(@noted.sort.List, ("\$a-$w", "\@b-$w", "\%c-$w").sort.List) };
my $dog is doc('barks'); my @birds is doc('tweet'); my %cows is doc('moo');
law 'a role mixed into a variable is there',       [1], -> $ { $dog.VAR.doc eq 'barks' && @birds.VAR.doc eq 'tweet' && %cows.VAR.doc eq 'moo' };
law 'a role mixed into a scalar stays there when the value changes', @values, -> $x { $dog = $x; $dog.VAR.doc eq 'barks' && same($dog, $x) };
law 'a role mixed into an array or a hash stays there when the contents change', @values, -> $x { @birds = $x, $x; %cows = k => $x; ('array' => @birds.VAR.doc eq 'tweet' && @birds.elems == 2, 'hash' => %cows.VAR.doc eq 'moo' && same(%cows<k>, $x)) };

# Parameters, and more than one trait.
multi trait_mod:<is>(Parameter $p, :$noted!) { @noted.push($p.name) }
law 'a trait on a parameter gets the parameter',   words-domain(:n(8)), -> $w { @noted = (); EVAL "my sub f(\$p-$w is noted, \$q, :\$r-$w is noted) \{ \}; 1"; alike(@noted.sort.List, ("\$p-$w", "\$r-$w").sort.List) };
law 'a trait with no candidate is an error',       words-domain(:n(8)), -> $w { ('routine' => throws-a({ EVAL "my sub f is un$w \{ \}" }), 'attribute' => throws-a({ EVAL "my class C \{ has \$.a is un$w \}" }), 'variable' => throws-a({ EVAL "my \$v is un$w" }), 'parameter' => throws-a({ EVAL "my sub g(\$x is un$w) \{ \}" })) };

# Traits that reach further: into the container of an attribute, and into the metaclass of a type.
multi trait_mod:<is>(Attribute $a, :$remarked!) { $a.container.VAR does Doc[$remarked] }
class Remarked { has $.dog is remarked('barks'); has @.birds is remarked('tweet'); has %.cows is remarked('moo'); has $.plain }
law 'a role mixed into the container of an attribute is in every object', (1 .. 5).list, -> $n { my @o = (^$n).map({ Remarked.new }); so(@o.map({ .dog.VAR.doc eq 'barks' && .birds.doc eq 'tweet' && .cows.doc eq 'moo' && !.plain.VAR.can('doc') }).all) && @o[0].birds.elems == 0 };
role Described-Type[$d] { method described-as { $d } }
multi trait_mod:<is>(Mu:U $c, Str:D :$described-as!) { $c.HOW does Described-Type[$described-as] }
multi trait_mod:<is>(Mu:U $c, Bool :$described-as!)  { $c.HOW does Described-Type['nothing said'] }
law 'a trait can mix a role into the metaclass of a class or a role', words-domain(:n(12)), -> $w { my @got = EVAL "my class With is described-as('$w') \{ \}; my class Bare is described-as \{ \}; my role RWith is described-as('$w') \{ \}; my role RBare is described-as \{ \}; my class Other \{ \}; (With.HOW.described-as, Bare.HOW.described-as, RWith.^candidates[0].HOW.described-as, RBare.^candidates[0].HOW.described-as, (try Other.HOW.described-as) // False)";
    alike(@got.List, ($w, 'nothing said', $w, 'nothing said', False)) };

done-laws;
