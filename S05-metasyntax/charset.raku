# Laws behind roast/S05-metasyntax/charset.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

my @chars = flat (32 .. 126).map(*.chr), "\t", "\n", <é É ß λ Ж 日 ½ ٣ €>, "\x[A0]", "\x[2003]";
sub matched($r) { @chars.grep({ $_ ~~ $r }).join }
# Patterns from their sources, compiled together.
sub compiled(@sources) { (EVAL '[' ~ @sources.map({ "rx/ $_ /, " }).join ~ ']').List }

# Some of the letters a to j as a class, runs of them as ranges: the class, and the letters.
sub class {
    my @in = ('a' .. 'j').grep({ rnd(5) < 2 }).eager;
    @in = 'e', unless @in;
    my @runs; my $i = 0;
    while $i < @in {
        my $j = $i;
        $j++ while $j < @in.end && @in[$j + 1].ord == @in[$j].ord + 1;
        @runs.push: $j > $i ?? "@in[$i]..@in[$j]" !! @in[$i];
        $i = $j + 1;
    }
    ("[@runs.join(' ')]", @in.join)
}
my @sums = (^60).map({
    my @p = (^(1 + rnd(4))).map({ (('+', '-')[rnd(2)], |class()) }).eager;
    my $set = @p[0][0] eq '-' ?? @chars (-) @p[0][2].comb !! @p[0][2].comb.Set;
    for @p.skip { $set = .[0] eq '+' ?? $set (|) .[2].comb !! $set (-) .[2].comb }
    ('<' ~ @p.map({ .[0] ~ .[1] }).join(' ') ~ '>', @chars.grep({ $_ (elem) $set }).join)
}).eager;
my @compiled = compiled(@sums.map(*[0]).eager);
law 'classes are added with + and taken away with -, from left to right', (^@sums).map({ ($_, @sums[$_][0]) }).eager, -> $number, $class {
    same-str(matched(@compiled[$number]), @sums[$number][1]) };
my @two = (^30).map({ my $a = class(); my $b = class(); ($a[0], $b[0]) }).eager;
my @sum = compiled(@two.map({ "<$_[0]+$_[1]>" }).eager); my @turned = compiled(@two.map({ "<$_[1]+$_[0]>" }).eager); my @either = compiled(@two.map({ "[ <$_[0]> | <$_[1]> ]" }).eager);
law 'a + b is b + a, and a | b', (^@two).map({ ($_, |@two[$_]) }).eager, -> $number, $a, $b {
    ('b + a' => same-str(matched(@sum[$number]), matched(@turned[$number])), 'a | b' => same-str(matched(@sum[$number]), matched(@either[$number]))) };
my @in = compiled(@two.map({ "<+$_[0]>" }).eager); my @out = compiled(@two.map({ "<-$_[0]>" }).eager);
law 'a class and its opposite share out the characters', (^@two).map({ ($_, @two[$_][0]) }).eager, -> $number, $class {
    my $in = matched(@in[$number]); my $out = matched(@out[$number]);
    ('none in both' => !($in.comb (&) $out.comb), 'all in one' => equal($in.chars + $out.chars, +@chars)) };

my @word = @chars.grep({ .ord < 127 && $_ ~~ / \w / }).eager;
my @ends = pairs-of(@word, @word, :n(40)).map({ .[0].ord <= .[1].ord ?? $_ !! .reverse.List }).eager;
my @range = compiled(@ends.map({ "<[$_[0]..$_[1]]>" }).eager); my @hex = compiled(@ends.map({ "<[\\x{ .[0].ord.base(16) }..\\x{ .[1].ord.base(16) }]>" }).eager);
law 'a range holds what has its code between the ends', (^@ends).map({ ($_, |@ends[$_]) }).eager, -> $number, $from, $to {
    my $want = @chars.grep({ $from.ord <= .ord <= $to.ord }).join;
    ('letters' => same-str(matched(@range[$number]), $want), '\x' => same-str(matched(@hex[$number]), $want)) };
law 'a range the wrong way round is an error', pairs-of(('a' .. 'f').list, (1 .. 6).list, :n(10)), -> $c, $k {
    throws-a({ EVAL "/ <[{ ($c.ord + $k).chr }..$c]> /" }) };
my @quoted = '[', ']', '\\', '#', '-', '.', '"', "'", '{', '}', '<', '>', '+', '*', '/';
my @is = compiled(@quoted.map({ '<[\\' ~ $_ ~ ']>' }).eager); my @is-not = compiled(@quoted.map({ '<-[\\' ~ $_ ~ ']>' }).eager);
law 'a character quoted with a backslash is that character', (^@quoted).map({ ($_, @quoted[$_]) }).eager, -> $number, $c {
    ('in a class' => same-str(matched(@is[$number]), $c), 'not in a class' => equal(matched(@is-not[$number]).chars, @chars - 1)) };

