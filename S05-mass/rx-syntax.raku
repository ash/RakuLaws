# Laws behind roast/S05-mass/rx.t: the many ways to write a quantifier, a character, a quoted text, a modifier or a word boundary
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

# Patterns compiled together, or one by one when an implementation refuses one of them.
sub compiled(@sources) {
    my $all = try EVAL '[' ~ @sources.map({ "rx/ $_ /" }).join(', ') ~ ']';
    $all ?? $all.list !! @sources.map({ my $one = try EVAL "rx/ $_ /"; $one ~~ Regex ?? $one !! rx/ { die 'this pattern was refused' } / }).eager
}
sub span($m) { $m ?? ($m.from, $m.to) !! () }

# Quantifiers, with every way to say how they give back. Each stands between an x and what must follow.
my @counts = ('*', 0, 99), ('+', 1, 99), ('?', 0, 1), ('**2..4', 2, 4), ('**{2..4}', 2, 4), ('**2..*', 2, 99), ('**{2..*}', 2, 99), ('**3', 3, 3);
my @controls = ('', 'greedy'), ('!', 'greedy'), (':!', 'greedy'), ('?', 'frugal'), (':?', 'frugal'), (':', 'cut');
sub quantified($count, $control) { $count.starts-with('**') ?? '**' ~ $control ~ $count.substr(2) !! $count ~ $control }
# What a quantifier of $min to $max does with $have of them, when $next must follow: how many it takes, or nothing.
sub taken($have, $min, $max, $how, $next) {
    my @ways = ($min .. min($max, $have)).reverse; @ways = @ways.reverse if $how eq 'frugal'; @ways = @ways.head(1) if $how eq 'cut';
    @ways.first({ $next eq '' || ($next eq 'a' ?? $_ < $have !! $_ == $have) })
}
my @all = (|(@counts X @controls X ('', 'y', 'a')).map(-> ($q, $c, $next) { ("xa{ quantified($q[0], $c[0]) } $next", $q[1], $q[2], $c[1], $next) }),
    |(@counts X (('', 'cut'), ('!', 'greedy'), (':!', 'greedy'), (':', 'cut')) X ('', 'y', 'a')).map(-> ($q, $c, $next) { (":ratchet xa{ quantified($q[0], $c[0]) } $next", $q[1], $q[2], $c[1], $next) })).eager;
my @all-rx = compiled(@all.map(*[0]));
law 'a quantifier is greedy with nothing or !, frugal with ?, gives nothing back with :, and : before ! or ? says the same', (^@all).map({ ($_, @all[$_][0]) }).eager, -> $n, $pattern { my ($, $min, $max, $how, $next) = @all[$n].list;
    my @got = (0 .. 6).map(-> $have { span(('x' ~ 'a' x $have ~ 'y').match(@all-rx[$n])).List }); my @want = (0 .. 6).map(-> $have { my $k = taken($have, $min, $max, $how, $next); $k.defined ?? (0, 1 + $k + $next.chars) !! () });
    alike(@got.List, @want.List) };
law 'not at the start of the string either: the first place where one of these can match', (^@counts).list, -> $n { my ($count, $min, $max) = @counts[$n].list; my @rx = compiled(("a{ quantified($count, '!') }", "a{ quantified($count, ':!') }", "a{ quantified($count, '?') }", "a{ quantified($count, ':?') }"));
    my @got = @rx.map({ ('b' ~ 'a' x 6 ~ 'b').match($_).chars }); my $first = $min == 0 ?? 0 !! Nil; alike(@got.List, $first.defined ?? (0, 0, 0, 0) !! (min($max, 6), min($max, 6), $min, $min)) };
law ':ratchet a*! a gives one back', (0 .. 6).list, -> $n { my $s = 'b' ~ 'a' x $n ~ 'r'; ('a*! a' => alike(so($s ~~ / :ratchet a*! a /), $n > 0), 'a* a' => !($s ~~ / :ratchet a* a /)) };
law 'a class shortcut followed by : gives nothing back', (^60).map({ (^rnd(6)).map({ <1 2 a>[rnd(3)] }).join }).eager, -> $s { ('\d+:' => alike(span($s ~~ / \d+: /), span($s ~~ / \d+ /)), '\d+: \d' => !($s ~~ / \d+: \d /), '\w+: .' => !($s ~~ / ^ \w+: . /)) };
law 'a group of alternatives followed by : does not try the next one', pairs-of(('', 'xyz', 'ab', 'a').list, <abde abcde abccde abcd de abd>.list), -> $before, $s { my $t = $before ~ $s; my $short = $t.contains('abde'); my $both = $short || $t.contains('abcde');
    ('[ || ]:' => alike(so($t ~~ / [ ab || abc ]: de /), $short), '( || ):' => alike(so($t ~~ / ( ab || abc ): de /), $short), '( || )' => alike(so($t ~~ / ( ab || abc ) de /), $both), '[ | ]: longest only' => alike(so($t ~~ / [ ab | abc ]: cde /), $t.contains('abccde'))) };
