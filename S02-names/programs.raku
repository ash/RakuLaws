# Laws behind roast/S02-names/bare-sigil.t, caller.t, dynamic-scope.t, identifier.t, indirect.t, is_dynamic.t, name.t, our.t,
# pseudo-6d.t, pseudo-6e.t, strict.t and symbolic-deref.t: the programs of Roast itself, each with its value, beside the laws of
# the other files. What pseudo-6e.t says of LEXICAL:: holds in 6.d too and is tried here.
# Not covered: what only 6.e has (SETTING-6e.t and the rest of pseudo-6e.t), and binding with ::=.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub gives($src, $want) { my $got = EVAL $src; $got = $got.List if $got ~~ Seq; alike($got, $want) }
sub cases(*@c) { @c.map({ (.key, .value) }).List }

# ---- the root :: ----
law 'the root :: finds lexicals of this block and of the blocks around it', cases(｢my $x = 1; my $y = 2; (::<$x>, do { my $y = 3; (::<$y>, ::<$x>) })｣ => (1, (3, 1))), -> $src, $want { gives($src, $want) };
law 'and binds them', cases(｢my $x = 1; my $y = 2; { ::<$x> := $y; $y = 1.5; }; ($x, $x =:= $y)｣ => (1.5, True)), -> $src, $want { gives($src, $want) };

# ---- MY:: and LEXICAL:: ----
my @both = ｢my $x = 10; my $y = 11; ($P::x, P::<$x>, P::.{'$x'}, P.WHO.{'$x'})｣ => (10, 10, 10, 10), ｢my $y = 11; my $z; P::.{'$z'} := $y; $z =:= $y｣ => True, ｢my class A1 { our $pies = 14; method pies() { } }; (P::A1.^can('pies').so, $P::A1::pies, P::.{'A1'}.^can('pies').so)｣ => (True, 14, True),
    ｢our $lawsa18 = 19; my $x = 5; my @r = $P::lawsa18, P::.{'$lawsa18'}; $P::lawsa18 := $x; @r.push: $lawsa18 =:= $x; @r｣ => [19, 19, True], ｢my @r; for 1 .. 1 { state $r = 21; @r.push: P::.{'$r'}, $P::r }; @r｣ => [21, 21], ｢my $my = 'P'; my $l = 22; ::($my)::('$l')｣ => 22, ｢my $l = 22; ::.<P>.WHO.<$l>｣ => 22, ｢my $y = 11; { my $y = 12; ($P::y, P::.{'$y'}) }｣ => (12, 12);
sub with-name($p, @c) { @c.map({ (.key.subst(/ <!after \w> 'P' <!before \w> /, $p, :g), .value) }).List }
law 'MY:: finds variables, our aliases, state variables and classes of its scope, and binds them', with-name('MY', @both), -> $src, $want { gives($src, $want) };
law 'LEXICAL:: finds them in the scopes around it too, and built-ins and dynamic variables', with-name('LEXICAL', (|@both[0, 2, 4, 5, 6], ｢my $x = 10; my $y = 11; { my $y = 12; ($P::y, $P::x, P::.{'$y'}, P::.{'$x'}) }｣ => (12, 10, 12, 10),
    ｢my class A1 { our $pies = 14; method pies() { } }; { (P::A1.^can('pies').so, P::.{'A1'}.^can('pies').so) }｣ => (True, True), ｢sub callee { P::.{'$*k'} }; my $*k = 16; callee()｣ => 16, ｢our $lawsb18 = 19; ($P::lawsb18, P::.{'$lawsb18'})｣ => (19, 19), ｢(P::{'&say'} === &say, &P::say === &say)｣ => (True, True))), -> $src, $want { gives($src, $want) };
