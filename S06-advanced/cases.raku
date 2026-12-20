# Laws behind roast/S06-advanced/{callframe,callsame,dispatching,lexical-subs,return,return-prioritization,return_function,
# stub,wrap,recurse}.t: the programs of those files with their own values and a few more.
# Not covered: caller (Raku has none), supersede for a sub (neither engine has it).
use lib $*PROGRAM.parent(2).add('lib').Str;
use soft;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

my sub lives(&code) { my $r = True; { code(); CATCH { default { $r = .^name ~ ': ' ~ .message.lines.head } } }; $r }

# callframe.
my sub in-a-sub { callframe }
my sub caller-file { callframe(1).file }
my sub seen-from-a-loop($n) { my $g; for ^$n { next if $_ < $n - 1; $g = callframe.gist }; $g }
law 'callframe() is a CallFrame, wherever it is asked', (callframe, in-a-sub, { callframe }(), (for ^1 { callframe }).head, CallFrame.new(0)), { ('type' => $_ ~~ CallFrame, '.^name' => same-str(.^name, 'CallFrame')) };
law 'its .raku begins with CallFrame. and its .gist with the name of the program', ('here', 'sub', 'block'), -> $where {
    my $frame = $where eq 'sub' ?? in-a-sub() !! $where eq 'block' ?? { callframe }() !! callframe;
    ('.raku' => $frame.raku.starts-with('CallFrame.'), '.gist' => $frame.gist.starts-with($*PROGRAM-NAME)) };
law 'it can be asked as often as one likes', (1, 10, 300), -> $n { my @files; for ^$n { @files.push: caller-file }; my @mapped = (^$n).map({ caller-file }).eager;
    ('.file' => alike(@files.grep(*.contains('cases.raku')).elems, $n), 'lives in a map' => alike(@mapped.grep(Str).elems, $n), '.gist in a loop' => seen-from-a-loop($n).contains('cases.raku')) };
