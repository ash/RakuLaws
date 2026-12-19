# Laws behind roast/S05-modifier/ratchet.t, sigspace.t and my.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @n = (0 .. 8).list;

# :r
law 'under :r nothing is given back',             @n, -> $n {
    my $s = 'a' x $n;
    ('regex' => alike(so($s ~~ / ^ a* a $ /), $n > 0), ':r' => !($s ~~ / :r ^ a* a $ /), ':ratchet' => !($s ~~ m:ratchet/ ^ a* a $ /),
     ':!r inside' => alike(so($s ~~ / :r ^ [ :!r a* a ] $ /), $n > 0)) };
law 'a token is a regex with :r',           @n, -> $n {
    my token t { a* a }
    my regex x { a* a }
    my $s = 'a' x $n;
    ('token' => !($s ~~ / ^ <&t> $ /), 'regex' => alike(so($s ~~ / ^ <&x> $ /), $n > 0)) };
law 'a regex called from a pattern is backtracked into, unless under :r', @n, -> $n {
    my regex as { a+ }
    my $s = 'a' x $n;
    ('plain' => alike(so($s ~~ / ^ <as> a $ /), $n > 1), ':r' => !($s ~~ / :r ^ <as> a $ /)) };

# :s
my @words = words-domain(:n(50));
my @spaces = ' ', '  ', "\t", "\n", " \n ", "\x[2003]";
my @texts = (^200).map({ my @w = (^3).map({ one-of(@words) }); (@w[0], @w[1], one-of((|@spaces, '', '-').list)) }).eager;
law 'a space in :s is white space between words', @texts, -> $a, $b, $between {
    alike(so($a ~ $between ~ $b ~~ / :s ^ $a $b $ /), $between ne '-' && $between ne '') };
law 'a space in :s is <.ws>',                     @texts, -> $a, $b, $between {
    my $s = $a ~ $between ~ $b;
    ('letters' => alike(so($s ~~ m:s/ ^ $a $b $ /), so($s ~~ / ^ $a <.ws> $b $ /)), 'next to a sign' => do {
        my $t = $a ~ $between ~ '+' ~ $between ~ $b;
        alike(so($t ~~ m:s/ ^ $a '+' $b $ /), so($t ~~ / ^ $a <.ws> '+' <.ws> $b $ /)) }) };
law 'ms// and rule are m:s// and token with :s',  @texts, -> $a, $b, $between {
    my $s = $a ~ $between ~ $b;
    my rule  r { ^ (\w+) (\w+) $ }
    my token t { :s ^ (\w+) (\w+) $ }
    ('ms' => alike(so($s ~~ ms/ ^ $a $b $ /), so($s ~~ m:s/ ^ $a $b $ /)), 'rule' => alike(so($s ~~ &r), so($s ~~ &t))) };
law 'without :s a space in a pattern is nothing', @texts, -> $a, $b, $between { alike(so($a ~ $between ~ $b ~~ / ^ $a    $b $ /), $between eq '') };
law '<.ws> matches what separates, and nothing inside a word', @texts, -> $a, $b, $between {
    my $m = $a ~ $between ~ $b ~~ / ^ $a <ws> /;
    $between eq '' ?? !$m !! ($m && same-str(~$m<ws>, $between eq '-' ?? '' !! $between)) };
my grammar Dashed { token ws { '-'* }; rule TOP { 'a' 'b' 'c' }; token plain { 'a' 'b' 'c' } }
law 'a grammar with its own ws has its own spaces', (^40).map({ ('-' x rnd(3), '-' x rnd(3), ' ' x +!rnd(4)) }).eager, -> $x, $y, $z {
    ('rule' => alike(so(Dashed.parse("a{$x}b{$y}c$z")), $z eq ''), 'token' => alike(so(Dashed.parse("a{$x}b{$y}c", :rule<plain>)), $x ~ $y eq '')) };

# Variables declared in a pattern.
law ':my in a pattern is a variable of that match', @words, -> $w {
    my regex twice { :my $seen = 0; [ \w { $seen++ } ]+ <?{ $seen == $w.chars }> }
    ('once' => so($w ~~ / ^ <&twice> $ /), 'and again' => so($w ~~ / ^ <&twice> $ /)) };
law ':my can hold what comes later',              pairs-of(@words, @words, :n(60)), -> $a, $b {
    my $m = "$a-$b-$a" ~~ / :my $first; ^ (<-[-]>+) { $first = ~$0 } '-' <-[-]>+ '-' $first $ /;
    so $m };
law ':my $*x is seen by the subrules',            (1 .. 6).list, -> $n {
    my regex so-many { a ** {$*count} }
    my regex outer { :my $*count = $n; <&so-many> b }
    ('right' => so('a' x $n ~ 'b' ~~ / ^ <&outer> $ /), 'too many' => !('a' x ($n + 1) ~ 'b' ~~ / ^ <&outer> $ /)) };
law ':constant is a constant of the pattern',     @words, -> $w {
    my token with-constant { :constant $x = 'foo'; a $x }
    ('right' => so('afoo' ~~ &with-constant), 'wrong' => alike(so('a' ~ $w ~~ / ^ <&with-constant> $ /), $w eq 'foo')) };

done-laws;
