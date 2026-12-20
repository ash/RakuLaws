# Laws behind roast/S05-interpolation/lexicals.t and regex-in-variable.t: the variables and the texts of those files, each
# variable tried on every text.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub text($m) { $m ?? ~$m !! 'no match' }
my @subjects = 'a+b', 'zzzzzza+bzzzzzz', 'aaaaab', 'ab', 'a', 'a+bb+ca+b', 'aaaabbbbbcaaab', 'abca', 'abca!', '!', '!!!!a!!!!!', '!!!!e!!!!!', 'foo123bar', '', 'b', 'c', 'd';

my regex abc { abc }
law 'a lexical regex captures under the name it is given, also its own', pairs-of(('foo ', 'foo', 'fo', 'x'), (' def', 'def', 'd', 'yz'), :n(16)), -> $l, $r { my $s = $l ~ 'abc' ~ $r; my $around = $l.substr(*-1) ~ 'abc' ~ $r.substr(0, 1);
    my $plain = $s ~~ / <&abc> /; my $own = $s ~~ / . <abc=&abc> . /; my $other = $s ~~ / . <other=&abc> . /;
    ('<&abc>' => same-str(~$plain, 'abc') && equal($plain.from, $l.chars) && !$plain<abc> && !$plain<&abc> && equal($plain.hash.elems, 0),
     '<abc=&abc>' => same-str(~$own, $around) && same-str(~$own<abc>, 'abc') && alike($own.hash.keys.List, ('abc',)), '<other=&abc>' => same-str(~$other, $around) && same-str(~$other<other>, 'abc') && alike($other.hash.keys.List, ('other',))) };

my $var = rx/a+b/; my $foo = 'a+b';
law 'a text in a variable is found as text, a regex or <text> as a pattern', @subjects, -> $s {
    my $as-text = $s.contains('a+b') ?? 'a+b' !! 'no match'; my $as-pattern = text($s ~~ / a+ b /);
    ('$foo' => same-str(text($s ~~ m/$foo/), $as-text), '"$foo"' => same-str(text($s ~~ m/"$foo"/), $as-text), '$var' => same-str(text($s ~~ m/$var/), $as-pattern), '<$var>' => same-str(text($s ~~ m/<$var>/), $as-pattern),
     '<{$var}>' => same-str(text($s ~~ m/<{$var}>/), $as-pattern), '<$foo>' => same-str(text($s ~~ m/<$foo>/), $as-pattern), '<{$foo}>' => same-str(text($s ~~ m/<{$foo}>/), $as-pattern)) };