law 'the file of the frame above stays the same, however often a block is called', (1, 300, 600, 600, 3000, 3000, 3000), -> $n { my @files = (^$n).map({ caller-file }).eager; alike(@files.unique.grep(!*.contains('cases.raku')).List, ()) };
law '.annotations of a frame can be read', (0, 1, 2), -> $n { callframe($n).annotations ~~ Associative };
law 'and tell the line and the file', (0, 1), -> $n { my %a = callframe($n).annotations; ('line' => so (%a<line> // 0).Int > 0, 'file' => so (%a<file> // '').contains('raku')) };
law 'the frames have an end, and all up to it can be looked at', (1 .. 4).list, -> $deep {
    my sub look { my $n = 0; for ^10_000 { if callframe($_) -> $c { my $ = $c.code ?? $c.code.name !! '?'; $n++ } else { last } }; $n }
    my sub down($d) { $d ?? down($d - 1) !! look() };
    my $n = look(); my $m = down($deep); 0 < $n < $m < 10_000 };
my sub names-of { my @n = callframe(0).code.name, callframe(1).code.name; @n.push: callframe(0).code ~~ Sub, callframe(1).code ~~ Sub; @n.List }
my sub asks { names-of }
law '.code is the sub that runs, and the one that called it', (1, 2, 3), -> $ { alike(asks, ('names-of', 'asks', True, True)) };
law 'the frame above has its lexicals under .my: a dynamic one can be set, another not', (42, 'x', 2.5), -> $v {
    my $x is dynamic = $v; my $y = 353; my &keeps = { $y }; my $died = False;
    my sub above { my $was = callframe(1).my.<$x>; callframe(1).my.<$x> = 23; my $other = callframe(1).my.<$y>; { callframe(1).my.<$y> = 768; CATCH { default { $died = True } } }; ($was, $other) }
    my $saw = above; ('read' => alike($saw, ($v, 353)), 'set' => alike($x, 23), 'not set' => $died && alike($y, 353)) };
law 'the frame above is the right one, each of many times, as callframe(1) and as CallFrame.new(1)', (1, 3, 30), -> $n { my $seen = 0;
    my multi sub a() { ++$seen if callframe(1).my.EXISTS-KEY(<$here>) }; my multi sub b() { ++$seen if CallFrame.new(1).my.EXISTS-KEY(<$here>) };
    my sub ten-a { my $here = 1; a; a; a; a; a; a; a; a; a; a; $here }; my sub ten-b { my $here = 1; b; b; b; b; b; b; b; b; b; b; $here };
    ten-a for ^$n; my $a = $seen; $seen = 0; ten-b for ^$n; ('callframe(1)' => alike($a, 10 * $n), 'CallFrame.new(1)' => alike($seen, 10 * $n)) };

# callsame and nextsame.
law 'callsame in a multi goes to the next candidate, once each', (71754, 0, -1), -> $n { my @called;
    my multi m(Numeric $x) { @called.push: 'Numeric'; $x }; my multi m(Int $x) { @called.push: 'Int'; callsame }; my $r = m($n);
    ('order' => alike(@called.List, ('Int', 'Numeric')), 'value' => alike($r, $n)) };
law 'callsame and nextsame with nobody to go to are X::NoDispatcher', ('sub f($n) { if $n { callsame; } }; f(1)', 'sub f($n) { if $n { nextsame; } }; f(1)', 'sub f { callwith(1) }; f', 'sub f { nextwith(1) }; f', '{nextsame}()', '{callsame}()'), -> $code {
    throws-a({ EVAL $code }, X::NoDispatcher) };
law 'a wrapper is asked for the same arguments, or for others, and a method of the parent takes them', (21, 0, -4), -> $n {
    my class Foo { method foo($v) { $v * 2 } }; my class Bar is Foo { multi method foo(Int $v) { nextsame }; multi method foo(Str $v) { nextwith $v.Int } };
    ('nextsame' => alike(Bar.new.foo($n), 2 * $n), 'nextwith' => alike(Bar.new.foo(~$n), 2 * $n)) };
law 'a candidate is found for a native integer after ;;', (1, 0, 4_000_000_000), -> $v { my $dispatched = False;
    my proto sub foo(Int:D, uint32) {*}; my multi sub foo(0;; uint32) { $dispatched = True }; foo 0, my uint32 $ = $v; alike($dispatched, True) };
law 'nextcallee is the sub that would come next, and leaves the chain whole', (1, 2, 3), -> $ { my @order;
    my class C1 { method foo(|) { @order.push: 'C1' } }; my class C2 is C1 { method foo(|args) { @order.push: 'C2'; my &callee = nextcallee; self.&callee(|args) } };
    my class C3 is C2 { method foo(|args) { @order.push: 'C3'; nextsame } }; C3.new.foo; alike(@order.List, <C3 C2 C1>) };
law 'a wrapped method in the middle of a chain is asked in its turn, and so is a wrapped candidate', ('The Answer',), -> $s { my @order;
    my class C1 { method foo { @order.push: 'C1'; nextsame }; proto method bar(|) {*}; multi method bar(Str $s) { @order.push: 'C1::bar(Str)' }; multi method bar(Any $v) { @order.push: "C1::bar(Any:{ $v.^name })" } };
    my class C2 is C1 { method foo { @order.push: 'C2'; nextsame }; multi method bar(Str:D $s) { @order.push: 'C2::bar(Str:D)'; callsame }; multi method bar(Int $i) { @order.push: 'C2::bar(Int)'; callsame } };
    my class C3 is C2 { method foo { @order.push: 'C3'; nextsame }; multi method bar(Code $c) { @order.push: 'C3::bar(Code)' } };
    C2.^find_method('foo', :no_fallback).wrap(my method foo { @order.push: 'wrapper'; nextsame });
    C2.^find_method('bar', :no_fallback).candidates[0].wrap(my method bar (|) { @order.push: 'wrapper::bar'; callsame });
    my sub asked(&code) { @order = (); code(); @order.List }
    ('methods' => alike(asked({ C3.new.foo }), <C3 wrapper C2 C1>), 'a candidate with no wrapper' => alike(asked({ C3.new.bar(42) }), ('C2::bar(Int)', 'C1::bar(Any:Int)')),
     'a wrapped one' => alike(asked({ C3.new.bar($s) }), ('C2::bar(Str:D)', 'wrapper::bar', 'C1::bar(Str)')), 'the first wrapped' => alike(asked({ C2.new.foo }), <wrapper C2 C1>)) };

# Subs that are lexical.
law 'a sub in a sub can be called there, also by another one and by EVAL, and nowhere else', ('g', 'x'), -> $v {
    my sub f() { my sub g() { $v }; my sub h() { g() }; h() }; my sub by-eval { my sub test-this { $v }; EVAL 'test-this()' };
    ('by another' => alike(f(), $v), 'by EVAL' => alike(by-eval, $v), 'not outside' => throws-a({ EVAL 'sub f() { my sub g77() { 1 } }; g77' }, X::Undeclared::Symbols)) };
law 'a parameter &foo hides the sub foo, and an operator as a parameter the operator', (1, 0, 5), -> $n {
    my sub foo($x) { $x + 1 }; my sub callit(&foo) { foo($n) }; my sub infix:<@@>($x, $y) { $x + $y }; my sub foo2(&infix:<@@>) { $n @@ 3 };
    ('the sub' => alike(foo($n), $n + 1), 'the parameter' => alike(callit({ $^x + 2 }), $n + 2), 'the operator' => alike($n @@ 3, $n + 3), 'the operator given' => alike(foo2({ $^a * $^b }), 3 * $n)) };
law 'an inner sub hides the outer one of its name, as long as it is in sight', ('inner', 1), -> $v { my @seen; my sub a { 'outer' }; { my sub a { $v }; @seen.push: a() }; @seen.push: a(); alike(@seen.List, ($v, 'outer')) };
law 'a sub in a package without our is not seen from outside, and with our it is', ('f', 'g2'), -> $name {
    ('without' => (try { EVAL "package TestScope \{ sub $name \{ 5 \} \}; TestScope::{ $name }()" } // 'died') eqv 'died', 'with' => alike(EVAL("package TestScope \{ our sub $name \{ 5 \} \}; TestScope::{ $name }()"), 5)) };
law 'two subs of one name, or a method twice, are X::Redeclaration', ('sub a { }; sub a { }', 'sub hail {26}; sub hail {10}', 'my class A { has Str method foo(--> Int) { "hi" } }'), -> $code { throws-a({ EVAL $code }, X::Redeclaration) };
law 'a sub called again by itself has its own variables', (1, 2, 5), -> $n { my @seen; my sub foo($a, $f) { foo('z' ~ $f, $f - 1) if $f; @seen.push: $a }; foo('A', $n);
    alike(@seen.List, (|(1 .. $n).map({ "z$_" }), 'A')) };

# Stubs.
law 'a stub can be declared and defined later; called, ... and !!! are X::StubCode and ??? lives', (42, 'x'), -> $v {
    my &r = EVAL 'my $v; sub set($x) { $v = $x }; sub lightning {...}; sub lightning { $v }; sub hail {???}; sub hail { $v }; sub wind {!!!}; sub wind { $v }; -> $x { set($x); (lightning, hail, wind) }';
    ('defined later' => alike(r($v), ($v, $v, $v)), '...' => throws-a({ EVAL 'sub l {...}; l().sink' }, X::StubCode), '!!!' => throws-a({ EVAL 'sub w {!!!}; w()' }, X::StubCode),
     '???' => lives({ quietly { my sub h {???}; h() } }), 'not called' => lives({ my $ = sub {...} })) };
law '... goes off when its value is used, at once under fatal', (1, 2), -> $ {
    ('used' => lives({ (sub {...}).() ~ '' }) !=== True, 'under fatal' => lives({ use fatal; (sub { ... }).(); Nil }) !=== True) };
law 'sub foo; is refused', ('sub foo;', 'sub foo($x);'), -> $code { throws-a({ EVAL $code }, X::UnitScope::Invalid) };

# return: what comes back, in the four ways to write it.
my sub shown($v) { ($v.WHAT.^name, $v.elems, $v[0], $v[1], $v[2]) }
law 'an array comes back with its items, returned or last, and a list is stored in an array', (('foo', 'bar', 'baz'), (1, 2.5, 'x')), -> @v {
    my sub a1 { my @foo = @v; return @foo }; my sub a2 { my @foo = @v; @foo }; my sub a3 { return (@v[0], @v[1], @v[2]) }; my sub a4 { (@v[0], @v[1], @v[2]) };
    my sub r1 { my $foo = [@v[0], @v[1], @v[2]]; return $foo }; my sub r2 { my $foo = [@v[0], @v[1], @v[2]]; $foo }; my sub r3 { return [@v[0], @v[1], @v[2]] }; my sub r4 { [@v[0], @v[1], @v[2]] };
    my @a1 = a1(); my @a2 = a2(); my @a3 = a3(); my @a4 = a4(); my $r1 = r1(); my $r2 = r2(); my $r3 = r3(); my $r4 = r4(); my $want = ('Array', 3, |@v);
    ('return @foo' => alike(shown(@a1), $want), '@foo' => alike(shown(@a2), $want), 'return ( )' => alike(shown(@a3), $want), '( )' => alike(shown(@a4), $want),
     'return $foo' => alike(shown($r1), $want), '$foo' => alike(shown($r2), $want), 'return [ ]' => alike(shown($r3), $want), '[ ]' => alike(shown($r4), $want)) };
law 'a scalar comes back as it is, in the same four ways', ('foo', 42, Nil, Int), -> $v { my sub s1 { my $foo = $v; return $foo }; my sub s2 { my $foo = $v; $foo }; my sub s3 { return $v }; my sub s4 { $v }; my $want = do { my $x = $v; $x };
    ('return $foo' => alike(s1(), $want), '$foo' => alike(s2(), $want), 'return' => alike(s3(), $v), 'last' => alike(s4(), $v)) };
law 'a hash comes back with its keys, also in a container, and can be asked at once', ({ foo => 1, bar => 2, baz => 3 }, { a => 'x' }), -> %v {
    my sub h1 { my %foo = %v; return %foo }; my sub h2 { my $foo = %v.clone; return $foo }; my %h = h1(); my $h = h2();
    ('%' => %h ~~ Hash && alike(%h.pairs.sort.List, %v.pairs.sort.List), '$' => $h ~~ Hash && alike($h.pairs.sort.List, %v.pairs.sort.List), '.keys' => alike(+(h1().keys), %v.elems) && alike(+(h2().keys), %v.elems),
     '<key>' => so(%v.keys.map({ h1(){$_} eqv %v{$_} && h2(){$_} eqv %v{$_} }).all)) };
my sub bare { return }; my sub no-code { }; my sub gives-empty { return Empty }; my sub gives-slip { return slip }; my sub gives-list { return () }; my sub last-list { () };
law 'return alone and no code at all give Nil', (&bare, &no-code), -> &f { my @l = <some values>; @l = f(); my $s = 'hello'; $s = f();
    ('Nil' => f() =:= Nil, 'in an array' => alike(@l, [Any]), 'in a scalar' => !$s.defined && $s === Any) };
law 'Empty and slip are false, are 0 and leave no place in an array', (&gives-empty, &gives-slip), -> &f { my @l = <some values>; @l = 1, f(), 3;
    ('false' => !f(), '0' => f() == 0, 'in an array' => alike(@l, [1, 3])) };
law 'an empty list is false, and makes an array empty', (&gives-list, &last-list), -> &f { my @l = <some values>; @l = f(); ('false' => !f(), 'in an array' => alike(@l, [])) };

law 'return in a block leaves the sub that was written around it, whoever calls the block', (42, 'x', 0), -> $v {
    my sub c1(&b) { c2(&b); 12 }; my sub c2(&b) { c3(&b); return 24 }; my sub c3(&b) { b(); return 36 }; my sub hand-on($x, &b) { b($x); return 24 };
    my sub alone { c3 { return $v } }; my sub nested { { { c3 { return $v } } } }; my sub pointy { { hand-on $v, -> $x { return $x } } }; my sub deep { c1 { return $v } };
    my class Foo { method u3(&b) { b(); 36 }; submethod u2(&b) { self.u3(&b); 24 }; method u1(&b) { self.u2(&b); 12 }; method m { self.u1({ return $v }) }; submethod sm { self.u1({ return $v }) } }; my sub s { Foo.new.u1({ return $v }) };
    ('one' => alike(alone, $v), 'nested' => alike(nested, $v), 'pointy' => alike(pointy, $v), 'through three' => alike(deep, $v), 'method' => alike(Foo.new.m, $v), 'submethod' => alike(Foo.new.sm, $v), 'sub' => alike(s, $v)) };
law 'several values and a pair come back as a list of them', (3, 'x'), -> $v { my sub named() { return 1, 2, :c($v) }; my sub two { return 1, 2; };
    ('.elems' => alike(named().elems, 3), 'the pair' => alike(named()[2].key, 'c') && alike(named()[2].value, $v), 'two' => alike(two(), (1, 2))) };
law 'two semicolons after the last value change nothing', (1, 'x'), -> $v { my sub f { $v;; }; alike(f(), $v) };
law 'a class whose new gives nothing can be asked for one', (1, 2), -> $ { my class C { method new() { } }; my $died = lives({ my $c = C.new }); ('lives' => $died, 'Nil' => C.new =:= Nil) };
law 'return in the block of a map leaves the sub', (1, 'x'), -> $v { my sub bar($code) { $code() }; my sub foo { bar { return $v }; return 2 }; my sub baz { eager map { return $v }, 1; return 2 };
    ('a block' => alike(foo, $v), 'map' => alike(baz, $v)) };
my sub to-int($x --> Int) { $x }; my subset Odd of Int:D where * % 2; my sub to-odd($x --> Odd) { $x }
law 'a value goes through a return type if it is one, or Nil or a Failure', (42, 13, Int, Nil, 42.0, 13.0, Cool, 'x'), -> \v {
    my sub got(&f) { my $r = 'died'; { $r := f(v); CATCH { when X::TypeCheck::Return { } } }; $r };
    my $int = v =:= Nil || v ~~ Int; my $odd = v =:= Nil || (v ~~ Int && v.defined && v % 2 == 1);
    ('Int' => $int ?? (v =:= Nil ?? got(&to-int) =:= Nil !! alike(got(&to-int), v)) !! alike(got(&to-int), 'died'), 'subset' => $odd ?? (v =:= Nil ?? got(&to-odd) =:= Nil !! alike(got(&to-odd), v)) !! alike(got(&to-odd), 'died')) };
law 'a Failure goes through any return type', ('a', 'b'), -> $m { my $f := to-int(Failure.new($m)); my $g := to-odd(Failure.new($m)); my $r = ('Int' => $f ~~ Failure, 'subset' => $g ~~ Failure); $f.so; $g.so; $r };
law 'a wrong value returned by a method is X::TypeCheck::Return', ('my class A { has Int method foo() { return "hi" } }; A.foo', 'my class A { method foo(--> Int) { "hi" } }; A.foo', 'sub f(--> Str) { 1 }; f'), -> $code { throws-a({ EVAL $code }, X::TypeCheck::Return) };
law '.return on a value is return', (42, 'x'), -> $v { alike(sub { $v.return; 1 }(), $v) };
law 'a container that holds Nil passes a type with :D', (1, 2), -> $ { my $died = lives({ my sub foo(--> Callable:D) is rw { my $x is default(Nil) = Nil; $x }; my $ = foo; Nil }); alike($died, True) };
law 'a pair returned by a sub can be a named argument of the next, and two of them are two pairs', ('1', 'abc'), -> $v { my sub f() { return :x($v) }; my sub h(:$x) { $x }; my sub two() { return ((:x($v)), (:y(2))) }; my ($a, $b) = two();
    ('as a named argument' => alike(h(|f), $v), 'two pairs' => $a ~~ Pair && $b ~~ Pair) };

# LEAVE.
law 'LEAVE runs after the value is known, also when a block inside returns for the sub outside', (1, 'x'), -> $v { my $val = 0;
    my sub s() { LEAVE $val = 7; return $v }; my $a = s(); my $one = $val; $val = 0; my sub t(&code) { LEAVE $val = 7; code() }; my sub t2() { t({ return $v }) }; my $b = t2();
    ('return' => alike($a, $v) && alike($one, 7), 'a return that goes through' => alike($b, $v) && alike($val, 7)) };
law 'return in LEAVE takes the place of the value, returned or last', (1, 'x'), -> $v { my sub a() { LEAVE return $v; return 0 }; my sub b() { LEAVE return $v; 0 }; ('returned' => alike(a(), $v), 'last' => alike(b(), $v)) };
law 'return in LEAVE does not stop a return that is on its way further out', (1, 'x'), -> $v { my $val = 0; my sub s(&code) { LEAVE return 2; code() }; my sub s2(&code) { s(&code); $val = 1 }; my sub s3() { s2({ return $v }); return 0 }; my $r = s3();
    ('value' => alike($r, $v), 'nothing after it ran' => alike($val, 0)) };
law 'a block called in LEAVE can return for the sub around it', (1, 'x'), -> $v { my sub s(&code) { return 0; LEAVE { code() } }; my sub s2() { s({ return $v }); return 2 }; alike(s2(), $v) };
law 'a call in LEAVE that returns itself does not disturb a return on its way', (5, 'x'), -> $v { my $val; my sub s() { return $v }; my sub s1(&code) { code(); LEAVE { $val = s } }; my sub s2() { s1({ return 1 }); return 2 }; my $r = s2();
    ('value' => alike($r, 1), 'LEAVE ran' => alike($val, $v)) };

# Wrapping.
law 'wrappers are put on and taken off in any order, and the log tells which ran', (1, 2, 3), -> $ { my @log;
    my sub foo { push @log, 'foo' }; my sub wrapper { push @log, 'wrapper before'; try { callwith() }; push @log, 'wrapper after' }; my sub other { push @log, 'wrapper2'; try { callwith() } };
    my sub ran(&code) { @log = (); code(); @log.join('|') }
    my @seen = ran({ foo() }), ran({ wrapper() }); my $one = &foo.wrap(&wrapper); @seen.push: ran({ foo() }); my $two = &foo.wrap(&other); @seen.push: ran({ foo() });
    &foo.unwrap($two); @seen.push: ran({ foo() }); &foo.unwrap($one); @seen.push: ran({ foo() }); $one = &foo.wrap(&wrapper); $two = &foo.wrap(&other); &foo.unwrap($one); @seen.push: ran({ foo() });
    ('in turn' => alike(@seen.List, ('foo', 'wrapper before|wrapper after', 'wrapper before|foo|wrapper after', 'wrapper2|wrapper before|foo|wrapper after', 'wrapper before|foo|wrapper after', 'foo', 'wrapper2|foo')),
     'not twice' => lives({ &foo.unwrap($one) }) !=== True) };
law 'a sub that was never wrapped can not be unwrapped', (1, 2), -> $ { my sub foo { }; lives({ &foo.unwrap() }) !=== True };
law 'a wrapper adds to what callsame gives, and the handle takes it off', ('Hi', 'Good day'), -> $v { my sub hi { $v }; my @seen = hi; my $handle; my $on = lives({ $handle = &hi.wrap({ callsame() ~ ' there' }) }); @seen.push: hi; my $true = so $handle; my $off = lives({ &hi.unwrap($handle) }); @seen.push: hi;
    ('wrap' => $on, 'the handle' => $true, 'unwrap' => $off, 'values' => alike(@seen.List, ($v, "$v there", $v))) };
law 'ten wrappers that each add one add ten', (1, 2, -7), -> $n { my sub levelwrap($x) { return $x }; my @seen = levelwrap($n);
    for 1 .. 10 { &levelwrap.wrap({ callwith($^t + 1) }); @seen.push: levelwrap($n) }; alike(@seen.List, (0 .. 10).map($n + *).List) };
law 'a wrapper in the middle can be taken away', ('z', 'abc'), -> $v { my sub fa { return $v }; my @seen = fa; my $middle = &fa.wrap(sub { return 'y' ~ callsame }); @seen.push: fa; &fa.wrap(sub { return 'x' ~ callsame }); @seen.push: fa; &fa.unwrap($middle); @seen.push: fa;
    alike(@seen.List, ($v, "y$v", "xy$v", "x$v")) };
law 'each wrapper put on in a loop keeps the variable of its turn', ('japhb', 'masak'), -> $who { my $wrapped; my sub meet($person) { return "meet $person" }; my sub greet($person) { return "greet $person" };
    for &greet, &meet -> $wrap { my $name = $wrap.name; $wrap.wrap({ $wrapped = $name; callsame }) }; my $before = $wrapped.defined;
    my $g = greet($who); my $by = $wrapped; $wrapped = Nil; my $m = meet($who); ('none yet' => !$before, 'greet' => alike(($g, $by), ("greet $who", 'greet')), 'meet' => alike(($m, $wrapped), ("meet $who", 'meet'))) };
law '.restore on the handle takes the wrapper off', (1, 5), -> $n { my sub foo() { $n }; my $h = &foo.wrap(-> { 1 + callsame }); my $on = foo(); $h.restore(); alike(($on, foo()), ($n + 1, $n)) };
law 'wrappers from a loop are run from the last to the first, around the sub', (1, 3, 5), -> $n {
    my @t = gather { my sub triangle { take '=' x $n }; for reverse ^$n -> $k { &triangle.wrap({ take '=' x $k; callsame; take '=' x $k }) }; triangle() };
    alike(@t.List, (|(0 .. $n), |(0 ..^ $n).reverse).map('=' x *).List) };
law 'a multi can be wrapped as a whole', (5, 0, 1.5), -> $x { my multi multi-to-wrap($n) { $n * 2 }; my $h = &multi-to-wrap.wrap({ 2 * callsame }); my $r = multi-to-wrap($x); &multi-to-wrap.unwrap($h); ('wrapped' => alike($r, 4 * $x), 'and not' => alike(multi-to-wrap($x), 2 * $x)) };

# An accessor wrapped by a trait, through a role mixed into the attribute, with four ways to hand its container on.
my %way; BEGIN %way = 'bound first' => sub ($obj, |args) is rw { my \c := callsame; c }, 'return-rw callsame' => sub ($obj, |args) is rw { return-rw callsame }, 'callsame' => sub ($obj, |args) is rw { callsame }, 'nextsame' => sub ($obj, |args) is rw { nextsame };
my $didfoo;
my role Wraps { has $.way is rw; method apply_handles($attr: Mu $pkg) { $pkg.^find_method($attr.name.subst(/ ^ .. /, '')).wrap(%way{$attr.way}) }; method foo { $didfoo++ } }
multi trait_mod:<is>(Attribute $var, :$wtf!) { die 'Must have accessor' unless $var.has_accessor; $var.set_rw; $var does Wraps; $var.way = $wtf; $var.foo }
my class One { has $.x is rw is wtf('bound first') = 16 }
my class Two { has $.x is rw is wtf('return-rw callsame') = 16 }
my class Three { has $.x is rw is wtf('callsame') = 16 }
my class Four { has $.x is rw is wtf('nextsame') = 16 }
law 'an accessor wrapped by a trait still gives the default, the value of new, and a container to set', (One, Two, Three, Four), -> \C { my $foo = C.new; my $bar = C.new(x => 32); my $was = $bar.x; try $bar.x = 64;
    ('the trait ran' => alike($didfoo, 4), 'default' => alike($foo.x, 16), 'new' => alike($was, 32), 'set' => alike($bar.x, 64)) };

# Subs that call themselves.
my sub gcd-by-hand { return gcd-by-hand(@_[0] - @_[1], @_[1]) if @_[0] > @_[1]; return gcd-by-hand(@_[0], @_[1] - @_[0]) if @_[0] < @_[1]; @_[0] }
my sub factorial { @_[0] < 2 ?? 1 !! @_[0] * factorial(@_[0] - 1) }
my sub fibonacci { @_[0] < 2 ?? 1 !! &?ROUTINE(@_[0] - 2) + &?ROUTINE(@_[0] - 1) }
law 'gcd by taking away, with @_', ((1147, 1271, 31), (1908, 2016, 36), (7, 3, 1), (12, 12, 12)), -> $a, $b, $want { ('by hand' => alike(gcd-by-hand($a, $b), $want), 'gcd' => alike($a gcd $b, $want)) };
law 'factorial with @_, and the factorial of a factorial', ((10, 3628800), (0, 1), (1, 1), (6, 720)), -> $n, $want { ('once' => alike(factorial($n), $want), 'nested' => alike(factorial(factorial(3)), 720)) };
law 'fibonacci by &?ROUTINE', (1, 1, 2, 3, 5, 8, 13, 21, 34, 55, 89).pairs.map(*.kv.List).eager, -> $n, $want { alike(fibonacci($n), $want) };
my sub up1 { my $num = @_.shift; return $num if $num <= 0; return up1($num - 1), $num };          my sub down1 { my $num = @_.shift; return $num if $num <= 0; return $num, down1($num - 1) };
my sub up2($num) { return $num if $num <= 0; return up2($num - 1), $num };                          my sub down2($num) { return $num if $num <= 0; return $num, down2($num - 1) };
my sub up3 { my $num = @_.shift; my $n = $num - 1; return $num if $num <= 0; return up3($n), $num }; my sub down3 { my $num = @_.shift; my $n = $num - 1; return $num if $num <= 0; return $num, down3($n) };
my sub up4($num) { my $n = $num - 1; return $num if $num <= 0; return up4($n), $num };              my sub down4($num) { my $n = $num - 1; return $num if $num <= 0; return $num, down4($n) };
law 'counting up and down by calling itself, with a parameter or @_, a variable of its own or none', (5, 0, 1, 9), -> $n { my $up = (0 .. $n).join; my $down = (0 .. $n).reverse.join;
    ('@_' => alike((up1($n).flat.join, down1($n).flat.join), ($up, $down)), 'a parameter' => alike((up2($n).flat.join, down2($n).flat.join), ($up, $down)),
     '@_ and a variable' => alike((up3($n).flat.join, down3($n).flat.join), ($up, $down)), 'a parameter and a variable' => alike((up4($n).flat.join, down4($n).flat.join), ($up, $down))) };

# Stated by Roast, and marked there as what Rakudo does not do yet.
law 'an empty CATCH at the end of a sub is not its value', (1, 'x'), -> $v { my sub f { $v; CATCH {} }; alike(f(), $v) };
law 'a sub has a method callwith that calls it', (1, 'x'), -> $v { my sub levelwrap($n) { return $n }; alike(&levelwrap.callwith($v), $v) };

done-laws;
