# Laws behind roast/S06-multi/subsignature.t, syntax.t, positional-vs-named.t, lexical-multis.t, type-based.t,
# value-based.t and unpackability.t: programs of candidates, each with the answer written next to it.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints  = small-ints(:max(9));
my @words = words-domain(:n(20));
my @pairs = pairs-of((2 .. 9).list, (2 .. 9).list, :n(12));

# A program with its signatures between ⟨ and ⟩, and what it gives for the numbers N and M.
my @programs =
    'by how many' => ('my multi f⟨⟩ { "none" }; my multi f⟨$a⟩ { "one $a" }; my multi f⟨$a, $b⟩ { "two $a $b" }; my multi f⟨$a, $b, $c⟩ { "three" }; (f(), f(N), f(N, M), f(1, 2, 3))', -> $n, $m { ('none', "one $n", "two $n $m", 'three') }),
    'without the word sub' => ('multi g⟨⟩ { "empty" }; multi g⟨$a⟩ { "one" }; (g(), g(N))', -> $, $ { ('empty', 'one') }),
    'by class, under a proto' => ('my class A { }; my class B { }; my proto f⟨$x⟩ { * }; my multi f⟨A $x⟩ { 2 }; my multi f⟨B $x⟩ { 3 }; my multi f⟨$x⟩ { 1 }; (f(A.new), f(B.new), f(N))', -> $, $ { (2, 3, 1) }),
    'a name that must be there, beside a slurpy' => ('my multi f⟨*@all⟩ { "plain" }; my multi f⟨*@all, :$really!⟩ { "named $really" }; (f(N, M), f(N, M, :!really))', -> $, $ { ('plain', 'named False') }),
    'no parameters, and a name that must be there' => ('my multi f⟨⟩ { "no args" }; my multi f⟨:$foo!⟩ { "named" }; (f(), f(:foo(N)))', -> $, $ { ('no args', 'named') }),
    'a name or a slurpy hash' => ('my multi f⟨:$key!⟩ { "with key" }; my multi f⟨*%_⟩ { "unknown" }; (f(:key), f(:unknown))', -> $, $ { ('with key', 'unknown') }),
    'two names with slurpy hashes: the first that fits' => ('my multi f⟨:$a!, *%_⟩ { "first" }; my multi f⟨:$b, *%_⟩ { "second" }; (f(:a, :b), f(:b))', -> $, $ { ('first', 'second') }),
    'optional names and a slurpy' => ('my multi f⟨Int $x, Bool :$flag, *@vals⟩ { "f $x {@vals.elems}" }; my multi g⟨Bool :$baz = False, *@vals⟩ { "g $baz {@vals.elems}" }; (f(N), f(N, 2, 3, 4, M), f(N, :flag), g(:baz, 1, 2, 3), g(1, 2, 3), g(N, :baz))', -> $n, $ { ("f $n 0", "f $n 4", "f $n 0", 'g True 3', 'g False 3', 'g True 1') }),
    'a slurpy only when nothing else fits' => ('my multi f⟨⟩ { 1 }; my multi f⟨*@x⟩ { 2 }; (f(), f(N), f(N, M))', -> $, $ { (1, 2, 2) }),
    'a proto and a multi of a prefix' => ('my proto prefix:<moose>⟨$arg⟩ { $arg + 1 }; my proto prefix:<elk>⟨$arg⟩ { * }; my multi prefix:<elk>⟨$arg⟩ { $arg + 2 }; (moose N, elk M)', -> $n, $m { ($n + 1, $m + 2) }),
    'a proto in a package, called from outside' => ('my package Cont { our proto sub twice⟨$x⟩ { * }; multi sub twice⟨$a⟩ { 2 * $a } }; (Cont::twice(N),)', -> $n, $ { (2 * $n,) }),
    'the star of a proto in an expression' => ('my proto f⟨$x⟩ { 2 * {*} + 5 }; my multi f⟨Str⟩ { N }; my multi f⟨Int⟩ { M }; (f("a"), f(1))', -> $n, $m { (2 * $n + 5, 2 * $m + 5) }),
    'a proto that remembers' => ('my $called = ""; my proto f⟨$a⟩ { state %cache; %cache{$a} //= {*} }; my multi f⟨$a⟩ { $called ~= $a; $a x 2 }; (f("a"), f("b"), f("a"), f("b"), $called)', -> $, $ { <aa bb aa bb ab> }),
    'a proto that does not ask the candidates' => ('my proto f⟨$a⟩ { $a > 0 ?? {*} !! 0 }; my multi f⟨$a⟩ { $a }; (f(N), f(-M))', -> $n, $ { ($n, 0) }),
    'the signature of the proto is checked' => ('my proto f⟨Int $x⟩ { * }; my multi f⟨$x⟩ { "default" }; (f(N), (try { EVAL q[f("foo")] }) // "refused")', -> $, $ { ('default', 'refused') }),
    'samewith, in a sub and in a method' => ('my multi f⟨Int $a⟩ { samewith "$a" }; my multi f⟨Str $a⟩ { "Str $a" }; my class C { multi method m⟨Int $b⟩ { samewith "$b" }; multi method m⟨Str $b⟩ { "$b {self.defined}" } }; (f(N), C.m(N), C.new.m(M))', -> $n, $m { ("Str $n", "$n False", "$m True") }),
    'nextsame where nothing is next' => ('my multi f⟨⟩ { nextsame }; f(); (N,)', -> $n, $ { ($n,) }),
    'what follows ;; does not count' => ('my class T { }; my class S is T { }; my multi f⟨S $a;; T $b⟩ { 1 }; my multi f⟨T $a;; S $b⟩ { 2 }; (f(S, S), f(S, T), f(T, S))', -> $, $ { (1, 1, 2) }),
    'a multi named like a builtin' => ('my multi sub max⟨$a, $b, $c⟩ { "own" }; (max(1, N, 3), max(N, M, 1))', -> $, $ { ('own', 'own') }),
    'a multi handed on as code' => ('my multi f⟨⟩ { 99 }; my multi f⟨$x⟩ { $x }; my sub caller(&x) { &x() }; (caller(&f), &f(N))', -> $n, $ { (99, $n) }),
    'a declaration gives its own candidate' => ('my multi sub f⟨Int $x⟩ { M * $x }; my $c = multi sub f⟨Str $x⟩ { "M" ~ $x }; ($c.candidates.elems, $c("a"), (try { $c(N) }) // "refused")', -> $, $m { (1, "{$m}a", 'refused') }),
    'the rest of the arguments caught and passed on' => ('my multi f⟨$a⟩ { $a }; my multi f⟨$a, $b, |cap⟩ { f($a + $b, |cap) }; (f(N), f(N, M), f(N, M, 3, 4, 5, 6))', -> $n, $m { ($n, $n + $m, $n + $m + 18) }),
    'where clauses in the order written' => ('my multi f⟨Int $ where * %% 15⟩ { "FizzBuzz" }; my multi f⟨Int $ where * %% 5⟩ { "Buzz" }; my multi f⟨Int $ where * %% 3⟩ { "Fizz" }; my multi f⟨Int $n⟩ { $n }; (1, 3, 5, 15, 30 * N).map(&f).List', -> $, $ { (1, 'Fizz', 'Buzz', 'FizzBuzz', 'FizzBuzz') }),
    'a lexical multi beside an outer one' => ('my @r; my multi f⟨⟩ { 1 }; { my multi f⟨$x⟩ { 2 }; @r.append: f(), f(N) }; @r.push: f(); @r.push: (try { EVAL "f(N)" }) // "gone"; @r.List', -> $, $ { (1, 2, 1, 'gone') });