my @var = rx/a/, rx/b/, rx/c/, rx/\w/; my @foo = 'a+b', 'b+c'; my @pat = 'a+b', 'b+c';
law 'an array of regexes or of texts, anywhere, once or many times', @subjects, -> $s {
    ('@var' => same-str(text($s ~~ m/@var/), $s.comb.first({ 'a' le $_ le 'z' || '0' le $_ le '9' }) // 'no match'), '^@var+$' => alike(so($s ~~ m/^@var+$/), so $s ~~ / ^ \w+ $ /), '@( )' => same-str(text($s ~~ /@( rx/\d+/ )/), text($s ~~ / \d+ /)),
     '^@foo+$' => alike(so($s ~~ /^@foo+$/), so $s ~~ / ^ [ 'a+b' | 'b+c' ]+ $ /), '^<@foo>+$' => alike(so($s ~~ /^<@foo>+$/), so $s ~~ / ^ [ a+b | b+c ]+ $ /)) };
law 'the texts of regex-in-variable.t match as Roast says', (('a+b', True, False), ('zzzzzza+bzzzzzz', True, False), ('aaaaab', False, True)), -> $s, $text, $pattern { ('$foo' => alike(so($s ~~ m/$foo/), $text), '"$foo"' => alike(so($s ~~ m/"$foo"/), $text), '<$var>' => alike(so($s ~~ m/<$var>/), $pattern), '<{$foo}>' => alike(so($s ~~ m/<{$foo}>/), $pattern)) };
law '<{ }> with a pattern in a text gives a Match', (('foo', ' o ** 2 ', 'oo'), ('foo', 'f', 'f'), ('fooo', 'o+', 'ooo'), ('foo', ' <[fo]>+ ', 'foo')), -> $s, $p, $want { my $m = $s ~~ /<{ $p }>/; ('a Match' => $m.isa(Match), 'text' => same-str(~$m, $want)) };
law 'an undefined variable matches nothing, of any type', ('a', '', 'Any', 'Int'), -> $s { my $u; my Int $i; quietly ('Any' => !($s ~~ /$u/), 'Int' => !($s ~~ /$i/)) };
law 'a Junction in a pattern matches as one of its values', ('a b', 'b a', 'b', 'xa', 'c', ''), -> $s { my $junction = 'a' | 'b'; my $m = $s ~~ /$junction/; my $want = $s ~~ / <[ab]> /; $want ?? same-str($m.gist, $want.gist) !! !$m };

# Text from outside.
my @refused = '1} if say "pwnd"; #', '$(say "trivially pwned")', ' "{say q/pwnzered/}"    ', ' "foo $_ bar "          ', ' :my $x = {say q/hi!/}; ', ' {say q/gotcha/}        ', ' <{say q/gotcha/}>      ', ' <?{say q/gotcha/}>     ', ' <!{say q/gotcha/}>     ', ' <alpha(say q/gotcha/)> ';
law 'a text with code in it is refused, in a variable and in <{ }>, and the code has not run', @refused, -> $c { my $ran = ''; my ($v, $b); { my $*OUT = class { method print(*@a) { $ran ~= @a.join; True }; method say(*@a) { $ran ~= @a.join; True }; method flush { True }; method nl-out { "\n" } }.new; $v = exception-of({ 'a' ~~ /<$c>/ }); $b = exception-of({ 'a' ~~ /<{ $c }>/ }) }
    ('<$x>' => throws-a({ .throw with $v }, X::SecurityPolicy), '<{ }>' => throws-a({ .throw with $b }, X::SecurityPolicy), 'nothing ran' => same-str($ran, '')) };
law 'a long name looked up in a text cannot be an alias', ('<::IO::(say "ZOWNED")=bar>', '<::IO::File=bar>', '<IO::File=bar>'), -> $c { throws-a({ 'a' ~~ /<$c>/ }, X::Syntax::Regex::Alias::LongName) };
law 'nor can a name that is only looked up', ('<::(say "ZOWNED")=bar>', '<::("x")=bar>'), -> $c { throws-a({ 'a' ~~ /<$c>/ }) };
law 'nor can a long name in a pattern written out', ('<::IO::File=bar>', '<::IO::("File")=bar>', '<IO::File=bar>', '<IO::("File")=bar>', '<A::B::C=alpha>'), -> $c { use MONKEY-SEE-NO-EVAL; throws-a({ EVAL '"a" ~~ /' ~ $c ~ '/ ' }, X::Syntax::Regex::Alias::LongName) };
law 'an attribute cannot stand in a regex, and the complaint names it', (('$!a', '/$!a/'), ('$!b', '/<$!b>/'), ('$!c', '/<?> { $!c }/'), ('$!d', '/x $!d/')), -> $name, $regex { use MONKEY-SEE-NO-EVAL; my $e = exception-of({ EVAL "my class InterpolationTest \{ has $name; method m() \{ $regex } }" });
    ('type' => throws-a({ .throw with $e }, X::Attribute::Regex), 'symbol' => $e ~~ X::Attribute::Regex && same-str(~$e.symbol, $name)) };
law 'an undefined variable in a pattern warns', [1], -> $ { my $said = ''; { my $u; my $m = 'a' ~~ /$u/; CONTROL { when CX::Warn { $said ~= .message; .resume } } }; $said.contains('undef') || $said.contains('uninit') };

done-laws;
