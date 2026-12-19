# Laws behind roast/S05-grammar/parse_and_parsefile-6e.t, example.t, namespace.t, namespace-6e.t, inheritance.t,
# polymorphism.t, signatures.t and ws.t
# Not covered: what .parse returns when it fails (a Failure in 6.e; here only that it is false), and the HTML of example.t.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my grammar Digits { token TOP { \d+ }; token word { \w+ }; regex loose { a || ab || abc } }
my @texts = (^150).map({ (^rnd(7)).map({ ('1', '2', 'a', 'b', '-', "\n")[rnd(6)] }).join }).eager;

# .parse and .subparse
law '.parse matches the whole string or nothing',   @texts, -> $s { alike(so(Digits.parse($s)), $s.chars > 0 && !$s.comb.first(* !~~ '1' | '2', :k).defined) };
law '.subparse matches from the start, as far as it goes', @texts, -> $s {
    my $m = Digits.subparse($s); my $want = $s.comb.first({ $_ ne '1' && $_ ne '2' }, :k) // $s.chars;
    $want ?? ($m && equal($m.from, 0) && equal($m.to, $want)) !! !$m };
law 'what .parse accepts .subparse accepts whole',  @texts, -> $s { my $m = Digits.parse($s); !$m || (same-str(~$m, $s) && same-str(~Digits.subparse($s), $s)) };
law ':rule chooses where to start',                 @texts, -> $s { alike(so(Digits.parse($s, :rule<word>)), so $s ~~ / ^ \w+ $ /) };
law 'a regex as the start is backtracked into to reach the end', <a ab abc abcd b>.list, -> $s {
    alike(so(Digits.parse($s, :rule<loose>)), $s eq any(<a ab abc>)) };
law ':pos starts later',                            (^80).map({ ('a' x rnd(5), '1' x rnd(5)) }).eager, -> $skip, $digits {
    my $m = Digits.subparse($skip ~ $digits, :pos($skip.chars));
    $digits eq '' ?? !$m !! ($m && equal($m.from, $skip.chars) && same-str(~$m, $digits)) };
law '.parsefile parses what is in the file',        (^12).map({ (^(1 + rnd(5))).map({ '12a'.comb[rnd(3)] }).join }).eager, -> $s {
    my $file = $*TMPDIR.add("raku-laws-grammar-$*PID");
    LEAVE $file.unlink;
    $file.spurt($s);
    alike(so(Digits.parsefile($file)), so Digits.parse($s)) };
law 'a grammar that has no such rule is an error',  <nothing here top>.list, -> $name { throws-a({ Digits.parse('1', :rule($name)) }) };
law 'a Match from a grammar is of that grammar',    ('1', '22'), -> $s { my $m = Digits.parse($s); $m ~~ Match && same-str(~$m, $s) && Digits ~~ Grammar };

# Rules with arguments.
my grammar Counted {
    token TOP      { <many(2)> }
    token many($n) { a ** {$n} }
    token opt($n, $c = 'a', :$end = '') { $c ** {$n} $end }
    token length   { (\d) {} <body(+$0)> }
    token body($n) { . ** {$n} }
}
law ':args gives a rule its arguments',             pairs-of((0 .. 7).list, (0 .. 7).list, :n(60)), -> $have, $n {
    ('Capture' => alike(so(Counted.parse('a' x $have, :rule<many>, :args(\($n)))), $have == $n), 'list' => alike(so(Counted.parse('a' x $have, :rule<many>, :args(($n,)))), $have == $n),
     'named' => alike(so(Counted.parse('b' x $have ~ '!', :rule<opt>, :args(\($n, 'b', :end<!>)))), $have == $n)) };
law 'an argument can come from what was just matched', pairs-of((0 .. 9).list, (0 .. 9).list, :n(60)), -> $n, $have { alike(so(Counted.parse($n ~ 'x' x $have, :rule<length>)), $n == $have) };

# Grammars made from grammars.
my grammar Base         { token TOP { '<' <item> '>' }; token item { <kind> }; token kind { 'a'+ } }
my grammar Child is Base { token kind { 'b'+ } }
my grammar Grandchild is Child { token item { <kind> '!' } }
my role Counting        { token kind { \d+ } }
my grammar Mixed is Base does Counting { }
law 'a rule calls the rules of the grammar it was started in', pairs-of(<a b 1 a! b! 1!>.list, (1 .. 3).list, :n(36)), -> $c, $n {
    my $s = '<' ~ $c.substr(0, 1) x $n ~ $c.substr(1) ~ '>';
    ('Base' => alike(so(Base.parse($s)), $c eq 'a'), 'Child' => alike(so(Child.parse($s)), $c eq 'b'), 'Grandchild' => alike(so(Grandchild.parse($s)), $c eq 'b!'),
     'role' => alike(so(Mixed.parse($s)), $c eq '1')) };
law 'a child is its parent and a Grammar',          [1], -> $ { Child ~~ Base && Grandchild ~~ Base && Child ~~ Grammar && Mixed ~~ Counting && !(Base ~~ Child) };
law 'a rule of a grammar can be called by its full name', @texts, -> $s {
    my $m = $s ~~ / <Digits::TOP> /; my $n = $s ~~ / <.Digits::TOP> /; my $d = $s ~~ / \d+ /;
    $d ?? ('found' => same-str(~$m, ~$d), '.' => same-str(~$n, ~$d), 'no capture' => equal($n.caps.elems, 0)) !! !$m && !$n };

# White space.
my grammar Spaced { rule TOP { [ <word> ]+ }; token word { \w+ } }
law 'a rule allows white space between its parts',  (^100).map({ (^(1 + rnd(4))).map({ <a bc def>[rnd(3)] ~ (' ', '  ', "\n", "\t ")[rnd(4)] }).join }).eager, -> $s {
    my $m = Spaced.parse($s); $m && alike($m<word>.map(~*).List, $s.words.List) };
law '<ws> matches the empty string, once, or as many times as asked', [1], -> $ { so '' ~~ / <ws> / && so '' ~~ / <ws>? / };

done-laws;
