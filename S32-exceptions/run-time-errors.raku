# Laws behind roast/S32-exceptions/misc.t and misc2.t: programs that compile and die, with the exception of each and what it says; what
# exceptions without a message say; and failures that nobody looks at.
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

# Runs a program and says what is wrong with what it died of: not that type, or an attribute that does not match.
sub refusal($code, $type, *@attributes) {
    my $e; { my \r = EVAL $code; r.sink if r ~~ Failure; CATCH { default { $e = $_ } } }
    return 'it ran' without $e;
    my \t = ::($type); return "no type $type here" if t ~~ Failure;
    return "it died of $e.^name(): {($e.message // '').lines.head // ''}" unless $e ~~ t;
    for @attributes -> $a { my \got = $e."$a.key()"(); return "its $a.key() is {got.raku.substr(0, 60)}" unless got ~~ $a.value }
    ''
}
sub refused(*@row) { same-str(refusal(|@row), '') }

law 'arguments that do not fit: the signature, the types that came, and whether a proto was at fault', (('proto sub foo(Str) {*}; foo 42;', 'X::TypeCheck::Argument', protoguilt => { so $_ }), ('sub foo($x) { }; foo;', 'X::TypeCheck::Argument', signature => /'($x)'/), ('sub foo(Str) { }; foo 42;', 'X::TypeCheck::Argument', signature => /'(Str)'/), ('sub foo(Int $x, Str $y) { }; foo "not", 42;', 'X::TypeCheck::Argument', arguments => { .join eq 'StrInt' })).List, &refused;
law 'methods that are not there', (|<foo bar x1>.map({ |(("1.+$_", 'X::Method::NotFound', method => $_, typename => 'Int'), ("1.$_", 'X::Method::NotFound', method => $_, typename => 'Int')) }), ("1/2.''()", 'X::Method::NotFound', method => '', typename => 'Int'), ('my class A { method b { "b" } }; my $a = A.new; my $b = &A::b.assuming($a); $b();', 'X::Method::NotFound', method => /assuming/, private => { $_ === False }),
    ('sub (int $i) { $i() }(42)', 'X::Method::NotFound'), ('my \foo = Callable but role :: { }', 'X::Method::NotFound', message => { .so }), ('my %h; %h.nosuchmethods', 'X::Method::NotFound', typename => 'Hash'), ('1.List::join', 'X::Method::InvalidQualifier', method => 'join'), ('my class A { my @a; @a!List::foo() }', 'X::Method::Private::Permission'), ('my class A is Any { proto method new($) {*} }; A.new(now)', 'X::Multi::NoMatch'), ('open("/a/b/c/d/bogus", :w).print: 42', 'Exception')).List, &refused;
law 'methods of a type object that want an instance', <fail die throw rethrow resume>, -> $m { refused("X::NYI.$m", 'X::Parameter::InvalidConcreteness', (should-be-concrete => /True/), (routine => $m)) };
law 'types that do not match, in bindings, assignments and signatures', (('my Nil $a = 3', 'X::TypeCheck::Assignment', expected => { $_ === Nil }), ('sub aa (Nil $a) { }; my $b = 3; aa($b)', 'X::TypeCheck::Binding', expected => { $_ === Nil }), ('sub foo(@array ($first, @rest)) { @rest }; foo <1 2 3>;', 'X::TypeCheck::Binding', got => IntStr, expected => { $_ === Positional }), ('my class A {}; (-> &c, $m { A.new()() })(A, "")', 'X::TypeCheck::Binding'),
    ('my subset Fu of Mu where * eq "foo"; my Fu $x = "bar";', 'X::TypeCheck::Assignment'), ('my Str %a; %a.AT-KEY("K") = 1', 'X::TypeCheck::Assignment'), ('my Str @a; @a.AT-POS(0) = 1', 'X::TypeCheck::Assignment'), ('sub f(--> 42) { 27.return }; f', 'X::AdHoc', payload => /42/)).List, &refused;
