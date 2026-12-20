# Laws behind the single cases of roast/S12-attributes: instance.t, class.t, augment-and-initialization.t, defaults.t, native.t, smiley.t and undeclared.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Each program of a table gives what stands beside it.
sub text($v) { $v ~~ Positional ?? $v.map({ text($_) }).join(' ') !! $v.defined ?? ~$v !! $v.^name }
sub gives($name, @cases) { law $name, @cases, -> $program, $want { my $got = try { text(EVAL($program)) }; same-str($got // "died with {$!.^name}", $want) } }

# Programs about one thing each.
gives 'attributes that hold code', (('my class C { has &!m = method { "OH HAI" }; method f { self.&!m() } }; C.new.f', 'OH HAI'), ('my class C { has &!m = sub { "ok" }; method f { &!m() } }; C.new.f', 'ok'), ('my class C { has &!x; method f { &!x //= { "ook!" }; (defined &!x) ~ &!x() } }; C.new.f', 'Trueook!'), ('my class C { has &!x; method f { &!x //= -> $n { $n + 1 }; &!x(4) } }; C.new.f', '5'));
gives 'names inside a class: lexicals, a sub with has, a method all, a bound attribute', (('my class C { has $.a; method x(Str $x) { }; method all() { $!a } }; C.new(a => 5).all', '5'), ('my class C { sub f { has $.x } }; C.new(x => 42).x', '42'), ('my class C { has $.x = 17; method m() { my $x = 42; return $x } }; C.new.m', '42'), ('my class C { has $x = 17; method m() { my $x = 42; return $x } }; C.new.m', '42'),
    ('my class C { has $.x; method foo { $!x := 42 } }; my $a = C.new; $a.foo; $a.x', '42'), ('my class C { has $.x; method foo { my $y = 1; $!x := $y; $y = 7 } }; my $a = C.new; $a.foo; $a.x', '7'));
gives 'a class with an object of another that does the same role', (('my role R { has $.r is rw; method t($a, $b, $c) { $a + $b + $c } }; my class B does R { }; my class C does R { has $!b; has $.s; submethod BUILD { $!b = B.new; $!s = $!b.t(1, 2, 3) } }; C.new.s', '6'), ('my role R { method t(*@x) { @x.sum } }; my class B does R { }; my class C does R { has B $.b .= new; method u { $!b.t(1, 2) + self.t(3) } }; C.new.u', '6'));
# The pragma.
law 'use attributes wants exactly one smiley, and cannot be switched off', (('use attributes', X::Pragma::MustOneOf, { name => 'attributes' }), ('no attributes', X::Pragma::CannotWhat, { name => 'attributes', what => 'no' }), ('use attributes "bar"', X::Pragma::UnknownArg, { name => 'attributes', arg => 'bar' }), ('use attributes "x", "y"', X::Pragma::UnknownArg, { name => 'attributes' }), ('use attributes :U, :D', X::Pragma::OnlyOne, { name => 'attributes' }),
    ('use attributes :foo', X::InvalidTypeSmiley, { name => 'foo' }), ('use attributes :bar', X::InvalidTypeSmiley, { name => 'bar' }), ('my Int:foo $a', X::InvalidTypeSmiley, { name => 'foo' }), ('my Str:Dx $a', X::InvalidTypeSmiley, { name => 'Dx' })), -> $program, $type, %has { my $e = exception-of { EVAL $program };
    ('type' => $e.WHAT.isa($type) || $e ~~ $type, |%has.sort.map({ .key => same-str(~($e."{.key}"() // 'nothing'), .value) })) };

done-laws;
