# Laws behind roast/S05-capture/dot.t, subrule.t and named.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @words = words-domain(:n(60));
my @ab = (^120).map({ (^rnd(9)).map({ <a b c>[rnd(3)] }).join }).eager;
sub span($m) { ($m.from, $m.to) }

# Parentheses capture.
law 'captures in sequence hold the parts', triples-of(@words, @words, @words, :n(200)), -> $a, $b, $c {
    my $m = "$a-$b-$c" ~~ / ^ (<-[-]>+) '-' (<-[-]>+) '-' (<-[-]>+) $ /;
    ('0' => same-str(~$m[0], $a), '1' => same-str(~$m[1], $b), '2' => same-str(~$m[2], $c), 'count' => equal($m.list.elems, 3)) };
law '$0, $1 are $/[0], $/[1]', pairs-of(@words, @words, :n(100)), -> $a, $b {
    "$a-$b" ~~ / (<-[-]>+) '-' (.+) /;
    ('0' => $0 === $/[0], '1' => $1 === $/[1], 'no 2' => !$2.defined) };
law 'a capture inside a capture is numbered within it', triples-of(@words, @words, @words, :n(200)), -> $a, $b, $c {
    my $m = "$a-$b-$c" ~~ / ^ ( (<-[-]>+) '-' (<-[-]>+) ) '-' (.+) $ /;
    ('outer' => same-str(~$m[0], "$a-$b"), 'first inside' => same-str(~$m[0][0], $a), 'second inside' => same-str(~$m[0][1], $b),
     'after' => same-str(~$m[1], $c), 'count' => equal($m.list.elems, 2)) };
law 'a capture lies inside the match that holds it', triples-of(@words, @words, @words, :n(200)), -> $a, $b, $c {
    my $m = "..$a-$b-$c" ~~ / ( (<-[.-]>+) '-' ( (<-[-]>) <-[-]>* ) ) '-' /;
    my sub inside($p) { [&&] $p.list.map({ $p.from <= .from && .to <= $p.to && inside($_) }) }
    inside($m) };
law 'brackets group without capturing', @ab, -> $s {
    my $m = $s ~~ / [ a [ b | c ] ]+ (.)? /;
    !$m || ('no more than one' => $m.list.elems <= 1, 'same text' => same-str(~$m, ~($s ~~ / ( a ( b | c ) )+ .? /))) };
law 'the branches of an alternation number their captures alike', @ab, -> $s {
    my $m = $s ~~ / ^ [ (a) (b) || (.) ] (.) /;
    !$m || ('first' => same-str(~$m[0], $s.substr(0, 1)),
            'the next number comes after the longest branch' => same-str(~$m[2], $s.substr($s.starts-with('ab') && $s.chars > 2 ?? 2 !! 1, 1)),
            'the second' => alike($m[1].defined, $s.starts-with('ab') && $s.chars > 2)) };

# Quantified captures.
law 'a quantified capture is a list with one match for each repetition', @ab, -> $s {
    my $m = $s ~~ / ^ (.)* $ /;
    ('texts' => same-str($m[0].map(~*).join('|'), $s.comb.join('|')), 'places' => alike($m[0].map(*.from).List, (^$s.chars).List)) };
law '( )? is one match, or undefined', @ab, -> $s {
    my $m = $s ~~ / ^ (a)? (.)? /;
    ('first' => alike($m[0].defined, $s.starts-with('a')), 'not a list' => $m[0] !~~ Positional || $m[0] ~~ Match,
     'second' => alike($m[1].defined, $s.chars > +$s.starts-with('a'))) };
law '( )* with no repetition is an empty list', @words, -> $w {
    my $m = $w ~~ / ^ (\d)* (.) /;
    ('defined' => $m[0].defined, 'none' => equal($m[0].elems, 0), 'next' => same-str(~$m[1], $w.substr(0, 1))) };
law 'a capture inside a quantified group is a list too', @ab, -> $s {
    my $m = $s ~~ / ^ [ (.) (.) ]+ /;
    !$m || ('first' => same-str($m[0].join, $s.comb(2).grep(*.chars == 2).map(*.substr(0, 1)).join),
            'second' => same-str($m[1].join, $s.comb(2).grep(*.chars == 2).map(*.substr(1, 1)).join)) };

# Backreferences.
law 'a backreference matches the same text again', pairs-of(@words.head(8), @words.head(8), :n(200)), -> $a, $b {
    alike(so("$a-$b" ~~ / ^ (<-[-]>+) '-' $0 $ /), $a eq $b) };
law 'a named backreference does the same', pairs-of(@words.head(8), @words.head(8), :n(200)), -> $a, $b {
    alike(so("$a-$b" ~~ / ^ $<x>=[<-[-]>+] '-' $<x> $ /), $a eq $b) };