law 'does and but of what cannot be mixed, or not with that value', (|<does but>.map({ |(("my class NC \{ }; NC.new $_ NC", 'X::Mixin::NotComposable', target => *.defined, rolish => *.^name eq 'NC'), ("my role R \{ }; 99 $_ R('wrong')", 'X::Role::Initialization'), ("my role R \{ has \$.x; has \$.y }; 99 $_ R('wrong')", 'X::Role::Initialization')) }), ('(my $foo) does Int', 'X::Does::TypeObject'), ('(my $foo) does Int, Bool', 'X::Does::TypeObject'), ('Bool does role { method Str() { $.raku } };', 'X::Does::TypeObject')).List, &refused;
law 'control that has nothing around it', (|<last next redo>.map({ ($_, 'X::ControlFlow', illegal => $_, enclosing => 'loop construct') }), |('return;', 'for ^5 { return; }', 'for ^5 { NEXT { return } }', 'gather { return 1 }.List', 'my sub f() { gather { return } }; ~f()').map({ ($_, 'X::ControlFlow::Return') }), ('proto cnext(|) { nextsame }; cnext(1)', 'X::NoDispatcher')).List, &refused;
law 'stubs, phasers and die', (('!!! 42', 'X::StubCode', message => 42), ('use fatal; ... 42', 'X::StubCode', message => 42), ('!!! "later"', 'X::StubCode', message => 'later'), ('my sub a { PRE 0 }; a()', 'X::Phaser::PrePost', phaser => 'PRE', condition => /0/), ('my sub a { POST 0 }; a()', 'X::Phaser::PrePost', phaser => 'POST', condition => /0/), ('die "foo"', 'Exception', backtrace => Backtrace, message => 'foo'), ('sub f() { }; &f.unwrap("foo")', 'X::Routine::Unwrap')).List, &refused;
law 'numbers and dates out of range or malformed', (('DateTime.new(year => 2012, month => 5, day => 22, hour => 18, minute => 3, second => 60)', 'X::OutOfRange', comment => /'leap second'/), |<DateTime Date>.map({ ("{$_}.new('2012/04')", 'X::Temporal::InvalidFormat', invalid-str => '2012/04', target => $_) }), ('DateTime.new("1998-12-31T23:59:60+0200", :timezone<Z>)', 'X::DateTime::TimezoneClash'), ('use fatal; "foo"[2]', 'X::OutOfRange', what => /:i index/, range => '0..0', got => 2),
    |<Num Real Rat Int>.map({ ("use fatal; (1+2i).$_", 'X::Numeric::Real', target => ::($_)) }), ('use fatal; my $x = "5 foo" + 8;', 'X::Str::Numeric', source => '5 foo', pos => 1, reason => /:i trailing/), ('use fatal; +("\b" x 10)', 'X::Str::Numeric', source-indicator => /'\b'/), ('use fatal; ~(1, 2, 6 ... 10)', 'X::Sequence::Deduction'), ('<a b> »+« <c>', 'X::HyperOp::NonDWIM', left-elems => 2, right-elems => 1), ('(1, 2) »+« (1, 2, 3)', 'X::HyperOp::NonDWIM', left-elems => 2, right-elems => 3)).List, &refused;
law 'string routines asked the impossible', (('"a".match(:x([1, 2, 3]), /a/).Str', 'X::Str::Match::x', got => Array), ('"a".trans([Any.new] => [Any.new])', 'X::Str::Trans::IllegalKey', key => Any), ('"a".trans(rx/a/)', 'X::Str::Trans::InvalidArg', got => Regex), ('Buf.new.Str', 'X::Buf::AsStr', method => 'Str'), ('Blob.new(1).Str', 'X::Buf::AsStr', method => 'Str'), ('my $notahash = "a"; $notahash<foo>', 'Exception', message => /:i associative/, message => /^ <-[{}]>+ $/)).List, &refused;
law 'map of what is no code', ('True', '1,2,3', '(1,2,3)', '* xx 2', '{ a => 42 }', '"x"', '42'), -> $a { refused("(1, 2, 3).map: $a", 'X::Cannot::Map') };
law 'names looked up at run time, and languages', (("::('')", 'X::NoSuchSymbol'), ('sub f() { CALLER::<$x> }; my $x; f', 'X::Caller::NotDynamic', symbol => '$x'), ('sub f() { CALLER::<$other> }; my $other = 3; f', 'X::Caller::NotDynamic', symbol => '$other'), ('EVAL("foo", :lang<no-such-language>)', 'X::Eval::NoSuchLang', lang => 'no-such-language')).List, &refused;