my @forms = ('as they are', { "($_)" }), ('under a capture', { "(|c($_))" }), ('under a nameless capture', { "(| ($_))" });
sub written($program, &form, $n, $m) { $program.subst(/ '⟨' (<-[⟩]>*) '⟩' /, { form(~$0) }, :g).subst(/ <<N>> /, $n, :g).subst(/ <<M>> /, $m, :g) }
my @cases = @programs.kv.map(-> $i, $p { |@forms.map(-> ($form, &write) { my ($n, $m) = @pairs[$i % @pairs].list; ("{$p.key}, $form", written($p.value[0], &write, $n, $m), $p.value[1]($n, $m)).item }) }).eager.List;
law 'the candidate is the one the rules name, with the parameters written plainly or inside a capture', @cases, -> $name, $program, $want { my $got = try { EVAL $program }; my $why = $!; alike($got.defined ?? $got.map(*<>).List !! $why.^name, $want) };

# What decides by type must decide so inside a capture too: the narrower candidate first, whatever the order.
my @by-type =
    'nextsame' => ('my $t = ""; my multi f⟨$x⟩ { $t ~= "Any" }; my multi f⟨Int $x⟩ { $t ~= "Int"; nextsame; $t ~= "Int" }; f(N); ($t,)', -> $ { ('IntAny',) }),
    'callsame' => ('my $t = ""; my multi f⟨$x⟩ { $t ~= "Any" }; my multi f⟨Int $x⟩ { $t ~= "Int"; callsame; $t ~= "Int" }; f(N); ($t,)', -> $ { ('IntAnyInt',) }),
    'nextwith' => ('my $t = ""; my multi f⟨$x⟩ { $t ~= "Any$x" }; my multi f⟨Int $x⟩ { $t ~= "Int"; nextwith($x + 1); $t ~= "Int" }; f(N); ($t,)', -> $n { ("IntAny{$n + 1}",) }),
    'callwith' => ('my $t = ""; my multi f⟨$x⟩ { $t ~= "Any$x" }; my multi f⟨Int $x⟩ { $t ~= "Int"; callwith($x + 1); $t ~= "Int" }; f(N); ($t,)', -> $n { ("IntAny{$n + 1}Int",) }),
    'a variable for an is rw' => ('my ($ro, $rw) = 0, 0; my multi f⟨Int $x⟩ { $ro++; 1 + $x }; my multi f⟨Int $x is rw⟩ { $rw++; ++$x }; my $v = N; my $a = f(N); my $b = f($v); ($a, $b, $v, $ro, $rw)', -> $n { ($n + 1, $n + 1, $n + 1, 1, 1) }),
    'a tie when the types cross' => ('my class T { }; my class S is T { }; my multi f⟨S $a, T $b⟩ { 1 }; my multi f⟨T $a, S $b⟩ { 2 }; (f(S, T), f(T, S), (try { f(S, S) }) // "tie")', -> $ { (1, 2, 'tie') }),
    'an array, beside an optional parameter' => ('my multi f⟨$x, %h?⟩ { 1 }; my multi f⟨@x⟩ { 2 }; (f(N), f([1, N]))', -> $ { (1, 2) });
