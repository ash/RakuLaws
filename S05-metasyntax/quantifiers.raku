# Laws behind roast/S05-metasyntax/repeat.t and the quantifier tests of regex.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

my @n = (0 .. 9).list;
my @counts = pairs-of(@n, @n, :n(100));

# ** with a number.
law 'x ** n matches n of them, when there are so many', @counts, -> $have, $n {
    my $m = 'ab' x $have ~~ / 'ab' ** {$n} /;
    $n <= $have ?? ($m && same-str(~$m, 'ab' x $n)) !! !$m };
law 'x ** n is x written n times', (1 .. 6).list, -> $n {
    my $counted = EVAL "rx/ ^ [a||b] ** $n \$ /"; my $written = EVAL "rx/ ^ { '[a||b] ' x $n } \$ /";
    ('ab' x 4).comb.produce(&[~]).map({ so($_ ~~ $counted) }).List eqv ('ab' x 4).comb.produce(&[~]).map({ so($_ ~~ $written) }).List };

# ** with a range: the most there are, up to the maximum; **? the least.
my @ranges = (^160).map({ my $min = rnd(6); (rnd(9), $min, $min + rnd(5)) }).eager;
law 'x ** min..max takes as many as it can', @ranges, -> $have, $min, $max {
    my $m = 'a' x $have ~~ / ^ a ** {$min .. $max} /;
    $have >= $min ?? ($m && equal($m.chars, $have min $max)) !! !$m };
law 'x **? min..max takes as few as it can', @ranges, -> $have, $min, $max {
    my $m = 'a' x $have ~~ / ^ a **? {$min .. $max} /;
    $have >= $min ?? ($m && equal($m.chars, $min)) !! !$m };
law 'a frugal quantifier takes more when it has to', @ranges, -> $have, $min, $max {
    alike(so('a' x $have ~~ / ^ a **? {$min .. $max} $ /), $min <= $have <= $max) };
law 'an end of the range may be left out with ^', @ranges.grep({ .[1] + 1 < .[2] }).eager, -> $have, $min, $max {
    sub taken($m) { $m ?? $m.chars !! Nil }
    my $s = 'a' x $have;
    ('..^' => alike(taken($s ~~ / ^ a ** {$min ..^ $max} /), taken($s ~~ / ^ a ** {$min .. $max - 1} /)),
     '^..' => alike(taken($s ~~ / ^ a ** {$min ^.. $max} /), taken($s ~~ / ^ a ** {$min + 1 .. $max} /)),
     '^..^' => alike(taken($s ~~ / ^ a ** {$min ^..^ $max} /), taken($s ~~ / ^ a ** {$min + 1 .. $max - 1} /))) };
law 'x ** n..* has no upper end', @counts, -> $have, $n {
    my $m = 'a' x $have ~~ / ^ a ** {$n .. *} /;
    $n <= $have ?? ($m && equal($m.chars, $have)) !! !$m };
law 'a negative count is 0', pairs-of(@n, (1 .. 9).list, :n(40)), -> $have, $k {
    ('number' => equal(('a' x $have ~~ / a ** {-$k} /).chars, 0), 'range' => equal(('a' x $have ~~ / a ** {-$k - 2 .. -$k} /).chars, 0),
     'range up to 2' => equal(('a' x $have ~~ / a ** {-$k .. 2} /).chars, $have min 2)) };
law 'the quantifiers * + ? are ranges', @n, -> $have {
    my $s = 'a' x $have ~ 'b';
    sub taken($m) { $m ?? $m.chars !! Nil }
    ('*' => alike(taken($s ~~ / ^ a* /), taken($s ~~ / ^ a ** 0..* /)), '+' => alike(taken($s ~~ / ^ a+ /), taken($s ~~ / ^ a ** 1..* /)),
     '?' => alike(taken($s ~~ / ^ a? /), taken($s ~~ / ^ a ** 0..1 /)), '*?' => alike(taken($s ~~ / ^ a*? /), 0),
     '+?' => alike(taken($s ~~ / ^ a+? /), taken($s ~~ / ^ a ** 1 /)), '*? b' => equal(($s ~~ / a*? b /).chars, $have + 1)) };