law 'a : after one atom of an alternative leaves the other alternatives alone', ('verify', 'notify', 'ifnot', 'ify', 'ifno', 'if not', 'iify', 'diffnot').list, -> $s { alike(so($s ~~ / [ if : not | ify ] /), $s.contains('ifnot') || $s.contains('ify')) };
law 'a count may be written with the digits of any script', (0x0660, 0x06F0, 0x0966, 0x0E50, 0xFF10).map(-> $zero { |(1 .. 9).map({ ($zero, $_) }) }).list, -> $zero, $n { my $d = ($zero + $n).chr; my $rx = compiled(["a**$d"])[0];
    ('enough' => equal(('a' x $n + 1).match($rx).chars, $n), 'too few' => !('a' x $n - 1).match($rx)) };
law 'and so may the number of a capture', (0x0660, 0x06F0, 0x0966, 0x0E50, 0xFF10).map(-> $zero { |(0 .. 2).map({ ($zero, $_) }) }).list, -> $zero, $n { my $rx = compiled(["^ (.) (.) (.) \$" ~ ($zero + $n).chr ~ ' $'])[0]; alike(<a b c>.grep({ ('abc' ~ $_).match($rx) }).List, (<a b c>[$n],)) };
law 'doubled letters, found by a reference to the capture in the same group', (^60).map({ (^rnd(7)).map({ <o k e>[rnd(3)] }).join }).eager, -> $s { my $m = $s ~~ / [ (.) $٠ ]+ /; my $pairs = (^($s.chars - 1)).first({ $s.substr($_, 1) eq $s.substr($_ + 1, 1) }) if $s.chars > 1;
    alike($m ?? $m.from !! Nil, $pairs.defined ?? $pairs !! Nil) && (!$m || $m.Str.comb(2).map({ .substr(0, 1) eq .substr(1, 1) }).all.so) };

# A character by its code or its letter, and every one but that.
my @escapes = ('\t', 9), ('\r', 13), ('\f', 12), ('\e', 27), ('\x0021', 0x21), ('\x21', 0x21), ('\x[21]', 0x21), ('\o041', 0x21), ('\o41', 0x21), ('\x00E9', 0xE9), ('\o351', 0xE9),
    ('\T', 9), ('\R', 13), ('\F', 12), ('\E', 27), ('\X0021', 0x21), ('\X21', 0x21), ('\X[21]', 0x21), ('\O041', 0x21), ('\O41', 0x21), ('\X00E9', 0xE9), ('\O351', 0xE9);
my @escape-rx = compiled(@escapes.map(-> ($e, $) { |("$e", "a $e c", "c $e d", "c $e+ d", "a $e+ f", "b $e c") }).List);
law '\t \r \f \e \x21 \o41 are one character, and \T \R \F \E \X21 \O41 every other', (^@escapes).map({ ($_, |@escapes[$_]) }).eager, -> $n, $escape, $code { my $c = $code.chr; my $but = $escape.substr(1, 1) eq $escape.substr(1, 1).uc;
    my sub holds($x) { ($x eq $c) ^^ $but }
    my sub found($s, $before, $after, $many) { so (^$s.chars).first(-> $i { $s.substr($i, 1) eq $before && ((1 .. ($many ?? $s.chars !! 1)).first(-> $k { $i + $k + 1 < $s.chars && $s.substr($i + $k + 1, 1) eq $after && so $s.substr($i + 1, $k).comb.map(&holds).all })) }, :k).defined }
    my @rx = @escape-rx[6 * $n .. 6 * $n + 5]; my @s = '', 'a', $c, 'abc', 'abcdef', "abc{$c}def", ("abc" ~ $c ~ $c ~ "def"), "a{$c}c", "abc{$c}xdef";
    ('alone' => alike(@s.map({ so .match(@rx[0]) }).List, @s.map({ so .comb.first(&holds, :k).defined }).List), 'a _ c' => alike(@s.map({ so .match(@rx[1]) }).List, @s.map({ found($_, 'a', 'c', False) }).List), 'c _ d' => alike(@s.map({ so .match(@rx[2]) }).List, @s.map({ found($_, 'c', 'd', False) }).List),
     'c _+ d' => alike(@s.map({ so .match(@rx[3]) }).List, @s.map({ found($_, 'c', 'd', True) }).List), 'a _+ f' => alike(@s.map({ so .match(@rx[4]) }).List, @s.map({ found($_, 'a', 'f', True) }).List), 'b _ c' => alike(@s.map({ so .match(@rx[5]) }).List, @s.map({ found($_, 'b', 'c', False) }).List)) };