my @typed = flat(^@by-type X ^3).map(-> $i, $j { my $p = @by-type[$i]; my ($form, &write) = @forms[$j].list; ("{$p.key}, $form", written($p.value[0], &write, 3 + $i, 0), $p.value[1](3 + $i)).item }).eager.List;
law 'the types in the signature choose the candidate', @typed.grep(*.[0].ends-with('are')).List, -> $name, $program, $want { alike(EVAL($program), $want) };
law 'and do so in a signature inside a capture', @typed.grep({ !.[0].ends-with('are') }).List, -> $name, $program, $want { alike(EVAL($program).map(*<>).List, $want) };
law 'a proto of a reduction is what the reduction calls', @pairs, -> $n, $m { my $got = EVAL "my proto prefix:<[+]> (|c(*\@args)) \{ my \$sum = 0; \$sum = \$sum + \$_ for \@args; \$sum * 2 \}; [+] $n, $m, 1"; equal($got, ($n + $m + 1) * 2) };

# ---- programs that are refused ----

my @refused =
    ('my proto f($a) { }; my proto f($c, $d) { }', 'X::Redeclaration'), ('my proto f(|c($a)) { }; my proto f(|c($c, $d)) { }', 'X::Redeclaration'), ('my multi sub f(Int $n where 1) { 1 }; my sub f(Int $n) { 2 }', 'X::Redeclaration'), ('my multi sub f(|c(Int $n where 1)) { 1 }; my sub f(|c(Int $n)) { 2 }', 'X::Redeclaration'),
    ('class A { only method { } }', 'X::Anon::Multi'), ('class A { multi method { } }', 'X::Anon::Multi'), ('class A { proto method { } }', 'X::Anon::Multi'), ('class A { our multi sub a(Int $x) { 1 }; our multi sub a(Str $x) { 2 } }', 'X::Declaration::Scope::Multi');