law '^ (.+) $0 $ finds the strings that are something twice', (|@ab, |@ab.map({ $_ x 2 })), -> $s {
    my $half = $s.substr(0, $s.chars div 2);
    alike(so($s ~~ / ^ (.+) $0 $ /), $s ne '' && $half ~ $half eq $s) };
law '(.) $0 finds the first doubled character', @ab, -> $s {
    my $m = $s ~~ / (.) $0 /;
    my $at = (^$s.chars).first({ $_ + 1 < $s.chars && $s.substr($_, 1) eq $s.substr($_ + 1, 1) });
    $at.defined ?? ($m && alike(span($m), ($at, $at + 2))) !! !$m };

# Subrules.
my regex letters { <[a..z A..Z é É Ж]>+ }
my regex pair    { (<.&letters>) '-' $<right>=<.&letters> }
law '<name> captures, <.name> and <&name> do not', @words, -> $w {
    ('<name>' => alike(($w ~~ / <letters> /).hash.keys.List, ('letters',)), '<.name>' => equal(($w ~~ / <.alpha> /).hash.elems, 0),
     '<&name>' => equal(($w ~~ / <&letters> /).hash.elems, 0), 'same text' => same-str(~($w ~~ / <letters> /), ~($w ~~ / <&letters> /))) };
law '<x=name> captures as both, <x=.name> and <x=&name> as x only', @words, -> $w {
    ('<x=name>' => alike(($w ~~ / <x=alpha> /).hash.keys.sort.List, ('alpha', 'x')),
     '<x=.name>' => alike(($w ~~ / <x=.alpha> /).hash.keys.List, ('x',)),
     '<x=&name>' => alike(($w ~~ / <x=&letters> /).hash.keys.List, ('x',)),
     'the same match' => do { my $m = $w ~~ / <x=alpha> /; alike(span($m<x>), span($m<alpha>)) }) };
law 'a subrule keeps its own captures', pairs-of(@words, @words, :n(100)), -> $a, $b {
    my $m = "$a-$b" ~~ / ^ <pair> $ /;
    ('positional' => same-str(~$m<pair>[0], $a), 'named' => same-str(~$m<pair><right>, $b),
     'not in the outer match' => equal($m.list.elems, 0)) };
law 'a subrule used n times captures a list of n', (1 .. 8).list, -> $n {
    my $m = 'ab' x $n ~~ / ^ [ <alpha> b ]+ $ /;
    ('count' => equal($m<alpha>.elems, $n), 'places' => alike($m<alpha>.map(*.from).List, (^$n).map(* * 2).List)) };
law 'a name used twice in one pattern captures a list of two', pairs-of(@words, @words, :n(60)), -> $a, $b {
    my $m = "$a-$b" ~~ / ^ <letters> '-' <letters> $ /;
    alike($m<letters>.map(~*).List, ($a, $b)) };
law 'a failed !~~ still sets the captures', @words, -> $w {
    my $r = $w !~~ / <alpha> (.)? /;
    ('false' => !$r, 'name' => same-str(~$<alpha>, $w.substr(0, 1)), 'number' => same-str(~($0 // ''), $w.substr(1, 1))) };

# Roast marks the next two for Rakudo, where a reference in a group of its own finds nothing, and where a block cannot write to $<x>.
law 'a reference in a later group is to the capture before the group', (|<bookkeeper bokeper>, |(^60).map({ (^(1 + rnd(8))).map({ <o k e b p>[rnd(5)] }).join }).eager), -> $s {
    my regex single { o | k | e };
    my $at = (^($s.chars - 1 max 0)).first({ $s.substr($_, 2) eq 'oo' | 'kk' | 'ee' });
    my $named = $s ~~ / <single=&single> ($<single>) /; my $numbered = $s ~~ / (<.&single>) ($0) /;
    $at.defined ?? ('by name' => ?$named && same-str(~$named<single>, $s.substr($at, 1)) && same-str(~$named[0], $s.substr($at, 1)),
                    'by number' => ?$numbered && same-str(~$numbered[0], $s.substr($at, 1)) && same-str(~$numbered[1], $s.substr($at, 1)))
                !! !$named && !$numbered };
law 'a block that writes to another name leaves an alias as it is', (2, |(1 .. 4), |<I II III IV>), -> $n {
    my regex roman { IV | III | II | I }; my regex arabic { 1 | 2 | 3 | 4 };
    my regex number { [ $<numeral>=<&roman> { $<notation> = 'roman' } | $<numeral>=<&arabic> { $<notation> = 'arabic' } ] };
    $n ~~ / ^ <number=&number> $ /;
    same-str(~$<number><numeral>, ~$n) };
law 'a number above the captures there are reads as nothing, after a match too', (3, 1000, 5000), -> $digits {
    use MONKEY-SEE-NO-EVAL;
    'ab' ~~ / (.) (.) /;
    !(EVAL '$' ~ 1 x $digits).defined };

done-laws;
