# Laws behind roast/S32-basics/warn.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

use MONKEY-SEE-NO-EVAL;

my @messages = strings.grep(*.chars).list;

# What a block warns, and whether it ran to its end.
sub warnings(&code) {
    my @seen; my $finished = False;
    { code(); $finished = True; CONTROL { when CX::Warn { @seen.push: .message; .resume } } }
    (@seen.List, $finished)
}

law 'warn raises a CX::Warn with the message, and execution goes on', @messages, -> $m {
    warnings({ warn $m }) eqv (($m,), True) };
law 'every warning arrives, in order',     lists-of(@messages, :max(5)), -> @l {
    warnings({ warn $_ for @l }) eqv (@l.List, True) };
law 'try does not catch a warning',        @messages, -> $m { my $after = False;
    my ($seen, $finished) = warnings({ try { warn $m; $after = True } });
    $seen eqv ($m,) && $after && $finished && !$!.defined };
law 'CATCH does not see a warning',        @messages, -> $m { my $caught = False; my $warned = 0;
    { warn $m; CATCH { default { $caught = True } }; CONTROL { when CX::Warn { $warned++; .resume } } }
    !$caught && $warned == 1 };
law 'a CONTROL block that does not resume ends the block that warned', @messages, -> $m { my $after = False; my $caught = False;
    { CONTROL { default { $caught = True } }; warn $m; $after = True }
    $caught && !$after };
law 'quietly keeps a warning from being seen, and the value is still given', pairs-of(@messages, small-ints), -> $m, $n {
    my ($seen, $finished) = warnings({ quietly { warn $m; $n } == $n or die });
    $seen eqv () && $finished };
law 'warn joins its arguments',            pairs-of(@messages, @messages), -> $a, $b { warnings({ warn $a, $b })[0] eqv ($a ~ $b,) };
law 'warn passes through any number of routines to the nearest CONTROL', pairs-of(@messages, (1 .. 6).list), -> $m, $depth {
    my sub deep($n) { $n ?? deep($n - 1) + 1 !! do { warn $m; 0 } }
    my $r; my ($seen, $finished) = warnings({ $r = deep($depth) });
    $seen eqv ($m,) && $r == $depth };
law 'an undefined value used as a string warns, says of what type, and is empty', [Any, Int, Str, Num, Rat, List, Date], -> \T {
    my $s;
    my ($seen, $) = warnings({ $s = ~T });
    ('empty' => $s eq '', 'warned once' => $seen.elems == 1,
     'says so' => so $seen[0].contains('uninitialized value') && $seen[0].contains(T.^name) && $seen[0].contains('string context')) };
law 'Any used as a number warns and is 0', small-ints, -> $n {
    my @r;
    my ($seen, $) = warnings({ @r = (Any) + $n, $n * (Any) });
    @r eqv [$n, 0] && $seen.elems == 2 && so $seen.map(*.contains('numeric context')).all };

done-laws;
