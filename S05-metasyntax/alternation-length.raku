# Laws behind roast/S05-metasyntax/longest-alternative.t, proto-token-ltm.t, sequential-alternation.t and the modifiers of
# charset.t: what counts for the length of an alternative, and what does not.
# Expected is always the longest of the words an alternative can match, found with starts-with.
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

sub text($m) { $m ?? ~$m !! Nil }
sub longest($s, @words) { my @w = @words.grep({ $s.starts-with($_) }); @w ?? @w.max(*.chars) !! Nil }
# The first place where one of the words stands, and the longest there.
sub first-longest($s, @words) { my $at = (0 .. $s.chars).first(-> $i { longest($s.substr($i), @words).defined }); $at.defined ?? ($at, longest($s.substr($at), @words)) !! Nil }
sub place($m) { $m ?? ($m.from, ~$m) !! Nil }
my @ab = (^100).map({ (^(1 + rnd(8))).map({ <a b c>[rnd(3)] }).join }).eager;

# A proto whose candidates repeat things, and all the words of each up to 24 letters.
my grammar Counted {
    proto token TOP {*}
    token TOP:sym<a> { 'aa' }
    token TOP:sym<x> { 'ab' }
    token TOP:sym<z> { 'a' | 'i' | 'j' }
    token TOP:sym<b> { a**4 }
    token TOP:sym<c> { a**2 % c }
    token TOP:sym<d> { a**3..3 % d }
    token TOP:sym<e> { a**1..* % e }
    token TOP:sym<f> { afafafa? %% f }
    token TOP:sym<g> { agagagaga? % g }
    token TOP:sym<h> {
        ahahahahaha+ % h }
    token TOP:sym<i> { i**5..6
    }
    token TOP:sym<j> {
        j**7..* }
    token TOP:sym<k> { [kl]**2..3 % m }
    token TOP:sym<l> { k ** 2 l+ }
}
my @counted = flat <aa ab a i j aaaa aca adada>, (0 .. 11).map({ 'a' ~ 'ea' x $_ }), <afafaf afafafa afafafaf agagagag agagagaga>, (0 .. 8).map({ 'ahahahahaha' ~ 'ha' x $_ }), 'i' x 5, 'i' x 6, (7 .. 24).map({ 'j' x $_ }), <klmkl klmklmkl>, (1 .. 20).map({ 'kk' ~ 'l' x $_ });
my @tries = flat (1 .. 9).map(-> $n { |<a i j k ac ad ae af ag ah klm kkl>.map(* x $n) }), (^60).map({ (^(1 + rnd(5))).map({ <a ac ad ae af ag ah i j klm kk l>[rnd(12)] }).join });
law 'a proto takes the candidate that matches most, with ** and % counted', @tries, -> $s { alike(text(Counted.subparse($s)), longest($s, @counted)) };

