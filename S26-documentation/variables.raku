# Laws behind roast/S26-documentation/{block-leading,block-trailing,why-leading,why-trailing,why-both}.t: the declaration comments
# of constants and variables, which those files have in a comment, as not yet implemented.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @declared = (('constant $pi = 3.14159;', '$pi'), ('our $fancy-var = 17;', '$fancy-var'), ('my $x = 17;', '$x'), ('my Int $n = 1;', '$n'));
my sub why($text, $var) { my $w = EVAL "$text\n$var.VAR.WHY"; (($w.leading // '').Str, ($w.trailing // '').Str, $w.contents.Str, ~$w) }
law 'a comment before the declaration is what .VAR.WHY tells', (@declared X (('#| ', ''), ('#|{', '}')) X ('A cool constant', 'Very fancy!')).map({ (|.[0], |.[1], .[2]) }).List, -> $d, $v, $open, $close, $c { alike(why("$open$c$close\n$d", $v), ($c, '', $c, $c)) };
law 'so is one behind it', (@declared X (('#= ', ''), ('#={', '}')) X ('A cool constant', 'Very fancy!')).map({ (|.[0], |.[1], .[2]) }).List, -> $d, $v, $open, $close, $c { alike(why("$d\n$open$c$close", $v), ('', $c, $c, $c)) };
law 'and both together, one line each', @declared, -> $d, $v { alike(why("#| Very\n$d\n#= fancy!", $v), ('Very', 'fancy!', "Very\nfancy!", "Very\nfancy!")) };

done-laws;
