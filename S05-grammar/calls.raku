# Laws behind roast/S05-grammar/polymorphism.t, signatures.t, ws.t, action-stubs.t, protoregex.t, namespace.t, example.t and
# parse_and_parsefile-6e.t: how one rule calls another, and from where.
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

grammar Other          { regex abc { a (<.bee>) c }; regex bee { b }; regex def { d <eh> f }; regex eh { e } }
grammar Another is Other { }
grammar Yet::Another is Another { regex bee { B }; regex def { D <eh> F } }
my @subjects = <abc aBc def DeF b B ABC dEf e xabc x>;
# rule, the texts it matches in the parent, and in the child that has its own bee and def
my @rules = ('abc', 'abc', 'aBc'), ('bee', 'b', 'B'), ('def', 'def', 'DeF'), ('eh', 'e', 'e');
my %calls = @rules.map(*[0]) Z=> (EVAL '[' ~ @rules.map({ my $r = .[0]; "[rx/ ^ (<Another::$r>) \$ /, rx/ (<Another::$r>) /, rx/ ^ <.Another::$r> \$ /, rx/ ^ (<Yet::Another::$r>) \$ /, rx/ (<Yet::Another::$r>) /, rx/ ^ <.Yet::Another::$r> \$ /]" }).join(', ') ~ ']').list;
law 'a rule called by the full name of a grammar is the one that grammar has or inherits, and calls the rules of that grammar', (@rules X @subjects).map({ (|.[0], .[1]) }).eager, -> $rule, $base, $own, $s { my @rx = %calls{$rule}.list;
    my sub whole($m, $want) { $s eq $want ?? $m && same-str(~$m, $want) && same-str(~$m[0], $want) !! !$m }; my sub somewhere($m, $want) { $s.contains($want) ?? $m && same-str(~$m, $want) && same-str(~$m[0], $want) && equal($m.from, $s.index($want)) !! !$m }; my sub silent($m, $want) { $s eq $want ?? $m && same-str(~$m, $want) && !$m[0].defined && equal($m.hash.elems, 0) !! !$m }
    ('inherited, whole' => whole($s.match(@rx[0]), $base), 'inherited' => somewhere($s.match(@rx[1]), $base), 'inherited, no capture' => silent($s.match(@rx[2]), $base), 'its own, whole' => whole($s.match(@rx[3]), $own), 'its own' => somewhere($s.match(@rx[4]), $own), 'its own, no capture' => silent($s.match(@rx[5]), $own)) };
law 'a call of a rule that is not there is an error', (q{ 'abc' ~~ m/ (<Another.sea>) / }, q{ 'abc' ~~ m/ <Another::sea> / }, q{ 'x' ~~ / <No::Such::Rule> / }, q{ 'x' ~~ / <nosuchrule> / }, q{ 'x' ~~ / <.nosuchrule> / }), -> $code { throws-a({ EVAL $code }) };

# Arguments.
my @seen;
my grammar Arguments {
    token paren    { <n('x', 2)> }
    token colon    { <n: 'x', 2> }
    token silent   { <.n('x', 2)> }
    token quoted   { <lit 'ab'> }
    token named    { <.pair(a => 'x', :b(2))> }
    token reversed { <.pair(:b(2), :a<x>)> }
    token flat     { <.n(|('x', 2))> }
    token flat-names { <.pair(|{ a => 'x', b => 2 })> }
    token listed   { <.three(|[3, 4, 5])> }
    token n($c, $n) { $c ** {$n} }
    token pair(:$a, :$b) { { @seen = $a, $b } $a ** {$b} }
    token three($a, $b, $c) { { @seen = $a, $b, $c } x }
    token lit($s)  { $s }
    token two      { <fred(1)> <fred: 2, 3> }
    token fred($arg, $bar?) { | <?{ $arg == 1 }> 'bar' | <?{ $arg == 2 && $bar == 3 }> 'foo' }
}
law 'a rule is given its arguments in ( ), after a :, after a space, by name, and from a list or a hash', <paren colon silent named reversed flat flat-names>.list, -> $rule { (|('', 'x', 'xx', 'xxx', 'y').map({ "$rule of '$_'" => alike(so(Arguments.parse($_, :$rule)), $_ eq 'xx') })) };
law 'the arguments arrive as they were given', [1], -> $ { Arguments.parse('xx', :rule<named>); my @named = @seen; Arguments.parse('xx', :rule<flat-names>); my @flat = @seen; Arguments.parse('x', :rule<listed>);
    ('=> and :b( )' => alike(@named.List, ('x', 2)), '| of a hash' => alike(@flat.List, ('x', 2)), '| of a list' => alike(@seen.List, (3, 4, 5)), 'a word' => so(Arguments.parse('ab', :rule<quoted>)) && !Arguments.parse('a', :rule<quoted>)) };
