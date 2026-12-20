# Laws behind roast/S05-metasyntax/angle-brackets.t, assertions.t, changed.t, charset.t, interpolating-closure.t, litvar.t,
# longest-alternative.t, lookaround.t, null.t, regex.t, repeat.t, sequential-alternation.t, single-quotes.t,
# unicode-property-pair.t and unknown.t: the patterns of those files as tables of pattern, text and what is matched, and
# their errors as tables of program, exception and what the exception says.
# Not covered: what Roast skips for Rakudo in angle-brackets.t (<test()>, <test hat>, <&foo()>, <%hash>, <*abc>, <~~0>).
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;
no worries;

constant none = 'no match';
sub text($m) { $m ?? ~$m !! none }
# What was matched, and with a list what was captured after it.
sub found($r, $s, $want) { my $m = $s ~~ $r; $want ~~ Positional ?? alike((text($m), |$m.list.map(~*)), $want.List) !! same-str(text($m), $want) }
# An exception of a type, with attributes that are equal to or match what is given.
sub error($code, $type, %with) { my $e = exception-of({ EVAL $code });
    ('type' => throws-a({ .throw with $e }, $type), |%with.sort(*.key).map(-> $p { my $name = $p.key; my $want = $p.value; my $is = (try $e."$name"()) // ''; $name => ($want ~~ Regex ?? so($is ~~ $want) !! same-str(~$is, ~$want)) })) }

# angle-brackets.t .
my regex with-dash { '-' }
my regex with'hyphen { a }
my $rule = rx/bar/; my $str = 'qwe'; my $name = 'alpha'; my @first = <a b c .**4>; my $*x = 0;
my @angle = (/< a aa aaaa >/, 'aaaaa', 'aaaa'), (/<	a aa aaaa >/, 'aaaaa', 'aaaa'), (/< hello >/, 'hello', 'hello'), (/< hello >/, 'hell', none), (/<alpha>/, 'moose', 'm'), (/<alpha>/, '1a2b3c', 'a'), (/<.alpha>/, 'blorg', 'b'),
    (/<with-dash>/, '-', '-'), (/<with-dash>/, '|', none), (/<with'hyphen>/, 'a', 'a'), (/<with'hyphen>/, 'b', none),
    (/<$rule>/, 'bar', 'bar'), (/<$str>/, 'qwer', 'qwe'), (/a<$rule>/, 'abar', 'abar'), (/<$str>r/, 'qwer', 'qwer'), (/<::($name)>+/, '..abcdef--', 'abcdef'), (/<@first>/, 'dddd', 'dddd'), (/<@first>/, 'ddd', none), (/<{'<al' ~ 'pha>'}>/, 'abcdef', 'a'),
    (/(\d**3) <?{$0 < 256}>/, '192', ('192', '192')), (/(\d**3) <?{$0 < 256}>/, '992', none), (/(\d**3) <!{$0 < 256}>/, '192', none), (/(\d**3) <!{$0 < 256}>/, '992', ('992', '992')), (/<?{$*x}>/, '', none), (/<!{$*x}>/, '', ''),
    (/^[<!alpha> .]+$/, '1./:"{}=-', '1./:"{}=-'), (/^[<!alpha> .]+$/, '1.a', none), (/<!alpha>./, 'abcdef', none), (/<!before 2> \d/, '.2 1', '1'),
    (/foo <(\d+)> bar/, 'foo123bar', '123'), (/foo <(\d+ bar/, 'foo456bar', '456bar'), (/foo \d+)> bar/, 'foo789bar', 'foo789'), (/foo <(\d+)> bar/, 'foo123', none),
    (/<<abc/, 'abc', 'abc'), (/<<abc/, '!abc', 'abc'), (/<<abc/, 'xabc', none), (/abc>>/, 'abc', 'abc'), (/abc>>/, 'abc!', 'abc'), (/abc>>/, 'abcd', none), (/<<abc>>/, '!abc!', 'abc'), (/<<abc>>/, '!abcd!', none);
law 'angle-brackets.t: a pattern and what it matches', @angle, -> $r, $s, $want { found($r, $s, $want) };
law '<foo=alpha> captures under both names, <foo=.alpha> under the first only', (('foo', 'f'), ('123gb', 'g'), ('- z', 'z')), -> $s, $want { my $a = $s ~~ /<foo=alpha>/; my $b = $s ~~ / <foo=.alpha> /; ('=alpha' => same-str(~$a<foo>, $want) && same-str(~$a<alpha>, $want), '=.alpha' => same-str(~$b<foo>, $want) && !defined($b<alpha>)) };
law '<foo=[ ]>+ and <foo=-[ ]>+ capture each character', <foobar bar xyz o>.list, -> $s { my $a = $s ~~ / <foo=[bao]>+ /; my $b = $s ~~ / <bar=-[bao]>+ /; my $in = $s.comb(/ <[bao]>+ /).head; my $out = $s.comb(/ <-[bao]>+ /).head;
    ('[ ]' => $in.defined ?? same-str(~$a<foo>, $in.comb.join(' ')) && same-str(~$a, $in) !! !$a, '-[ ]' => $out.defined ?? same-str(~$b<bar>, $out.comb.join(' ')) && same-str(~$b, $out) !! !$b) };
law '<!before > captures nothing', ('.2 1', '1', '21'), -> $s { my $m = $s ~~ /<!before 2> \d/; ('text' => same-str(~$m, '1'), 'numeric' => equal(+$m, 1), 'caps' => equal(+$m.caps, 0)) };
law 'calling a method whose name is in a variable does not die', ('WHAT', 'Str'), -> $method { !exception-of({ 'foo bar baz' ~~ /foo <.$method>/; 1 }).defined };
law '.comb and .match :as(Str) with <( )>', (('abc xbc', ('bc',)), ('abc', ('bc',)), ('abc def abc', <bc bc>), ('xyz', ())), -> $s, @want { my $c = $s.comb(/a<(bc)>/); my $m = $s.match(/a<(bc)>/, :as(Str));
    ('a Seq' => $c ~~ Seq, '.comb' => alike($s.comb(/a<(bc)>/), @want.Seq), ':as(Str)' => @want ?? same($m, 'bc') !! !$m.defined) };
my grammar Parser { token TOP { <matcher>+ }; proto token matcher { * }; token matcher:sym<[]> { '[' <( <-[\]]>+ )> ']' }; token matcher:sym<lit> { <-[/*?[]>+ } }
my class RuleCompiler { method matcher:sym<[]>($/) { } }
law 'a token that ends in )> goes on behind it, also with an action', (('[AB].txt', ('AB', '.txt')), ('[A][B]', ('A', 'B')), ('x[AB]', ('x', 'AB'))), -> $s, @want { ('with' => alike(Parser.parse($s, :actions(RuleCompiler))<matcher>.map(~*).List, @want.List), 'without' => alike(Parser.parse($s)<matcher>.map(~*).List, @want.List)) };
law '<...> dies', ('"foo" ~~ /<...>/', '"foo" ~~ / f <...> /'), -> $code { throws-a({ EVAL $code }) };

# assertions.t, changed.t, lookaround.t, null.t .
my @plain = (/ (\d) <?{$0 < 5}> /, '1', '1'), (/ (\d) <?{$0 < 5}> /, '5', none), (/ (\d) <?{$/[*-1] < 5}>/, '5', none), (/ (\d) <?{$/[*-1] < 5}>/, '4', '4'), (/x (\d+): <?{$/[*-1] < 255}> /, 'x254', 'x254'), (/x (\d+): <?{$/[*-1] < 255}> /, 'x255', none),
    (/./, "abc\ndef", 'a'), (/c.d/, "abc\ndef", "c\nd"), (/^abc/, "abc\ndef", 'abc'), (/^de/, "abc\ndef", none), (/def$/, "abc\ndef", 'def'), (/bc$/, "abc\ndef", none), (/def\n$/, "abc\ndef\n", "def\n"), (/def$/, "abc\ndef\n", none),
    (/<after a <.ws> c> def/, 'a cdef', 'def'), (/<after a <.ws> c> def/, 'acdef', none), (/<!after a <.ws> c> def/, 'a cdef', none), (/<!after a <.ws> c> def/, 'acdef', 'def'), (/abc <before d <.ws> f> (.)/, 'abcd f', ('abcd', 'd')), (/abc <before d <.ws> f>/, 'abcdef', none),
    (/abc <!before d <.ws> f>/, 'abcd f', none), (/abc <!before d <.ws> f> (.)/, 'abcdef', ('abcd', 'd')), (/ <:Lu> <!before \S > /, 'C', 'C'), (/ <:Lu> <!before \S > /, 'Cx', none),
    (/<?>/, '', ''), (/''/, '', ''), (/<?>/, 'a', ''), (/a<?>b/, 'ab', 'ab');
law 'assertions.t, changed.t, lookaround.t and null.t: a pattern and what it matches', @plain, -> $r, $s, $want { found($r, $s, $want) };

# charset.t .
my grammar Kebab { token TOP { <+ kebab-case> }; token kebab-case { 'a' } }
my @classes = (/(<[aeiou]>)/, 'zyxaxyz', ('a', 'a')), (/<-[aeiou]>/, 'a', none), (/(<-[aeiou]>)/, 'f', ('f', 'f')), (/<![a]>/, 'a', ''), (/(<[a..z]-[aeiou]>)/, 'a', none), (/(<[a..z]-[aeiou]>)/, 'y', ('y', 'y')),
    (/<[\w]-[\n]>/, 'abc', 'a'), (/<[\w]-[\N]>/, 'abc', none), (/<[\w]-[a\d]>+/, 'abc123', 'bc'), (/<[\w]-[1\D]>+/, 'abc123', '23'), (/<[\w]-[\D\n]>+/, 'abc123def', '123'), (/<[\w]-[\D\h]>+/, 'abc123def', '123'), (/<-["\\\t\n]>+/, 'abc', 'abc'), (/<-["\\\t\n]>+/, "\"\\\t\n", none),
    (/(<+alpha-[aeiou]>)/, 'a', none), (/(<+alpha-[aeiou]>)/, 'y', ('y', 'y')), (/(<[a..z]-[aeiou]-[y]>)/, 'y', none), (/(<[a..z]-[aeiou]-[y]>)/, 'f', ('f', 'f')),
    (/(<[\]]>)/, ']', (']', ']')), (/(<[\[]>)/, '[', ('[', '[')), (/(<[\{]>)/, '{', ('{', '{')), (/(<[\}]>)/, '}', ('}', '}')), (/<[f] #`[comment] + [o]>/, 'foo', 'f'), (/<[f] #`[comment] + [o]>/, 'com', 'o'), (/<[\x0..\xFFEF]>/, "\x[FFEF]", "\x[FFEF]"), (/<[\x0..\xFFEF]>/, "\x[FFF0]", none),
    (/^(.*) b/, 'ab', ('ab', 'a')), (/ <[a..z]-[x]> /, '', none), (/ <[a..z]-[x]> /, 'x', none), (/ <[a..z]-[x]> /, 'z', 'z'),
    (/<?[\s a]> ./, 'aa', 'a'), (/<?[\N a]>/, 'ab', ''), (/<![\s a]> ./, 'bb', 'b'), (/<![\s a]> ./, 'aa', none), (/<![\s a]> ./, ' a', none), (/<![\s a]>/, '', ''), (/<?-[\s a]> ./, 'bb', 'b'), (/<!-[\s a]> ./, 'aa', 'a'), (/<![a \s]> ./, 'ab', 'b'), (/<![a \s]> ./, 'aa', none),
    (/:i <[a..z0..9]>+/, 'Aa1', 'Aa1'), (/<[\0]>+/, "\0\0\0", "\0\0\0");
law 'charset.t: a class and what it matches', @classes, -> $r, $s, $want { found($r, $s, $want) };
law 'charset.t: a name with a hyphen in a class, and where a match begins', ('aaa', 'ab', 'ba'), -> $s { my $m = $s ~~ /<![a \s]> ./; ('kebab' => alike(text(Kebab.subparse($s)), $s.starts-with('a') ?? 'a' !! none), '.from' => $s eq 'aaa' ?? !$m !! equal($m.from, $s.index('b'))) };
law 'charset.t: a class that is refused', (('/<[a-z]>/', /'Unsupported use of - as character range'/), ('/<[Ḍ̇..\x2FFF]>/', / <?> /), ('"a" ~~ / <+xdigit-digit> /', / <?> /), ("'RT #71702' ~~ /<[d..b]>? RT/", / <?> /)), -> $code, $says { my $e = exception-of({ EVAL $code }); ('refused' => $e.defined, 'says' => $e.defined && so($e.message ~~ $says)) };
law 'and one that is not', ('"foo" ~~ /<[f] #`[comment] + [o]>/', '/<[..b]>/'), -> $code { !exception-of({ EVAL $code; 1 }).defined };

# interpolating-closure.t and litvar.t .
my regex abc { a b c }
law 'interpolating-closure.t: a block that chooses the pattern', (('', True), (rx/<&abc>/, True), (rx/abc/, True)), -> $var, $want { ('first or second' => alike(so('aaabccc' ~~ m/aa <{ $_ ~~ $var ?? $var !! rx{abc} }> cc/), $want), 'bound to the place' => alike(text('aaabccc' ~~ m/aa <{ rx{abc} }> cc/), 'aaabccc')) };
law 'interpolating-closure.t: the block sees the text in $_, and takes the pattern that does not fit', [1], -> $ { my $var = rx/<&abc>/; my $first = so('aaabccc' ~~ m/aa <{ $_ ~~ $var ?? $var !! rx{<.null>} }> cc/); $first };
law 'interpolating-closure.t: a pattern that does not fit gives way to the other', (rx/xyz/, rx/abcd/, rx/abccd/), -> $var { ('rx{abc}' => same-str(text('aaabccc' ~~ m/aa <{ $_ ~~ $var ?? $var !! rx{abc} }> cc/), 'aaabccc')) };
law 'interpolating-closure.t: what a block may give', (('abc', { $^s ~~ /<{ '.+' }>/ }, 'abc'), ('t', { $^s ~~ /<{'a'...'z'}>/ }, 't'), ('T', { $^s ~~ /<{'a'...'z'}>/ }, none), ('123', { $^s ~~ / :my $a=2; <{ '$a' }> / }, '2'), ('123', { $^s ~~ / :my $a=2; <{ '$' ~ 'a' }> / }, '2'), ('123', { $^s ~~ / :my $a=rx[2]; <{ '$a' }> / }, '2'), ('13', { $^s ~~ / :my $a=2; <{ '$a' }> / }, none)), -> $s, &match, $want { same-str(text(match($s)), $want) };
my $var = 'a*b'; my @var = <a b ab c>; my $plus = 'fo+'; my Str $undefined;
my @vars = (/$var/, 'a*b', 'a*b'), (/$var/, 'zzzzzza*bzzzzzz', 'a*b'), (/$var/, 'aaaaab', none), (/:i:m $plus/, 'fo+', 'fo+'), (/:i:m $plus/, 'foo', none), (/@var/, 'a', 'a'), (/@var/, 'b', 'b'), (/@var/, 'c', 'c'), (/@var/, 'd', none), (/@var/, 'ddddaddddd', 'a'), (/^@var+$/, 'abca', 'abca'), (/^@var+$/, 'abcad', none),
    (/ @var /, 'abc', 'ab'), (/ | @var /, 'abc', 'ab'), (/ || @var /, 'abc', 'a'), (/@( <a b c o> )+/, 'foobar', 'ooba'), (/<$plus>/, 'foo', 'foo'), (/:i rex/, 'Rex', 'Rex'), (/ "a" | "b" | $undefined | $undefined /, 'fooo', none), (/ "a" | "b" | $undefined | $undefined /, 'foob', 'b');
law 'litvar.t: a variable in a pattern and what it matches', @vars, -> $r, $s, $want { quietly found($r, $s, $want) };
law 'litvar.t: the text itself in $( ) is $_', <foobar 1+2 [a]b>.list, -> $s { my $a = $s ~~ /$( $_ )/; my $b = $s ~~ /$( $_.substr(3) )/; ('$_' => same-str(text($a), $s), '.substr' => same-str(text($b), $s.substr(3))) };
law 'litvar.t: m:i with a variable', (('Rex', 'rex'), ('REX', 'rEx'), ('re', 'rex')), -> $s, $rex { alike(so($s ~~ m:i/$rex/), $s.lc eq $rex.lc) };
law 'litvar.t: a variable in a text that is a pattern must be declared', ('$i', '$undeclared'), -> $v { my $text = $v; my $e = exception-of({ EVAL '"foo" ~~ /<$text>/' }); ('type' => throws-a({ .throw with $e }, X::Undeclared), 'symbol' => $e.defined && same-str((try ~$e.symbol) // '', $v)) };

# longest-alternative.t and sequential-alternation.t .
my $as = 'a' x 7; my @list = <a aa aaaa>; my @turned = <aa a aaaa>;
law 'longest-alternative.t: m:c(n) takes the longest that is left', (0 .. 7).list, -> $n { my $want = <aaaa aa a>.first(*.chars <= 7 - $n) // none;
    ('a|aa|aaaa' => same-str(text($as ~~ m:c($n)/a|aa|aaaa/), $want), 'aa|a|aaaa' => same-str(text($as ~~ m:c($n)/aa|a|aaaa/), $want), '@list' => same-str(text($as ~~ m:c($n)/ @list /), $want), 'turned' => same-str(text($as ~~ m:c($n)/ @turned /), $want)) };
law 'longest-alternative.t: m:c goes on with the longest', (('aaaaaaa', <aaaa aa a>), ('aaa', <aa a>), ('aaaabaa', <aaaa aa>)), -> $s, @want { my $/; my $t = $s; my @got; for ^10 { last unless $t ~~ m:c/aa|a|aaaa/; @got.push: ~$/ }; alike(@got.List, @want.List) };
my token ab { 'ab' }
my token abb { 'abb' }
my token a_word { a \w* }
my token word { \w+ }
my token indirect_abb { <ab> 'b' }
my @longest = (/<ab> | <abb> /, 'abb', 'abb'), (/<ab> | <indirect_abb> /, 'abb', 'abb'), (/'ab' | \w+ /, 'abb', 'abb'), (/<ab> | <a_word> /, 'abb', 'abb'), (/<ab> | <abb> /, 'abc', 'ab'), (/[";"|"\r\n"]/, "\r\n", "\r\n"), (/[";"|"\r\n"]/, ";", ";"), (/[";"|"\r\n"]/, "\n", none), (/:i b+|bb/, 'äaÄAÁbbBB', 'bbBB'),
    (/ [ab | a ] b /, 'ab', 'ab'), (/ [ab | a ]: b /, 'ab', none), (/ :r [ab | a ] b /, 'ab', none), (/ [ab | a ]: b /, 'abb', 'abb');
law 'longest-alternative.t: alternatives and what they match', @longest, -> $r, $s, $want { found($r, $s, $want) };
law 'longest-alternative.t: a literal wins a tie', ('abb',), -> $s { my $m = $s ~~ / <word> | <abb> /; my $n = $s ~~ / <abb> | <word> /; ('second' => $m<abb>.defined && !$m<word>.defined, 'first' => $n<abb>.defined && !$n<word>.defined) };
grammar LTM::T1 { token TOP { <a> | <b> }; token a { \w+ '-' }; token b { a+ <c>+ }; token c { '-' } }
law 'longest-alternative.t: the longest way through the rules is taken, and its actions called', (('aaa---', True), ('a-', True), ('aab--', False), ('b-', True)), -> $s, $whole { my @seen; my class Seen { method TOP($/) { @seen.push: 'TOP' }; method b($/) { @seen.push: 'b' }; method c($/) { @seen.push: 'c' } }
    my $m = LTM::T1.parse($s, :actions(Seen)); ('whole' => $whole ?? same-str(text($m), $s) !! !$m, 'actions' => !($s eq 'aaa---') || so(@seen.tail eq 'TOP' && 'b' eq any(@seen) && @seen.grep('c') == 3)) };
my $xs = 'x' x 7; my @one = <x xx xxxx>; my @two = <xx x xxxx>;
my @first-of = (/x||xx||xxxx/, $xs, 'x'), (/xx||x||xxxx/, $xs, 'xx'), (/xxxx||xx||x/, 'xxx', 'xx'), (/ ||@one /, $xs, 'x'), (/ ||@two /, $xs, 'xx'), (/ ||@two /, 'x', 'x');
law 'sequential-alternation.t: || takes the first that matches', @first-of, -> $r, $s, $want { found($r, $s, $want) };

# regex.t .
law 'regex.t: what makes a Regex', ({ rx/oo/ }, { rx (o) }, { regex {oo} }, { my $var = /foo/; $var }, { rx/\;/ }, { my Regex $x = rx/foo/; $x }, { token {oo} }, { rule {oo} }), -> &make { my $r = make(); ('is one' => $r.isa(Regex), 'and no match' => $r !~~ Match) };
law 'regex.t: m makes a match at once', <foo goo oo f>.list, -> $s { $_ = $s; my $a = m{oo}; my $b = m/oo/; my $want = $s.contains('oo') ?? 'oo' !! none; ('m{ }' => same-str(text($a), $want) && $a !~~ Regex, 'm/ /' => same-str(text($b), $want) && $b !~~ Regex) };
law 'regex.t: a bare pattern asked for its truth is matched against $_, and sets $/', <foo goo hoo ioo joo a b xyz>.list, -> $s { $_ = $s; my $want = $s.contains('oo'); my @got; my sub after { $/ ?? ~$/ !! none }
    my $q = ?/ . oo/; @got.push: ($q, text($/)); my $so = so / . oo/; @got.push: (so($so), text($/)); my $not = !/ . oo/; @got.push: (!$not, text($/)); my $low = not / . oo/; @got.push: (not($low), text($/)); my $b = / . oo/.Bool; @got.push: ($b, text($/)); my $t = / . oo/ ?? 'yes' !! 'no'; @got.push: ($t eq 'yes', text($/));
    my $ta = /a/ ?? "yes" !! "no"; ('each' => alike(@got.map(*.List).List, (($want, $want ?? $s !! none) xx 6).List), '?? !!' => same-str($ta, $s.contains('a') ?? 'yes' !! 'no')) };
law 'regex.t: programs that run', (('token foo {bar}; 1', '1'), ('regex baz {qux}; 1', '1'), ('my token foo {bar}; "bar" ~~ &foo ?? "yes" !! "no"', 'yes'), ('my token foo {bar}; my regex baz {qux}; 1', '1'), (q{';' ~~ /\;/ ?? "yes" !! "no"}, 'yes'), (q{1 ~~ TR/\#//; 'done'}, 'done'), (q{/a/; 'pass'}, 'pass'), (q{/$'x'/; 'pass'}, 'pass')), -> $code, $want { same-str(~(quietly EVAL $code), $want) };
my regex alien { ET };
my token archaeologist { Indiana };
my rule food { pasta };
my regex pair { . ** {2} }
my @regexes = (/<alien>/, 'ET phone home', 'ET'), (/<alien>/, 'et', none), (/<archaeologist>/, 'Indiana has left the fridge', 'Indiana'), (/<food>/, 'mmm, pasta', 'pasta'), (/ [ x | d ] **? 2..3 /, 'ddd', 'dd'), (/ [ x | d ] ** 2..3 /, 'ddd', 'ddd'), (/ a & a /, 'a', 'a'), (/ a & b /, 'a', none),
    (/(a **? {1..2}) c/, 'aaac', ('aac', 'aa')), (/(a **? {1..3}) c/, 'aaac', ('aaac', 'aaa')), (/(x ** {2} . ** {2})+ n/, 'xxan', none), (/(<[a..z]> ** {2} % ",") ",b"/, 'a,b', none), (/(<[a..z]> ** {2} % ",") ",b"/, 'a,c,b', ('a,c,b', 'a,c'));
law 'regex.t: a pattern and what it matches', @regexes, -> $r, $s, $want { found($r, $s, $want) };
law 'regex.t: an undefined value does not match its name', (Any, Int, Str), -> $type { quietly ('Any' => !($type ~~ / 'matching Any' /), '!~~' => alike($type !~~ / 'matching Any' /, True)) };
law 'regex.t: going back into a capture keeps the count of **', [2], -> $n { my $m;
    ('{2}' => same-str(('burden' ~~ /(. ** {2})+ n/).gist, "｢urden｣\n 0 => ｢ur｣\n 0 => ｢de｣"), '{$n}' => same-str(('burden' ~~ /(. ** {$n})+ n/).gist, "｢urden｣\n 0 => ｢ur｣\n 0 => ｢de｣"), '<pair>+' => same-str(('burden' ~~ /<pair>+ n/).gist, "｢urden｣\n pair => ｢ur｣\n pair => ｢de｣"),
     '{2..3}' => same-str(('abcdn' ~~ /(. ** {2..3})+ n/).gist, "｢abcdn｣\n 0 => ｢ab｣\n 0 => ｢cd｣"), 'set before, too many' => ("2aaaaab" ~~ /(\d) { $m = +$0 } (a ** {$m})+ b/) === Nil, 'set before' => same-str(("2aaaab" ~~ /(\d) { $m = +$0 } (a ** {$m})+ b/).gist, "｢2aaaab｣\n 0 => ｢2｣\n 1 => ｢aa｣\n 1 => ｢aa｣")) };
my class HasSub       { sub parse(Str $input) { my regex anything { . }; 42 if $input ~~ /<anything>/ }; method call-parse-sub(Str $input) { parse($input) } }
my class HasSubMethod { submethod parse(Str $input) { my regex anything { . }; 43 if $input ~~ /<anything>/ } }
my class HasMethod    { method parse(Str $input) { my regex anything { . }; 44 if $input ~~ /<anything>/ } }
law 'regex.t: a regex of its own in a sub, a submethod and a method', ('foo', ''), -> $s { my @got = HasSub.call-parse-sub($s), HasSubMethod.parse($s), HasMethod.parse($s); $s ?? alike(@got.List, (42, 43, 44)) !! so(@got.grep(*.defined) == 0) };
law 'regex.t: a program that leaves the failures of ** behind says nothing', (('(try "" ~~ /. ** {NaN}/) for ^1000; print "pass"', 'pass'), ('/a/; print "pass"', 'pass')), -> $code, $want { my $p = run $*EXECUTABLE, '-e', $code, :out, :err; my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); ('out' => same-str($out, $want), 'err' => same-str($err, ''), 'status' => equal($p.exitcode, 0)) };

# repeat.t, single-quotes.t and unicode-property-pair.t .
my $four = 'abc' x 4 ~ 'd'; my $all = 'abc' x 4;
my @repeats = (/'abc'**4/, $four, $all), (/'abc'**5/, $four, none), (/'abc'**{4}/, $four, $all), (/'abc'**{5}/, $four, none), (/'abc'**2..4/, $four, $all), (/'abc'**2..4/, 'abc', none), (/'abc'**{2..4}/, $four, $all), (/'abc'**{2..4}/, 'abc', none), (/'abc'**2..*/, $four, $all), (/'abc'**2..*/, 'abcd', none), (/'abc'**{2..*}/, $four, $all), (/'abc'**{2..*}/, 'abcd', none),
    (/'abc'**2..^5/, $four, $all), (/'abc'**2..^5/, 'abc', none), (/'abc'**1^..4/, $four, $all), (/'abc'**1^..4/, 'abc', none), (/'abc'**1^..^5/, $four, $all), (/'abc'**1^..^5/, 'abc', none), (/[<alpha>+]+ %  ','/, 'foo,bar,baz,', 'foo,bar,baz'), (/[<alpha>+]+ %% ','/, 'foo,bar,baz,', 'foo,bar,baz,'), (/[<alpha>+]+ % [','\s*]/, 'foo, bar,', 'foo, bar'),
    (/^ \d+ % abc $/, '1a2a3bc', '1a2a3bc'), (/^ \d+ % abc $/, '1ab2ab3c', none);
law 'repeat.t: a count and what it matches', @repeats, -> $r, $s, $want { found($r, $s, $want) };
law 'repeat.t: a count in a block gives as many captures', <AAA AAAA AA>.list, -> $s { my $m = $s ~~ /$<letter>=(A)**{3}/; $s eq 'AA' ?? !$m !! equal(+$m<letter>, 3) };
my @quoted = (m/ <?> / for 1) ?? (|(/a 'b c' d/, /a ‘b c’ d/, /a ‚b c’ d/, /a ‚b c‘ d/, /a ｢b c｣ d/).map({ (($_, 'ab cd', 'ab cd').List, ($_, 'abcd', none).List).Slip }), |(/ab ' ' c d/, /ab ‘ ’ c d/, /ab ‚ ’ c d/, /ab ‚ ‘ c d/, /ab ｢ ｣ c d/).map({ (($_, 'ab cd', 'ab cd').List, ($_, 'abcd', none).List).Slip }),
    |(/'ab' **2/, /‘ab’ **2/, /‚ab’ **2/, /‚ab‘ **2/, /｢ab｣ **2/).map({ (($_, 'abab', 'abab').List, ($_, 'abb', none).List).Slip }), |(/ab '/' c d/, /ab ‘/’ c d/, /ab ‚/’ c d/, /ab ‚/‘ c d/, /ab ｢/｣ c d/).map({ (($_, 'ab/cd', 'ab/cd').List, ($_, 'abcd', none).List).Slip }),
    |(/[\w+] +% '/'/, /[\w+] +% ‘/’/, /[\w+] +% ‚/’/, /[\w+] +% ‚/‘/, /[\w+] +% ｢/｣/).map({ (($_, 'ab/cd', 'ab/cd').List, ($_, 'ab-cd', 'ab').List).Slip })) !! ();
law 'single-quotes.t: five kinds of quotes, with a space, a slash, a count and after %', @quoted, -> $r, $s, $want { found($r, $s, $want) };
my @properties = (/<:Letter>/, '.a-', 'a'), (/<:!Letter>/, '.a-', '.'), (/<:NumericValue(0 ^..^ 1)>+/, 'flubber¼½worms', '¼½'), (/<:!NumericValue(0.3 ^..^ 1)>+/, 'flubber¼½worms', 'flubber¼'), (/<:name(/:s LATIN SMALL LETTER/)>+/, 'FooBar', 'oo'), (/<:Name(/:s LATIN CAPITAL LETTER/)>+/, 'FooBar', 'F');
law 'unicode-property-pair.t: a property and what it matches', @properties, -> $r, $s, $want { found($r, $s, $want) };
my rule brace { \{ };
my @known = (/\!/, 'aa!', '!'), (/'!'/, 'aa!', '!'), (/a/, 'aa!', 'a'), (/'a'/, 'aa!', 'a'), (/<brace>/, '{', '{'), (/<brace>/, '!', none), (/\;/, ';', ';'), (/$'x'/, 'x', none);
law 'unknown.t: signs that are quoted, and what they match', @known.head(7).List, -> $r, $s, $want { found($r, $s, $want) };

# Errors.
my @errors = ('rx(o)', X::Undeclared::Symbols, {}), ('rx :foo:', Exception, {}), (q['x' ~~ m/foo (#) bar /], Exception, {}), ('"RT #64668" ~~ /<nosuchrule>/', Exception, { message => /nosuchrule/ }), ('Regex.new.raku', Exception, {}), ('rx/;/', X::Syntax::Regex::UnrecognizedMetachar, { metachar => ';' }), (q{';' ~~ /;/}, X::Syntax::Regex::UnrecognizedMetachar, { metachar => ';' }),
    ('/\b/', X::Obsolete, {}), ('/\B/', X::Obsolete, {}), ('/\A/', X::Obsolete, {}), ('/\Z/', X::Obsolete, {}), ('/\z/', X::Obsolete, {}), ('qr/foo/', X::Obsolete, {}), ('"xxxxx" ~~ /x **? 2..1/', X::Syntax::Regex::QuantifierValue, { empty-range => /^ [1|True] $/ }), ('"xxxxx" ~~ /x **  2..1/', X::Syntax::Regex::QuantifierValue, { empty-range => /^ [1|True] $/ }),
    ('"foo" ~~ m/o{1,3}/', X::Obsolete, {}), ('"foo" ~~ m/o{1,}/', X::Obsolete, {}), ('/ * /', X::Syntax::Regex::SolitaryQuantifier, { message => /'Quantifier quantifies nothing'/ }), ('/ a+ + /', X::Syntax::Regex::SolitaryQuantifier, { message => /'Quantifier quantifies nothing'/ }),
    ('/ {}* /', X::Syntax::Regex::NonQuantifiable, { message => /'Can only quantify a construct that produces a match'/ }), ('/ <?{1}>? /', X::Syntax::Regex::NonQuantifiable, { message => /'Can only quantify a construct that produces a match'/ }),
    ('"aa!" ~~ /!/', X::Syntax::Regex::UnrecognizedMetachar, { metachar => '!' }), ('"aa!" ~~ /\a/', Exception, {}), ('$_ = "0"; s/-/1/', X::Syntax::Regex::UnrecognizedMetachar, { metachar => '-' }), ('/00:11:22/', X::Syntax::Regex::UnrecognizedModifier, { modifier => '11' });
law 'a pattern that is refused, the type of the error, and what it says', @errors, -> $code, $type, %with { error($code, $type, %with) };
law 'regex.t: a comment that swallows the end of a capture is a group of errors', (q['x' ~~ m/foo (#) bar /],), -> $code { my $type; { EVAL $code; CATCH { default { $type = $_ } } }; $type ~~ X::Comp::Group };
law 'unknown.t: the complaint about a+ + speaks of the quantifier', ('/ a+ + /', '/ a* * /'), -> $code { my $e = exception-of({ EVAL $code }); $e.defined && so $e.message ~~ /:i quantif/ };

# Broken somewhere when written.
law 'angle-brackets.t: <!!!> dies as <...> does', ('"foo" ~~ /<!!!>/',), -> $code { throws-a({ EVAL $code }) };
law 'litvar.t: an undeclared array in a text that is a pattern is refused too', ('@no', 'a@no'), -> $v { my $text = $v; throws-a({ EVAL '"foo" ~~ /<$text>/' }, X::Undeclared) };
law 'repeat.t: a count with an underscore', (('a' x 10, 'a' x 10), ('a' x 1_0, 'a' x 10), ('a' x 9, none), ('a_0', none)), -> $s, $want { found(/a ** 1_0/, $s, $want) };
law 'angle-brackets.t: <...> in a token of its own dies when it is called', ('my token a { <...> }; "foo" ~~ /<a>/',), -> $code { throws-a({ EVAL $code }) };

done-laws;