# Quoted texts.
my @texts = (|("ab'>cd", 'ab\\yz', 'ab"cd', 'ab<">cd', "ab<'>cd", 'ab\\cd', "'", '"', '\\', '<>', ' a  b '), |(^60).map({ (^(1 + rnd(5))).map({ ("'", '"', '\\', '<', '>', ' ', 'a', 'b', '|', '*', '.', '#')[rnd(12)] }).join })).eager;
sub single($s) { "'" ~ $s.subst('\\', '\\\\', :g).subst("'", "\\'", :g) ~ "'" }
sub double($s) { '"' ~ $s.subst('\\', '\\\\', :g).subst('"', '\\"', :g) ~ '"' }
my @single = compiled(@texts.map(&single)); my @double = compiled(@texts.map(&double));
law 'a text in single or in double quotes is that text, with its quotes and backslashes written after a backslash', (^@texts).map({ ($_, @texts[$_]) }).eager, -> $n, $s { my $around = "x{$s}y";
    ('single' => same-str(~($around.match(@single[$n]) || ''), $s), 'double' => same-str(~($around.match(@double[$n]) || ''), $s), 'another text' => !('ab' ~~ @single[$n]) || 'ab'.contains($s)) };
# An empty block makes the captures so far visible to what is in the quotes; without one a match is still found, though
# Rakudo may see an older $0 and warn.
law 'a capture in a double-quoted text is what it captured', pairs-of(<ab a ba x1>.list, <ab a ba b x1>.list), -> $a, $b { my $s = $a ~ 'x' ~ $b;
    ('"$0"' => alike(so($s ~~ / ^ ($a) {} x"$0" $ /), $a eq $b), '"x$0"' => alike(so($s ~~ / ^ ($a) {} "x$0" $ /), $a eq $b), 'a run' => alike(so($s ~~ / ^ (<[ab]>+) {} "x$0" $ /), $a eq $b && $a ne 'x1'), '"$0" y' => so("{$a}x{$a}y" ~~ / ^ ($a) {} "x$0" y $ /),
     'no block' => (quietly so("{$a}x{$a}" ~~ / ($a)x"$0" /)) && (quietly so("{$a}x{$a}" ~~ / ($a)"x$0" /))) };
law 'a block in a double-quoted text is run, and its value is the text', strings(:n(40)).grep(*.chars).eager, -> $s { my $_ = $s; my $t = $s;
    ('{ $_ }' => same-str(~m/ "{ $_ }" /, $s), '{ $t }' => same-str(~($s ~~ / "{ $t }" /), $s), 'with more' => so("<$s>" ~~ / ^ "<{ $t }>" $ /), 'code' => same-str(~($s.flip ~~ / "{ $t.flip }" /), $s.flip)) };

