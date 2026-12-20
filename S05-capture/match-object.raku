# Laws behind roast/S05-capture/match-object.t
# Not covered: whether the parse methods of a grammar set $/ (they do in 6.d and do not in 6.e).
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @texts = strings(:n(120));
my @around = triples-of(strings(:n(40)).grep({ !.contains('<') }).eager, words-domain(:n(40)), strings(:n(40)), :n(250));

law 'what is before, the match, and what is after make up the string', @texts, -> $s {
    [&&] (/ \w+ /, / \W+ /, / . $ /, / <?> /, / $ /, / » /, / \d /).map(-> $r {
        my $m = $s.match($r);
        !$m || same-str($m.prematch ~ $m ~ $m.postmatch, $s) }) };
law '.from, .to and .chars say where the match is', @around, -> $before, $word, $after {
    my $s = $before ~ "<$word>" ~ $after;
    my $m = $s ~~ / '<' .*? '>' /;
    ('from' => equal($m.from, $before.chars), 'chars' => equal($m.chars, $m.to - $m.from), 'Str' => same-str(~$m, $s.substr($m.from, $m.to - $m.from)),
     'prematch' => same-str($m.prematch, $before), 'postmatch' => same-str($m.postmatch, $s.substr($m.to)), 'the first one' => same-str(~$m, $s.substr($before.chars, $word.chars + 2))) };
law '.orig is the string that was matched, also for a capture', @texts, -> $s {
    my $m = $s ~~ / (.) /;
    !$m || ('match' => same($m.orig, $s), 'capture' => same($m[0].orig, $s)) };
law 'a match that succeeds is true and defined, and is a Match', @texts, -> $s {
    my $m = $s ~~ / <?> /;
    ('true' => $m.Bool === True, 'defined' => $m.defined, 'type' => $m.WHAT === Match) };
law 'a match that fails is Nil, and so is $/', @texts, -> $s {
    my $m = $s ~~ / <!> /;
    ('result' => !$m.defined && !$m, '$/' => $/ === Nil || !$/.defined) };
law 'a number is matched as its string', ints(:n(60)), -> $n {
    my $m = $n ~~ / \d+ /;
    ('text' => same-str(~$m, $n.abs.Str), 'orig' => same($m.orig, $n), 'Int' => same($m.Int, $n.abs), 'arithmetic' => same($m + 0, $n.abs),
     'prematch' => same-str($m.prematch, $n < 0 ?? '-' !! '')) };
law '.list holds the numbered captures and .hash the named', @around, -> $before, $word, $after {
    my $m = "<$word>" ~~ / (.) $<w>=[<-[>]>+] (.) /;
    ('list' => alike($m.list.map(~*).List, ('<', '>')), 'hash' => alike($m.hash.map({ .key => ~.value }).List, (w => $word,)),
     'elems' => equal($m.list.elems + $m.hash.elems, $m.caps.elems)) };
law '.keys, .values, .kv and .pairs hold both kinds, numbers first', @around, -> $before, $word, $after {
    my $m = "<$word>" ~~ / (.) $<w>=[<-[>]>+] (.) /;
    ('keys' => alike($m.keys.map(~*).List, ('0', '1', 'w')), 'values' => alike($m.values.map(~*).List, ('<', '>', $word)),
     'kv' => alike($m.kv.map(~*).List, ('0', '<', '1', '>', 'w', $word)), 'pairs' => alike($m.pairs.map({ .key ~ .value }).List, ('0<', '1>', "w$word"))) };
law 'a match is eqv to another of the same, and === only to itself', @texts.grep(*.chars).eager, -> $s {
    my $a = $s ~~ / (.) /; my $b = $s ~~ / (.) /;
    ('eqv' => $a eqv $b, 'itself' => $a === $a, 'another' => !($a === $b)) };
law 'matches at different places are not eqv', ('aa', |words-domain(:n(60)).grep(*.chars > 1)).List, -> $s {
    my $a = $s ~~ / ^ (.) /; my $b = $s ~~ / (.) $ /;
    !($a eqv $b) };
law 'a match behaves as its string', @around, -> $before, $word, $after {
    my $m = ($before ~ "<$word>") ~~ / '<' <( .+? )> '>' /;
    ('uc' => same-str($m.uc, $m.Str.uc), 'chars' => equal($m.chars, $m.Str.chars), '~' => same-str($m ~ 'x', $m.Str ~ 'x'),
     'eq' => $m eq $m.Str, 'Cool' => $m ~~ Cool, 'substr' => same-str($m.substr(0, 1), $m.Str.substr(0, 1))) };
law ':$<name> is the pair of the name and the match', words-domain(:n(40)), -> $w {
    my $p = do { $w ~~ / ^ . $<rest>=[ .* ] /; :$<rest> };
    ('key' => same-str($p.key, 'rest'), 'value' => same-str(~$p.value, $w.substr(1)), 'a match' => $p.value ~~ Match) };

# $/ after a match in a method or a loop.
law '$/ is set by ~~, .match and .subst, also in a loop', words-domain(:n(40)), -> $w {
    my @seen;
    for $w { if $_ ~~ / . / { @seen.push: ~$/ } }
    for $w { if .match(/ . $ /) { @seen.push: ~$/ } }
    for $w { if .subst(/ .. /, 'x') { @seen.push: ~($/ // '') } }
    alike(@seen.List, ($w.substr(0, 1), $w.substr(*-1), $w.chars > 1 ?? $w.substr(0, 2) !! '')) };

done-laws;
