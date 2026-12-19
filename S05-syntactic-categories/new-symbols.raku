# Laws behind roast/S05-syntactic-categories/new-symbols.t
# Not covered: augment slang Regex, which no implementation has (Roast skips it). What is left is that a backslash
# and a letter mean something only when the language says so.
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

# The letters that mean a character or a class, and those that need an argument (\c[..], \x41, \o101).
my $known = 'defhnrstvwDEFHNRSTVW'.comb.Set;
my @plain = (flat 'a' .. 'z', 'A' .. 'Z').grep({ $_ ne any(<c C x X o O b B z Z A G u U Q q L l k K p P>) }).eager;

law 'a backslash and a letter is a pattern only if the letter has a meaning', @plain, -> $c {
    my $e = exception-of({ EVAL "rx/ \\$c /" });
    alike(!$e.defined, $c (elem) $known) };
law 'a small letter and its capital are opposites', <d e f h n r s t v w>.list, -> $c {
    my ($small, $big) = EVAL("rx/ ^ \\$c \$ /"), EVAL("rx/ ^ \\{ $c.uc } \$ /");
    my @chars = flat (0 .. 160).map(*.chr), "\x[2028]", 'é', '日';
    !@chars.first({ so($_ ~~ $small) == so($_ ~~ $big) }, :k).defined };

done-laws;
