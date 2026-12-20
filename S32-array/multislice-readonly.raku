# Laws behind roast/S32-array/multislice-6e.t
# (its calls non-assignable-ok: with an adverb a multislice gives values, not places; what it gives is in
# multislice-table.raku and multislice.raku)
use v6.e.PREVIEW;
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @adverbs = <exists !exists exists:kv exists:p k kv p v>.map({ |(":$_", ":{$_}:delete") }).grep(* ne ':!exists:delete');
my @levels = |('0;0;0' X (True,)), |('*-1;0;1' X (True,)), |('0;0;3' X (False,)), |('1;0;0' X (False,)), |('*;0;0' X (True,)), |('0;*;1' X (True,)), |('*;*;"2"' X (True,)), |('*;*;3' X (False,)), |(<0;0;(0,1,2) *;0;^3 0;*;(0...2) *;*;* 0;0;*> X (True,));
# Each is compiled once: the array before, what the subscript gives, whether it can be assigned to, and the array after.
my @both = |(@levels X @adverbs), |(@levels.grep(*[0].contains('*;' | '(' | '^')) X (':delete',));
my %assign = EVAL 'use v6.e.PREVIEW; Map.new(' ~ @both.map(-> ($l, $a) { "'$l[0]$a' => -> \\a \{ a[$l[0]]$a = 999 \}" }).join(",\n") ~ ')';
my %read = EVAL 'use v6.e.PREVIEW; Map.new(' ~ @both.map(-> ($l, $a) { "'$l[0]$a' => -> \\a \{ a[$l[0]]$a \}" }).join(",\n") ~ ')';
law 'what a multislice with an adverb gives cannot be assigned to, and the array has no 999 after', @both.map(-> ($l, $a) { ("$l[0]$a", $l[1]) }).List, -> $text, $there { my @a = [[42, 666, [314]],],; my @b = [[42, 666, [314]],],; my Mu \got = %read{$text}(@a); my $empty = got ~~ List && !got.elems; my $e = exception-of({ %assign{$text}(@b); Nil });
    ('dies' => $empty || $e.defined, 'array' => !@b.raku.contains('999')) };

done-laws;
