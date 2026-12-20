# Laws behind roast/S32-exceptions/misc.t and misc2.t, after compile-errors.raku: programs that must not compile because of what they declare
# or what they call, and those that do not end. Each law is a list of programs of one kind, with the exception each must give.
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

# Runs a program and says what is wrong with what it died of: not that type, or an attribute that does not match. Errors that come together
# are a group: one of them has to be it.
sub refusal($code, $type, *@attributes) {
    my $e; { EVAL $code; CATCH { default { $e = $_ } } }
    return 'it ran' without $e;
    my \t = ::($type); return "no type $type here" if t ~~ Failure;
    my @all = $e ~~ X::Comp::Group && $type ne 'X::Comp::Group' ?? flat(($e.panic // Empty), $e.sorrows) !! $e; my $wrong;
    for @all -> $x { $wrong = wrong-with($x, t, @attributes); return '' unless $wrong }
    $wrong
}
sub wrong-with($e, \t, @attributes) {
    return "it died of $e.^name(): {($e.message // '').lines.head // ''}" unless $e ~~ t;
    for @attributes -> $a { my \got = $e."$a.key()"(); return "its $a.key() is {got.raku.substr(0, 60)}" unless got ~~ $a.value }
    ''
}
sub refused(*@row) { same-str(refusal(|@row), '') }
sub each-name($code, $type, :@names = <foo Bar x1 été>, *%says) { my @rest = $type, |%says.sort(*.key); @names.map(-> $n { ($code.subst('NAME', $n, :g), |@rest.map({ $_ ~~ Pair && .value eqv 'NAME' ?? (.key => $n) !! $_ })).List }).List }
# The exception a group holds: its panic or one of its sorrows
sub holds($type, &ok = { True }) { -> $_ { my @all = $_ ~~ Positional ?? $_.list !! ($_,); so @all.grep({ $_ ~~ ::($type) && ok($_) }) } }

law 'a name declared twice', (('enum Error ( Metadata => -20); class Metadata { }', 'X::Redeclaration'), ('{ our sub foo { 1 } }; { our sub foo { 2 } };', 'X::Redeclaration'), |(<my our> X <method submethod>).map(-> ($s, $m) { ("my class C \{ $s $m foo \{ 1 }; $s $m foo \{ 2 } }", 'X::Redeclaration') }), |<my our>.map({ ("my grammar G \{ $_ token foo \{ OMG }; $_ token foo \{ WTF } }", 'X::Redeclaration') }),
    ('sub f(--> List) returns Str { }', 'X::Redeclaration'), ('my Int sub f(--> Str) { }', 'X::Redeclaration'), ('class AAAA { class B {} }; use MONKEY; augment class AAAA { class B { } }', 'X::Redeclaration', symbol => 'B'), ('class AAAAA { class B::C {} }; use MONKEY; augment class AAAAA { class B::C { } }', 'X::Redeclaration', symbol => 'B::C'), ('my module Expo { sub f is export { }; { sub f is export { } } }', 'X::Export::NameClash', symbol => '&f')), &refused;
law 'operators that cannot be defined', (('multi sub prefix:<|> (\a) { a.flat }', 'X::Syntax::Extension::SpecialForm', category => 'prefix', opname => '|'), |<= := ::= ~~>.map({ ("multi sub infix:<$_>(\\a, \\b) \{ }", 'X::Syntax::Extension::SpecialForm', category => 'infix', opname => $_) }), ('sub twigil:<@>() { }', 'X::Syntax::Extension::Category', category => 'twigil'), ('sub nofix:<@>() { }', 'X::Comp'), ('sub infix:sym< >() { }', 'X::Syntax::Extension::Null'),
    ('sub infix:<> (){}', 'X::Comp::Group', panic => { $_ ~~ X::Syntax::Extension::Null && .pre.contains('sub infix:<>') && .post.contains('()') })), &refused;
law 'a type of no parameters given some', (|((<package P>, <module M>, <class C>).map(-> ($k, $n) { |(("my $k $n \{ }; {$n}[Int]", 'X::NotParametric'), ("my $k $n \{ }; sub foo($n of Int) \{ }", 'X::NotParametric'), ("my $k $n \{ }; {$n}[Int, Str]", 'X::NotParametric')) })), ('my class C { }; sub foo(C of Int)', 'X::NotParametric')), &refused;
law 'packages and stubs used as types', (('my package A {}; my A $a;', 'X::Syntax::Variable::BadType'), ('my package A {}; sub foo(A $a) { }', 'X::Parameter::BadType'), ('my package A { }; my class B is A { }', 'X::Inheritance::Unsupported'), ('my class B does Int { }', 'X::Composition::NotComposable', target-name => 'B', composer => Int), ('my class A { ... }; my class A is repr("Uninstantiable") { }', 'X::TooLateForREPR'), ('my class A {...}; my grammar B { ... }', 'X::Package::Stubbed', packages => { .sort eq 'A B' }),
    ('my role Bottle[::T] { method Str { "a bottle of {T}" } }; my class Wine { ... }; say Bottle[Wine].new;', 'X::Package::Stubbed'), ('sub x(array[Int]) { }', 'X::Comp::BeginTime'), ('my Int $a is default(Nil)', 'X::Parameter::Default::TypeCheck', got => Nil), ('my module A { has $.x }', 'X::Attribute::Package', package-kind => 'module')), &refused;
law 'augment without leave, of what cannot be, and of nothing', (('augment class Any { }', 'X::Syntax::Augment::WithoutMonkeyTyping'), ('{ use MONKEY-TYPING; }; augment class Any { }', 'X::Syntax::Augment::WithoutMonkeyTyping'), ('use MONKEY-TYPING; augment role Positional { }', 'X::Syntax::Augment::Illegal'), ('use MONKEY-TYPING; augment class { }', 'X::Anon::Augment', package-kind => 'class'), |<NoSuchClass No::Such::Class>.map({ ("use MONKEY-TYPING; augment class $_ \{ }", 'X::Augment::NoSuchType', package-kind => 'class', package => $_) })), &refused;
law 'scopes and multis without a name', (('our multi a() { }', 'X::Declaration::Scope::Multi', scope => 'our'), |<multi proto>.map({ ("$_ sub () \{ }", 'X::Anon::Multi', multiness => $_) }), ('class { multi method () { }}', 'X::Anon::Multi', routine-type => 'method'), |<sub package class>.map({ ("has $_ a\{ }".subst('sub a', 'sub a() '), 'X::Declaration::Scope', scope => 'has', declaration => $_) })), &refused;
law 'binding to what is no container, and a wrong literal bound', (('OUTER := 5', 'X::Bind', target => /OUTER/), ('my int $x := 2', 'X::Bind::NativeType', name => '$x'), ('(1,2)[0] := 3', 'X::Bind'), ('"Hi"[0] := 1', 'X::Bind'), ('10[0] := 1', 'X::Bind'), ('my Str $x := 3', 'X::TypeCheck::Binding', got => Int, expected => Str), |('--> Nil) { return 5 }', '--> 42) { return 43 }', '--> 42) { return 42 }').map({ ("sub f($_; f", 'X::Comp', payload => .contains('Nil') ?? /Nil/ !! /42/) }), ('sub f(--> "foo") { return () }; f', 'X::Comp', payload => /'"foo"'/)), &refused;
law 'what Perl wrote otherwise', (('${۳}', 'X::Obsolete'), ('my $a; ${a} = 5', 'X::Obsolete'), ('<>', 'X::Obsolete', old => '<>'), ('$\\ = 1;', 'X::Syntax::Perl5Var', message => /'.nl-out'/), ('$/ = "\n\n";', 'X::Syntax::Perl5Var', message => /'.nl-in'/), (':!foo(3)', 'X::Syntax::NegatedPair', key => 'foo'), ('1!foo()', 'X::Method::Private::Unqualified')), &refused;
law '$@ is no old variable, alone or in front of an attribute', ('my $x = $@', 'class { has @!bar; method test { return $@!bar } }.new.test', '$@'), -> $code { !exception-of({ EVAL $code }).defined };
law 'comments, Pod and quotes that do not end', (('#`', 'X::Syntax::Comment::Embedded'), ("=begin\n", 'X::Syntax::Pod::BeginWithoutIdentifier', line => 1, filename => /EVAL/), ("my \$x = \"#=\{\";\nsay 42;", 'X::Comp::FailGoal', line => 2, message => /'line 1'/), ("say ‘hello';\nsay 42;", 'X::Comp::FailGoal', message => /'line 1'/), ("1;\n\nsay ‘hello';\nsay 42;", 'X::Comp::FailGoal', message => /'line 3'/)), &refused;
law 'a bracket of one\'s own that is not closed: the goal and the operator are named', (<⟨ ⟩>, <⸢ ⸣>, <⟦ ⟧>).map(-> ($l, $r) { |(("multi sub postcircumfix:«$l $r»(\$foo, \$a) \{ \$a }; my \$a; \$a{$l}5;", 'X::Comp::FailGoal', dba => "postcircumfix:sym<$l $r>", goal => "'$r'"), ("multi sub circumfix:«$l $r»(\$a) \{ \$a }; {$l}5;", 'X::Comp::FailGoal', dba => "circumfix:sym<$l $r>")) }).List, &refused;
law 'what fails at BEGIN time is a compile error that holds its exception', (|('oh noes!', 'another').map(-> $m { ("BEGIN \{ die '$m' }", 'X::Comp::BeginTime', exception => { .message eq $m }) }), ('my class Polar { proto method new(|) { * }; multi method new(Real \mag, Real \theta) { } }; constant P = Polar.new(0e0);', 'X::Comp::BeginTime', exception => ::('X::Multi::NoMatch'))), &refused;
our $ran = 0;
law 'a program that does not compile does not run any of it', ('$ran = 1; say', '$ran = 1; foo(', '$ran = 1; nosuch()', '$ran = 1; my $x = 1 2', '$ran = 1; {', '$*foo = 1; say', '$*foo = 1; nosuch()'), -> $code { $ran = 0; my $*foo = 0; throws-a({ EVAL $code }, X::Comp) && equal($ran, 0) && equal($*foo, 0) };
law 'where Roast wants another exception than Rakudo gives', (('if True if { };', 'X::Syntax::Missing', what => 'block'), ('$] = 1', 'X::Syntax::Confused'), ('(List)[0] := 1', 'X::Bind'), ('(Int)[0] := 1', 'X::Bind')), &refused;

done-laws;
