# Laws behind roast/S05-grammar/inheritance.t, action-stubs.t, example.t, namespace.t, parse_and_parsefile-6e.t, protoregex.t,
# protos.t and ws.t: the grammars those files define, each tried on every text of a list and not only on its own.
# Not covered: what only 6.e has (a Failure from .parse with its line and position, a grammar named Grammar).
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

# Grammars in a package, each made from the one before.
grammar Grammar::Foo { token TOP { <foo> }; token foo { 'foo' }; token so { 'so' } }
grammar Grammar::Bar is Grammar::Foo { token TOP { <any> }; token bar { 'bar' }; token any { <foo> | <bar> } }
grammar Grammar::Baz is Grammar::Bar { token baz { 'baz' }; token any { <foo> | <bar> | <baz> } }
my %takes = 'Foo' => { TOP => 'foo', foo => 'foo', so => 'so' },
            'Bar' => { TOP => 'foo bar', foo => 'foo', so => 'so', bar => 'bar', any => 'foo bar' },
            'Baz' => { TOP => 'foo bar baz', foo => 'foo', so => 'so', bar => 'bar', baz => 'baz', any => 'foo bar baz' };
my %grammar = 'Foo' => Grammar::Foo, 'Bar' => Grammar::Bar, 'Baz' => Grammar::Baz;
my @starts = <Foo Bar Baz>.map(-> $g { |%takes{$g}.keys.sort.map(-> $r { ($g, $r) }) }).List;
my %called = @starts.map(*.join('::')) Z=> (EVAL '[' ~ @starts.map(-> ($g, $r) { "rx/^<Grammar::{$g}::{$r}>\$/" }).join(', ') ~ ']').list;
law 'each rule of a grammar, its own or inherited, takes its texts, by .parse and by its full name', (@starts X <foo bar baz so boo foobar>).map({ (|.[0], .[1]) }).eager, -> $g, $rule, $s {
    my $ok = so $s eq any(%takes{$g}{$rule}.words); my $p = %grammar{$g}.parse($s, :$rule); my $n = $s ~~ %called{"{$g}::$rule"};
    ('.parse' => $ok ?? same-str(~$p, $s) !! !$p, 'by name' => $ok ?? same-str(~$n, $s) !! !$n, 'TOP needs no name' => $rule ne 'TOP' || ($ok ?? same-str(~%grammar{$g}.parse($s), $s) !! !%grammar{$g}.parse($s))) };

my class Plain { }
grammar FromClass is Plain { token TOP { x } }
grammar Beside { rule TOP {\d+} }
my regex Beside-too {\d+}
law 'what a grammar is', (
    'Foo is a Grammar' => { Grammar::Foo.isa(Grammar) }, 'Bar is a Grammar' => { Grammar::Bar.isa(Grammar) }, 'Bar is a Foo' => { Grammar::Bar.isa(Grammar::Foo) },
    'Foo is no Bar' => { !Grammar::Foo.isa(Grammar::Bar) }, 'written' => { same-str(Grammar.WHAT.gist, '(Grammar)') && same-str(Grammar::Bar.gist, '(Bar)') },
    '.WHAT is itself' => { Beside.WHAT.isa(Beside) && Beside.WHAT === Beside }, 'a regex beside it is a Regex' => { &Beside-too.WHAT.isa(Regex) && !(&Beside-too ~~ Grammar) },
  ).List, -> $case { $case.value.() };
law 'a class made from a typed Array keeps the type', ([<a b c>], [], ['x'],), -> @words { my class Typed is Array[Str] { }; my @a is Typed = @words;
    ('elements' => same-str(@a.join(' '), @words.join(' ')), '.of' => @a.of === Str, 'refuses' => throws-a({ @a[0] = 42 }, X::TypeCheck), 'and stays' => same-str(@a.join(' '), @words.join(' '))) };
law 'a Match and what it captured can be printed', ('a', 'b', "\n"), -> $c { my $got = ''; my $s = "$c\nz"; my $m = $s ~~ m/(..)/; { my $*OUT = class { method print(*@a) { $got ~= @a.join; True }; method flush { True }; method nl-out { "\n" } }.new; $m[0].print } ; same-str($got, "$c\n") };
grammar Deep::Down { token foo { 'foo' } }
grammar Shallow { token TOP { <Deep::Down::foo> 'bar' } }
law 'a grammar may call a rule of one in a package, and be called itself', <foobar xfoobary foo bar foobaz>.list, -> $s { my $m = $s ~~ /<Shallow::TOP>/; my $ok = $s.contains('foobar');
    ('by name' => $ok ?? same-str(~$m, 'foobar') && same-str(~$m<Shallow::TOP><Deep::Down::foo>, 'foo') !! !$m, '.parse' => alike(so(Shallow.parse($s)), $s eq 'foobar')) };