law 'one rule called twice with other arguments', <barfoo foobar barbar foofoo bar>.list, -> $s { alike(so(Arguments.parse($s, :rule<two>)), $s eq 'barfoo') };

# White space of the grammar's own.
my grammar Crossed { token ws { 'x' }; rule r1 {'a' 'b'}; regex r2 { 'a' <.ws> 'b' }; regex r3 { 'a' <ws> 'b' } }
grammar Marked { token ws { 'x' }; rule r1 {'a' 'b'}; regex r2 { 'a' <.ws> 'b' }; regex r3 { 'a' <ws> 'b' } }
law "a grammar's own ws is used where it is called and where a space stands, and captured only when called <ws>", <axb ab aab x axxb>.list, -> $s { my $ok = $s eq 'axb'; my $a = $s ~~ / ^ <Marked::r1> $ /; my $b = $s ~~ / ^ <Marked::r2> $ /; my $c = $s ~~ / ^ <Marked::r3> $ /; my $w = $s ~~ / ^ <Marked::ws> $ /;
    ('a space' => alike(so($a), $ok) && !($a && $a<Marked::r1><ws>.defined), '<.ws>' => alike(so($b), $ok) && !($b && $b<Marked::r2><ws>.defined), '<ws>' => alike(so($c), $ok) && (!$ok || same-str(~$c<Marked::r3><ws>, 'x')), 'ws itself' => alike(so($w), $s eq 'x') && (!$w || same-str(~$w, 'x')),
     'in the grammar' => alike(so(Crossed.parse($s, :rule<r2>)), $ok) && (!$ok || same-str(~Crossed.parse($s, :rule<r3>)<ws>, 'x'))) };

# What a block sees.
my (@a, @b, @c, @d);
my grammar Scopes { rule TOP { ^<a><b><c><d>$ }; token a { <alpha> { @a.push: ~$/ } }; token b { <alpha> { @b.push: ~$<alpha> } }; token c { <alpha> <?{ @c.push: ~$<alpha>; True }> }; token d { (<alpha>) { @d.push: ~$0 } } }
law 'a block or an assertion in a token sees the match of that token so far', (^30).map({ (^4).map({ <w x y z q>[rnd(5)] }).join }).eager, -> $s { @a = (); @b = (); @c = (); @d = (); my $m = Scopes.parse($s); ('parsed' => so($m), '$/' => same-str(@a.tail, $s.substr(0, 1)), '$<alpha>' => same-str(@b.tail, $s.substr(1, 1)), 'in an assertion' => same-str(@c.tail, $s.substr(2, 1)), '$0' => same-str(@d.tail, $s.substr(3, 1))) };

