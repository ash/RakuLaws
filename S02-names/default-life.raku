# Laws behind roast/S02-names/is_default.t: the life of a variable, an attribute and an element with a default, step by step
# with the values of Roast - unset, incremented, set to Nil, set, and started with a value - and the errors with what they say.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my $subset = 'my subset IntOrNil of Any where Int | Nil; ';
sub steps($e, $default) { "(($e)<>, $default, do \{ $e++; ($e)<> \}, do \{ $e = Nil; ($e)<> \}, do \{ $e = 314; ($e)<> \})" }
sub agree($src, $want) { my $got = EVAL $src; $got eqv $want ?? True !! Mismatch.new(:$got, :$want, :how($src)) }
my @types = '', 'Int ';

# ---- default 42 ----
law 'a scalar, an array and a hash with default 42: unset, ++, Nil, 314, and an initial 768', (@types X (('$v', '$v', '768'), ('@v', '@v[0]', '768'), ('%v', '%v<o>', 'o => 768'))).map(-> ($t, $k) { ($t, |$k) }).List, -> $t, $v, $e, $init {
    ('life' => agree("my $t$v is default(42); " ~ steps($e, "{$v}.VAR.default"), (42, 42, 43, 42, 314)), 'initial' => agree("my $t$v is default(42) = $init; ($e\<>, {$v}.VAR.default)", (768, 42))) };
law 'the same of attributes', (@types X (('$', 'a', '768'), ('@', 'a[0]', '768'), ('%', 'a<o>', 'o => 768'))).map(-> ($t, $k) { ($t, |$k) }).List, -> $t, $s, $e, $init { my $c = "my class A \{ has {$t}{$s}.a is rw is default(42); has {$t}{$s}.b is rw is default(42) = $init; method a_var \{ {$s}!a.VAR \}; method b_var \{ {$s}!b.VAR \} \}; my \$o = A.new; ";
    ('life' => agree($c ~ steps('$o.' ~ $e, '$o.a_var.default'), (42, 42, 43, 42, 314)), 'initial' => agree($c ~ "(\$o.{$e.subst('a', 'b')}<>, \$o.b_var.default)", (768, 42))) };
# ---- default Nil ----
law 'with default Nil: unset, ++, Nil, and an initial 353', (('$v', '$v', '353'), ('@v', '@v[0]', '353'), ('%v', '%v<o>', 'o => 353')).List, -> $v, $e, $init { agree("my $v is default(Nil); my \@r = {$v}.VAR.default === Nil; $e++; \@r.push: $e; $e = Nil; \@r.push: $e === Nil; \@r", [True, 1, True]) && agree("my $v is default(Nil) = $init; ($e\<>, {$v}.VAR.default === Nil)", (353, True)) };
law 'the same of attributes with default Nil', (('$', 'a', '353'), ('@', 'a[0]', '353'), ('%', 'a<o>', 'o => 353')).List, -> $s, $e, $init { my $c = "my class A \{ has {$s}.a is rw is default(Nil); has {$s}.b is rw is default(Nil) = $init; method a_var \{ {$s}!a.VAR \}; method b_var \{ {$s}!b.VAR \} \}; my \$o = A.new; ";
    agree($c ~ "my \@r = \$o.a_var.default === Nil; \$o.$e++; \@r.push: \$o.$e; \$o.$e = Nil; \@r.push: \$o.$e === Nil; \@r", [True, 1, True]) && agree($c ~ "(\$o.{$e.subst('a', 'b')}<>, \$o.b_var.default === Nil)", (353, True)) };
# ---- hashes with a typed key, a typed value or both ----
my @hashes = ('', ''), ('', '{Str:D}'), ('Int ', ''), ('Int ', '{Str:D}');
my @nil-hashes = ('', ''), ('', '{Str:D}'), ('IntOrNil ', ''), ('IntOrNil ', '{Str:D}');
sub as-attribute($t, $k, $d, $init) { "{$subset}my class A \{ has {$t}\%.a{$k} is rw is default($d); has {$t}\%.b{$k} is rw is default($d) = $init; method a_var \{ \%!a.VAR \}; method b_var \{ \%!b.VAR \} \}; my \$o = A.new; " }
law 'a hash of any types, as a variable and as an attribute: also :delete of a set, a deleted and an unknown element', @hashes, -> $t, $k {
    ('variable' => agree("my {$t}\%a{$k} is default(42); my {$t}\%b{$k} is default(42) = o => 768; (|" ~ steps('%a<o>', '%a.VAR.default') ~ ', %a<o>:delete, %a<o>:delete, %a<z>:delete, %b<o>, %b.VAR.default)', (42, 42, 43, 42, 314, 314, 42, 42, 768, 42)),
     'attribute' => agree(as-attribute($t, $k, '42', 'o => 768') ~ '(|' ~ steps('$o.a<o>', '$o.a_var.default') ~ ', $o.a<o>:delete, $o.a<o>:delete, $o.a<z>:delete, $o.b<o>, $o.b_var.default)', (42, 42, 43, 42, 314, 314, 42, 42, 768, 42))) };
