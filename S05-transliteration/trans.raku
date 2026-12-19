# Laws behind roast/S05-transliteration/trans.t, with-closure.t and 79778.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ab = (^150).map({ (^rnd(12)).map({ <a b c d e>[rnd(5)] }).join }).eager;
my @texts = strings(:n(80));
# A map of some letters to others, as two strings of the same length with no letter twice on the left.
sub letters($n) { my @l = <a b c d e>; (^$n).map({ @l.splice(rnd(+@l), 1)[0] }).join }
my @maps = (^40).map({ my $n = 1 + rnd(5); [letters($n), (^$n).map({ one-of(<a b c x y é 日>.list) }).join] }).eager;
my @cases = (^300).map({ my $m = one-of(@maps); (one-of(@ab), $m[0], $m[1]) }).eager;
sub mapped($s, $from, $to) { my %m = $from.comb Z=> $to.comb; $s.comb.map({ %m{$_} // $_ }).join }

law '.trans replaces character by character',  @cases, -> $s, $from, $to { same-str($s.trans($from => $to), mapped($s, $from, $to)) };
law 'two lists of characters do the same',     @cases, -> $s, $from, $to {
    ('lists' => same-str($s.trans($from.comb.List => $to.comb.List), mapped($s, $from, $to)), 'pairs' => same-str($s.trans(|($from.comb Z=> $to.comb)), mapped($s, $from, $to)),
     'a list to a string' => same-str($s.trans($from.comb.List => $to), mapped($s, $from, $to))) };
law 'what is replaced is not replaced again',  @ab, -> $s { same-str($s.trans('ab' => 'ba'), $s.comb.map({ $_ eq 'a' ?? 'b' !! $_ eq 'b' ?? 'a' !! $_ }).join) };
law 'one to one and back is nothing',          @texts, -> $s {
    ('letters' => same-str($s.trans('a..mA..M' => 'n..zN..Z', 'n..zN..Z' => 'a..mA..M').trans('a..zA..Z' => 'n..za..mN..ZA..M'), $s),
     'rot13 twice' => same-str($s.trans('a..zA..Z' => 'n..za..mN..ZA..M').trans('a..zA..Z' => 'n..za..mN..ZA..M'), $s)) };
law 'a range in a string is its characters',   @texts, -> $s {
    ('upper' => same-str($s.trans('a..z' => 'A..Z'), $s.comb.map({ 'a' le $_ le 'z' && .ord < 128 ?? .uc !! $_ }).join), 'as lists' => same-str($s.trans('a..z' => 'A..Z'), $s.trans(('a' .. 'z') => ('A' .. 'Z'))),
     '.. at the start is two dots' => same-str('a.b'.trans('..b' => '--x'), 'a-x')) };
law 'a letter that is not there changes nothing', @ab, -> $s { ('other' => same-str($s.trans('xyz' => 'abc'), $s), 'no pairs' => same-str($s.trans(), $s), 'to itself' => same-str($s.trans('abc' => 'abc'), $s)) };
law 'a short right side is repeated',          pairs-of(@ab, <x xy xyz>.list, :n(150)), -> $s, $to { same-str($s.trans('abcde' => $to), mapped($s, 'abcde', ($to x 5).substr(0, 5))) };
law 'an empty right side takes the characters out', @cases, -> $s, $from, $to { same-str($s.trans($from => ''), $s.comb.grep(none $from.comb).join) };

# :d :s :c
law ':d takes out what has nothing to become',  pairs-of(@ab, <x xy xyz>.list, :n(150)), -> $s, $to {
    same-str($s.trans('abcde' => $to, :d), $s.comb.map({ $to.comb['abcde'.index($_)] // '' }).join) };
law ':s makes one of a run that became the same', @ab, -> $s {
    ('all to one' => same-str($s.trans('abc' => 'x', :s), $s.subst(/ <[abc]>+ /, 'x', :g)), 'to itself' => same-str($s.trans('a..e' => 'a..e', :s), $s.comb.squish.join)) };
law ':c replaces what is not in the list',      @texts, -> $s {
    (':c' => same-str($s.trans('a..z' => 'x', :c), $s.subst(/ <-[a..z]> /, 'x', :g)), ':c :s' => same-str($s.trans('a..z' => 'x', :c, :s), $s.subst(/ <-[a..z]>+ /, 'x', :g)),
     ':c :d' => same-str($s.trans('a..z' => '', :c, :d), $s.comb(/ <[a..z]> /).join), 'what is kept' => same-str($s.trans('a..z' => '', :c, :d).trans('a..z' => '', :d), '')) };
law 'the long names of the adverbs',            @cases, -> $s, $from, $to {
    (':delete' => same-str($s.trans($from => $to, :delete), $s.trans($from => $to, :d)), ':squash' => same-str($s.trans($from => $to, :squash), $s.trans($from => $to, :s)),
     ':complement' => same-str($s.trans($from => $to, :complement), $s.trans($from => $to, :c))) };

# Longer things on the left.
my @words = (^80).map({ (^rnd(8)).map({ ('a', 'aa', 'ab', 'aba', 'b')[rnd(5)] }).join }).eager;
law 'of the strings on the left the longest is taken', @words, -> $s {
    my %m = a => '1', ab => '2', aba => '3', b => '4';
    my $want = $s.subst(/ aba | ab | a | b /, { %m{~$/} }, :g);
    ('in order' => same-str($s.trans(<a ab aba b> => <1 2 3 4>), $want), 'turned round' => same-str($s.trans(<b aba ab a> => <4 3 2 1>), $want)) };
law 'what stands for a character goes there and back', (^80).map({ (^rnd(9)).map({ ('<', '>', '&', 'a', ' ', '"')[rnd(6)] }).join }).eager, -> $s {
    my @plain = '<', '>', '&', '"'; my @named = '&lt;', '&gt;', '&amp;', '&quot;';
    my $there = $s.trans(@plain => @named);
    ('there' => same-str($there, $s.comb.map({ my $i = @plain.first($_, :k); $i.defined ?? @named[$i] !! $_ }).join), 'back' => same-str($there.trans(@named => @plain), $s)) };

# Patterns on the left, blocks on the right.
law 'a pattern on the left is .subst with :g',  @texts, -> $s {
    ('text' => same-str($s.trans(/ \w+ / => 'x'), $s.subst(/ \w+ /, 'x', :g)), 'nothing' => same-str($s.trans(/ \s / => ''), $s.subst(/ \s /, '', :g)),
     'block' => same-str($s.trans(/ (\w) / => { $0.uc }), $s.subst(/ (\w) /, { $0.uc }, :g)), 'anchored' => same-str($s.trans(/ ^ . / => '!'), $s.subst(/ ^ . /, '!'))) };
law 'a block on the right is called for each character', @ab, -> $s {
    my $i = 0; my $j = 0; my $k = 0;
    ('count' => same-str($s.trans('a' => { $i++ }), $s.subst('a', { $j++ }, :g)), 'two pairs' => same-str($s.trans('a' => { 'x' }, 'b' => { 'y' }), mapped($s, 'ab', 'xy'))) };
law 'of two patterns the longer match is taken, of two alike the first', @ab, -> $s {
    ('longer' => same-str($s.trans(/ a / => '1', / <[a..c]>+ / => '2'), $s.subst(/ <[a..c]>+ /, { $/ eq 'a' ?? '1' !! '2' }, :g)), 'alike' => same-str($s.trans(/ a / => '1', / \w / => '2'), $s.subst(/ . /, { $/ eq 'a' ?? '1' !! '2' }, :g))) };
law 'a number is changed as its string',        ints(:n(50)), -> $n { same-str($n.trans('0..9' => 'a..j'), (~$n).trans('0..9' => 'a..j')) };

# What :s makes of neighbours that became the same from different letters is not stated anywhere.
table 'trans :s', (|@ab.head(40), 'aabbcc', 'abcabc'), -> $s { $s.trans('abcde' => 'xy', :s) };
table 'trans :s full', (|@ab.head(40), 'aabbcc'), -> $s { $s.trans('abcde' => 'xyyzz', :s) };
table 'trans short list', (|@ab.head(20), 'abcde'), -> $s { $s.trans(<a b c d e> => <x y>) };

done-laws;
