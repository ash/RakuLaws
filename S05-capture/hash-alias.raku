# Laws behind roast/S05-capture/hash.t: hash aliases, %<x>= and %x= .
# Raku++ has them; Rakudo does not compile them ("Missing quantifier on the left argument of %"), so there every law here is broken.
# Not covered: the tests that put <?spaces> before (\S+), which can never match; what an alias of a bracketed subrule holds and what a
# subrule inside the repeated group leaves outside it; and a hash put into a pattern, (%aca), which is reserved in both.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# A routine that matches a string against the pattern and gives the match.
sub matcher($pattern) { EVAL 'my regex two {..}; my regex spaces { @<spaces>=[\s+] }; -> $s { $s ~~ m/' ~ $pattern ~ '/; $/ }' }
# A hash with these keys and no other, none of which has a value.
sub only-keys(Mu $h, @keys) { my @want = @keys.map(~*).unique.sort; ('a Hash' => $h ~~ Associative && $h !~~ Match, 'keys' => alike($h.keys.sort.List, @want.List), 'no values' => equal($h.values.grep(*.defined).elems, 0)) }

# Gaps and words in turn; the first is that of the Roast file, '  a b' and a tab and 'c'.
my @parts = (('  ', 'a', ' ', 'b', "\t", 'c'), |(^60).map({ (^(1 + rnd(5))).map({ |((' ', '  ', "\t", " \t")[rnd(4)], <a b c bc def>[rnd(5)]) }).eager.List })).map(*.item).eager;
my @several = @parts.grep(*.elems > 2).eager;
sub gaps(@p) { @p[0, 2 ... *].head(@p div 2).List }
sub words(@p) { @p[1, 3 ... *].head(@p div 2).List }
sub joined(@p) { (gaps(@p) Z~ words(@p)).List }
# Strings of pairs of letters, no first letter and no second letter twice; Roast has 'bc' and 'bcxy'.
my @twos = ('bcxy', 'bc', |(^40).map({ my @a = <b x e g>.pick(1 + rnd(4)); my @b = <c y f h>.pick(+@a); (@a Z~ @b).join }).eager).eager;

law '%<x>=( )+ is a hash with the texts that matched as its keys', @parts, -> @p { only-keys(matcher('%<chars>=( \s+ \S+ )+')(@p.join)<chars>, joined(@p)) };
law '%<x>=( ) without a quantifier has one key', @parts, -> @p { only-keys(matcher('%<chars>=( \s+ \S+ )')(@p.join)<chars>, joined(@p).head(1)) };
law 'two hash aliases share out the repetitions', @several, -> @p { my $m = matcher('%<first>=( \s+ \S+ )+ %<last>=( \s+ \S+)+')(@p.join); my @all = joined(@p); |only-keys($m<first>, @all.head(*-1)), |only-keys($m<last>, @all.tail(1)) };
law 'a capture inside the group is the key', @twos, -> $t { only-keys(matcher('^ a  %<foo>=(.(.))+ d $')("a{$t}d")<foo>, $t.comb(2).map(*.substr(1))) };
law 'also without a quantifier', @twos, -> $t { only-keys(matcher('^ a  %<foo>=(.(.))')("a{$t}d")<foo>, ($t.substr(1, 1),)) };
law 'of two captures inside the group the first is the key and the second the value', @twos, -> $t { my $h = matcher('^ a  %<foo>=((.)(.))+ d $')("a{$t}d")<foo>; alike($h.keys.sort.map({ $_ => ~$h{$_} }).List, $t.comb(2).sort.map({ .substr(0, 1) => .substr(1) }).List) };
law 'and without a quantifier', @twos, -> $t { my $h = matcher('^ a  %<foo>=((.)(.))')("a{$t}d")<foo>; alike($h.keys.map({ $_ => ~$h{$_} }).List, ($t.substr(0, 1) => $t.substr(1, 1),)) };
law 'a subrule in an aliased group in brackets is captured under its own name', @twos, -> $t { same-str(~matcher('^ a  %<foo>=[<two>]')("a{$t}d")<two>, $t.substr(0, 2)) };
law 'a hash alias in the group of another: the words outside, the gaps under the inner name', @parts, -> @p { my $m = matcher('%<chars>=( %<spaces>=[\s+] (\S+))+')(@p.join); |only-keys($m<chars>, words(@p)), |only-keys($m<spaces>, gaps(@p)) };
law 'a subrule in the group does not become a key', @parts, -> @p { only-keys(matcher('%<chars>=( <spaces> (\S+))+')(@p.join)<chars>, words(@p)) };
law '%x= puts the keys into a variable, declared with our or my', @twos, -> $t { my ($ours, $mine) = ('our %foo; %foo = ();', 'my %foo;').map({ EVAL $_ ~ ' -> $s { $s ~~ m/^ a  %foo=(.(.))+  d $/; %foo }' }); my @keys = $t.comb(2).map(*.substr(1)); |only-keys($ours("a{$t}d"), @keys), |only-keys($mine("a{$t}d"), @keys) };
law 'with :i the keys are as in the text', ('Gattaca', 'GATTACA', 'acgt', 'TtAa', |(^20).map({ (^(1 + rnd(8))).map({ <A a C c G g T t>[rnd(8)] }).join }).eager), -> $s { only-keys((EVAL 'my %bases; -> $s { $s ~~ m:i/ %bases=(A|C|G|T)+ /; %bases }')($s), $s.comb) };

done-laws;