law 'LEXICAL:: binds them', with-name('LEXICAL', (@both[1], ｢my $x = 10; my $z; { $x = [1,2,3]; $P::z := $x; my @r = $z =:= $x, +[$z]; $z = 15; @r.push: $z, $x; @r }｣ => [True, 1, 15, 15], ｢my $y = 11; my $z; { P::.{'$z'} := $y }; $z =:= $y｣ => True, ｢our $lawsc18 = 19; my $x = 5; $P::lawsc18 := $x; $lawsc18 =:= $x｣ => True,
    ｢sub bind-it($f is rw) { P::.{'$*k'} := $f }; my $*k = 16; my $z = 17; bind-it($z); $*k =:= $z｣ => True)), -> $src, $want { gives($src, $want) };
law 'MY::, OUTER:: and LEXICAL:: list the values too', cases(｢my $x = 'really unlikely value'; (MY::.values.grep({ ($_ // '') eq 'really unlikely value' }).elems > 0, do { OUTER::.values.grep({ ($_ // '') eq 'really unlikely value' }).elems > 0 })｣ => (True, True)), -> $src, $want { gives($src, $want) };

# ---- OUR::, GLOBAL::, PROCESS:: ----
law 'OUR:: reads, binds, goes into a package and makes one', cases(
    ｢{ our $x30 = 31; our $x32 = 33; our $x34 = 35; }; my $x = 39; my $our = 'OUR'; my @r = $OUR::x30, OUR::.<$x32>, ::($our)::('$x34'); $OUR::x30 := $x; OUR::.<$x32> := $x; @r.push: $OUR::x30 =:= $x, $OUR::x32 =:= $x; @r｣ => [31, 33, 35, True, True],
    ｢{ our $x35 = 1; }; my $our = 'OUR'; my @r; our package LawsA36 { { our $x37 = 38; }; @r = defined($OUR::x35), $OUR::x37, defined(OUR::.<$x35>), OUR::.{'$x37'}, defined(::($our)::('$x35')), ::($our)::('$x37') }; @r.push: $OUR::LawsA36::x37, ::($our)::('LawsA36')::('$x37'); @r｣ => [False, 38, False, 38, False, 38, 38, 38],
    ｢$OUR::LawsA40::x = 41; OUR::LawsA40.WHO.<$x>｣ => 41, ｢$OUR::LawsA41::x := 42; OUR::LawsA41.WHO.<$x>｣ => 42), -> $src, $want { gives($src, $want) };
law 'GLOBAL:: in a package is that of the program', cases(｢{ our $x60 = 60; }; package LawsA61 { our @r = $GLOBAL::x60, ::("GLOBAL")::('$x60'), GLOBAL::.<$x60> }; @LawsA61::r｣ => [60, 60, 60], ｢defined(&GLOBAL::say)｣ => False), -> $src, $want { gives($src, $want) };
law 'PROCESS:: in a package, and names assigned in it', cases(｢package LawsA71 { our @r = $PROCESS::IN === $*IN, PROCESS::.<$IN> === $*IN, $::("PROCESS")::IN === $*IN }; @LawsA71::r｣ => [True, True, True], ｢my $was = $*PROGRAM-NAME; $PROCESS::PROGRAM-NAME = "otter"; my $n = $*PROGRAM-NAME; $PROCESS::PROGRAM-NAME = $was; $PROCESS::LAWS_OTHER_VAR = "else"; ($n, $*LAWS_OTHER_VAR)｣ => ('otter', 'else')), -> $src, $want { gives($src, $want) };

# ---- CORE:: ----
law 'CORE:: gives the built-in, shadowed or not, in an EVAL or not', cases(｢my $real = &not; my $core = "CORE"; (&CORE::not === $real, CORE::.<&not> === $real, ::($core)::('&not') === $real)｣ => (True, True, True),
    ｢my $real = &not; my $core = "CORE"; { sub not($x) { $x }; (&CORE::not === $real, CORE::.<&not> === $real, &::($core)::not === $real, EVAL('&CORE::not') === $real, EVAL('CORE::.<&not>') === $real, EVAL('&::($core)::not') === $real, not(True)) }｣ => (True, True, True, True, True, True, True),
    ｢sub f1() { }; sub f2() { }; my $old := &CORE::none; my @r; &CORE::none := &f1; @r.push: &none =:= &f1; CORE::.<&none> := &f2; @r.push: &none =:= &f2; &CORE::none := $old; @r｣ => [True, True], ｢$CORE::_ := 50; $CORE::_｣ => 50), -> $src, $want { gives($src, $want) };
law 'binding through &::("CORE") and $::("CORE")', cases(｢sub f3() { }; my $core = 'CORE'; my $old := &CORE::none; &::($core)::none := &f3; my $r = &none =:= &f3; &::($core)::none := $old; $r｣ => True, ｢my $core = 'CORE'; $::($core)::_ := 51; $::($core)::_｣ => 51), -> $src, $want { gives($src, $want) };
law 'a constant taken from CORE:: at compile time, also in a BEGIN and an EVAL', (1,), -> $ {
    my $p = run($*EXECUTABLE, '-e', ｢use v6.d; our constant &my-not = CORE::<&not>; print "ALIAS: ", my-not(False); EVAL q«our constant &evaled-not = CORE::<&not>; print " EVAL: ", evaled-not(False)»; BEGIN our constant &begin-not = CORE::<&not>; print " BEGIN: ", begin-not(False); BEGIN EVAL q«our constant &begin-evaled-not = CORE::<&not>; print "BEGIN EVAL: ", begin-evaled-not(False), " "»;｣, :out, :err);
    my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); ('out' => same-str($out, 'BEGIN EVAL: True ALIAS: True EVAL: True BEGIN: True'), 'err' => same-str($err, '')) };

# ---- DYNAMIC::, CALLER::, CALLERS::, OUTER:: ----
law 'DYNAMIC:: in every spelling', cases(｢my $dyn = 'DYNAMIC'; my $*x80 = 82; (DYNAMIC::.<$*x80>, ::($dyn)::('$*x80'), defined(::($dyn)::('$*x82')))｣ => (82, 82, False), ｢my $x83 is dynamic = 83; $DYNAMIC::x83｣ => 83, ｢my $dyn = 'DYNAMIC'; my $*x84 = 84; defined($::($dyn)::x84)｣ => False), -> $src, $want { gives($src, $want) };
my $callers = ｢sub f1($f) { my $x is dynamic = 90; my $*bar = 93; $f() }; sub f2($f) { my $x is dynamic = 91; f1($f) }; my $c = 'C'; ｣;
law 'CALLER:: and CALLERS:: in every spelling', <CALLER CALLERS>, -> $p { my $pre = $callers.subst("'C'", "'$p'");
    ((('$C::x', 90), ('C::.<$x>', 90), ('$::($c)::x', 90), ('C::<$*bar>', 93), ('::($c)::(\'$*bar\')', 93)).map(-> ($e, $v) { my $s = $e.subst('C::', $p ~ '::'); $s => gives("{$pre}f1(\{ $s \})", $v) }).List, (('$C::C::x', 91), ('$::($c)::($c)::x', 91)).map(-> ($e, $v) { my $s = $e.subst('C::', $p ~ '::', :g); $s => gives("{$pre}f2(\{ $s \})", $v) }).List,
     'inline blocks' => gives("my \$c = '$p'; my \$y is dynamic = 93; my \@r; if 1 \{ \@r = \${$p}::y, \$::(\$c)::y \}; \@r", [93, 93])).flat.List };
law 'CALLERS:: goes on to callers further up', cases($callers ~ ｢my $*foo = 92; my $cs = 'CALLERS'; (f2({ CALLERS::<$*foo> }), f2({ ::($cs)::('$*foo') }))｣ => (92, 92)), -> $src, $want { gives($src, $want) };
law 'OUTER:: and OUTERS:: go by the text and not by the caller', cases(
    ｢sub f1($f) { my $x is dynamic = 100; $f() }; sub f2($f) { my $*x = 101; $f() }; my $outer = 'OUTER'; my $outers = 'OUTERS'; my @r; my $x = 102; my $y = 103; { my $x = 104; @r.push: $OUTER::x, OUTER::.<$x>, $::($outer)::x; { my $x = 105; my $y = 106; @r.push: $OUTERS::y, $::($outers)::y, $OUTER::OUTER::x, $::($outer)::($outer)::x }; @r.push: f1({ $OUTER::x }), f1({ $::($outer)::x }); { @r.push: f1({ $CALLER::OUTER::x }) } }; @r｣ => [102, 102, 102, 103, 103, 102, 102, 104, 104, 102],
    ｢sub f2($f) { my $*x = 101; $f() }; my $outer = 'OUTER'; my $*x = 107; (f2({ OUTER::<$*x> }), f2({ ::($outer)::('$*x') }))｣ => (107, 107)), -> $src, $want { gives($src, $want) };
law 'caller.t: $CALLER:: in nested subs, from a closure, changed and bound', cases(
    ｢my $a is dynamic = 9; my $sub = sub { $CALLER::a }; my $r; { my $a is dynamic = 3; $r = $sub() }; $r｣ => 3, ｢my $a is dynamic = 9; my $sub2 = sub { $CALLER::a }; my $sub1 = sub { my $a is dynamic = 10; $sub2() }; { my $a is dynamic = 11; $sub1() }｣ => 10,
    ｢my $get = sub { return sub { $CALLER::CALLER::a } }; my $s1 = sub { my $a is dynamic = 3; $get() }; my $s2 = sub { my $a is dynamic = 5; $get() }; my $r1 = $s1(); my $r2 = $s2(); (!(try { $r1() }), !(try { $r2() }))｣ => (True, True),
    ｢my sub foo { my $abc = 17; $CALLER::abc }; my sub bar { my $abc = 42; foo(); 'success' }; ((try bar()) // 'died') eq 'success'｣ => False, ｢my $foo is dynamic = 42; $foo++; { $foo++ }; $foo｣ => 44, ｢my sub modify { $CALLER::foo++ }; my $foo is dynamic = 42; modify(); $foo｣ => 43,
    ｢my sub get_foo { try { $DYNAMIC::foo } }; my $foo is dynamic = 42; get_foo()｣ => 42, ｢my $other = 23; my sub rebind { $CALLER::foo := $other }; my $foo is dynamic = 42; rebind(); my $r = $foo; $other++; ($r, $foo)｣ => (23, 24)), -> $src, $want { gives($src, $want) };

# ---- UNIT::, SETTING:: ----
law 'UNIT:: and SETTING:: in an EVAL are those of the EVAL', cases(｢my $x110 = 112; my $unit = 'UNIT'; { my $x110 = 111; ($UNIT::x110, $::($unit)::x110, EVAL('my $x110 = 113; $UNIT::x110')) }｣ => (112, 112, 113),
    ｢my $unit = 'UNIT'; my $f = EVAL('my $x110 is dynamic = 113; -> $fn { my $x110 is dynamic = 114; $fn(); }'); ($f({ $CALLER::UNIT::x110 }), $f({ $CALLER::($unit)::x110 }))｣ => (113, 113), ｢sub not($x) { $x }; my $s = 'SETTING'; (EVAL('&SETTING::not(True)'), EVAL('&::($s)::not(True)'))｣ => (True, True)), -> $src, $want { gives($src, $want) };
law 'chains of pseudo-packages', ('CORE::CALLERS::CORE::', 'CORE::UNIT::', |<DYNAMIC:: OUTER:: CALLER:: UNIT:: MY:: CORE:: LEXICAL:: OUTERS:: CALLERS:: SETTING:: OUR::>.map(* x 100)).List, -> $c { EVAL('$' ~ $c ~ 'True; 1') == 1 };

# ---- names ----
law 'anonymous variables, as bare-sigil.t has them', cases(｢(my $) === Any && (my @).elems == 0 && (my %).elems == 0｣ => True, ｢((my $ = "foo"), (my @ = 1, 2, 3).List, (my % = baz => "luhrman")<baz>)｣ => ('foo', (1, 2, 3), 'luhrman'), ｢sub f { ++state $ ; }; sub g { ++state $ = 3; }; ((f, f, f), (g, g, g)).map(*.map(+*).List).List｣ => ((1, 2, 3), (4, 5, 6)),
    ｢sub d { state $i = 0; (state @).push( $i++ ) }; d; (+d(), d()[2])｣ => (2, 2), ｢sub f { f(|$) }; 'compiled'｣ => 'compiled'), -> $src, $want { gives($src, $want) };
law 'identifiers with hyphens and apostrophes, and subs with the names of keywords', cases(
    ｢sub don't($x) { !$x }; (don't(0), don't(1))｣ => (True, False), ｢my $a'b'c = 'foo'; $a'b'c｣ => 'foo', ｢sub foo4'b($x) { $x }; foo4'b(3)｣ => 3, ｢my sub foo-bar { 'foo-bar' }; foo-bar()｣ => 'foo-bar', ｢sub if'a($x) {$x}; if'a(5)｣ => 5,
    |<do sub method last next redo>.map(-> $_ { "my sub {$_}-check \{ '{$_}-check' \}; {$_}-check()" => "{$_}-check" }), ｢sub sub($foo) { $foo }; sub('foobar')｣ => 'foobar', ｢my ($x); sub my($a) { $a + 17 }; $x = 5; my($x)｣ => 22, ｢sub loop($a) { $a + 1 }; loop(5)｣ => 6,
    ｢my $res; sub order-beer($what) { $res = "a $what please!" }; order-beer('Pils'); $res｣ => 'a Pils please!', ｢my $tempo; sub andante() { $tempo = 'walking pace' }; andante; $tempo｣ => 'walking pace', ｢my sub xyz($abc) { $abc }; xyz(1);｣ => 1), -> $src, $want { gives($src, $want) };
law 'a name that ends in a hyphen or an apostrophe, or has a digit after one, is no name', (｢sub foo-($x) { ... }｣, ｢sub foo'($x) { ... }｣, ｢sub foob'4($x) { ... }｣, ｢sub foob-4($x) { ... }｣).List, -> $src { throws-a({ EVAL $src }, X::Syntax::Missing) };
law 'classes, subs and methods under a computed name', cases(｢my constant name = 'LawsTestName'; class ::(name) { method f() { 42 } }; (LawsTestName.f, ::(name).^name)｣ => (42, 'LawsTestName'), ｢my constant name = 'a'; sub ::(name) ($x) { $x + 38 }; (a(4), &a.name)｣ => (42, 'a'),
    ｢my class A { method ::('indirect') { 42 }; method ::('with space') { 23 } }; (A.indirect, A."with space"())｣ => (42, 23), "(::('\&say') =:= \&say, ::( '\&say') =:= \&say, ::( '\&say' ) =:= \&say, ::( # a comment\n '\&say' ) =:= \&say)" => (True, True, True, True)), -> $src, $want { gives($src, $want) };
law '.VAR.name of a variable of any kind, typed or not, before and after it gets a value', ((('my $a', 'my Int $a') X ('$a', '$a++')), (('my @a', 'my Int @a') X ('@a', '@a.push(1)')), (('my %a', 'my Int %a') X ('%a', '%a<o>++')), (('my &a',) X ('&a', '&a = -> { ... }'))).map(*.Slip).map(*.List).List, -> $decl, $set { my $n = $decl.words.tail; gives("$decl; my \$was = {$n}.VAR.name; $set; (\$was, {$n}.VAR.name)", ($n, $n)) };
law 'and of a typed & variable', (1,), -> $ { gives('my Int &a; &a.VAR.name', '&a') };
law 'the names of operators', cases(｢(&[==].name, &[=>].name, &[>=].name, &[<=].name, &[<=>].name)｣ => ('infix:<==>', 'infix:«=>»', 'infix:«>=»', 'infix:«<=»', 'infix:«<=>»'), ｢sub infix:«~~>» { "$^a -> $^b\n" }; &[~~>].name｣ => 'infix:«~~>»', ｢sub infix:«~~>\»» { "$^a -> $^b\n" }; &[~~>»].name｣ => 'infix:<~~\>»>',
    ｢sub infix:«\$>» { "$^a -> $^b\n" }; &[$>].name｣ => 'infix:<$\>>', ｢sub infix:<$\<> { "$^a -> $^b\n" }; &[$<].name｣ => 'infix:<$\<>', ｢my $a = 1; ($a.VAR.name, $a.VAR.?name, $a.VAR.+name, $a.VAR.*name)｣ => ('$a', '$a', ('$a',), ('$a',))), -> $src, $want { gives($src, $want) };

# ---- is dynamic, our, strict ----
law 'is dynamic, of a scalar, array and hash, typed or not, also with an argument: unset, set and reset', ((('my $a is dynamic', 'my Int $a is dynamic') X ('$a',)), (('my @a is dynamic', 'my Int @a is dynamic(42)') X ('@a[0]',)), (('my %a is dynamic', 'my Int %a is dynamic(42)') X ('%a<a>',))).map(*.Slip).map(*.List).List, -> $decl, $e { my $v = $e.subst(/<[\[<]> .*/, '');
    gives("$decl; my \@r = {$v}.VAR.dynamic, {$e}.VAR.dynamic; $e = 42; \@r.push: {$e}.VAR.dynamic; $e = Nil; \@r.push: {$e}.VAR.dynamic; \@r", [True, True, True, True]) };
law 'a $* parameter: plain, is copy and is rw', cases(｢my @r; sub visible($type) { @r.push: $*a; $*a = 666 if $type }; sub a($*a) { visible('') }; sub b($*a is copy) { visible(' is copy'); @r.push: $*a }; sub c($*a is rw) { visible(' is rw'); @r.push: $*a }; a(42); b(42); c(my $c = 42); @r.push: $c; @r｣ => [42, 42, 666, 42, 666, 666]), -> $src, $want { gives($src, $want) };
law 'use dynamic-scope, for all and for a list', cases(｢my $a; my @r; { use dynamic-scope; my $b; @r.push: $a.VAR.dynamic, $b.VAR.dynamic }; @r｣ => [False, True], ｢use dynamic-scope <$x @y>; my $x; my @y; my $z; ($x.VAR.dynamic, @y.VAR.dynamic, $z.VAR.dynamic)｣ => (True, True, False)), -> $src, $want { gives($src, $want) };
law 'an our sub and an our variable changed in an EVAL', cases(｢EVAL 'our sub eval_born { 5 }'; &OUR::eval_born()｣ => 5, ｢my enum A <a b c>; my $was = +c; EVAL 'our sub c { "sub c" }'; ($was, +c)｣ => (2, 2), ｢our $laws69460 = 1; EVAL 'class LAWS69460 { $GLOBAL::laws69460++ }'; ($laws69460, (::OUR::LAWS69460.new ~~ ::OUR::LAWS69460))｣ => (2, True)), -> $src, $want { gives($src, $want) };
law 'a sub made in an EVAL is not known outside it', (1,), -> $ { EVAL 'our sub eval_born_too { 5 }'; throws-a({ EVAL 'eval_born_too()' }, X::Undeclared::Symbols) };
law 'no strict', cases(｢no strict; $baz = 'lax'; $baz｣ => 'lax', ｢no strict; class LawsLax { $foo = 42 }; $LawsLax::foo｣ => 42, ｢(6;)｣ => 6, ｢my @r; no strict; %h<a> = 42; { temp %h<b> = 8; @r.push: %h<b> }; { let %h<c> = 9; @r.push: %h<c>; True }; @r.push: %h<d><e>.defined, %h<non-existent> === Any, %h<a>; @r｣ => [8, 9, False, True, 42]), -> $src, $want { gives($src, $want) };
law 'use strict inside no strict: the error suggests a class of nearly that name', (1,), -> $ { my $e = exception-of({ EVAL 'no strict; class Foo { }; { use strict; $foo = 10; }' }); $e ~~ X::Undeclared && $e.suggestions.grep('Foo').elems == 1 };
law 'no strict holds in an EVAL inside it', (1,), -> $ { EVAL('no strict; EVAL(\'$laws-lax-bar\')') === Any };

# ---- symbolic references ----
law 'variables by a name in a string', cases(
    ｢my $a_var = 42; my $b_var = "a_var"; my @r = $::($b_var); $::($b_var) = 23; @r.push: $a_var; $::($b_var) = 'a', 'b', 'c'; @r.push: $a_var; @r｣ => [42, 23, 'a'], ｢my @a_var = <a b c>; my $b_var = "a_var"; my @r = @::($b_var)[1]; @::($b_var) = ('X', 'Y', 'Z'); @r.push: @a_var.join(' '); @::($b_var) = 'u', 'v', 'w'; @r.push: @a_var.join(' '); @r｣ => ['b', 'X Y Z', 'u v w'],
    ｢my %a_var = (a => 42); my $b_var = "a_var"; %::($b_var)<a>｣ => 42, ｢my &a_var := { 42 }; my $b_var = "a_var"; &::($b_var)()｣ => 42, ｢my $outer = 'outside'; { my $inner = 'inside'; my @r = ::('Int') === Int, ::('$inner'), ::('$outer'); ::('$outer') = 'new'; @r.push: $outer; sub c { 'sub c' }; @r.push: ::('&c').(), ::('e') == e; @r }｣ => [True, 'inside', 'outside', 'new', 'sub c', True],
    ｢package LawsOuter { class Inner { } }; class LawsA::B { }; (::('LawsOuter::Inner') === LawsOuter::Inner, ::('LawsOuter::Inner').raku, ::('LawsA::B') === LawsA::B)｣ => (True, 'LawsOuter::Inner', True), ｢$pugs::is::cool = 42; my $cool = "cool"; my $pugsis = 'pugs::is'; ($::("pugs")::is::($cool), $::($pugsis)::($cool))｣ => (42, 42),
    ｢my $a_var is dynamic = 42; my $sub = sub { $::("CALLER")::("a_var") }; $sub()｣ => 42, ｢my $äöü = 42; $::("äöü")｣ => 42, ｢my $*a_global_var = 42; ::('$*a_global_var')｣ => 42, ｢(&::("say") === &say, (&::("so")(42)), &::("truncate")(3.1), (::Array === ::("Array")))｣ => (True, True, 3, True), ｢class LawsA2::B::C {}; ::LawsA2::B::C === ::LawsA2::("B")::C｣ => True,
    ｢try { die 'to set $!' }; ?$::("!")｣ => True, ｢our $symderef_test_var = 42; $::("symderef_test_var")｣ => 42), -> $src, $want { gives($src, $want) };
law 'dynamic variables of the process by a name in a string', cases(｢::('$*IN') === $*IN｣ => True, ｢?::("%*ENV")｣ => True), -> $src, $want { gives($src, $want) };
law 'names that are refused', (('my $pugsis = "pugs::is"; $::($pugsis)cool', X::Syntax::Confused), (' ::().Str ', Exception), ('my $foo::; say $foo;', X::Undeclared)).List, -> $src, $type { throws-a({ EVAL $src }, $type) };

# ---- more of the pseudo-packages ----
law 'MY:: in an inner block binds a variable of the block around it', cases(｢my $x = 10; my $z; { $x = [1,2,3]; $MY::z := $x; my @r = $z =:= $x, +[$z]; $z = 15; @r.push: $z, $x; @r }｣ => [True, 1, 15, 15], ｢my $y = 11; my $z; { MY::.{'$z'} := $y }; $z =:= $y｣ => True), -> $src, $want { gives($src, $want) };
law 'UNIT:: may be named while the program is compiled', (1,), -> $ { my $p = run($*EXECUTABLE, '-e', 'BEGIN { UNIT; Nil }', :out, :err); my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); ('out' => same-str($out, ''), 'err' => same-str($err, ''), 'status' => equal($p.exitcode, 0)) };
law 'every key that a pseudo-package lists is there, and can be read', <MY CORE CALLER OUTER LEXICAL OUTERS DYNAMIC CALLERS UNIT SETTING>, -> $p { my $pseudo = EVAL("my \$here = 1; {$p}::"); my @keys = $pseudo.keys; my @gone = @keys.grep({ !($pseudo{$_}:exists) });
    my @shut = @keys.grep({ my $missing = False; { my $v := $pseudo{$_}; $missing = True if Failure.ACCEPTS($v) && $v.DEFINITE && $v.exception ~~ X::NoSuchSymbol; CATCH { when X::NoSuchSymbol { $missing = True }; default { } } }; $missing });   # CALLER:: of 6.d refuses what is not dynamic, with another error
    ('there' => equal(+@gone, 0), 'readable' => equal(+@shut, 0)) };
law 'DYNAMIC:: sees a dynamic variable that is bound to a value and has no container', (1,), -> $ { my sub bar { (DYNAMIC::<$*BOUND>:exists, DYNAMIC::<$*BOUND>) }; my sub foo { my $*BOUND := pi; bar }; alike(foo(), (True, pi)) };
law 'DYNAMIC:: in a block in the spelling $DYNAMIC::x looks at the one who calls the block', cases(｢my $dyn = 'DYNAMIC'; sub docall($f) { my $x81 is dynamic = 81; $f() }; (docall({ $DYNAMIC::x81 }), docall({ $::($dyn)::x81 }))｣ => (81, 81)), -> $src, $want { gives($src, $want) };

law 'DYNAMIC:: by its name in a string finds a variable without the star, and the process variables with it', cases(｢my $x83 is dynamic = 83; my $dyn = 'DYNAMIC'; $::($dyn)::x83｣ => 83, ｢my $dyn = 'DYNAMIC'; (DYNAMIC::<$*IN> === $PROCESS::IN, ::($dyn)::('$*IN') === $PROCESS::IN)｣ => (True, True)), -> $src, $want { gives($src, $want) };

law 'binding through DYNAMIC:: binds in GLOBAL:: if the name is there, else in PROCESS::, and reads them in that order', (1,), -> $ {
    my sub look { (DYNAMIC::<$*LAWS-P>:exists, DYNAMIC::<$*LAWS-P>, DYNAMIC::<$*LAWS-G>) }; my sub inner { DYNAMIC::<$*LAWS-P> := 'bind into PROCESS'; DYNAMIC::<$*LAWS-G> := 'bind into GLOBAL' };
    PROCESS::<$LAWS-P> = 'via PROCESS'; PROCESS::<$LAWS-G> = 'must be shadowed'; GLOBAL::<$LAWS-G> = 'via GLOBAL'; my $seen = look(); inner();
    ('read' => alike($seen, (True, 'via PROCESS', 'via GLOBAL')), 'PROCESS' => same-str(PROCESS::<$LAWS-P>, 'bind into PROCESS'), 'GLOBAL' => same-str(GLOBAL::<$LAWS-G>, 'bind into GLOBAL'), 'shadowed' => same-str(PROCESS::<$LAWS-G>, 'must be shadowed')) };

# Rakudo 2026.11 loses a variable that is declared after one was made by its first use.
law 'a variable declared after one that no strict made keeps its value', (5, 'a', 2.5), -> $v { gives('no strict; $h = 42; my $r = ' ~ $v.raku ~ '; ($h, $r).List', (42, $v)) };

done-laws;