law 'the same hashes with default Nil', @nil-hashes, -> $t, $k { my $life = 'my @r = VAR.default === Nil; %a<o>++; @r.push: %a<o>; %a<o> = Nil; @r.push: %a<o> === Nil, (%a<z>:delete) === Nil, %b<o>, VBR.default === Nil; @r';
    ('variable' => agree("{$subset}my {$t}\%a{$k} is default(Nil); my {$t}\%b{$k} is default(Nil) = o => 353; " ~ $life.subst('VAR', '%a.VAR').subst('VBR', '%b.VAR'), [True, 1, True, True, 353, True]),
     'attribute' => agree(as-attribute($t, $k, 'Nil', 'o => 353') ~ $life.subst('%a', '$o.a', :g).subst('%b', '$o.b', :g).subst('VAR', '$o.a_var').subst('VBR', '$o.b_var'), [True, 1, True, True, 353, True])) };

# ---- errors ----
sub fault-of($src, $type) { my $e = exception-of({ EVAL $src }); ($e, |($e ~~ X::Comp::Group ?? (|$e.sorrows, |($e.panic // ())) !! ())).first({ $_ ~~ $type }) }
law 'a default of a wrong type: the error says what was expected and what it got', (
    ('my Int $a is default("foo")', X::Parameter::Default::TypeCheck, Int, 'foo'), ('my Int $a is default(Nil)', X::Parameter::Default::TypeCheck, Int, Nil), ('my Int @a is default("foo")', X::Parameter::Default::TypeCheck, Array[Int], 'foo'), ('my Int @a is default(Nil)', X::Parameter::Default::TypeCheck, Array[Int], Nil),
    ('my Int %a is default("foo")', X::Parameter::Default::TypeCheck, Hash[Int], 'foo'), ('my Int %a is default(Nil)', X::Parameter::Default::TypeCheck, Hash[Int], Nil), ('my class IntFoo { has Int $!a is default("foo") }', X::TypeCheck::Attribute::Default, Int, 'foo'), ('my class IntNil { has Int $!a is default(Nil) }', X::TypeCheck::Attribute::Default, Int, Nil)).map(*.item).List, -> $c {
    my $e = fault-of($c[0], $c[1]); $e.defined && ('expected' => $e.expected === $c[2], 'got' => $e.got eqv $c[3]) || throws-a({ EVAL $c[0] }, $c[1]) };
law 'of and is default in either order', (｢my $a is default("foo") of Int｣ => X::Parameter::Default::TypeCheck, ｢my $a of Int is default("foo")｣ => X::Parameter::Default::TypeCheck, ｢class { has $.a is default("foo") of Int }｣ => X::TypeCheck::Attribute::Default, ｢class { has $.a of Int is default("foo") }｣ => X::TypeCheck::Attribute::Default, ｢class { has Int $.a is default("foo") }｣ => X::TypeCheck::Attribute::Default).map({ (.key, .value) }).List, -> $src, $type { throws-a({ EVAL $src }, $type) };
law 'a native variable takes no default: is, default', ('my int $a is default(42)', 'my int @a is default(42)').List, -> $src { my $e = fault-of($src, X::Comp::Trait::NotOnNative); $e.defined && ('type' => same-str($e.type, 'is'), 'subtype' => same-str($e.subtype, 'default')) || throws-a({ EVAL $src }, X::Comp::Trait::NotOnNative) };
law 'nor does a native hash', (1,), -> $ { my $e = fault-of('my int %a is default(42)', X::Comp::Trait::NotOnNative); $e.defined && $e.subtype eq 'default' };
law 'what may be a default', ('my Any $a is default(3)', 'my class Any3 { has Any $!a is default(3) }', 'my $a is default(Mu)', 'my $a is default(Failure.new)', 'my class NoneFailure { has $!a is default(Failure.new); 1}').List, -> $src { EVAL($src ~ '; 1') == 1 };

# ---- the default of a typed variable, Mu, groups, generics ----
law 'the rest of is_default.t', (
    ('my Int $a; my @r := ($a, do { $a = 3; $a<> }, do { $a = Nil; $a<> }); @r', (Int, 3, Int)), ('my ($a, $b) is default(42); ($a, $b)', (42, 42)), ('my class A { has ($.x, $.y) is default(42) }; my $o = A.new(x => 5); ($o.x, $o.y)', (5, 42)), ('my class D { has Int:D $.a is rw is default(42) }; D.new.a', 42),
    ('my class C { has $.a is default(Mu); has $.b is default(Mu) is rw }; my $c = C.new(:42b); my $b = $c.b; $c.b = Nil; (C.new.a.WHAT =:= Mu, C.new(:42a).a, $b, $c.b.WHAT =:= Mu)', (True, 42, 42, True)),
    ('my $o := class { has Int $.a is rw; has Num $.b }.new; my @r := ($o.a<>, $o.b<>, do { $o.a = 3; $o.a<> }, do { $o.a = Nil; $o.a<> }); @r', (Int, Num, 3, Int)),
    ('my role R[::T] { has $.v is default(T); has %.h is default(T); has @.a is default(T) }; my class C does R[Str:D] {}; my $o = C.new; ($o.v === Str:D, $o.h<the-answer> === Str:D, $o.a[42] === Str:D)', (True, True, True))).List, -> $src, $want { my $got = EVAL $src; alike($got, $want) };
law 'a definite type takes no Nil', (1,), -> $ { fault-of('class { has Int:D $.a is rw is default(Nil) }', X::TypeCheck::Attribute::Default).defined };

done-laws;
