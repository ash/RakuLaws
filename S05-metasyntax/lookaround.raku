# Laws behind roast/S05-metasyntax/lookaround.t and null.t, and the word boundaries of angle-brackets.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ab = (^150).map({ (^rnd(9)).map({ <a b c>[rnd(3)] }).join }).eager;
my @parts = pairs-of(@ab, <a b ab bc ca aa>.list, :n(250));
my @mixed = (^150).map({ (^rnd(10)).map({ ('a', 'b', '_', '7', ' ', '-', '.')[rnd(7)] }).join }).eager;
sub places($s, $r) { $s.match($r, :g).map(*.from).List }
sub ends-at($s, $t) { (0 .. $s.chars).grep({ $_ >= $t.chars && $s.substr($_ - $t.chars, $t.chars) eq $t }) }
sub starts-at($s, $t) { (0 .. $s.chars).grep({ $s.substr($_, $t.chars) eq $t }) }

law '<?before t> matches where t starts, taking nothing', @parts, -> $s, $t { alike(places($s, / <?before $t> /), starts-at($s, $t).List) };
law '<!before t> matches everywhere else',                @parts, -> $s, $t { alike(places($s, / <!before $t> /), ((0 .. $s.chars) (-) starts-at($s, $t)).keys.sort.List) };
law '<?after t> matches where t has ended',               @parts, -> $s, $t { alike(places($s, / <?after $t> /), ends-at($s, $t).List) };
law '<!after t> matches everywhere else',                 @parts, -> $s, $t { alike(places($s, / <!after $t> /), ((0 .. $s.chars) (-) ends-at($s, $t)).keys.sort.List) };
law 'looking ahead and then matching is matching',        @parts, -> $s, $t {
    my $a = $s ~~ / <?before $t> $t /; my $b = $s ~~ / $t /;
    $a ?? equal($a.from, $b.from) && equal($a.to, $b.to) !! !$b };
law 'matching and then looking behind is matching',       @parts, -> $s, $t {
    my $a = $s ~~ / $t <?after $t> /; my $b = $s ~~ / $t /;
    $a ?? equal($a.from, $b.from) && equal($a.to, $b.to) !! !$b };
law 'nothing is before t and not before t at once',       @parts, -> $s, $t { !($s ~~ / <?before $t> <!before $t> /) && !($s ~~ / <?after $t> <!after $t> /) };
law 'a look at a pattern sees as far as the pattern goes', @ab, -> $s {
    ('ahead' => alike(places($s, / <?before a+ b> /), (0 ..^ $s.chars).grep({ $s.substr($_, 1) eq 'a' && $s.substr($_).subst(/ ^ a+ /).starts-with('b') }).List),
     'behind' => alike(places($s, / <?after b a+> /), (0 .. $s.chars).grep({ $s.substr(0, $_).ends-with('a') && $s.substr(0, $_).trans('a' => '').chars && $s.substr(0, $_).subst(/ a+ $ /).ends-with('b') }).List)) };
law '<!before> at the end of the string holds',           @ab, -> $s { my $m = $s ~~ / <!before .> /; equal($m.from, $s.chars) };
law 'a look ahead captures nothing',                      @ab, -> $s { my $m = $s ~~ / <?before a> . /; !$m || equal($m.caps.elems, 0) };

# Word boundaries.
sub word-at($s, $i) { 0 <= $i < $s.chars && so $s.substr($i, 1) ~~ / \w / }
law '<< and « match where a word starts',                 @mixed, -> $s {
    my $want = (0 .. $s.chars).grep({ word-at($s, $_) && !word-at($s, $_ - 1) }).List;
    ('<<' => alike(places($s, / << /), $want), '«' => alike(places($s, / « /), $want)) };
law '>> and » match where a word ends',                   @mixed, -> $s {
    my $want = (0 .. $s.chars).grep({ word-at($s, $_ - 1) && !word-at($s, $_) }).List;
    ('>>' => alike(places($s, / >> /), $want), '»' => alike(places($s, / » /), $want)) };
law '<|w> matches where a word starts or ends',           @mixed, -> $s {
    alike(places($s, / <|w> /), (0 .. $s.chars).grep({ word-at($s, $_) != word-at($s, $_ - 1) }).List) };
law '<ww> matches inside words',                          @mixed, -> $s {
    alike(places($s, / <?ww> /), (0 .. $s.chars).grep({ word-at($s, $_) && word-at($s, $_ - 1) }).List) };
law '<<\w+>> finds the words',                            @mixed, -> $s { alike($s.comb(/ << \w+ >> /).List, $s.comb(/ \w+ /).List) };

# Nothing, and never.
law '<?> and the empty string match everywhere',          @ab, -> $s {
    ('<?>' => alike(places($s, / <?> /), (0 .. $s.chars).List), "''" => alike(places($s, / '' /), (0 .. $s.chars).List),
     'between' => alike(so($s ~~ / a <?> b /), $s.contains('ab'))) };
law '<!> matches nowhere',                                @ab, -> $s { !($s ~~ / <!> /) && alike(so($s ~~ / [ a <!> || b ] /), $s.contains('b')) };
law '<at(n)> matches at n',                               pairs-of(@ab, (0 .. 8).list, :n(100)), -> $s, $n {
    my $m = $s ~~ / <.at($n)> /;
    $n <= $s.chars ?? ($m && equal($m.from, $n)) !! !$m };
law '<same> matches between two that are the same',       @ab, -> $s {
    alike(places($s, / <?same> /), (1 ..^ $s.chars).grep({ $s.substr($_, 1) eq $s.substr($_ - 1, 1) }).List) };

done-laws;
