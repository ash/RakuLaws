# Laws behind roast/S15-unicode-information/{uniname,uniprop}.t: uniname with :one, the name of a character in Unicode 1,
# and :either, the one name or the other; and the long names of the values of East_Asian_Width.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @one = ("\0", 'NULL'), ("\x[1]", 'START OF HEADING'), ("\x[7]", 'BELL'), ("\x[1B]", 'ESCAPE'), ("\x[7F]", 'DELETE'), ('¶', 'PARAGRAPH SIGN');
my @none = ('A', '<graphic-0041>'), ('Z', '<graphic-005A>'), ('1', '<graphic-0031>'), ("\x[2028]", '<format-2028>'), ("\x[80]", '<control-0080>');
law 'uniname(:one) is the name of Unicode 1, and a label with the kind of the character where that had none', (|@one, |@none), -> $c, $want { same-str(uniname($c, :one), $want) };
law 'uniname(:either) is the name of today, or else that of Unicode 1, or else the label', (|@one, |@none), -> $c, $want { my $now = uniname($c); same-str(uniname($c, :either), $now.starts-with('<') ?? ($want.starts-with('<') ?? $now !! $want) !! $now) };
law 'with both the name of Unicode 1 is asked first', (|@one, |@none), -> $c, $want { same-str(uniname($c, :either, :one), $want.starts-with('<') ?? uniname($c) !! $want) };
law 'the width of a character in East Asia is told in full', (('↉', 'Ambiguous'), (']', 'Narrow'), ('a', 'Narrow'), ('읔', 'Wide'), ('日', 'Wide'), ('Ａ', 'Fullwidth'), ('ｱ', 'Halfwidth'), ('é'.NFD.list[1].chr, 'Ambiguous'), ('ق', 'Neutral')), -> $c, $want { same-str($c.uniprop('East_Asian_Width'), $want) };

done-laws;