# Alternatives that are no use do not disturb the others.
my grammar InRule  { token TOP { <bar> }; token foo { cc | bb }; token bar { aa | <foo> } }
my grammar InProto { token TOP { <bar> }; proto token foo {*}; token foo:sym<c> { cc }; token foo:sym<b> { bb }; proto token bar {*}; token bar:sym<a> { aa }; token bar:sym<f> { <foo> } }
my @pieces = (^80).map({ (^(1 + rnd(4))).map({ <abc def ine foo bar x xyz aa bb cc d>[rnd(11)] }).join }).eager;
law 'a longer alternative that does not match in the end does not disturb the choice', (|('abc', 'abcbarxyz', 'bb', 'abcbarx', 'define', 'def'), |@pieces), -> $s {
    ('two literals' => alike(place($s ~~ / abc | 'def' 'ine' /), first-longest($s, <abc define>)), 'a part shared' => alike(place($s ~~ / abcbarx | abc [ foo | bar ] xyz /), first-longest($s, <abcbarx abcfooxyz abcbarxyz>)),
     'in subrules' => alike(text(InRule.subparse($s)), longest($s, <aa cc bb>)), 'in protos' => alike(text(InProto.subparse($s)), longest($s, <aa cc bb>)),
     'captured' => !(my $g = InProto.subparse($s)) || alike(($g<bar><foo> // '').Str, $s.starts-with('aa') ?? '' !! $s.substr(0, 2))) };

# Built-in classes as the start of an alternative: one character of each, and one of none.
my %class = alnum => 'þ', alpha => 'n', digit => '1', upper => 'N', lower => 'n', xdigit => 'f', space => ' ', blank => "\t", print => 'n', cntrl => "\x[1]", punct => ',', graph => ',';
my %class-rx = %class.keys.sort Z=> (EVAL '[' ~ %class.keys.sort.map(-> $c { "[rx/ ^ [ <$c> | <$c> .+ ] \$ /, rx/ ^ [ <$c> .+ | <$c> ] \$ /, rx/ ^ [ <.$c> | <.$c> .+ ] \$ /, rx/ ^ [ <+$c> | <+$c> .+ ] \$ /, token \{ ^^ [ <$c> | <$c> .+ ] \$\$ }, token \{ [ <$c> | <$c> .+ ] }]" }).join(', ') ~ ']').list;
law 'a class and more is longer than the class alone', pairs-of(%class.keys.sort.eager, ('', 'n', '~', ',', '1,', ' n'), :n(72)), -> $class, $more { my $s = %class{$class} ~ $more; my @rx = %class-rx{$class}.list;
    ('whole' => alike(@rx.head(5).map({ text($s.match($_)) }).List, ($s xx 5).List), 'no way back' => same-str(~$s.match(@rx[5]), $s), 'another character' => !("\x[1F600]$more" ~~ ($class eq 'print' | 'graph' ?? / <!> / !! @rx[0]))) };
my grammar Other    { token TOP { <alnum> | <other> }; token other { <alnum> .+ } }
my grammar Cases    { proto token TOP {*}; token TOP:sym<one> { <alnum> }; token TOP:sym<more> { <alnum> .+ } }
my grammar Override { token digit { <[a..z]> }; token TOP { a | <digit> b } }
law 'also through a subrule and a proto, and a class of the same name in the grammar counts as written there', @ab.map({ $_ ~ one-of(('', '~', ',x', ' ')) }).eager, -> $s {
    ('subrule' => same-str(~Other.parse($s), $s), 'proto' => same-str(~Cases.parse($s), $s), 'override' => alike(text(Override.subparse($s)), $s.substr(1, 1) eq 'b' ?? $s.substr(0, 2) !! $s.starts-with('a') ?? 'a' !! Nil)) };

# Under :i and :m.
my %letter = flat <ä a a a Ä A A A Á A á a b b B B>;
my @marked = flat 'äaÄAÁbbBB', (^80).map({ (^(1 + rnd(8))).map({ %letter.keys.sort[rnd(8)] }).join });
sub folded($s, $i, $m) { my $t = $m ?? $s.comb.map({ %letter{$_} }).join !! $s; $i ?? $t.lc !! $t }
my @runs = (1 .. 9).map('a' x *); my @b-runs = (1 .. 9).map('b' x *);
law 'under :i, :m and both the longest is chosen as they see the text', @marked, -> $s { my sub is($m, @words, $i, $k) { my $want = first-longest(folded($s, $i, $k), @words); alike($m ?? ($m.from, $m.chars) !! Nil, $want ?? ($want[0], $want[1].chars) !! Nil) }
    (':i' => is($s ~~ m:i/b+|bb/, @b-runs, True, False), ':m' => is($s ~~ m:m/ä|bb|a+/, ('a', 'bb', |@runs), False, True), ':i:m' => is($s ~~ m:i:m/b+|bb|a+|äa/, (|@b-runs, 'aa', |@runs), True, True), 'neither' => is($s ~~ m/ä|bb|a+/, ('ä', 'bb', |@runs), False, False)) };
my grammar Digits { token TOP { <num> }; token num { 'z' | :i <[0..9]> ** 4 } }
law 'a count after a class under :i', (^40).map({ (^(1 + rnd(6))).map({ rnd(10) }).join }).eager, -> $s { alike(text(Digits.parse($s)), $s.chars == 4 ?? $s !! Nil) };
my grammar OrNothing { token TOP { <?> | 'a' ** 1..2 'b' } }
law 'a counted alternative next to one that takes nothing', pairs-of((0 .. 4).list, ('', 'b', 'bb', 'c'), :n(20)), -> $n, $end { my $s = 'a' x $n ~ $end; alike(so(OrNothing.parse($s)), $s eq '' | 'ab' | 'aab') };

# What ends the part that counts.
my @triples = (^80).map({ my @w = (^3).map({ (^(1 + rnd(4))).map({ <a b>[rnd(2)] }).join }); (|@w, one-of((@w[0], @w[1], @w[0] ~ 'a', @w[1] ~ 'b'))) }).eager;
law 'of a || b inside |, only a counts for the length', (('foo', 'food', 'doof', 'food'), ('foo', 'doof', 'food', 'food'), |@triples), -> $one, $two, $three, $s {
    my $rx = EVAL "[rx/ ^ [ '$one' | [ '$two' || '$three' ] ] /, rx/ ^ [ '$one' | ( '$two' || \{ die 'not here' } ) ] /, rx/ ^ [ '$one' | ( '$two' <!> || '$three' ) ] /]"; my $want = longest($s, ($one, $two));
    ('the longest' => same-str(~$s.match($rx[0]), $want), 'the second is not tried' => $want ne $two || same-str(~$s.match($rx[1]), $two), 'the second, when the first fails' => do { my $m = $s.match($rx[2]); $two.chars > $one.chars && $want eq $two ?? ($m ?? so(~$m eq $one | $three) !! !$s.starts-with($one) && !$s.starts-with($three)) !! True }) };
law "'foo' | ('food' <!> || 'doof') goes back to 'foo'", ('food', 'foodfood', 'foo', 'food doof'), -> $s { same-str(~($s ~~ / 'foo' | ('food' <!> || 'doof') /), 'foo') };
law 'the white space a rule allows between two parts ends what counts', pairs-of(<a abc>.list, (1 .. 5).list, :n(10)), -> $w, $n { my rule spaced { \w+ '-'+ }; my token tight { \w+ '-' }; my token run { \w+ '-'+ }; my $s = $w ~ '-' x $n;
    ('a rule and a token' => do { my $m = $s ~~ / <spaced> | <tight> /; $m<tight>.defined && equal($m.chars, $w.chars + 1) }, 'two tokens' => equal(($s ~~ / <run> | <tight> /).chars, $s.chars)) };
constant $word = 'abc';
law 'a constant counts, a variable does not', @ab.grep(*.starts-with('a' | 'b')).eager, -> $s { my $y = 'ab';
    ('constant' => alike(text($s ~~ / ^ [ a | b | $word ] /), longest($s, <a b abc>)), 'variable' => alike(text($s ~~ / ^ [ a | b | $y ] /), $s.substr(0, 1))) };
law 'a look ahead inside an alternative does not end what counts', ('abcde', 'abe', 'abcd', 'abccc', 'abxyz', 'abcdefg'), -> $s {
    ('<![e]>' => alike(text($s ~~ / ab <![e]> cde | ab.. /), $s.starts-with('abcde') ?? 'abcde' !! $s.chars > 3 ?? $s.substr(0, 4) !! Nil), '<?[c]>' => alike(text($s ~~ / ab <?[c]> cde | ab.. /), $s.starts-with('abcde') ?? 'abcde' !! $s.chars > 3 ?? $s.substr(0, 4) !! Nil)) };

# Going back.
law 'a group of | or || is gone back into, unless : or :r forbids it, and :! allows it again', @ab, -> $s { 
    my sub is($m, $ok) { alike(text($m), $s.starts-with('abb') ?? 'abb' !! $ok && $s.starts-with('ab') ?? 'ab' !! Nil) }
    ('[ || ]' => is($s ~~ / ^ [ab || a ] b /, True), '[ | ]' => is($s ~~ / ^ [ab | a ] b /, True), '[ || ]:' => is($s ~~ / ^ [ab || a ]: b /, False), '[ | ]:' => is($s ~~ / ^ [ab | a ]: b /, False),
     ':r ||' => is($s ~~ / :r ^ [ab || a ] b /, False), ':r |' => is($s ~~ / :r ^ [ab | a ] b /, False), ':r [ || ]:!' => is($s ~~ / :r ^ [ab || a ]:! b /, True), ':r [ | ]:!' => is($s ~~ / :r ^ [ab | a ]:! b /, True)) };

done-laws;