# Backslash classes inside brackets.
my @both = (rx/ <[\w]> /, rx/ \w /, 'w'), (rx/ <[\d]> /, rx/ \d /, 'd'), (rx/ <[\s]> /, rx/ \s /, 's'), (rx/ <[\h]> /, rx/ \h /, 'h'),
    (rx/ <[\v]> /, rx/ \v /, 'v'), (rx/ <[\W]> /, rx/ \W /, 'W'), (rx/ <[\D]> /, rx/ \D /, 'D'), (rx/ <[\S]> /, rx/ \S /, 'S'), (rx/ <[\N]> /, rx/ \N /, 'N');
law 'a backslash class means the same inside brackets', (^@both).list, -> $i { same-str(matched(@both[$i][0]), matched(@both[$i][1])) };
law 'the capital letter is the opposite class', @chars, -> $c {
    ('w' => so($c ~~ / \w /) != so($c ~~ / \W /), 'd' => so($c ~~ / \d /) != so($c ~~ / \D /), 's' => so($c ~~ / \s /) != so($c ~~ / \S /),
     'h' => so($c ~~ / \h /) != so($c ~~ / \H /), 'v' => so($c ~~ / \v /) != so($c ~~ / \V /)) };
law 'classes with backslash classes added and taken away', @chars, -> $c {
    ('w-d' => alike(so($c ~~ / <[\w]-[\d]> /), so($c ~~ / \w /) && !so($c ~~ / \d /)), 'w-D' => alike(so($c ~~ / <[\w]-[\D]> /), so($c ~~ / \w /) && so($c ~~ / \d /)),
     'w-[a\d]' => alike(so($c ~~ / <[\w]-[a\d]> /), so($c ~~ / \w /) && $c ne 'a' && !so($c ~~ / \d /)), '-[\s\d]' => alike(so($c ~~ / <-[\s\d]> /), !so($c ~~ / \s /) && !so($c ~~ / \d /)),
     '[.]+[\S]' => alike(so($c ~~ / <[.] + [\S]> /), so($c ~~ / \S /))) };
law 'named classes added and taken away', @chars, -> $c {
    ('alpha-vowels' => alike(so($c ~~ / <+alpha-[aeiou]> /), so($c ~~ / <alpha> /) && !$c.contains(any <a e i o u>)),
     'alpha+digit' => alike(so($c ~~ / <+alpha+digit> /), so($c ~~ / <alnum> /)), '-alpha' => alike(so($c ~~ / <-alpha> /), !so($c ~~ / <alpha> /)),
     'xdigit-digit' => alike(so($c ~~ / <+xdigit - digit> /), so($c ~~ / <xdigit> /) && !so($c ~~ / <digit> /))) };
law 'a class with no characters never matches', @chars, -> $c { ('[]' => !($c ~~ / <[]> /), '[a]-[a]' => !($c ~~ / <[a]-[a]> /), '[a..z]-[\w]' => !($c ~~ / <[a..z]-[\w]> /)) };
law 'white space and comments in a class are nothing', @chars, -> $c {
    alike(so($c ~~ / <[ a b ] #`(and) + [ c ]> /), so($c ~~ / <[abc]> /)) };

# Classes as assertions.
law '<?[ ]> and <![ ]> look at the next character and take nothing', pairs-of(@chars, @chars, :n(200)), -> $a, $b {
    my $s = $a ~ 'x' ~ $b;
    ('?' => alike(($s ~~ / ^ <?[\s a..m]> . /) ?? 1 !! 0, +so($a ~~ / <[\s a..m]> /)), '!' => alike(($s ~~ / ^ <![\s a..m]> . /) ?? 1 !! 0, +!so($a ~~ / <[\s a..m]> /)),
     '?-' => alike(so($s ~~ / ^ <?-[\s a..m]> /), so($s ~~ / ^ <![\s a..m]> /)), 'width' => equal(($s ~~ / <?[\S \s]> /).chars, 0)) };
law 'at the end <![ ]> holds and <?[ ]> does not', @chars, -> $c {
    so($c ~~ / ^ . <![\S \s]> /) && !($c ~~ / ^ . <?[\S \s]> /) };
law 'at the end <?-[ ]> does not hold either: there is no character outside the class', @chars, -> $c { !($c ~~ / ^ . <?-[a]> /) };
law '<name=[ ]> captures under the name', (^80).map({ (^rnd(8)).map({ <f o b a r>[rnd(5)] }).join }).eager, -> $s {
    my $m = $s ~~ / ^ <x=[fo]>* <y=-[fo]>* /;
    ('in' => same-str($m<x>.map(~*).join, ~($s ~~ / ^ <[fo]>* /)), 'out' => same-str($m<x>.join ~ $m<y>.join, ~$m)) };

law '<name=[ ]> takes any character in the class', <fo +* ?+ *. %&>.list, -> $set {
    my $r = EVAL "rx/ ^ <x=[$set]>+ \$ /";
    so $set.flip ~~ $r };

done-laws;
