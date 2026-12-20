# Laws behind roast/S32-exceptions/misc.t and misc2.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

use MONKEY-SEE-NO-EVAL;

# Names nothing declares: lower-case words with a prefix no built-in has. Few of them: every
# one is a program to compile, and a compiler is slow at reporting an error.
my @names = (^6).map({ 'zq' ~ (^(3 + rnd(5))).map({ one-of('a' .. 'z') }).join }).unique.list;
my @types = @names.map({ 'Zq' ~ .substr(2).tc }).list;
my @values = flat 42, -1, 1.5, 2e0, 'str', True, $(1, 2), $[3], ${ :a }, ('k' => 1), 1 .. 3, Date.new(2000, 1, 1), 3+4i, set(1);

# What a piece of code throws when compiled and run. A compiler may collect several
# errors into an X::Comp::Group: then every one of them is given.
sub thrown(Str $code) {
    my $r = try EVAL $code;
    my $x = $!;
    return () unless $x.defined;
    $x ~~ X::Comp::Group ?? (flat $x, ($x.panic // Empty), $x.sorrows.list).List !! ($x,)
}
sub first-of(Str $code, \T) { thrown($code).first(T) }
sub throws(&code) { my $r = try code(); $! }

# ---- names that are not declared ----

law 'a variable not declared is X::Undeclared with its name', (|(('@', 'a'),), |pairs-of(<$ @ %>, @names, :n(12))).List, -> $sigil, $name {
    my $x = first-of("$sigil$name", X::Undeclared);
    $x.defined && $x.symbol eq "$sigil$name" && $x.what eq 'Variable' };
law 'so it is inside a string and inside a block', pairs-of(<$ @>, @names, :n(6)), -> $sigil, $name {
    so ("\"$sigil$name\[]\"", "\{ $sigil$name \}", "sub f \{ $sigil$name \}; 1").map({ my $x = first-of($_, X::Undeclared); $x.defined && $x.symbol eq "$sigil$name" }).all };
law 'a routine not declared is named among the undeclared symbols', @names, -> $name {
    so ("$name\()", "\&$name", "$name 1, 2", "BEGIN \{ $name\() \}; sub $name\() \{ \}").map({ my $x = first-of($_, X::Undeclared::Symbols);
        $x.defined && $x.message.contains($name) }).all };
law 'a type not declared: used as a term, for a variable, for a parameter', @types, -> $name {
    my ($term, $var, $param) = first-of("$name.new", X::Undeclared::Symbols), first-of("my $name \$x", X::Undeclared), first-of("sub f($name \$x) \{ \}", X::Parameter::InvalidType);
    ('term' => $term.defined && $term.message.contains($name), 'variable' => $var.defined && $var.symbol eq $name && $var.what eq 'Type',
     'parameter' => $param.defined && $param.typename eq $name) };
law 'a parent class not declared is X::Inheritance::UnknownParent', pairs-of(@types, @types, :n(8)), -> $child, $parent {
    $child eq $parent || do { my $x = first-of("my class $child is $parent \{ \}", X::Inheritance::UnknownParent);
        $x.defined && $x.parent eq $parent && $x.child eq $child } };
law 'a class that is its own parent is X::Inheritance::SelfInherit', @types, -> $name {
    my $x = first-of("my class $name is $name \{ \}", X::Inheritance::SelfInherit); $x.defined && $x.name eq $name };
law 'a dynamic variable not declared is X::Dynamic::NotFound', @names, -> $name {
    my $x = first-of("\$*$name = 42", X::Dynamic::NotFound); $x.defined && $x.name eq "\$*$name" };
law 'a symbol looked up by name and not there is X::NoSuchSymbol', @names, -> $name {
    my $x = throws({ ::($name) }); $x ~~ X::NoSuchSymbol && $x.symbol eq $name };
law 'a module that is not installed is X::CompUnit::UnsatisfiedDependency', @types.head(3), -> $name {
    first-of("use {$name}::NotThere", X::CompUnit::UnsatisfiedDependency).defined };

# ---- declared twice ----

law 'a routine declared twice is X::Redeclaration', @names, -> $name {
    so ("sub $name \{ \}; sub $name \{ \}", "my \&$name; multi $name \{ \}", "sub $name \{ \}; multi sub $name \{ \}").map({
        my $x = first-of($_, X::Redeclaration); $x.defined && $x.symbol eq $name && $x.what eq 'routine' }).all };
law 'a type declared twice is X::Redeclaration', @types, -> $name {
    so ("my class $name \{ \}; my class $name \{ \}", "my class $name \{ \}; my subset $name of Any;", "my class $name \{ \}; role $name \{ \}",
        "my class $name \{ my method m \{ \}; my method m \{ \} \}").map({
        my $x = first-of($_, X::Redeclaration); $x.defined && $x.symbol eq ($_.contains('method') ?? 'm' !! $name) }).all };
law 'a phaser that may be there once, twice, is X::Phaser::Multiple', <CATCH CONTROL>, -> $phaser {
    my $x = first-of("$phaser \{ \}; $phaser \{ \}", X::Phaser::Multiple); $x.defined && $x.block eq $phaser };

# ---- methods ----

# Few again: an implementation may look for names the caller could have meant.
law 'a method that is not there is X::Method::NotFound, with the method and the type', pairs-of(@values, @names, :n(30)), -> $v, $name {
    my $x = throws({ $v."$name"() });
    $x ~~ X::Method::NotFound && $x.method eq $name && $x.typename eq $v.^name && $x.message.contains($name) && !$x.private };
law 'a private method that is not there is X::Method::NotFound and private', @names, -> $name {
    my $x = first-of("my class A \{ method m \{ self!$name\() \} \}; A.new.m", X::Method::NotFound);
    $x.defined && $x.method eq $name && $x.private };
law 'positional arguments to the default constructor are X::Constructor::Positional', pairs-of(@values, (1 .. 3).list), -> $v, $n {
    my class Thing { }
    my $x = throws({ Thing.new(|($v xx $n)) }); my $y = throws({ Mu.new(|($v xx $n)) });
    $x ~~ X::Constructor::Positional && $x.type === Thing && $y ~~ X::Constructor::Positional && $y.type === Mu };

# ---- types that do not fit ----

law 'a value of the wrong type assigned is X::TypeCheck::Assignment', @values.grep({ $_ !~~ Int }).list, -> $v {
    my $x = throws({ my Int $n; $n = $v });
    $x ~~ X::TypeCheck::Assignment && $x.got === $v && $x.expected === Int && $x.symbol eq '$n' };
law 'a value of the wrong type passed is X::TypeCheck::Binding::Parameter', @values.grep({ $_ !~~ Int }).list, -> $v {
    my sub f(Int $n) { $n }
    my $x = throws({ f($v) });
    $x ~~ X::TypeCheck::Binding::Parameter && $x.got === $v && $x.expected === Int && $x.symbol eq '$n' };
law 'a value of the wrong type returned is X::TypeCheck::Return', @values.grep({ $_ !~~ Int }).list, -> $v {
    my sub f(--> Int) { $v }
    my $x = throws({ f() });
    $x ~~ X::TypeCheck::Return && $x.got === $v && $x.expected === Int };
law 'a call no candidate takes is X::Multi::NoMatch', @values.grep({ $_ !~~ Int | Str }).list, -> $v {
    my proto sub m(|) {*}
    my multi sub m(Int $x) { 1 }
    my multi sub m(Str $x) { 2 }
    my $x = throws({ m($v) });
    $x ~~ X::Multi::NoMatch && $x.dispatcher.name eq 'm' && m(1) == 1 && m('a') == 2 };
law 'a literal of the wrong type for a typed parameter is caught when compiled', @names, -> $name {
    so ("sub $name\(Str) \{ \}; $name 42", "sub $name\(Int \$x) \{ \}; $name 'a'").map({ first-of($_, X::TypeCheck::Argument).defined }).all };

# ---- what cannot be assigned to or bound ----

law 'a literal, or what a routine returns, cannot be assigned to: X::Assignment::RO', (flat '120', '1.0', '1e0', '"a"', (^4).map({ ~rnd(100000) })), -> $literal {
    first-of("$literal = 3", X::Assignment::RO).defined && first-of("sub f() \{ $literal \}; f() = 3", X::Assignment::RO).defined };
law 'a value bound to a variable or passed as a parameter cannot be assigned to', @values, -> $v {
    my $x = throws({ my $bound := $v; $bound = 1 });
    my $y = throws({ my sub f($p) { $p = 1 }; f($v) });
    $x.defined && $y.defined && $x.message.contains('Cannot assign') && $y.message.contains('Cannot assign') };
law 'what is not a variable cannot be bound to: X::Bind', @names, -> $name {
    so ("sub $name\() \{ \}; $name\() := 2", "my \$$name; \$$name + 1 := 2").map({ first-of($_, X::Bind).defined }).all };
law 'a whole array or hash slice cannot be bound: X::Bind::ZenSlice', @names, -> $name {
    my ($x, $y) = first-of("my \@$name; \@$name\[] := <a b>", X::Bind::ZenSlice), first-of("my \%$name; \%$name\{} := a => 1", X::Bind::ZenSlice);
    my $three = first-of("my \%$name; \%$name\{} := foo=>1, bar=>2, baz=>3", X::Bind::ZenSlice);
    $x.defined && $x.type === Array && $y.defined && $y.type === Hash && $three.defined && $three.type === Hash };

# ---- numbers ----

law 'a radix outside 2 .. 36 is X::Syntax::Number::RadixOutOfRange', (flat 0, 1, 37, 45, 100, (^5).map({ 38 + rnd(1000) })), -> $radix {
    my $x = first-of(":{$radix}<1>", X::Syntax::Number::RadixOutOfRange); $x.defined && $x.radix == $radix && $x.message.contains(~$radix) };
law 'every radix from 2 to 36 is accepted', (2 .. 36).list, -> $radix { (try EVAL(":{$radix}<10>")) == $radix };
law 'a string that is not a number is X::Str::Numeric, with the string', @names, -> $name {
    my $x = throws({ +$name + 1 }); $x ~~ X::Str::Numeric && $x.source eq $name };
law 'division by zero is X::Numeric::DivideByZero', small-ints, -> $n {
    my ($x, $y, $z) = throws({ $n div 0 }), throws({ $n % 0 }), throws({ ($n / 0).Str });
    $x ~~ X::Numeric::DivideByZero && $y ~~ X::Numeric::DivideByZero && $z ~~ X::Numeric::DivideByZero };
law 'an odd number of elements for a hash is X::Hash::Store::OddNumber', lists-of(<a b c d e>, :max(7)).grep(*.elems % 2).list, -> @l {
    my $x = throws({ my %h = @l; 1 }); $x ~~ X::Hash::Store::OddNumber };
law 'an index past the end of a string is X::OutOfRange', pairs-of(ascii-strings(:n(40)), (1 .. 20).list), -> $s, $k {
    my $x = throws({ $s.substr($s.chars + $k).sink; 1 }); $x ~~ X::OutOfRange && $x.got == $s.chars + $k };
law 'a date that does not exist is X::OutOfRange', (1 .. 12).list, -> $m {
    my $x = first-of(sprintf('Date.new("2013-%02d-32")', $m), X::OutOfRange); $x.defined && $x.got == 32 };

# ---- syntax ----

law 'unless takes no else or elsif: X::Syntax::UnlessElse', <else elsif>, -> $kw {
    first-of("unless 1 \{ \} $kw { $kw eq 'elsif' ?? '42' !! '' } \{ \}", X::Syntax::UnlessElse).defined };
law 'a keyword called as a function is X::Syntax::KeywordAsFunction', <if unless while until for with without given when>, -> $kw {
    my $x = first-of("$kw\() \{\}", X::Syntax::KeywordAsFunction); $x.defined && $x.word eq $kw };
law 'an operator of Perl that Raku spells otherwise is X::Obsolete', ('qr/a/', '"a" . "b"', 's/a/b/i', 'my $a; ${a} = 5', 'for (1; 1; 1) { }',
        'foreach (1..10) { }', 'undef', 'my ($a, $b); $a . $b', 'ord.Cool'), -> $code { first-of($code, X::Obsolete).defined };
law 'a special variable of Perl is X::Syntax::Perl5Var', (flat (^5).map({ '$^' ~ one-of('A' .. 'Z') }), <$" $$ $; $& $` $' $, $. $\ $| $? $@ @- @+ %- %+ %! $#foo>), -> $var {
    first-of("$var = 1;", X::Syntax::Perl5Var).defined };
law 'an empty regex is X::Syntax::Regex::NullRegex', ('/ /', '/ a | /', '/ a || /', '/ a & /', '/ [] /', '/ | /', '/ () /', 's//b/', 'my grammar G { regex foo { } }'),
    -> $code { first-of($code, X::Syntax::Regex::NullRegex).defined };
law 'a placeholder where no block can take it', <$^x @_ %_ $^abc>, -> $ph {
    my ($main, $block) = first-of($ph, X::Placeholder::Mainline), first-of("do \{ $ph \}", X::Placeholder::Block);
    ('mainline' => $main.defined && $main.placeholder eq $ph, 'block' => $block.defined && $block.placeholder eq $ph) };
law 'parameters in the wrong order are X::Parameter::WrongOrder', ('$a?, $b', '*@a, $b', '*@a, $b?', ':$a, $b', '*%h, $b', '$a = 1, $b'), -> $sig {
    my $x = first-of("sub f($sig) \{ \}", X::Parameter::WrongOrder); $x.defined && $x.parameter eq '$b' };
law 'a variable with a name that cannot be declared', ('$0', '$1', '$12'), -> $var {
    first-of("my $var", X::Syntax::Variable::Numeric).defined && first-of("my sub f($var) \{ \}", X::Syntax::Variable::Numeric).defined };
law 'a declaration in a scope it cannot have is X::Declaration::Scope', pairs-of(('has',), <sub package module class>), -> $scope, $what {
    my $x = first-of("$scope $what a \{ \}", X::Declaration::Scope); my $y = $what eq 'sub' ?? first-of("$scope sub a() \{ \}", X::Declaration::Scope) !! $x;
    $x.defined && $x.scope eq $scope && $x.declaration eq $what && $y.defined && $y.scope eq $scope && $y.declaration eq $what };
law 'an attribute outside a class is refused', <module package>, -> $kind {
    my $x = first-of("my $kind A \{ has \$.x \}", X::Attribute::Package); $x.defined && $x.package-kind eq $kind };
law 'what is unfinished says what is missing', ('[1,2', '(1,2', '{ 1', '"abc', 'my @a = <a b', 'say ｢abc', '„foo'), -> $code {
    my @x = thrown($code); so @x && so @x.first(X::Comp | X::Comp::Group) };

# ---- every exception ----

law 'what is thrown is an Exception with a message, and its gist holds the message', (flat
        '$zqundeclared', 'zqnosuch()', '1.zqmethod', 'my Int $x = "a"', '1 div 0', ':99<1>', 'sub f { }; sub f { }', '[1,2', '+"abc" + 1',
        'unless 1 { } else { }', 'die "plain"', 'my %h = 1', 'Date.new("2012-02-30")', 'Mu.new(1)', '$*zqdyn = 1', '/ /'), -> $code {
    my @x = thrown($code);
    ('thrown' => so @x, 'Exception' => so @x.map({ $_ ~~ Exception }).all, 'message' => so @x.map({ .message ~~ Str && .message.chars > 0 }).all,
     'gist' => @x[0].gist.contains(@x[0].message.lines[0].substr(0, 20))) };

table 'thrown', ('42 +', 'my class Foo { method a() { $!bar } }', 'sub f() { $^x }', 'class { $^x }', 'sub f(*@ = 2) { }', 'sub f($x! = 3) { }',
    'sub f($:x) { }', 'sub f($?x) { }', 'sub (Int Str $x) { }', 'sub f($x = 60 is rw) { }', 'CATCH { }; CATCH { }', '1!foo()', 'OUTER := 5',
    'my int $x := 2', 'my $a::::b', 'for my $x (1, 2, 3) { }', ':!foo(3)', 'my $<a>', 'my class A { my $!foo }', 'my $?FILE', 'my $::("foo")',
    'augment class Any { }', 'sub twigil:<@>() { }', 'my @a = 1, => 2', 'sub f(:in(:$in)) { }', '(my $foo) does Int', 'my role R { }; 99 but R("wrong");',
    'for 1, 2', 'my @a()', 'my &a()', '"\u"', 'self', 'class { has $.x = $.y }', '$.a', 'has $.x', 'our multi a() { }', 'multi sub () { }',
    'rx:g/a/', 'my sub f($x, $y:) { }', 'sub foo;', 'constant foo;', '1 <=> 2 <=> 3', 'my class A {...}; my grammar B { ... }', 'my sub a { PRE 0  }; a()',
    'say 1 if 2 if 3 { say 3 }', 'if True if { };', '/\ X/', '/m ** 1 ..2/', 'my \foo', 'my Int a;', '5.', 'BEGIN { die "oh noes!" }', 'my Int (Str $x);',
    'multi sub infix:<=>(\a, \b) { }', 'return 1', 'sub f { ... }; f()', '1∞', '#`', "=begin\n", '"$"'),
    -> $code { thrown($code).map(*.^name).grep({ $_ ne 'X::Comp::Group' }).head(1).join(' ') || 'nothing' };

done-laws;
