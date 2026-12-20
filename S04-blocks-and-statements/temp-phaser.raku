# Laws behind roast/S04-blocks-and-statements/temp.t: the phaser TEMP of a sub and the method TEMP of a class, which say
# how temp undoes what was done. (The tests (5) to (8) of the phaser are only in a comment there, with flunk in their place.)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

law 'temp sub() gives what the sub gives, and what its TEMP block returns undoes it at the end of the scope', ((0, 3, 42) X (1, 2, 3, 5)).map(*.List).List, -> $from, $n { my $calls = ('@in.push(temp advance());' xx $n).join(' ');
    alike(EVAL('my $next = ' ~ $from ~ '; my sub advance() { my $curr = $next++; TEMP {{ $next = $curr }}; return $curr }; my @in; my $inside; { ' ~ $calls ~ ' $inside = $next }; (@in.List, $inside, $next, advance(), $next)'), (($from ..^ $from + $n).List, $from + $n, $from, $from, $from + 1)) };
law 'temp asks the method TEMP of the object, and calls what it returns at the end of the scope', (1, 2, 3), -> $n { my $scopes = ('{ temp $a; @seen.push($handled) }; @seen.push($handled);' xx $n).join(' ');
    alike(EVAL('my $handled = 0; my class Weird is Int { method TEMP { $handled++; return { $handled++ } } }; my $a = Weird.new; my @seen = $handled; ' ~ $scopes ~ ' @seen.List'), (0 .. 2 * $n).List) };

done-laws;
