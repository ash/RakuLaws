# Laws behind roast/S05-interpolation/regex-in-variable.t and lexicals.t
# Not covered: the tests that only a warning on standard error shows, and those that Roast marks as not settled.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @texts = strings(:n(80));
my @signs = (^120).map({ (^(1 + rnd(6))).map({ ('a', 'b', '+', '*', '.', '[', ')', '$', '\\', ' ', "'", '|', '{', '<')[rnd(14)] }).join }).eager;
my @ab = (^120).map({ (^rnd(9)).map({ <a b c>[rnd(3)] }).join }).eager;
sub span($m) { $m ?? ($m.from, $m.to) !! () }

# A variable is text.
law '$text matches that text, whatever is in it',  (|@texts, |@signs), -> $t {
    ('whole' => so($t ~~ / ^ $t $ /), 'inside' => same-str(~("<$t>" ~~ / '<' <( $t )> '>' /), $t), 'in quotes' => so($t ~~ / ^ "$t" $ /)) };
law '$text is found where .index finds it',        pairs-of(@signs, @signs.map(*.substr(0, 1)).eager), -> $s, $t {
    my $m = $s ~~ / $t /; my $i = $s.index($t);
    $i.defined ?? ($m && equal($m.from, $i)) !! !$m };
law '$text is one atom for a quantifier',          pairs-of(@signs, (1 .. 4).list, :n(80)), -> $t, $n {
    ('** n' => so($t x $n ~~ / ^ $t ** {$n} $ /), '+' => equal((('-' ~ $t x $n) ~~ / $t+ /).chars, $t.chars * $n)) };
law 'a number in a variable is its text',          ints(:n(40)), -> $n { so("<$n>" ~~ / '<' $n '>' /) };
law 'an undefined variable matches nothing',       @ab, -> $s { my Str $u; quietly !($s ~~ / $u /) && alike(so($s ~~ / [ a | $u ] /), $s.contains('a')) };
law 'a variable is read when the match comes to it', pairs-of(@ab, @ab, :n(100)), -> $a, $b {
    my $seen = '';
    alike(so("$a-$b" ~~ / ^ (<-[-]>*) { $seen = ~$0 } '-' $seen $ /), $a eq $b) };

# An array is alternatives.
law '@list matches any of its texts, whatever is in them', pairs-of(@signs, @signs, :n(150)), -> $a, $b {
    my @l = $a, $b;
    ('first' => so($a ~~ / ^ @l $ /), 'second' => so($b ~~ / ^ @l $ /), 'both' => so($b ~ $a ~~ / ^ @l ** 2 $ /), 'neither' => !("$a$b!" ~~ / ^ @l $ /)) };
law 'an array of patterns matches as any of them',  @ab, -> $s {
    my @r = rx/ a+ /, rx/ b c? /;
    ('@r' => alike(span($s ~~ / ^ @r /), span($s ~~ / ^ [ a+ || b c? ] /)), '@r+' => alike(span($s ~~ / ^ @r+ /), span($s ~~ / ^ [ a+ || b c? ]+ /))) };
law '<@list> takes the texts as patterns, @list as text', @ab, -> $s {
    my @l = 'a+', 'bc?';
    ('<@l>' => alike(span($s ~~ / ^ <@l> /), span($s ~~ / ^ [ a+ || b c? ] /)), '@l' => !($s ~~ / @l /), 'as text' => so("{$s}a+" ~~ / @l $ /)) };
law 'an empty array never matches',                @ab, -> $s { my @e; !($s ~~ / @e /) };

# Regexes by name.
law 'a regex in a lexical is called with <&name>, and captures only under another name', @ab, -> $s {
    my regex abc { a b? c? }
    my $m = $s ~~ / <&abc> /; my $n = $s ~~ / <x=&abc> /;
    ('the same' => alike(span($m), span($s ~~ / a b? c? /)), 'no capture' => !$m || equal($m.caps.elems, 0), 'capture' => !$n || same-str(~$n<x>, ~$n)) };
law 'a regex takes arguments',                     (('a', 'a'), ('a', 'b'), ('c', 'c'), ('c', 'b'), |pairs-of(@ab, <a b ab bc>.list, :n(150))).List, -> $s, $t {
    my regex the($x) { $x }
    my regex many($x, :$n = 1) { [ $x ] ** {$n} }
    ('( )' => alike(span($s ~~ / <&the($t)> /), span($s ~~ / $t /)), ': ' => alike(span($s ~~ / <&the: $t> /), span($s ~~ / $t /)),
     'named' => alike(span($s ~~ / <&many($t, :n(2))> /), span($s ~~ / $($t x 2) /))) };

# Compiled on its own, so that an implementation without the form still runs the file.
law 'a regex with arguments captures under another name', pairs-of(@ab, <a b ab>.list, :n(12)), -> $s, $t {
    use MONKEY-SEE-NO-EVAL;
    my regex the($x) { $x }
    alike(span(EVAL '$s ~~ / <c=&the($t)> /'), span($s ~~ / $t /)) };

# Text from outside does not run code.
my @code = '{ 1 }', '<{ 1 }>', '<?{ 1 }>', '<!{ 1 }>', '"{ 1 }"', '"$_"', '$(1)', ':my $x = { 1 };', '<alpha(1)>';
law 'code in a text used as a pattern is refused', @code, -> $c { throws-a({ 'a' ~~ / <$c> / }, X::SecurityPolicy) };
law 'a pattern in a text is not looked into again', @ab, -> $s { my $i = 'a+'; my $v = '"a+"'; alike(so("{$s}a+" ~~ / <$v> /), True) && alike(so($s ~~ / <$v> /), False) };

law 'and so is what reads a dynamic variable, calls a routine, or takes an alias of code', ('"foo @*ARGS[] bar"', '"foo %*ENV{} bar"', '"foo &infix:<+>() "', '<foo=!{ 1 }>', '<foo=?{ 1 }>', '<foo={ 1 }>', '"$x:(1)"', '<::(1)>'), -> $c { throws-a({ 'a' ~~ / <$c> / }, X::SecurityPolicy) };
law 'and a name looked up when the pattern runs', ('<IO::(1)>', '<::IO::(1)>', '<::(1)::File>', '<::("alpha")>', '<::IO::("File")>'), -> $c { throws-a({ 'a' ~~ / <$c> / }) };
law 'a hash in a pattern is refused', ('my %var; /%var/', 'my %var; m/%var/', 'my %h = a => 1; rx/ %h /', 'my $x = { a => 1 }; "a" ~~ m/$x/', 'my $x := { a => 1 }; "a" ~~ m/$x/', 'my %h = a => 1; my $x = %h; "a" ~~ m/ b $x | a $x /'), -> $code { use MONKEY-SEE-NO-EVAL; throws-a({ EVAL $code }, X::Syntax::Reserved) };

done-laws;