# Names of grammars and of rules that are names of something else.
law 'any name will do for a grammar and for a rule', (<Integer Math Actions A::B Numbers>.list X <to so return any print make x>.list).eager, -> $name, $rule {
    my $g = EVAL "my grammar { $name.contains(':') ?? "X$*PID" ~ $name ~ $rule !! $name } \{ rule TOP \{ <$rule> }; token $rule \{ \\w+ } }"; my $m = $g.parse('abc');
    ('matches' => same-str(~$m, 'abc'), 'captured' => same-str(~$m{$rule}, 'abc'), 'or not' => !$g.parse('a-c')) };
grammar Pack::Age { token TOP { \d+ } }
law '.parse of a grammar in a package gives the whole text or nothing', ('42', 'zzz42zzz', '42z', 'z42', '7', ''), -> $s { my $m = Pack::Age.parse($s); $s eq '42' | '7' ?? same-str(~$m, $s) !! !$m };
law 'a grammar that is not there', ('::No::Such::Grammar.parse()', 'No::Such::Grammar.parse("x")', '::("NoSuchGrammar").parse("x").so'), -> $code { throws-a({ EVAL $code }) };

# Arguments.
grammar G-Pos { rule rule($arg) {  { $arg == 42 } } ; token strict($arg) { <?{ $arg == 42 }> } }
grammar G-Named { rule rule(:$arg) {  { $arg == 42 } }; token strict(:$arg) { <?{ $arg == 42 }> } }
law ':args as a Capture or as a list, with a position or a name', (42, 41, 0), -> $n { my $ok = $n == 42;
    ('\( )' => so(G-Pos.parse('', :rule<rule>, :args(\($n)))) && alike(so(G-Pos.parse('', :rule<strict>, :args(\($n)))), $ok),
     'a list' => so(G-Pos.parse('', :rule<rule>, :args($n,))) && alike(so(G-Pos.parse('', :rule<strict>, :args($n,))), $ok),
     '\(:arg)' => so(G-Named.parse('', :rule<rule>, :args( \(:arg($n))))) && alike(so(G-Named.parse('', :rule<strict>, :args( \(:arg($n))))), $ok),
     'a list with a pair' => so(G-Named.parse('', :rule<rule>, :args( :arg($n),))) && alike(so(G-Named.parse('', :rule<strict>, :args( :arg($n),))), $ok)) };
grammar Ahead { token a { a }; token b { b }; token TOP { <a><b><before $<b>> }; token twice { <a><b><before $<b>> b+ } }
law 'a look ahead has captures of its own, and does not match what is not there', <ab abc abb abbb abbc>.list, -> $s { ('.parse' => !Ahead.parse($s), '.subparse' => !$s.ends-with('c') || $s eq 'abbc' || !Ahead.subparse($s), 'taken after' => $s eq 'abb' | 'abbb' || !Ahead.parse($s, :rule<twice>)) };

# .parsefile.
my grammar Line { token TOP { \d+ \n } }
my grammar Bare { token TOP { \d+ } }
law '.parsefile matches a whole file, its last line end too, and needs the file', ("123\n", '123', "abc\n123\nxyz\n", '', "7\n\n"), -> $s { my $file = $*TMPDIR.add("raku-laws-parsefile-$*PID"); $file.spurt($s); LEAVE { $file.unlink if $file.defined } ; my $m = Line.parsefile($file.Str); my $b = Bare.parsefile($file.Str);
    ('with a line end' => $s eq "123\n" ?? same-str(~$m, $s) !! !$m, 'without' => $s eq '123' ?? same-str(~$b, $s) !! !$b, 'no file' => throws-a({ Line.parsefile($file.Str ~ '-is-not-there').defined })) };