# Greedy and frugal quantifiers try the same ways of matching in another order.
my @patterns = 'x || xx || y', 'x || xy', 'xx || x', 'x || y', 'xy || y || x', '. || xx';
my @counted = '1..2', '1..3', '2..3', '2..4', '0..2';
my @forms = pairs-of(@patterns, @counted, :n(24)).eager;
my @greedy = EVAL '[' ~ @forms.map({ "rx/ ^ [ $_[0].subst(/\w+/, { "'$_'" }, :g) ] ** $_[1] \$ /" }).join(', ') ~ ']';
my @frugal = EVAL '[' ~ @forms.map({ "rx/ ^ [ $_[0].subst(/\w+/, { "'$_'" }, :g) ] **? $_[1] \$ /" }).join(', ') ~ ']';
my @xy = (^60).map({ (^rnd(7)).map({ <x x y>[rnd(3)] }).join }).eager;
law '** and **? accept the same whole strings', (^400).map({ my $i = rnd(+@forms); ($i, @forms[$i].join(' ** '), one-of(@xy)) }).eager, -> $number, $pattern, $string {
    alike(so($string ~~ @frugal[$number]), so($string ~~ @greedy[$number])) };
law 'backtracking into a capture keeps the count of its quantifier', pairs-of((1 .. 4).list, (1 .. 12).list, :n(48)), -> $n, $have {
    my $m = 'a' x $have ~ 'b' ~~ / ^ a*? (a ** {$n})+ b /;
    $have >= $n ?? ($m && alike($m[0].map(*.chars).List, ($n xx $have div $n).List)) !! !$m };

# What cannot be a count.
my @bad = 'Inf', 'NaN', '"meow"', '"x" .. "y"', 'NaN .. 42', '42 .. NaN', '5 .. 4', '4 ^..^ 5', '4 ^.. 4', '5 ..^ 5', 'Inf .. Inf';
law 'a count that is no number, has no end, or is an empty range is an error', @bad, -> $code {
    my $count = EVAL $code;
    ('**' => throws-a({ 'xxxxx' ~~ / x ** {$count} / }, X::Syntax::Regex::QuantifierValue),
     '**?' => throws-a({ 'xxxxx' ~~ / x **? {$count} / }, X::Syntax::Regex::QuantifierValue)) };
law 'an empty range is an error when it is compiled', pairs-of((1 .. 9).list, (1 .. 9).list, :n(12)), -> $a, $k {
    throws-a({ EVAL "/ x ** {$a + $k}..$a /" }, X::Syntax::Regex::QuantifierValue) };
law 'a quantifier needs something to repeat', ('*', '+', '?', '** 2', 'a+ +', 'a* *', 'a | +'), -> $code {
    throws-a({ EVAL "/ $code /" }, X::Syntax::Regex::SolitaryQuantifier) };
law 'a block or an assertion cannot be repeated', pairs-of(('{ }', '<?{ 1 }>', '<!{ 1 }>'), <* + ?>, :n(9)), -> $code, $q {
    throws-a({ EVAL "/ $code$q /" }, X::Syntax::Regex::NonQuantifiable) };
law 'the counts of other languages are an error', ('{1,3}', '{1,}', '{2}'.subst('2', '2,2')), -> $count {
    throws-a({ EVAL "/ o$count /" }, X::Obsolete) };

# % and %% .
my @lists = lists-of(<a b xy zz pqr>.list, :n(100), :max(6));
law '+ % takes apart what join put together', @lists.grep(*.elems).eager, -> @l {
    my $m = @l.join(', ') ~~ / ^ (\w+)+ % ', ' $ /;
    $m && alike($m[0].map(~*).List, @l.List) };
law '* % does too, also for the empty list', @lists, -> @l {
    my $m = @l.join(', ') ~~ / ^ (\w+)* % ', ' $ /;
    $m && alike($m[0].map(~*).List, @l.List) };
law '% leaves a separator at the end, %% takes it', @lists.grep(*.elems).eager, -> @l {
    my $s = @l.map(* ~ ',').join;
    ('%' => same-str(~($s ~~ / ^ [\w+]+ % ',' /), $s.chop), '%%' => same-str(~($s ~~ / ^ [\w+]+ %% ',' /), $s)) };
law '** with % counts the items, not the separators', pairs-of((0 .. 8).list, (1 .. 5).list), -> $have, $n {
    my $m = ('a' xx $have).join(',') ~~ / ^ a ** {$n} % ',' /;
    $n <= $have ?? ($m && equal($m.chars, 2 * $n - 1)) !! !$m };
law 'the separator of % is one atom', (1 .. 6).list, -> $n {
    ('one' => so ('1' xx $n).join('a') ~ 'bc' ~~ / ^ \d+ % a 'bc' $ /, 'a group' => so ('1' xx $n).join('abc') ~~ / ^ \d+ % [abc] $ /) };
law 'an underscore in a count is nothing', (10, 12, 20), -> $n {
    my $r = EVAL "rx/ ^ a ** { $n.comb.join('_') } \$ /";
    ('as many' => so 'a' x $n ~~ $r, 'one more' => !('a' x ($n + 1) ~~ $r)) };

done-laws;