# Protos.
my grammar Lengths {
    proto token declared {*}; token declared:sym<a> { :my $x := 42; .+ };   token declared:sym<b> { aa }
    proto token numbered {*}; token numbered:sym<a> { (.+) };               token numbered:sym<b> { aa }
    proto token named {*};    token named:sym<a> { $<x>=[.+] };             token named:sym<b> { aa }
    proto token asserted {*}; token asserted:sym<a> { a <?{ 1 }> .+ };      token asserted:sym<b> { aa }
    proto token denied {*};   token denied:sym<a> { a <!{ 0 }> .+ };        token denied:sym<b> { aa }
    proto token block {*};    token block:sym<a> { a {} .+ };               token block:sym<b> { aa }
}
law 'a variable, a capture or an assertion does not end what counts for the length, a block does', pairs-of(<declared numbered named asserted denied block>.list, (2 .. 8).list, :n(42)), -> $rule, $n { same-str(~Lengths.subparse('a' x $n, :$rule), $rule eq 'block' ?? 'aa' !! 'a' x $n) };
my grammar Candidates { token TOP { ^ <alt> $ }; proto token alt {*}; token alt:sym<foo> { <sym> }; token alt:sym<bar> { 'bar' }; token alt:sym«baz» { 'argl' }; token alt:sym«=>» { <sym> } }
law 'a proto matches what its candidates match, and not the names they have', ('foo', 'bar', 'argl', '=>', 'baz', 'aldkfj', 'fo', 'foofoo', ''), -> $s { my $ok = $s eq any('foo', 'bar', 'argl', '=>'); ('subparse' => alike(so(Candidates.subparse($s)), so $ok), 'parse' => alike(so(Candidates.parse($s)), so $ok)) };
my @called;
my grammar Bracketed { token TOP { [ <a> | <b> ]+ }; proto token a {*}; token a:sym«<foo>» { <sym> }; proto token b {*}; token b:sym<<bar>> { <sym> } }
my class Bracketed-Actions { method a:sym«<foo>»($/) { @called.push: "a$/" }; method b:sym<<bar>>($/) { @called.push: "b$/" } }
law 'a candidate with angle brackets in its name, and its action', (^20).map({ (^(1 + rnd(4))).map({ ('<foo>', 'bar')[rnd(2)] }).join }).eager, -> $s { @called = (); my $m = Bracketed.parse($s, :actions(Bracketed-Actions)); ('matches' => $m && same-str(~$m, $s), 'actions' => same-str(@called.join('|'), $s.subst('<foo>', '|a<foo>', :g).subst('bar', '|bbar', :g).substr(1))) };

# Where a rule is.
my regex digits { \d+ }
grammar Foo::Bar { our token foo { foo } }
law 'a named regex and a rule of a grammar are Regex objects and may be matched against', ('1245', 'foo', 'a12', '', 'xfoo'), -> $s { ('a type' => &digits.WHAT === Regex && &digits ~~ Regex, '&regex' => alike(($s ~~ &digits) ?? ~$/ !! '', $s.trans('a..z' => '', :d)), 'rule of a grammar' => alike(so($s ~~ &Foo::Bar::foo), $s.contains('foo'))) };
my token speaker { \w+ }
my token title { '<title>' <speaker> '</title>' }
my regex anything { .*? }
my rule schedule { <title> [ <anything> <title> ]* }
law 'a token may call those declared before it by their names', ('Exactly', 'A', '', 'a b'), -> $w { my $s = "<title>{ $w }</title>"; my $ok = $w eq 'Exactly' | 'A'; my $m = "x $s y" ~~ / <title> /; ('called' => $ok ?? same-str(~$m, $s) && same-str(~$m<title><speaker>, $w) !! !$m, 'and from a rule' => alike(so("$s$s" ~~ / ^ <schedule> $ /), so $ok)) };
law 'a token of a grammar may have the name of a statement or a routine', <return if for say die my token next last use loop try>.list, -> $name { my $g = EVAL "grammar \{ token TOP \{ <$name> }; token $name \{ .+ } }"; my $m = $g.parse('all-good'); ('matches' => same-str(~$m, 'all-good'), 'captured' => same-str(~$m{$name}, 'all-good')) };
my grammar Topless { token untop { \d+ } }
law 'a grammar without a TOP cannot parse unless told where to start', ('123', 'abc', ''), -> $s { my $file = $*TMPDIR.add("topless-$*PID"); $file.spurt($s); LEAVE { $file.unlink if $file.defined }
    ('.parse' => throws-a({ Topless.parse($s).defined }), '.subparse' => throws-a({ Topless.subparse($s).defined }), '.parsefile' => throws-a({ Topless.parsefile($file.Str).defined }), ':rule' => alike(so(Topless.parse($s, :rule<untop>)), $s eq '123')) };

done-laws;
