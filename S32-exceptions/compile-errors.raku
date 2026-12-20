# Laws behind roast/S32-exceptions/misc.t and misc2.t: programs that must not compile. Each law is a list of programs of one kind, with the
# exception each must give and what that exception says; where a name is free, the program is tried with several.
# Not covered: CALLER and OUTER as names that are made up at compile time, which run-time-errors.raku has.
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

law 'names that are not declared: types, terms and routines in the less common places', (
    |each-name('sub f(--> NAME) { }; f', 'X::Undeclared', what => /Type/, symbol => /./, names => <NoSuchType Nope>), |each-name('my class RT117859 { trusts NAME }', 'X::Undeclared', symbol => 'NAME', what => 'Type', names => <NoBar Nope>),
    ('my class GUser { method bar { PostDeclaredGrammar.parse("OH HAI"); } }; my grammar PostDeclaredGrammar { rule TOP { .* } }; GUser.bar', 'X::Undeclared::Symbols', post_types => { .{"PostDeclaredGrammar"}:exists }), ('given 42 { when SomeUndeclaredType { 1 }; default { 0 } }', 'X::Comp::Group', message => /SomeUndeclaredType/),
    ('use DoesNotMatter Undeclared;', 'X::Undeclared::Symbols'), ('no DoesNotMatter Undeclared;', 'X::Undeclared::Symbols'), ('enum Animal (Cat, Dog)', 'X::Undeclared::Symbols'), ('constant foo = bar', 'X::Undeclared::Symbols'), ('my Array[Numerix] $x;', 'X::Undeclared::Symbols', gist => /Numerix/), ('sub foo() is export(WTF) { }', 'X::Undeclared::Symbols'), ('"@a[]"', 'X::Undeclared', symbol => '@a')), &refused;
law 'types that are not there in a return type, or after hides and does', (<Bar InNoWayExist Été>.map(-> $n { |(("sub foo() returns $n \{ }", 'X::InvalidType', typename => $n), ("my class C hides $n \{ }", 'X::InvalidType', typename => $n), ("my class C does $n \{ }", 'X::InvalidType', typename => $n)) })).List, &refused;
law 'return types put wrong', (('sub foo() returns !!!wtf??? { }', 'X::Syntax::Malformed', what => 'trait'), |('(--> Bool Int $x, Int $y) { True }', '(--> Bool Int $x; Int $y) { True }', '(--> Bool Int $x, Int $y)', '(--> Bool Int $x; Int $y)', '(--> Bool, Int $x, Int $y)', '(--> Bool; Int $x; Int $y)', '($x, --> Bool, Int $y)', '($x; --> Bool; Int $y)').map({ ("sub foo $_", 'X::Syntax::Malformed', what => /return/) })), &refused;
law 'statements that run into one another, or miss a block', (('say 1 if 2 if 3 { say 3 }', 'X::Syntax::Confused', reason => /'Missing semicolon'/), ('["a" "b"]', 'X::Syntax::Confused', reason => 'Two terms in a row'), ('my class A { has $.a syntax error; }', 'X::Syntax::Confused'), ('my $bar = "test"; my $foo = { given $bar { when Real { 1 } when Str { 2 } } };', 'X::Syntax::Confused'), ('1∞', 'X::Syntax::Confused'),
    ('42 +', 'Exception', message => /term/), ('for 1, 2', 'X::Syntax::Missing', what => 'block'), ('for 1, 2 { my $p = {};', 'X::Syntax::Missing', what => 'block'), ('enum X <A>; sub foo(A $a) { True', 'X::Syntax::Missing'), ('my $d; my class A {method x { $d }}; for () { sub }', 'X::Syntax::Missing', what => 'block'), ('constant foo;', 'X::Syntax::Missing', what => /initializer/), ('constant * = 3;', 'X::Syntax::Missing', what => /constant/),
    ('if 10 > 5 { 1 } else if 10 == 5 { 2 } else { 3 }', 'X::Syntax::Malformed::Elsif'), ('sub foo;', 'X::UnitScope::Invalid', what => 'sub'), ('1 <=> 2 <=> 3', 'X::Syntax::NonAssociative', left => '<=>', right => '<=>'), ('my @a = 1, => 2', 'X::Syntax::InfixInTermPosition', infix => '=>'), ('for my $x (1, 2, 3) { }', 'X::Syntax::P5')), &refused;
