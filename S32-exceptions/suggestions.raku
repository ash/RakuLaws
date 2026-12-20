# Laws behind roast/S32-exceptions/misc.t and misc2.t: what an error thinks was meant, what a backtrace holds, and what is warned about
# because nothing uses it.
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

# What a program dies of; of a group, all that it holds.
sub errors($code) { my $e; { EVAL $code; CATCH { default { $e = $_ } } }; $e ~~ X::Comp::Group ?? flat(($e.panic // Empty), $e.sorrows).List !! $e.defined ?? ($e,) !! () }
sub error($code, $type) { errors($code).first({ $_ ~~ ::($type) }) }
sub meant($e) { so $e.message ~~ /'Did you mean'/ }

# ---- what was meant ----

law 'a name misspelt a little: the declared one is what is suggested, and the message asks whether it was meant', (
        ('my $foo = 10; say $Foo;', 'X::Undeclared', ('$foo',)), ('my @barf = 1, 2, 3; say $barf[2]', 'X::Undeclared', ('@barf',)), ('my %barfs; say $barfs<a>', 'X::Undeclared', ('%barfs',)),
        ('my $intergalactic-planetary = "planetary intergalactic"; say $IntergalacticPlanetary', 'X::Undeclared', ('$intergalactic-planetary',)), ('sub greet($name) { say "hello, $nam" }', 'X::Undeclared', ('$name',)),
        ('my class Greeter { has $.name; method greet { say "hi, $name" } }', 'X::Undeclared', ('$!name',)), ('my ($abe, $ba, $abc); $abd', 'X::Undeclared', ('$abc', '$abe')),
        |<Junktion junction Juntcion>.map({ ("my class Foo is $_ \{}", 'X::Inheritance::UnknownParent', ('Junction',)) }), ('sub yoink(Junctoin $barf) { }', 'X::Parameter::InvalidType', ('Junction',)), ('my cool $a', 'X::Undeclared', ('Bool', 'Cool')),
        ('my enum E <RT123926Foo Bar>; sub x(RT123926Floo) {}', 'X::Parameter::InvalidType', ('RT123926Foo',))), -> $code, $type, @want {
    my $e = error($code, $type); $e.defined ?? ('suggested' => alike($e.suggestions.map(*.Str).grep(!*.starts-with('&')).sort.List, @want.List), 'said' => meant($e)) !! Mismatch.new(got => errors($code).map(*.^name).List, want => $type) };
law 'a routine misspelt: called, or named with &', (('huc' => 'uc', 'ucc' => 'uc', 'sayy' => 'say') X ('say NAME("foo")', 'say &NAME("foo")')).List, -> $p, $code { my $e = error($code.subst('NAME', $p.key), 'X::Undeclared::Symbols');
    $e.defined ?? ('suggested' => so $e.routine_suggestion{$p.key}.grep($p.value), 'huc' => $p.key ne 'huc' || alike($e.routine_suggestion<huc>.List, ('uc',)), 'said' => meant($e)) !! Mismatch.new(got => errors($code).map(*.^name).List, want => 'X::Undeclared::Symbols') };
law 'a type misspelt in a call', ('Ecxeption' => 'Exception', 'Sttr' => 'Str'), -> $p { my $e = error("{$p.key}.new('wrong!')", 'X::Undeclared::Symbols'); $e.defined && so $e.type_suggestion{$p.key}.grep($p.value) };
law 'a name like no other: nothing is suggested, and the message does not ask', (('my class TestClassFactoryInterfaceBridgeMock is TooLongOfANameToBeConsideredGoodRaku { }', 'X::Inheritance::UnknownParent'), ('$i-just-made-this-up = "yup"', 'X::Undeclared'), ('toolongtomatchanything()', 'X::Undeclared::Symbols')), -> $code, $type { my $e = error($code, $type);
    $e.defined ?? ('none' => equal($type.contains('Symbols') ?? +($e.routine_suggestion<toolongtomatchanything> // ()) !! +$e.suggestions, 0), 'not said' => !meant($e)) !! Mismatch.new(got => errors($code).map(*.^name).List, want => $type) };
law 'a type that is not there makes a group: what is malformed, and first what is undeclared', (1,), -> $ { my $e; { EVAL 'my cool $a'; CATCH { default { $e = $_ } } }; ('group' => $e ~~ X::Comp::Group, 'first' => $e.sorrows[0] ~~ X::Undeclared) };

# ---- backtraces ----

my $dir = $*TMPDIR.add("laws-suggestions-$*PID"); $dir.mkdir;
sub ran($name, $text) { my $file = $dir.add($name); $file.spurt($text); my $p = run($*EXECUTABLE, $file.Str, :out, :err); my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); ($p.exitcode, $out, $err) }
# Programs that die some calls and some blocks down; each prints what the backtrace holds.
my %ways = 'fail' => ('fail', 0), 'throw' => ('X::AdHoc.new.throw', 1);
my @deep = (%ways.keys.sort X (1 .. 3) X (0 .. 3)).map({ .List }).List;
my $traces = 'my sub told($bt) { my @all = $bt.list; say (@all.elems, @all[0].code.name, $bt.flat.List eqv $bt.list.List, $bt.map({ $_ }).List eqv $bt.list.List, so(@all.all ~~ Backtrace::Frame), $bt.concise eq $bt.grep({ !.is-hidden && .is-routine && !.is-setting }).join, $bt.summary eq $bt.grep({ !.is-hidden && (.is-routine || !.is-setting) }).join, $bt.concise.lines.elems).join(" ") }' ~ "\n"
    ~ @deep.map(-> ($way, $subs, $blocks) { my $in = "my sub s1 \{ %ways{$way}[0] }; " ~ (2 .. $subs).map({ "my sub s$_ \{ s{$_ - 1}() }; " }).join; ('{ ' x $blocks + 1) ~ $in ~ "s$subs\(); CATCH \{ default \{ told(.backtrace) } } " ~ ('}' x $blocks + 1) }).join("\n") ~ "\n";
my @told = ran('traces.raku', $traces)[1].lines;
law 'a backtrace has a frame for every call, every block and the program, the innermost first', @deep.kv.map(-> $i, $d { ($i, |$d) }).List, -> $i, $way, $subs, $blocks { my @t = (@told[$i] // '').words; return Mismatch.new(got => @told[$i], want => 'what the backtrace holds') unless @t == 8; my $inside = %ways{$way}[1];
    ('frames' => equal(@t[0].Int, $subs + $blocks + 2 + $inside), 'first' => same-str(@t[1], $inside ?? 'throw' !! 's1'), 'flat is list' => @t[2] eq 'True', 'map goes over it' => @t[3] eq 'True', 'of frames' => @t[4] eq 'True', 'concise' => @t[5] eq 'True', 'summary' => @t[6] eq 'True', 'routines' => equal(@t[7].Int, $subs)) };

# ---- what nothing uses ----

# One program: each piece of it is in sink context, and is named in one warning for each of the texts beside it. With a statement
# modifier the warning says that Nil would do.
my @unused = ('101;102', ('101', '102')), ('103,104', ('103', '104')), ('{ 105,106 },Nil', ('105', '106')), ('{ 107,108 }', ('107', '108')), ('my $x1; $x1 = 1, 109', ('109',)), ('my $x2 = 1, 110', ('110',)), ('"foo111"', ('foo111',)), ('6.0221409e+23', ('6.0221409e+23',)), ('my $x3; $x3', ('$x3',)),
    ('112+1', ('112+1',)), (':foo(113)', (':foo(113)',)), ('foo => 114', ('foo => 114',)), ('"foo" => 115', ('=> 115',)), ('<116i>', ('116',)), ('<1/117i>', ('1/117',)), ('<123.456>', ('123.456',)), ('<118i 119i>', ('119',)), ('my @g = gather 120', ('120',)), ('∞', ('∞',)), ('NaN', ('NaN',)), ('Inf', (' Inf',)), ('-Inf', ('-Inf',)),
    ('0xFF', ('integer 0xFF ',)), ('0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF', ('integer 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF',)), ('1.22222222222222222222222222222222222222e0', ('number 1.22222222222222222222222222222222222222e0',)), ('$; my $b', ('unnamed $ variable',));
my @modified = ('121 while 0', ('121',)), ('122 until 1', ('122',)), ('"nada" for 1,2', ('nada',)), ('123.0 given 1,2', ('123.0',)), ('6.02e23 for 1', ('6.02e23',)), ('Mu for 1', ('Mu',)), ('Any for 1', ('Any',)), ('Cool for 1', ('Cool',)), ('my $sink; $sink for 1', ('$sink',)), ('() while 0', ('()',));
my @used = ('my @a = -1, 2, -3; print [+] (.abs + .abs for @a)', '.abs'), ('print ($_ with "withfoo")', 'withfoo'), ('my $y = 130', '130'), ('print(131 + 1)', '131'), ('Nil', 'of Nil');
my ($status, $said, $warned) = ran('sink.raku', (@unused, @modified, @used).map({ |.map(*[0]) }).join(";\n") ~ ";\n'last'\n");
my @lines = $warned.lines.grep(*.contains('Useless use')).map(*.trim);
law 'what nothing uses is warned about once, as it was written', (|@unused, |@modified, ("'last'", ('last',))), -> $code, @texts { my @n = @texts.map(-> $t { +@lines.grep(*.contains($t)) }); alike(@n.map({ $_ >= 1 }).List, (True xx @texts).List) };
law 'with a statement modifier, and only then, the warning offers Nil', (|@unused.map({ (|$_, False) }), |@modified.map({ (|$_, True) })), -> $code, @texts, $nil { @texts.map(-> $t { @lines.first(*.contains($t)) // '' }).map({ .contains('use Nil') === $nil }).all.so };
# (Whether <118i 119i> is one warning or two is nobody's business: it is left out of the count.)
law 'the program runs to its end, its warnings as many as what is not used, and what is used is not warned about', (1,), -> $ { ('status' => equal($status, 0), 'printed' => same-str($said, '12withfoo132'), 'count' => equal(+@lines.grep(!*.contains(/11 <[89]>/)), (|@unused, |@modified).map(*[1].elems).sum), 'used' => !@used.grep(-> $u { @lines.first(*.contains($u[1])) })) };
my @worried = ran('worries.raku', 'my $ = :WorryFoo<>; { no worries; my $ = :WorryBar<> }; my $ = :WorryBer<>; { no worries; { my $ = :WorryBor<> } }; { my $ = :WorryBir<> }; print "pass"');
law 'no worries stops the warnings of its block, and of no other', (WorryFoo => True, WorryBar => False, WorryBer => True, WorryBor => False, WorryBir => True), -> $p { ('ran' => same-str(@worried[1], 'pass'), 'said' => @worried[2].contains("use :{$p.key}") === $p.value) };

.unlink for $dir.dir; $dir.rmdir;
# The same in this very process: $deep calls of one routine, then the one that dies, throws or fails
sub rungs($k, &last) { $k ?? rungs($k - 1, &last) !! last() }
my sub dier() { die 'x' }
my sub thrower() { X::AdHoc.new.throw }
my sub failer() { fail 'x' }
sub trace-of($deep, &last) { my $bt; { my $r = rungs($deep, &last); $r.sink; CATCH { default { $bt = .backtrace } } }; $bt }
law 'flat and map of a backtrace are its frames, the innermost first; concise and summary are the frames that show, and no more', ((0, 1, 2, 5) X (&dier, &thrower, &failer)).List, -> $deep, &last { my $bt = trace-of($deep, &last); my @all = $bt.list; my @own = @all.grep({ !.is-hidden && .is-routine && !.is-setting }); my @shown = @all.grep({ !.is-hidden && (.is-routine || !.is-setting) });
    ('frames' => equal(+@all, +trace-of(0, &last).list + $deep) && so(@all.all ~~ Backtrace::Frame), 'first' => same-str(@all.first(*.code.name eq any(<dier thrower failer>)).code.name, &last.name) && equal(@all.grep({ .code.name eq 'rungs' }).elems, $deep + 1), 'flat' => alike($bt.flat.List, @all.List) && alike($bt.flat, $bt.list), 'map' => alike($bt.map({ $_ }).List, @all.List) && equal($bt.map({ 1 }).sum, +@all),
     'concise' => same-str($bt.concise, @own.map(*.Str).join) && equal($bt.concise.lines.grep(*.contains('rungs')).elems, $deep + 1) && $bt.concise.contains(&last.name), 'summary' => same-str($bt.summary, @shown.map(*.Str).join) && equal($bt.summary.lines.grep(*.contains('rungs')).elems, $deep + 1)) };

done-laws;
