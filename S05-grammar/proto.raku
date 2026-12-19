# Laws behind roast/S05-grammar/protoregex.t and protos.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

my grammar Operators {
    token TOP { <op>+ }
    proto token op {*}
    token op:sym<+>     { <sym> }
    token op:sym<++>    { <sym> }
    token op:sym<+=>    { <sym> }
    token op:sym<=>     { <sym> }
    token op:sym<==>    { <sym> }
    token op:sym<word>  { 'eq' | 'equal' }
}
my @symbols = '+', '++', '+=', '=', '==', 'eq', 'equal';
my @source = (^200).map({ (^(1 + rnd(6))).map({ one-of(@symbols) }).join }).eager;
# The longest symbol each time.
sub longest-first($s) {
    my @out; my $at = 0;
    while $at < $s.chars { my $t = @symbols.grep({ $s.substr($at).starts-with($_) }).max(*.chars); @out.push: $t; $at += $t.chars }
    @out.List
}
law 'a proto takes the longest candidate at each step', @source, -> $s {
    my $m = Operators.parse($s);
    $m && alike($m<op>.map(~*).List, longest-first($s)) };
law 'the capture has the name of the proto, not of the candidate', @source.head(40), -> $s { alike(Operators.parse($s).hash.keys.List, ('op',)) };
law 'a proto with no candidate that fits does not match', ('', '-', 'e', 'e+', ' +'), -> $s { !Operators.parse($s) };

# An action for each candidate.
my class Names { method op:sym<+>($/) { make 'plus' }; method op:sym<++>($/) { make 'inc' }; method op:sym<word>($/) { make "word $/" } }
law 'the action with the name of the candidate is called', @source, -> $s {
    my %name = '+' => 'plus', '++' => 'inc', 'eq' => 'word eq', 'equal' => 'word equal';
    alike(Operators.parse($s, :actions(Names))<op>.map({ .made // 'none' }).List, longest-first($s).map({ %name{$_} // 'none' }).List) };

# <sym> is the text between the brackets, for any text.
law '<sym> matches the name of the candidate', ('foo', 'a-b', 'x1', '*', '**', '->', 'if', 'é'), -> $sym {
    my $g = EVAL "grammar \{ proto token t \{*\}; token t:sym«$sym» \{ <sym> \} \}";
    ('itself' => so($g.parse($sym, :rule<t>)), 'other' => !$g.parse($sym ~ 'x', :rule<t>)) };
law 'the name of a candidate may stand in << >>', ('=', '+', '-', 'if'), -> $sym {
    my $g = EVAL "grammar \{ proto token t \{*\}; token t:sym<<$sym>> \{ <sym> \} \}";
    ('itself' => so($g.parse($sym, :rule<t>)), 'other' => !$g.parse($sym ~ 'x', :rule<t>)) };
law 'a candidate added in a child joins those of the parent', <+ ++ ! equal>.list, -> $s {
    my grammar More is Operators { token op:sym<!> { <sym> } }
    ('child' => so More.parse($s), 'parent' => alike(so(Operators.parse($s)), $s ne '!')) };
law '<sym> anywhere else is an error', ('/ <sym> /', 'grammar { token TOP { <sym> } }', 'grammar { rule TOP { <sym> } }', 'grammar { regex TOP { <sym> } }'), -> $code { throws-a({ EVAL $code }) };

# Which candidate wins, when the candidates are patterns.
my grammar LTM {
    proto token number {*}
    token number:sym<int>  { \d+ }
    token number:sym<rat>  { \d+ '.' \d+ }
    token number:sym<num>  { \d+ [ '.' \d+ ]? <[eE]> \d+ }
    token number:sym<hex>  { '0x' <xdigit>+ }
}
law 'the candidate that can match most is chosen by what it could match', (^150).map({
    my $i = rnd(1000); (($i, 'int'), ("{$i}.{ rnd(100) }", 'rat'), ("{$i}e{ rnd(9) }", 'num'), ("{$i}.5E{ rnd(9) }", 'num'), ('0x' ~ $i.base(16), 'hex'))[rnd(5)] }).eager, -> $text, $kind {
    my class Kinds { method number:sym<int>($/) { make 'int' }; method number:sym<rat>($/) { make 'rat' }; method number:sym<num>($/) { make 'num' }; method number:sym<hex>($/) { make 'hex' } }
    my $m = LTM.subparse("$text;", :rule<number>, :actions(Kinds));
    ('text' => same-str(~$m, $text), 'candidate' => same-str($m.made, $kind)) };

done-laws;