# Captures by number and by name.
law '$n=[ ] takes the number n, and the groups after its start go on from n + 1', pairs-of((0 .. 3).list, (0 .. 3).list, :n(16)), -> $n, $inner { my $m = 'abcdefg'.match(compiled(["\$$n=[ { '(.) ' x $inner } e? . ] (.)"])[0]); my $k = $inner + 1;
    ('the group' => same-str(~$m[$n], 'abcdefg'.substr(0, $k)), 'inner' => alike((^$inner).map({ ~($m[$n + 1 + $_] // '') }).List, 'abcdefg'.substr(0, $inner).comb.List), 'after' => same-str(~($m[$n + 1 + $inner] // ''), 'abcdefg'.substr($k, 1)), 'text' => equal($m.to, $k + 1)) };
law '$<x>=<rule> captures under x what the rule matches', (^60).map({ (^(1 + rnd(6))).map({ <1 2 a b _ ->[rnd(6)] }).join }).eager, -> $s { my $m = $s ~~ / $<key>=<alpha> /; my $n = $s ~~ / <key=alpha> /; my $at = $s.comb.first({ $_ eq any(<a b _>) }, :k);
    $at.defined ?? ('from' => equal($m<key>.from, $at), 'text' => same-str(~$m<key>, $s.substr($at, 1)), '<x=rule>' => same-str(~$n<key>, ~$m<key>), 'all of it' => same-str(~$m, ~$m<key>)) !! !$m };
law '<+ws> matches as <ws> does', pairs-of(<hello a>.list, ('', ' ', '   ', "\n", "\t ", '-', ' - ').list, :n(40)), -> $w, $between { alike(so($w ~ $between ~ $w ~~ / ^ ($w) <+ws> $0 $ /), so($between ~~ / ^ \s+ $ /)) };

# Alternatives that start with nothing.
my @bars = 'b', 'd|b', 'd |b', 'd | b', 'd||b', 'ab|b', 'c || b || a', 'd & b|c';
my @bar-rx = compiled((|@bars, |@bars.map({ "|$_" }), |@bars.map({ " | $_" }), |@bars.map({ "[| $_ ]" }), |@bars.map({ "( | $_ )" })).List); my @bar2-rx = compiled((|@bars.map({ "||$_" }), |@bars.map({ " || $_" }), |@bars.map({ "[ || $_ ]" })).List);
law 'a | or || before the first alternative is nothing', pairs-of((^@bars).list, ('abc', 'bcd', 'cb', 'ab', '', 'dd', 'xyz').list, :n(80)), -> $n, $s { my $want = span($s.match(@bar-rx[$n]));
    ('|' => alike((1 .. 4).map({ span($s.match(@bar-rx[$_ * @bars + $n])) }).List, ($want xx 4).List), '||' => alike((^3).map({ span($s.match(@bar2-rx[$_ * @bars + $n])) }).List, ($want xx 3).List)) };
law 'a & before the first term is nothing, also inside an alternative', <a b c ab ba>.list, -> $s { ('a |& b' => alike(span($s ~~ / a |& b /), span($s ~~ / a | b /)), '& b' => alike(span($s ~~ / & b /), span($s ~~ / b /)), '&& b' => alike(span($s ~~ / && b /), span($s ~~ / b /))) };

# What is refused.
law 'a quantifier at the start of a group or an alternative has nothing to repeat', (<* + ?> X ('[Q|a]', '[ Q|a]', '[a|Q]', '[a| Q]', '[Q]', 'a|Q')).map(*.List).eager, -> $q, $where { throws-a({ EVAL "/{ $where.subst('Q', $q) }/" }, X::Syntax::Regex::SolitaryQuantifier) };
law 'an alternative with nothing in it is refused', (' b |  | d', 'b| ', '[a|]', '[a| ]', 'a||', '[ | ]', 'a | b |'), -> $p { throws-a({ EVAL "\"b\" ~~ /$p/" }, X::Syntax::Regex::NullRegex) };
law 'the escapes of Perl that Raku has not are refused', ('\Pabc', '\P{InConsonant}', '\Labc\E', '\LABC\E', '\Uabc\E', '\UABC\E', '\Gabc', '\1abc', '\1', '\9', "\\\x[6F3]", "\\\x[663]"), -> $p { throws-a({ EVAL "/$p/" }) };
law '\Q is refused by name', ('\Qabc\E', '\Qabc d?\E', '\Q'), -> $p { throws-a({ EVAL "/$p/" }, X::Obsolete) };
law '<before> needs a pattern', ("'abcd' !~~ /<before> ./", "'abcd' ~~ /<before> /", "'' ~~ /<before>/"), -> $code { throws-a({ EVAL $code }) };

# Word boundaries, at every place of a string.
my @lines = (|("abc\ndef\n-==\nghi", '', '-', 'a'), |(^60).map({ (^rnd(9)).map({ ('a', 'b', '-', '=', "\n", ' ', '_')[rnd(7)] }).join })).eager;
sub wordy($s, $i) { 0 <= $i < $s.chars && 'abcdefghi_'.contains($s.substr($i, 1)) }
sub places($s, $rx) { (0 .. $s.chars).grep({ $s.match($rx, :pos($_)) }).List }
law '<?wb> holds where a word starts or ends, <!wb> everywhere else', @lines, -> $s { my $want = (0 .. $s.chars).grep({ wordy($s, $_ - 1) != wordy($s, $_) }).List;
    ('<?wb>' => alike(places($s, / <?wb> /), $want), '<!wb>' => alike(places($s, / <!wb> /), ((0 .. $s.chars) (-) $want).keys.sort.List), 'nothing taken' => !$want || equal(($s ~~ / <?wb> /).chars, 0),
     '- <?wb>' => alike(places($s, / \-<?wb> /), (^$s.chars).grep({ $s.substr($_, 1) eq '-' && $_ + 1 == any(@$want) }).List), 'a <!wb>' => alike(places($s, / a<!wb> /), (^$s.chars).grep({ $s.substr($_, 1) eq 'a' && $_ + 1 == none(@$want) }).List)) };
law '<?ww> holds inside a word, <!ww> everywhere else', @lines, -> $s { my $want = (0 .. $s.chars).grep({ wordy($s, $_ - 1) && wordy($s, $_) }).List;
    ('<?ww>' => alike(places($s, / <?ww> /), $want), '<!ww>' => alike(places($s, / <!ww> /), ((0 .. $s.chars) (-) $want).keys.sort.List), '<!ww> b' => alike(places($s, / <!ww>b /), (^$s.chars).grep({ $s.substr($_, 1) eq 'b' && !wordy($s, $_ - 1) }).List)) };

done-laws;