my grammar Lines { token TOP { <line>* }; token line { .* \n } }
law 'a match that found no line can still be written', ('foo bar asd', '', 'x'), -> $s { my $m = Lines.subparse($s); ('empty' => same-str(~$m, '') && $m<line> ~~ Positional && equal($m<line>.elems, 0), '[0]' => $m[0].raku ~~ Str && !$m[0].defined, 'whole' => $m.raku.contains('Match'), '.parse' => $s eq '' || !Lines.parse($s)) };
my grammar Recursive { token e { | 'a' <e> { make ';' ~ $<e>.ast } | ';' { make 'a' } } }
law 'a rule that calls itself makes from what the inner one made', (0 .. 8).list, -> $n { same-str(Recursive.parse('a' x $n ~ ';', :rule<e>).ast, ';' x $n ~ 'a') };
my grammar Back { regex TOP { 'a' || 'abc' } }
law 'TOP as a regex is entered again to reach the end', <a abc ab abcd>.list, -> $s { my $m = Back.parse($s); $s eq 'a' | 'abc' ?? same-str(~$m, $s) !! !$m };

# Actions.
grammar More::Test { rule TOP { <a> <b><c> }; token a { \d+ }; token b { \w+ }; token c { '' } }
class More::Test::Actions { method TOP($/) { make [ $<a>.ast, $<b>.ast ] }; method a($/) { make 3 + $/ }; method b($/) { given 2 { when * { make $/ x 3 } } }; method c($/) { } }
law 'actions in a class of the package of the grammar, computing with the match', pairs-of((39, 0, 7, 100), ('b', 'xy', 'q_1'), :n(24)), -> $n, $w { my $m = More::Test.parse("$n $w", :actions(More::Test::Actions));
    ('matched' => same-str(~$m, "$n $w"), 'an Array' => $m.ast.isa(Array) && equal($m.ast.elems, 2), '3 + $/' => same($m.ast[0], $n + 3), '$/ x 3' => same-str($m.ast[1], $w x 3)) };
my grammar Ranges { token TOP { ^ <value> $ }; token value { \d+ } }
my class Ranges-Actions { method value($/) { make 1..$/ }; method TOP($/) { make 1 + $/<value> } }
law 'a Range and a sum made of a match', (234, 1, 10), -> $n { my $m = Ranges.parse(~$n, :actions(Ranges-Actions)); ('1 + $/<value>' => equal($m.ast, $n + 1), 'matched' => same-str(~$m, ~$n), '1..$/' => $m<value>.ast ~~ Range && equal($m<value>.ast.max, $n)) };
my grammar Anything { token TOP { ^ .+ $ } }
law 'an action may take the match under any name and make anything', ("ab\ncd", 'a', "\n\n"), -> $s {
    my sub made($actions) { Anything.parse($s, :$actions).ast }
    my $hash = made(class { method TOP($/) { make { a => 1 } } }); my $list = made(class { method TOP($/) { make (1, 2) } });
    ('$_, after a .subst' => same(made(class { method TOP($_) { "a\nb".subst(/\n+/, '', :g); .make: 123 } }), 123), 'a Hash' => $hash.isa(Hash) && equal($hash<a>, 1),
     'a List' => $list ~~ List && same($list[0], 1) && same($list[1], 2) && equal($list.elems, 2), '$m.make' => same-str(made(class { method TOP($m) { $m.make('x') } }), 'x')) };
law 'the complaint about <sym> in a rule without a name names it', ('/<sym>/', '/grammar { regex TOP { <sym> } }.parse(42)/', 'grammar { token TOP { <sym> } }', 'grammar {  rule TOP { <sym> } }', 'grammar { regex TOP { <sym> } }'), -> $code { my $e = exception-of({ EVAL $code }); $e.defined && so $e.message.contains('<sym>') };

