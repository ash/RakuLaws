# Laws behind roast/S03-operators/{assign,is-divisible-by,misc,flip-flop}.t, S03-metaops/hyper.t, S02-literals/listquote.t and
# S03-operators/adverbial-modifiers.t: ~< and ~>, ,= on an array, !%% with 0, comparison with no text, and forms seldom used.
# The programs are text, as an implementation without one operator cannot compile the file.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @texts = ('a', 'aa', 'ab', 'Raku', 'hello world', '');
law '~< 8 moves a text by one character, a zero comes in at its end', (@texts X (0 .. 3)).map(*.List).List, -> $s, $n { my $bits = 8 * $n; alike(EVAL('$s ~< $bits'), $s ~ "\0" x $n) };
law '~> 8 drops a character at the end', (@texts X (0 .. 3)).map(*.List).List, -> $s, $n { my $bits = 8 * $n; alike(EVAL('$s ~> $bits'), $s.chars > $n ?? $s.substr(0, $s.chars - $n) !! '') };
law '~<= and ~>= assign that, and bind as tightly as any other assignment to an item', (@texts X (0 .. 2)).map(*.List).List, -> $s, $n { my $bits = 8 * $n;
    alike(EVAL('my $x = $s; my $y = $s; my @p = $x ~<= $bits, 9; my @q = $y ~>= $bits, 9; ($x, @p.List, @q.List)'), ($s ~ "\0" x $n, ($s ~ "\0" x $n, 9), ($s.chars > $n ?? $s.substr(0, $s.chars - $n) !! '', 9))) };
# @a ,= 3, 4 assigns the list (@a, (3, 4)), so the array comes first in itself (assign.t:912); the test in which it is push (assign.t:751) is skipped.
law '@a ,= ... puts the values at the end of the array, and gives the array', (int-lists(:n(8)) X ((3, 4), (1,), (1, 2, 3))).map(*.List).List, -> $l, $m { my $text = $m.join(', '); alike(EVAL("no worries; my \@a = \$l.list; my \\r = (\@a ,= $text); (r =:= \@a, \@a.elems, \@a[0]<> =:= \@a, \@a[1])"), (True, 2, True, $m.elems == 1 ?? $m[0] !! $m)) };
law '!%% 0 fails as %% 0 does, with what it was asked', (-3, 0, 1, 9, 10 ** 20), -> $n { my sub why(&c) { CATCH { when X::Numeric::DivideByZero { return (.using, .numerator) } }; c().sink; 'lived' }; alike(why({ EVAL '$n !%% 0' }), ('infix:<%%>', $n)) };
law 'a text is neither before nor after no text: gt, lt, ge and le refuse it', (<gt lt ge le> X ('cat', '', 'a')).map(*.List).List, -> $op, $s { (throws-a { EVAL "\$s $op Str" }) && throws-a { EVAL "Str $op \$s" } };
law 'a flip-flop can be matched against: $a ~~ ("B" fff "B") is whether it is on', lists-of(<A B C>.List, :n(60)).map(*.List).List, -> $l { my @want; my $on = False; for @$l { if $on { @want.push($_); $on = False if $_ eq 'B' } elsif $_ eq 'B' { @want.push($_); $on = True } };
    alike(EVAL('my @on; for @$l -> $a { @on.push($a) if $a ~~ ("B" fff "B") }; @on.List'), @want.List) };
law '=, when it is hyper, is refused, as there is nothing to calculate', ('>>[=]>>', '>>[=]<<', '<<[=]<<', '»[=]»'), -> $op { throws-a { EVAL "my \@a; \@a $op (1, 2, 3)" } };
law 'f |<< LIST is f with the elements as its arguments', (<a x y z>, <- a b>, (', ', 1, 2, 3)), -> $l { my @l = $l.List; same-str(EVAL('join |<< @l'), @l[1 .. *].join(@l[0])) };
law 'a pair with a backslash is a Capture with the pair, and a pair after it is for the sub', ('b', 1, 'a text'), -> $v { alike(EVAL('my sub f1($s, :$x) { ($s ~~ Capture, $s.elems + $s.hash.elems, $x) }; f1(\:bar :x($v))'), (True, 1, $v)) };

done-laws;
