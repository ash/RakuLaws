# Laws behind roast/S05-metasyntax/single-quotes.t, delimiters.t, unknown.t, changed.t and the syntax tests of regex.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

my @ascii = (33 .. 126).map(*.chr).eager;
my @signs = @ascii.grep({ $_ !~~ / \w / }).eager;

# Characters.
law 'a letter, a digit and _ match themselves',    @ascii.grep({ $_ ~~ / \w / }).eager, -> $c {
    my $r = EVAL "rx/ ^ $c \$ /"; @ascii.grep({ $_ ~~ $r }).List eqv ($c,) };
law 'any other sign does when it has a backslash', @signs, -> $c {
    my $r = EVAL "rx/ ^ \\$c \$ /"; @ascii.grep({ $_ ~~ $r }).List eqv ($c,) };
law 'and when it is quoted',                       @signs.grep(none("'", '\\', '"')).eager, -> $c {
    ("' '" => so($c ~~ / ^ <{ "'$c'" }> $ /), '" "' => $c eq any(<$ @ { } & %>) || so($c ~~ / ^ <{ "\"$c\"" }> $ /), '｢ ｣' => so($c ~~ / ^ <{ "｢$c｣" }> $ /)) };
law 'a sign with no meaning in a pattern is an error', <! ; , - = % _+>.list.head(5), -> $c {
    throws-a({ EVAL "/ a $c /" }) };
law 'a backslash before a letter with no meaning is an error', <a g i j k l m p q y>.list, -> $c { throws-a({ EVAL "/ \\$c /" }) };
law 'what other languages write is refused by name', ('\A', '\Z', '\z', '\b', '\B').list, -> $c { throws-a({ EVAL "/ $c /" }, X::Obsolete) };
law 'an empty pattern is an error',                ('rx/ /', '"a" ~~ m/ /', 'my $_ = "a"; s[] = "b"', 'rx/ a | | /', 'rx/ [ ] /').head(3).list, -> $code {
    throws-a({ EVAL $code }, X::Syntax::Regex::NullRegex) };

# Quotes.
my @quotes = ("'", "'"), ('"', '"'), ('‘', '’'), ('‚', '’'), ('‚', '‘'), ('“', '”'), ('„', '”'), ('｢', '｣');
my @texts = words-domain(:n(12));
law 'every kind of quotes holds a text with its spaces', pairs-of((^@quotes).list, @texts, :n(40)), -> $q, $w {
    my ($open, $close) = @quotes[$q].list;
    my $r = EVAL "rx/ ^ a $open$w  -$close ** 2 b \$ /";
    ('spaces count' => so("a{$w}  -{$w}  -b" ~~ $r), 'and must be there' => !("a{$w}-{$w}-b" ~~ $r), 'the count is for all of it' => !("a{$w}  --b" ~~ $r)) };
law 'a word of letters is as many atoms',          pairs-of(@texts.grep(*.chars > 1).eager, (2 .. 4).list, :n(20)), -> $w, $n {
    my $r = EVAL "rx/ ^ $w ** $n \$ /"; my $q = EVAL "rx/ ^ '$w' ** $n \$ /";
    my $last = $w.substr(0, *-1) ~ $w.substr(*-1) x $n;
    ('letters' => so($last ~~ $r), 'quoted' => so($w x $n ~~ $q)) };

# Delimiters.
my @delimiters = < ^ ° ! " § $ % @ € & / = ? ` * + ~ ; , . | >;
law 'a pattern may stand between any two of the same sign', @delimiters, -> $d {
    my $x = 'abc';
    ('m' => so(EVAL "\$x ~~ m{$d}b{$d}"), 'no match' => !(EVAL "\$x ~~ m{$d}d{$d}"), 's' => same-str((EVAL "my \$y = \$x; \$y ~~ s{$d}a{$d}b{$d}; \$y"), 'bbc')) };
law 'or between brackets',                         ('()', '[]', '{}', '<>', '«»', '「」', '（）'), -> $pair {
    my ($a, $b) = $pair.comb; my $x = 'abc';
    ('m' => so(EVAL "\$x ~~ m $a b $b"), 'rx' => so($x ~~ EVAL "rx $a b $b"), 's' => same-str((EVAL "my \$y = \$x; \$y ~~ s $a b $b = 'x'; \$y"), 'axc')) };

# What kind of thing a pattern is.
law 'rx and / / give a Regex, m gives the match',  @texts, -> $w {
    given $w { my $r = / . /; my $x = rx/ . /; my $m = m/ . /;
        ('/ /' => $r ~~ Regex, 'rx' => $x ~~ Regex, 'm' => $m ~~ Match && same-str(~$m, $w.substr(0, 1)), 'regex { }' => regex { . } ~~ Regex,
         'token { }' => token { . } ~~ Regex, 'a regex is code' => $r ~~ Code) } };
law 'an undefined value does not match',           (Any, Int, Str, Mu).head(2).list, -> $type { !(quietly $type ~~ / 'no such text' /) };

done-laws;
