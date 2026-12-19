# Laws behind roast/S05-metasyntax/longest-alternative.t, sequential-alternation.t, proto-token-ltm.t and the arrays of litvar.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

my @ab = (^120).map({ (^(1 + rnd(8))).map({ <a b c>[rnd(3)] }).join }).eager;
# Lists of different short words over the same letters, so that many begin alike.
my @sets = (^60).map({ [ (^(1 + rnd(5))).map({ (^(1 + rnd(4))).map({ <a b>[rnd(2)] }).join }).unique ].item }).eager;
my @some = pairs-of(@ab, @sets, :n(300));

sub at-start($s, @l) { @l.grep({ $s.starts-with($_) }) }
sub text($m) { $m ?? ~$m !! Nil }

# An array in a pattern.
law '@list matches its longest word',               @some, -> $s, @l {
    alike(text($s ~~ / ^ @l /), at-start($s, @l).max(*.chars).&{ $_ ~~ Str ?? $_ !! Nil }) };
law '|| @list matches its first word',              @some, -> $s, @l { alike(text($s ~~ / ^ [ || @l ] /), at-start($s, @l).head // Nil) };
law 'the order of @list does not matter to @list',  @some, -> $s, @l {
    my @r = @l.reverse;
    alike(text($s ~~ / @l /), text($s ~~ / @r /)) };
law 'both kinds find a match at the same place',    @some, -> $s, @l {
    my $long = $s ~~ / @l /; my $first = $s ~~ / || @l /;
    $long ?? equal($long.from, $first.from) && $long.chars >= $first.chars !! !$first };
law '^ @list+ $ accepts the strings made of its words', @some, -> $s, @l {
    # Where a run of words from the start can end.
    my @reach = True, |(1 .. $s.chars).map({ False });
    for ^$s.chars -> $i { if @reach[$i] { for @l -> $w { @reach[$i + $w.chars] = True if $s.substr($i, $w.chars) eq $w } } }
    ('|' => alike(so($s ~~ / ^ [ @l ]+ $ /), so @reach[$s.chars]), '||' => alike(so($s ~~ / ^ [ || @l ]+ $ /), so @reach[$s.chars])) };

# The same with the alternatives written out.
my @written = @sets.head(40);
my @bar  = EVAL '[' ~ @written.map({ 'rx/ ^ [ ' ~ .map({ "'$_'" }).join(' | ') ~ ' ] /' }).join(', ') ~ ']';
my @bars = EVAL '[' ~ @written.map({ 'rx/ ^ [ ' ~ .map({ "'$_'" }).join(' || ') ~ ' ] /' }).join(', ') ~ ']';
my @cases = (^300).map({ my $i = rnd(+@written); ($i, @written[$i].join(' '), one-of(@ab)) }).eager;
law 'a | b takes the longest, a || b the first that matches', @cases, -> $number, $words, $s {
    ('|' => alike(text($s ~~ @bar[$number]), at-start($s, @written[$number]).max(*.chars).&{ $_ ~~ Str ?? $_ !! Nil }),
     '||' => alike(text($s ~~ @bars[$number]), at-start($s, @written[$number]).head // Nil)) };
law '| tries the next longest when the rest fails',  @ab, -> $s {
    my $m = $s ~~ / ^ [ a | ab | abc | abca ] (b .*) $ /;
    my $head = <abca abc ab a>.first({ $s.starts-with($_ ~ 'b') });
    $head.defined ?? ($m && same-str(~$m[0], $s.substr($head.chars))) !! !$m };
law ': after the group forbids trying the next',     @ab, -> $s {
    my $longest = <ab a>.first({ $s.starts-with($_) });
    ('|' => alike(so($s ~~ / ^ [ a | ab ]: b /), so $longest && $s.starts-with($longest ~ 'b')),
     '||' => alike(so($s ~~ / ^ [ ab || a ]: b /), so $longest && $s.starts-with($longest ~ 'b')),
     ':r' => alike(so($s ~~ / :r ^ [ a | ab ] b /), so $longest && $s.starts-with($longest ~ 'b'))) };

# Longest by what the pattern could match, not by how it is written.
law 'a longer run of a class wins against a shorter literal', @ab, -> $s {
    my $m = $s ~~ / ^ [ $<lit>=[ab] | $<run>=[ <[ab]>+ ] ] /;
    my $run = $s.comb.first(* eq 'c', :k) // $s.chars;
    $run == 0 ?? !$m !! equal($m.chars, $run) && ($run > 2 || !$s.starts-with('ab') ?? $m<run>.defined !! $m<lit>.defined) };
law 'of two that are as long, the one with more literal text wins', <ab aba abab>.list, -> $w {
    my $taken;
    my token run { \w+ }
    my token ab  { ab }
    my token aba { aba }
    $w ~~ / ^ [ \w+ { $taken = 'class' } | ab { $taken = 'literal' } | aba { $taken = 'literal' } | abab { $taken = 'literal' } ] /;
    ('plain' => same-str($taken, 'literal'), 'subrules' => $w eq 'abab' || !($w ~~ / ^ [ <run> | <ab> | <aba> ] /)<run>.defined) };
law 'a capture around an alternative does not change which one wins', <ab aba abab>.list, -> $w {
    ('( )' => do { my $m = $w ~~ / ^ [ $<run>=(\w+) | $<lit>=(ab) | $<lit>=(aba) | $<lit>=(abab) ] /; $m<lit>.defined },
     '[ ]' => do { my $m = $w ~~ / ^ [ $<run>=[\w+] | $<lit>=[ab] | $<lit>=[aba] | $<lit>=[abab] ] /; $m<lit>.defined }) };
law 'of two that are alike, the first wins',         @ab, -> $s {
    my $m = $s ~~ / ^ [ $<x>=[ <[a..c]>+ ] | $<y>=[ <[a..c]>+ ] ] /;
    $m<x>.defined && !$m<y>.defined };
law 'the length counts through subrules',            (0 .. 6).list, -> $n {
    my token word   { \w+ }
    my token dashed { <word> '-' }
    my $s = 'a' x ($n + 1) ~ '-';
    my $m = $s ~~ / ^ [ <w=word> | <d=dashed> ] /;
    $m<d>.defined && same-str(~$m, $s) };
law 'a block ends what counts for the length',       (1 .. 8).list, -> $n {
    my $m = 'a' x $n ~~ / ^ [ $<cut>=[ a { } a* ] | $<two>=[ aa ] ] /;
    $n >= 2 ?? $m<two>.defined && equal($m.chars, 2) !! $m<cut>.defined };

# proto: the candidates compete as alternatives do.
my grammar Words {
    proto token word {*}
    token word:sym<a>    { 'a' }
    token word:sym<ab>   { 'ab' }
    token word:sym<abb>  { ab ** 2 }
    token word:sym<bs>   { b+ }
    token word:sym<bc>   { 'bc' }
}
law 'the longest candidate of a proto wins',         @ab, -> $s {
    my $m = Words.subparse($s, :rule<word>);
    my @can = |<a ab abb bc>.grep({ $s.starts-with($_) }), |(1 .. $s.chars).map({ 'b' x $_ }).grep({ $s.starts-with($_) });
    @can ?? ($m && same-str(~$m, @can.max(*.chars))) !! !$m };

# & .
law 'p & q matches when both match the same part',   @ab, -> $s {
    my $m = $s ~~ / ^ [ <[ab]>+ & . ** 2 ] /;
    alike(text($m), $s.chars >= 2 && !$s.substr(0, 2).contains('c') ?? $s.substr(0, 2) !! Nil) };
law 'p && q does too',                               @ab, -> $s {
    alike(text($s ~~ / [ <[ab]> ** 2 && a . ] /), text($s ~~ / a <[ab]> /)) };

done-laws;