sub names($e) { $e ~~ X::Comp::Group ?? |(($e.panic, |$e.sorrows).grep(*.defined).map(*.^name)) !! $e.^name }
law 'a second proto, a sub beside a multi, a nameless multi method and an our multi alone are errors', @refused, -> $program, $type { my $e = exception-of({ EVAL $program }); $type (elem) names($e) || Mismatch.new(got => names($e).join(' '), want => $type) };

# ---- lexical multis ----

law 'an inner multi with the signature of an outer one hides it, and only inside', @pairs, -> $n, $m { my multi f() { $n }; my multi g(Int $x) { $n + $x }; my @in; { my multi f() { $m }; my multi g(Int $x) { $m * $x }; @in = (try f()) // 'tie', (try g(5)) // 'tie' }; alike(@in, [$m, $m * 5]) && alike((f(), g(5)), ($n, $n + 5)) };
multi added() { 'package' }
law 'a lexical multi adds to the one of the package, inside its block', @ints, -> $x { my @in; { my multi added($v) { "lexical $v" }; @in = added(), added($x) }; alike(@in, ['package', "lexical $x"]) && same-str(added(), 'package') && throws-a({ EVAL 'added(1)' }) };

# ---- by type and by value ----

my multi kind(5) { 'five' }; my multi kind(Int $v) { "Int $v" }; my multi kind(Str $v) { "Str $v" }; my multi kind(Rat $v) { "Rat $v" }; my multi kind(Bool $v) { "Bool $v" }; my multi kind(Regex $v) { "Regex" }; my multi kind(Sub $v) { 'Sub ' ~ $v() }; my multi kind(@v) { 'list ' ~ @v.elems }; my multi kind(%v) { 'map ' ~ %v.elems }; my multi kind(Numeric $v) { 'Numeric' }; my multi kind(Inf) { 'Inf' }; my multi kind(NaN) { 'NaN' };
my @kinds = (2, 'Int 2'), ('test', 'Str test'), (1.4, 'Rat 1.4'), (1 == 1, 'Bool True'), (i, 'Numeric'), (5, 'five'), (7, 'Int 7'), ('5', 'Str 5'), (2.5, 'Rat 2.5'), (True, 'Bool True'), (/a/, 'Regex'), (rx:i/b/, 'Regex'), (sub { 'baz' }, 'Sub baz'), ([1, 2, 3], 'list 3'), ((), 'list 0'), ({ a => 1 }, 'map 1'), (2i, 'Numeric'), (1e0, 'Numeric'), (Inf, 'Inf'), (-Inf, 'Numeric'), (NaN, 'NaN');
law 'literals, also Inf and NaN, come before types, and code, lists and hashes have their own', (^@kinds).list, -> $i { same-str(kind(@kinds[$i][0]), @kinds[$i][1]) };
my multi whole(Int $x where * < 4) { 'small' }; my multi whole(Int $x) { 'any' }; my multi truth(Int $a) { 'first' }; my multi truth(Int $a where *.so) { 'second' };
law 'a candidate with a where clause comes before the same one without, written first or last', @ints, -> $x { same-str(whole($x), $x < 4 ?? 'small' !! 'any') && same-str(truth($x), $x ?? 'second' !! 'first') };
my multi lit(0, $) { 'zero' }; my multi lit(Int $n, Str $a = 'A') { "Int $a" }; my multi nought(0, $) { 'B' }; my multi nought(Int $n, Str $a = 'A') { $a };
law 'a literal and an optional parameter: an argument left out, given, or of another type', pairs-of(@ints, @words), -> $n, $w { my $zero = $n == 0; my $two = lit($n, $w); ('one argument' => same-str(lit($n), 'Int A'), 'two' => $zero || same-str($two, "Int $w"), 'the other' => $zero || same-str(nought($n, $w), $w), 'a number second' => $zero ?? same-str(lit($n, 1), 'zero') !! throws-a({ lit($n, 1) })) };
my multi opt($x, %h?) { 1 }; my multi opt(@x) { 2 }; my multi exact() { 'zero' }; my multi exact(Int $a?) { 'Int' }; my multi exact(Str $a?) { 'Str' };
law 'an optional parameter does not change which candidate the types choose', pairs-of(@ints, @words), -> $n, $w { alike((opt($n), opt([$n, 2]), opt(($n,)), opt($n, { a => 1 }), opt($w)), (1, 2, 2, 1, 1)) && alike((exact(), exact($n), exact($w)), ('zero', 'Int', 'Str')) };
my multi longer($) { 1 }; my multi longer($, $) { 2 }; my multi longer($, $, $) { 3 }; my multi longer($, $, @) { '3 with a list' };
law 'of candidates of one length the one with the narrower last parameter is called', pairs-of(@words, @ints), -> $w, $n { alike((longer($n), longer($w, $n), longer($w, $n, 8), longer($w, $n, <a b>), longer($w, $n, [])), (1, 2, 3, '3 with a list', '3 with a list')) };
my multi optname() { 'no args' }; my multi optname(:$bar) { "optional {$bar // 'named'}" };
law 'a candidate with an optional name comes before one with nothing', @ints, -> $x { same-str(optname(), 'optional named') && same-str(optname(:bar($x)), "optional $x") };
my multi checks(%t, :@checks! where *.elems == 1) { 'one ' ~ checks(%t, :checks(|@checks, %t<b>)) }; my multi checks(%t, :@checks! where *.elems == 2) { 'two ' ~ checks(%t, :checks(|@checks, %t<c>)) }; my multi checks(%t, :@checks! where *.elems == 3) { 'three ' ~ @checks.join(',') };
law 'where clauses of a required named array choose the candidate', triples-of(@ints, @ints, @ints, :n(30)), -> $a, $b, $c { my %t = :$b, :$c; same-str(checks(%t, :checks[$a]), "one two three $a,$b,$c") && same-str(checks(%t, :checks($a, $b)), "two three $a,$b,$c") };
my multi result(Int &x) { 'Int ' ~ x() }; my multi result(Str &x) { 'Str ' ~ x() };
law 'a candidate is chosen by the return type of the code it is given', pairs-of(@ints, @words), -> $n, $w { my sub i() returns Int { $n }; my sub s() returns Str { $w }; my sub arrow(--> Str) { $w }; same-str(result(&i), "Int $n") && same-str(result(&s), "Str $w") && same-str(result(&arrow), "Str $w") };
my class Scissor { }; my class Paper { }; my class Stone { }; my multi wins(Scissor $, Paper $) { 1 }; my multi wins(::T $, T $) { 0 }; my multi wins($, $) { -1 }; my sub through($a, $b) { wins($a, $b) }; my sub twice-through(|c) { through(|c) };
law 'a captured type chooses the same candidate through other subs, for objects and for types', ((Scissor, Paper, Stone) X (Scissor, Paper, Stone)).map(*.List.item).List, -> $t { my ($a, $b) = $t.list; my $want = $a === Scissor && $b === Paper ?? 1 !! $a === $b ?? 0 !! -1; alike((wins($a, $b), through($a, $b), twice-through($a, $b), through($a.new, $b.new)), ($want xx 4).List) };
my multi sized(@a) { @a.elems }; my multi sized(Str $s) { "Str $s" };
law 'a Seq is taken by an @ parameter of a multi, whole', ascii-strings, -> $s { my @w = $s.comb; equal(sized($s.comb), @w.elems) && equal(sized(@w.map(* ~ 'x')), @w.elems) && equal(sized((1 .. 5).grep(* > 2)), 3) && same-str(sized($s), "Str $s") };
my multi after(;; Any $b) { 'one' }; my multi after(;; Int $a) { 'two' };
law 'candidates that differ only after ;; are a tie', @ints, -> $x { throws-a({ after($x) }, X::Multi::Ambiguous) };
law 'a literal True takes both Bools, and nothing else', [1], -> $ { my sub f(True) { 'a' }; my multi m(True) { 'Bool' }; my multi m($x) { 'other' }; ('True' => same-str(f(True) ~ f(False), 'aa'), 'multi' => alike((m(True), m(False), m(1), m('True')), <Bool Bool other other>), 'others' => throws-a({ f(my $ = 1) }) && throws-a({ f(my $ = 'True') })) };
law 'candidates that coerce to Complex, Num, Rat and Int take a string by what is written in it', ('3.14' => 3.14, '123e3' => 123e3, '42' => 42, '2+1i' => 2+1i, '-7' => -7, '1/4' => 0.25).list, -> $p { my proto f($) {*}; my multi f(Complex() $x) { $x }; my multi f(Num() $x) { $x }; my multi f(Rat() $x) { $x }; my multi f(Int() $x) { $x }; alike((try { f($p.key) }) // 'a tie', $p.value) };

# ---- candidates that unpack ----

my multi packed([$a]) { 'one' }; my multi packed([$a, $b]) { 'two' }; my multi packed([$a, $b, $c]) { 'three' }; my multi packed(*[$a, $b, $c, $d]) { "four $a$b$c$d" }; my multi bar([$a, $b?]) { "$a|{$b // '-'}" }; my multi bar(*[$a, $b, $c?]) { "$a+$b+{$c // '-'}" };
law 'a slurpy that unpacks takes the arguments one by one, or an array of them', triples-of(@ints, @ints, @ints, :n(30)), -> $a, $b, $c { my @three = $a, $b, $c; ('one to three' => alike((packed([$a]), packed([$a, $b]), packed(@three)), <one two three>), 'four in an array' => same-str(packed([$a, $b, $c, 0]), "four {$a}{$b}{$c}0"), 'four arguments' => same-str(packed($a, $b, $c, 0), "four {$a}{$b}{$c}0"), 'optional' => alike((bar([$a]), bar([$a, $b]), bar($a, $b, $c), bar($a, $b)), ("$a|-", "$a|$b", "$a+$b+$c", "$a+$b+-"))) };
my multi level(@a) { @a.join(',') }; my multi level([$x, $y]) { 'two:' ~ callsame }; my multi level([$x, $y, $z]) { my &next = nextcallee; 'a:' ~ next([$x + 1, $y + 2, $z + 3]) }; my multi level([$x, $y, $z]) { my &next = nextcallee; 'b:' ~ next([$x * 1, $y * 2, $z * 3]) }; my multi level([$n, $o, $p, $e]) { 'oops' };
law 'nextcallee goes on through every candidate that unpacks, each given the array the last one made', triples-of(@ints, @ints, @ints, :n(30)), -> $a, $b, $c { same-str(level([$a, $b, $c]), "a:b:{$a + 1},{($b + 2) * 2},{($c + 3) * 3}") && same-str(level([$a, $b]), "two:$a,$b") };

done-laws;
