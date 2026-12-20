# Laws behind roast/S06-operator-overloading/{infix,sub}.t and S06-traits/is-assoc.t: operators named by a character that
# otherwise begins a comment, or by the word of a statement, and a prefix and a postfix that bind equally tight.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

law 'an infix named # is an operator where it is declared, and # is a comment elsewhere', pairs-of((5, 0, -3), (5, 1, 7)), -> $a, $b { alike(EVAL("(do \{ my sub infix:<#>(\$x, \$y) \{ (\$x, \$y, 42) }; (\$a # \$b) }, 5 # 6\n)"), (($a, $b, 42), 5)) };
law 'a prefix named by the word of a statement is called where a term is wanted', (<if for while> X (5, 0, 7)).map(*.List).List, -> $w, $n { alike(EVAL("my sub prefix:<$w>(\$a) \{ \$a * 2 }; ($w+$n)"), $n * 2) };
law 'a prefix and a postfix that bind equally tight: assoc<left> takes the prefix first, assoc<right> the postfix', ((<left right> X ('_pre_', '§') X ('a', 'b'))).map(*.List).List, -> $assoc, $pre, $a { my $post = $pre eq '§' ?? '¶' !! '_post_'; my $trait = "is assoc<$assoc> is equiv(\&prefix:<+>)";
    same-str(EVAL("my sub postfix:<$post>(\$x) $trait \{ '<' ~ \$x ~ '>' }; my sub prefix:<$pre>(\$x) $trait \{ '(' ~ \$x ~ ')' }; ($pre '$a'{ $pre eq '§' ?? '' !! ' ' }$post)"), $assoc eq 'left' ?? "<($a)>" !! "(<$a>)") };

done-laws;