# Exceptions that have nothing to say
class CustomException is Exception { }
class Own::Deeper is Exception { }
law 'an exception of one\'s own without a message is shown by its name, thrown or not', (CustomException, Own::Deeper), -> $t { try die $t.new; $!.gist.contains($t.^name) && $t.new.gist.contains($t.^name) && $!.Str.chars > 0 };
law 'Exception and X::AdHoc without anything say something', (1,), -> $ { Exception.new.Str.chars > 0 && so X::AdHoc.new.gist ~~ m:i/explain/ };
law 'a Failure nobody looks at, at the end of a block that is no routine\'s last, does not blow up', (1 .. 5), -> $n {
    sub a { if 1 { my $f = Failure.new(Exception.new) }; return $n }
    sub b { if 1 { my $f := Failure.new(Exception.new) }; return $n }
    sub c { { my $f := Failure.new(Exception.new) }; { my $f := Failure.new(Exception.new) } if 1; return $n }
    equal(a(), $n) && equal(b(), $n) && equal(c(), $n) };
law 'an operator of one\'s own that is right-associative, reduced and used by another', ((2, 2), (2, 3), (3, 2), (3, 3), (2, 4)), -> $a, $b {
    sub infix:<↑>($a, $b) is assoc<right> { $a ** $b }
    sub infix:<↑↑>($a, $b) is assoc<right> { [↑] $a xx $b }
    my $want = $a; $want = $a ** $want for 1 ..^ $b; equal($a ↑↑ $b, $want) && equal(2 ↑ 3 ↑ 2, 512) && equal(2 ↑↑ 2 ↑↑ 2, 65536) };
law 'a day after the last of its month: the message has the first and the last day there is', ((2011, 2012, 2000, 1900) X (1 .. 12)).List, -> $y, $m { my $last = $m == 2 ?? ($y %% 4 && ($y !%% 100 || $y %% 400) ?? 29 !! 28) !! $m == 4 | 6 | 9 | 11 ?? 30 !! 31;
    my $e = exception-of({ Date.new(sprintf('%04d-%02d-%02d', $y, $m, $last + 1)) }); $e ~~ X::OutOfRange ?? ('got' => equal($e.got, $last + 1), 'first' => ?($e.message ~~ /«1»/), 'last' => ?($e.message ~~ /«$last»/)) !! throws-a({ Date.new(sprintf('%04d-%02d-%02d', $y, $m, $last + 1)) }, X::OutOfRange) };
law 'values that do not fit, as they are declared, returned and stored', (('sub f() returns Str { 5 }; f', 'X::TypeCheck::Return', got => Int, expected => { $_ === Str }), ('sub f(--> Junction) { 5 }; f', 'X::TypeCheck::Return', got => Int, expected => { $_ =:= Junction }), ('my Int $x = "foo"', 'X::TypeCheck::Assignment', got => 'foo', expected => { $_ === Int }, symbol => '$x'), ('my Str $s = 5', 'X::TypeCheck::Assignment', got => 5, expected => { $_ === Str }, symbol => '$s'),
    ('my %h = 1', 'X::Hash::Store::OddNumber'), ('my %h = 1, 2, 3', 'X::Hash::Store::OddNumber'), ('my class Priv { method x { self!foo } }; Priv.x', 'X::Method::NotFound', method => 'foo', typename => 'Priv', private => { $_ === True }), ('1.foo', 'X::Method::NotFound', method => 'foo', typename => 'Int', private => { !$_ }), ('$*an_undeclared_dynvar = 42', 'X::Dynamic::NotFound', name => '$*an_undeclared_dynvar')).List, &refused;
law '??? warns once, with what it was given, and goes on', (42, 'later', 0, 1.5), -> $what { my $n = 0; my $said = ''; my $on = False; { ??? $what; $on = True; CONTROL { when CX::Warn { $n++; $said = .message; .resume } } }; ('warned' => equal($n, 1), 'with' => same-str($said, ~$what), 'goes on' => $on) };
law 'a class passed where &c stands dies, whatever the block would catch', (1,), -> $ { my class A { }; throws-a({ (-> &c, $m { A.new()(); CATCH { default { $m } } })(A, '') }, X::TypeCheck::Binding) };

done-laws;