law 'a block taken by the expression before it', (('for 1,2,3, { say 3 }', 'X::Comp::Group', sorrows => holds('X::Syntax::BlockGobbled', { .message.starts-with('Expression') })), |(<X::Y X::Nope>.map({ ("CATCH \{ when $_ \{} }", 'X::Comp::Group', sorrows => holds('X::Syntax::BlockGobbled', -> $e { $e.what.contains($_) })) }))), &refused;
law 'loop with other than three parts', (('loop (my $i = 0; $i <= 5; $i++;) { }', 'X::Syntax::Malformed', what => /^'loop spec'/), ('loop () { }', 'X::Syntax::Malformed', what => /^'loop spec' .* 'semicolon'/), ('loop (my $i = 0, $i <= 5, $i++) { }', 'X::Syntax::Malformed', what => /^'loop spec' .* 'got 1'/), ('loop (my $i = 0; $i <= 5, $i++) { }', 'X::Syntax::Malformed', what => /^'loop spec' .* 'got 2'/), ('loop (my $i = 0; $i <= 5; $i++; $i++) { }', 'X::Syntax::Malformed', what => /^'loop spec' .* 'got more'/)), &refused;
law 'regexes that are not', (('/\ X/', 'X::Syntax::Regex::Unspace', message => /'No unspace allowed in regex' .+ '(\' \')' .+ '\x20'/, char => /' '/), ('/m ** 1 ..2/', 'X::Syntax::Regex::SpacesInBareRange', pre => /'/m ** 1 ..'/), ('/m ** 1..-1/', 'X::Comp::Group', panic => { .payload.contains("Unable to parse regex; couldn't find final '/'") }),
    ('rx:g/a/', 'X::Syntax::Regex::Adverb', adverb => 'g', construct => 'rx'), ('rx:nth(1)/a/', 'X::Syntax::Regex::Adverb', adverb => 'nth', construct => 'rx'), ('m:i(@*ARGS[0])/foo/', 'X::Value::Dynamic')), &refused;
law 'declarations that are malformed', (('my Int a;', 'X::Syntax::Malformed', message => /'Malformed my (did you mean to declare a sigilless'/), ('my Int a', 'X::Syntax::Malformed'), ('my \foo', 'X::Syntax::Term::MissingInitializer', message => 'Term definition requires an initializer'), ('my Int (Str $x);', 'X::Syntax::Variable::ConflictingTypes', outer => Int, inner => Str), ('my $x :a', 'X::Syntax::Adverb'), ('infix:(&)', 'X::Syntax::Adverb'), ('&[doesntexist]', 'X::Comp'),
    ('my $a := $a', 'X::Syntax::Variable::Initializer', name => '$a'), ('my $a::::b', 'X::Syntax::Name::Null'), ('my $<a>', 'X::Syntax::Variable::Match'), ('my $::("foo")', 'X::Syntax::Variable::IndirectDeclaration'), ('my @a()', 'X::Syntax::Reserved', reserved => /shape/ & /array/), ('my &a()', 'X::Syntax::Reserved', instead => /':()'/), ('constant $?FILE = "foo"', 'X::Comp::NYI'), ('5.', 'X::Comp::Group', sorrows => holds('X::Syntax::Number::IllegalDecimal')), ('"\u"', 'X::Backslash::UnrecognizedSequence', sequence => 'u'), ('"$"', 'X::Backslash::NonVariableDollar')), &refused;
law 'twigils where they cannot be', (('my class A { my $!foo }', 'X::Syntax::Variable::Twigil', twigil => '!', scope => 'my'), ('my role Breakable { my $!broken = Bool::False; }; my class Frobnitz does Breakable {};', 'X::Syntax::Variable::Twigil', twigil => '!', scope => 'my'), ('my $?FILE', 'X::Syntax::Variable::Twigil', twigil => '?', scope => 'my'),
    ('my class Foo { method a() { $!bar } }', 'X::Attribute::Undeclared', symbol => '$!bar', package-name => 'Foo', package-kind => 'class', what => 'attribute'), ('self', 'X::Syntax::Self::WithoutObject'), ('my class D { has $.x = $.y }', 'X::Syntax::VirtualCall', call => '$.y'), ('$.a', 'X::Syntax::NoSelf', variable => '$.a'), ('my class B0Rk { $.a }', 'X::Syntax::NoSelf', variable => '$.a'), ('has $.x', 'X::Attribute::NoPackage')), &refused;
law 'parameters that contradict themselves', (('sub f(*@ = 2) { }', 'X::Parameter::Default', how => 'slurpy', parameter => { !$_ }), ('sub f($x! = 3) { }', 'X::Parameter::Default', how => 'required', parameter => '$x'), ('sub f(:$x! = 3) { }', 'X::Parameter::Default', how => 'required'), ('sub f($:x) { }', 'X::Parameter::Placeholder', parameter => '$:x', right => ':$x'), ('sub f($?x) { }', 'X::Parameter::Twigil', parameter => '$?x', twigil => '?'),
    ('sub (Int Str $x) { }', 'X::Parameter::MultipleTypeConstraints'), ('sub f($x = 60 is rw) { }', 'X::Parameter::AfterDefault', type => 'trait'), ('sub f($x = 60 where Int) { }', 'X::Parameter::AfterDefault', type => 'post constraint'), ('sub foo ($bar :D) { 1; }', 'X::Parameter::InvalidType'), ('sub f(:in(:$in)) { }', 'X::Signature::NameClash', name => 'in'), ('my sub f($x, $y:) { }', 'X::Syntax::Signature::InvocantMarker')), &refused;
law 'placeholders where no signature can be', (('sub f() { $^x }', 'X::Signature::Placeholder', line => 1), ('class { $^x }', 'X::Placeholder::Block', placeholder => '$^x'), ('"foo".{ say $^a }', 'X::Placeholder::Mainline'), ('class RT78112 { has $.a = $^b + 1; }', 'X::Placeholder::Attribute', placeholder => '$^b'), ('do { $^x }', 'X::Placeholder::Block', placeholder => '$^x')), &refused;

done-laws;
