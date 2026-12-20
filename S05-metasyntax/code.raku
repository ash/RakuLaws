# Laws behind roast/S05-metasyntax/assertions.t, interpolating-closure.t, litvar.t and angle-brackets.t
# Not covered: the forms of angle-brackets.t that Roast skips for the reference implementation (<test()>, <&foo()>, <*abc>, <~~0>).
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

my @ab = (^120).map({ (^rnd(9)).map({ <a b c>[rnd(3)] }).join }).eager;

# Code that decides.
law '<?{ }> goes on when the code is true, <!{ }> when it is false', (^120).map({ rnd(400) }).eager, -> $n {
    ('?' => alike(so(~$n ~~ / ^ (\d+) <?{ $0 < 256 }> $ /), $n < 256), '!' => alike(so(~$n ~~ / ^ (\d+) <!{ $0 < 256 }> $ /), $n >= 256)) };
law 'an assertion takes no text',                 @ab, -> $s { my $m = $s ~~ / <?{ True }> /; $m && equal($m.chars, 0) && !($s ~~ / <?{ False }> /) };
law 'a failed assertion goes back for another way', pairs-of((1 .. 9).list, (1 .. 5).list, :n(45)), -> $n, $d {
    my $m = 'a' x $n ~~ / ^ a+ <?{ $/.chars %% $d }> /;
    $n >= $d ?? ($m && equal($m.chars, $n - $n % $d)) !! !$m };

law '$¢ in a block is the match so far',         (0 .. 6).list, -> $n {
    my $at; my $s = 'a' x $n ~ 'b';
    $s ~~ / ^ a* { $at = $¢.pos } b /;
    equal($at, $n) };

# Code and variables that give a pattern.
my @sources = 'a+', 'a b', '[ a | b ]+', '<[ab]>+ c', 'a ** 2', '. $', '^ .', "'ab'", 'a || b c', '\w+ a';
my @compiled = EVAL '[' ~ @sources.map({ "rx/ $_ /" }).join(', ') ~ ']';
my @cases = (^250).map({ my $i = rnd(+@sources); ($i, one-of(@ab)) }).eager;
sub span($m) { $m ?? ($m.from, $m.to) !! () }
{
    # 'a b' written with a space warns that the space means nothing.
    CONTROL { when CX::Warn { .resume } }
    law '<{ code }> and <$string> match as the pattern written there', @cases.head(60).eager, -> $number, $s {
        my $source = @sources[$number]; my $want = span($s ~~ @compiled[$number]);
        ('<{ }>' => alike(span($s ~~ / <{ $source }> /), $want), '<$string>' => alike(span($s ~~ / <$source> /), $want)) };
}
law '<$regex>, $regex, <{ $regex }> and ~~ $regex are the same', @cases, -> $number, $s {
    my $r = @compiled[$number]; my $want = span($s ~~ $r);
    ('<$r>' => alike(span($s ~~ / <$r> /), $want), '$r' => alike(span($s ~~ / $r /), $want), '<{ }>' => alike(span($s ~~ / <{ $r }> /), $want),
     '.match' => alike(span($s.match($r)), $want)) };
my %named = EVAL '(' ~ <alpha digit upper lower punct space alnum xdigit>.map({ "$_ => rx/ <.$_> /" }).join(', ') ~ ').hash';
law '<::($name)> calls the subrule of that name', pairs-of(<alpha digit upper lower punct space alnum xdigit>.list, strings(:n(40)), :n(150)), -> $name, $s {
    alike(span($s ~~ / <::($name)> /), span($s ~~ %named{$name})) };
law '$( ) gives the text to match',               pairs-of(@ab, @ab.map(*.substr(0, 2)).eager), -> $s, $t {
    ('$( )' => alike(span($s ~~ / $($t.flip) /), (do { my $at = $s.index($t.flip); $at.defined ?? ($at, $at + $t.chars) !! () })), 'of $_' => do { given $s { $_ eq '' || same-str(~($_ ~~ / $( .substr(0, 1) ) /), $s.substr(0, 1)) } }) };
law '@( ) gives the alternatives',                @ab, -> $s { alike(span($s ~~ / ^ @(<a bc>)+ /), span($s ~~ / ^ [ a | bc ]+ /)) };

# < words > .
law '< a ab abc > is the longest of the words',   @ab, -> $s {
    alike(span($s ~~ / < a ab abc > /), span($s ~~ / [ a | ab | abc ] /)) };
law 'a name with a hyphen or an apostrophe is one name', @ab, -> $s {
    my regex a-b { ab }
    my regex a'b { ab }
    ('-' => alike(so($s ~~ / <a-b> /), $s.contains('ab')), "'" => alike(so($s ~~ / <a'b> /), $s.contains('ab'))) };
law 'a name nobody has declared is an error',     <nosuchrule no-such-rule test aa>.list, -> $name { throws-a({ EVAL "'aa' ~~ / <$name> /" }) };

law 'a block in a string that is the pattern runs each time the match passes it', (0 .. 5).list, -> $n { our $law-count = 0; my $s = '{ $OUR::law-count++ } .'; my $once = so 'abc' ~~ /<$s>/; my $first = $law-count; 'abcdefg' ~~ /^ <$s> ** {$n} /; ('matches' => $once, 'once' => equal($first, 1), 'then' => $law-count - $first >= $n) };

done-laws;