# Candidates.
my grammar Alts { token TOP { ^ <alt> $ }; proto token alt {*}; token alt:sym<foo> { <sym> }; token alt:sym<bar> { 'bar' }; token alt:sym«baz» { 'argl' }; token alt:sym«=>» { <sym> } }
my class Alts-Actions { method alt:sym<baz>($/) { make 'bazbaz' }; method alt:sym«bar»($/) { make 'barbar' } }
law 'the candidate taken, its text, its capture and its action', (('foo', Any), ('bar', 'barbar'), ('argl', 'bazbaz'), ('=>', Any)), -> $s, $made { my $m = Alts.subparse($s, :actions(Alts-Actions)); ('text' => same-str(~$m, $s), 'under the name of the proto' => same-str(~$m<alt>, $s) && alike($m.hash.keys.List, ('alt',)), 'action' => $made.defined ?? same-str($m<alt>.ast, $made) !! !$m<alt>.ast.defined) };
my grammar Long {
    proto token lit     {*}; token lit:sym<foo>   { 'foo' };   token lit:sym<foobar> { 'foobar' }; token lit:sym<foob> { 'foob' }
    proto token cclass1 {*}; token cclass1:sym<a> { <[0..9]> }; token cclass1:sym<b> { <[0..9]> '.' <[0..9]> }
    proto token cclass2 {*}; token cclass2:sym<a> { <[0..9]> '.' <[0..9]> }; token cclass2:sym<b> { <[0..9]> }
    proto token cclass3 {*}; token cclass3:sym<a> { \d\d };    token cclass3:sym<b> { 1 }
    proto token cclass4 {*}; token cclass4:sym<a> { '.' };     token cclass4:sym<b> { \W\W }
    proto token quant1  {*}; token quant1:sym<a>  { ab? };     token quant1:sym<b>  { a }
    proto token quant2  {*}; token quant2:sym<a>  { a };       token quant2:sym<c>  { ab+ }; token quant2:sym<b> { ab? }
    proto token quant3  {*}; token quant3:sym<a>  { aaa };     token quant3:sym<b>  { a* }
}
law 'the longest candidate is taken, whatever their order and whatever they are made of', (('lit', 'foobar', 'foobar'), ('lit', 'foobaz', 'foob'), ('lit', 'food', 'foo'), ('cclass1', '1.2', '1.2'), ('cclass1', '1.x', '1'), ('cclass2', '1.2', '1.2'), ('cclass2', '12', '1'),
    ('cclass3', '11', '11'), ('cclass3', '1a', '1'), ('cclass4', '..', '..'), ('cclass4', '.a', '.'), ('quant1', 'ab', 'ab'), ('quant1', 'ac', 'a'), ('quant2', 'abbb', 'abbb'), ('quant2', 'ab', 'ab'), ('quant2', 'a', 'a'), ('quant3', 'aaaa', 'aaaa'), ('quant3', 'aaa', 'aaa'), ('quant3', 'aab', 'aa')),
    -> $rule, $s, $want { same-str(~Long.subparse($s, :$rule), $want) };
my grammar Idents {
    token nmstrt { <[_ a..z ]> }; token nmreg { <[_ \- a..z 0..9]>+ }; token ident { '-'? <nmstrt> <nmreg>* }; token id2 { '-'? <nmstrt> <nmreg>* }; token num { < + - >? \d+ }
    proto token term {*};  token term:sym<ident>  { <ident> };     token term:sym<num>  { <num> }
    proto token term2 {*}; token term2:sym<ident> { <ident=.id2> }; token term2:sym<num> { <num> }
}
law 'a rule that reads its own ident, called alone', (('num', '-42'), ('num', '42'), ('num', '+7'), ('ident', '-my_id'), ('ident', 'my_id'), ('ident', '-x'), ('id2', '-my_id'), ('term', 'my_id'), ('term', '42'), ('term2', 'my_id'), ('term', '-42')), -> $rule, $s { same-str(~Idents.subparse($s, :$rule), $s) };
law 'a candidate that calls the ident of its own grammar takes what that ident takes', (<term term2>.list X <-my_id -x -a-b>.list).eager, -> $rule, $s { same-str(~(Idents.subparse($s, :$rule) || ''), $s) };
grammar With::Protos { token TOP { <fred>+ }; proto token fred { <...> }; token fred:sym<foo> { <sym> \d+ }; rule fred:sym<bar> { <sym> 'boz'+ } }
law 'a proto with a stub body, a token and a rule for candidates', (('foo23', 'bar bozboz ', 'foo42'), ('foo1',), ('bar boz',), ('bar boz ', 'bar bozbozboz'), ('foo1', 'foo2', 'bar boz ')), -> *@parts { my $m = With::Protos.parse(@parts.join); ('parsed' => so $m, 'parts' => $m && alike($m<fred>.map(~*).List, @parts.List)) };
law '<ws> on the empty string, once or perhaps', [1], -> $ { ('<ws>' => ('' ~~ / <ws> /) ~~ Match && equal($/.chars, 0), '<ws>?' => ('' ~~ / <ws>? /) ~~ Match) };
law 'a grammar made from a plain class is a Grammar too', [1], -> $ { ('Grammar' => FromClass.isa(Grammar), 'the class' => FromClass.isa(Plain)) };

done-laws;
