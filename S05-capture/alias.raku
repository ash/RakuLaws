# Laws behind roast/S05-capture/alias.t and array-alias.t
# Not covered: hash.t (hash aliases %<x>=, which the reference implementation does not have), and the tests of
# alias.t and array-alias.t that capture into a lexical or package variable, skipped in Roast for the same reason.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @words = words-domain(:n(60));
my @ab = (^120).map({ (^(1 + rnd(8))).map({ <a b c>[rnd(3)] }).join }).eager;

law '$<x>=[ ] captures under the name and not under a number', pairs-of(@words, @words, :n(150)), -> $a, $b {
    my $m = "$a-$b" ~~ / ^ $<left>=[ <-[-]>+ ] '-' $<right>=[ .+ ] $ /;
    ('left' => same-str(~$m<left>, $a), 'right' => same-str(~$m<right>, $b), 'names' => alike($m.hash.keys.sort.List, ('left', 'right')),
     'no numbers' => equal($m.list.elems, 0)) };
law '$<x>=( ) captures under the name only',       pairs-of(@words, @words, :n(150)), -> $a, $b {
    my $m = "$a-$b" ~~ / ^ $<left>=( <-[-]>+ ) '-' (.+) $ /;
    ('named' => same-str(~$m<left>, $a), 'the number goes to the next' => same-str(~$m[0], $b), 'one number' => equal($m.list.elems, 1)) };
law '$<x>=( ) has a scope of its own, $<x>=[ ] has not', @words, -> $w {
    my $p = $w ~~ / ^ $<x>=( (.) .* ) $ /;
    my $b = $w ~~ / ^ $<x>=[ (.) .* ] $ /;
    ('( ) holds it' => same-str(~$p<x>[0], $w.substr(0, 1)), '( ) outer' => equal($p.list.elems, 0),
     '[ ] outer' => same-str(~$b[0], $w.substr(0, 1)), '[ ] holds none' => equal($b<x>.list.elems, 0)) };
law 'an alias on one atom takes that atom', @words, -> $w {
    my $m = $w ~~ / ^ $<first>=. $<rest>=.* $ /;
    same-str(~$m<first>, $w.substr(0, 1)) && same-str(~$m<rest>, $w.substr(1)) };
law '$1= and $0= choose the number', pairs-of(@words, @words, :n(100)), -> $a, $b {
    my $m = "$a-$b" ~~ / ^ $1=(<-[-]>+) '-' $0=(.+) $ /;
    ('0' => same-str(~$m[0], $b), '1' => same-str(~$m[1], $a)) };
law 'after $n= the numbers go on from n + 1', pairs-of(@words, @words, :n(100)), -> $a, $b {
    my $m = "$a-$b" ~~ / ^ $3=(<-[-]>+) '-' (.+) $ /;
    ('3' => same-str(~$m[3], $a), '4' => same-str(~$m[4], $b), 'no others' => !$m[0 .. 2].first(*.defined, :k).defined) };
law 'a quantified alias is a list', @ab, -> $s {
    my $m = $s ~~ / ^ $<c>=(.)+ $ /;
    same-str($m<c>.map(~*).join('|'), $s.comb.join('|')) };
law 'an alias of a quantified group in brackets is one match', @ab, -> $s {
    my $m = $s ~~ / ^ $<c>=[ .+ ] $ /;
    ('one' => $m<c> ~~ Match, 'all of it' => same-str(~$m<c>, $s)) };

law '@<x>= is a list, however many matches it holds', @ab, -> $s {
    my $one = $s ~~ / ^ @<c>=(.) /;
    my $all = $s ~~ / ^ @<c>=(.)+ $ /;
    ('one' => equal($one<c>.elems, 1), 'one is in a list' => $one<c> ~~ Positional && $one<c> !~~ Match,
     'all' => same-str($all<c>.map(~*).join('|'), $s.comb.join('|'))) };
law 'two list aliases share out the repetitions', @ab, -> $s {
    my $m = $s ~~ / ^ @<most>=(.)* @<last>=(.) $ /;
    ('most' => same-str($m<most>.join, $s.chop), 'last' => same-str($m<last>.join, $s.substr(*-1))) };
law 'a list alias of a subrule holds the matches of the subrule', @ab, -> $s {
    my $m = $s ~~ / ^ @<c>=(<alpha>)+ $ /;
    same-str($m<c>.map(*<alpha>).join, $s) };

done-laws;
