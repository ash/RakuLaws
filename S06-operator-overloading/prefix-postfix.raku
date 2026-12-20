# Laws behind roast/S06-operator-overloading/prefix.t, sub.t and term.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints  = flat small-ints(:max(9)), ints(:n(40));
my @words = words-domain(:n(60));
my @lists = int-lists;

sub prefix:<∑>(@x)       { @x.sum }
sub prefix:<neg>($x)     { -$x }
multi postfix:<!>(Int $n) { [*] 1 .. $n }
multi postfix:<!>(Str $s) { $s.uc ~ '!' }
sub postfix:<°>($x)      { $x * 10 }

law 'a prefix operator is its sub', @lists, -> @l {
    ('∑' => equal((∑ @l), @l.sum), 'by name' => equal(prefix:<∑>(@l), @l.sum) && equal(&prefix:<∑>(@l), @l.sum)) };
law 'a word is a prefix operator too, and may be repeated', @ints, -> $x { equal((neg $x), -$x) && equal((neg neg $x), $x) };
law 'a postfix operator dispatches on its operand', ((10, 'bumbershoot'), |pairs-of((0 .. 20).list, @words, :n(60))).List, -> $n, $w {
    ('Int' => equal($n!, [*] 1 .. $n), 'Str' => same-str($w!, $w.uc ~ '!'), 'n! is n * (n - 1)!' => $n == 0 || equal($n!, $n * ($n - 1)!), 'by name' => equal(postfix:<!>($n), $n!)) };
law 'postfix operators apply from left to right, and before a prefix', (0 .. 6).list, -> $n {
    ('two' => equal($n!°, ([*] 1 .. $n) * 10), 'minus' => equal(-$n!, -([*] 1 .. $n)), 'in a sum' => equal(1 + $n° + $n°, 1 + 20 * $n), 'hyper' => alike(($n, 1)»°.List, ($n * 10, 10)), 'with a dot' => equal($n.°, $n * 10)) };
law 'a hyper prefix goes over the list', @lists.head(4).list, -> @l { alike(EVAL('sub prefix:<neg>($x) { -$x }; (neg« @l).List'), @l.map(-*).List) && alike((-« @l).List, @l.map(-*).List) };
law 'a space before a postfix operator is an error', [1], -> $ { throws-a({ EVAL '4 !' }) };

# Candidates for a class of one's own.
my class Named { has $.name }
multi prefix:<~>(Named $n)            { $n.name }
law 'a new candidate of a builtin prefix serves its class and no other', pairs-of(@words, @ints, :n(80)), -> $w, $x {
    my $o = Named.new(name => $w);
    ('class' => same-str(~$o, $w), 'hyper' => same-str((~« ($o, $o)).join(' '), "$w $w"), 'others' => same-str(~$x, $x.Str)) };
law 'replacing a builtin prefix in a block', @words, -> $w {
    my ($in, $literal) = do { my sub prefix:<->($x) { "minus $x" }; (-$w, -"fish") };
    same-str($in, "minus $w") && same-str($literal, 'minus fish') && equal(-5, 0 - 5) };

# Terms.
my $count = 0;
sub term:<•> { $count++ }
law 'a term is worked out each time it is met', (1 .. 10).list, -> $n {
    $count = 0;
    my @got = (• for ^$n);
    alike(@got, [^$n]) && equal($count, $n) };
law 'a constant term stands wherever a value does', @ints.head(3).list, -> $x { equal(EVAL("constant term:<ℵ₀> = 8; -ℵ₀ + $x * ℵ₀"), 8 * $x - 8) };

# Declarations: any symbol will do, if there is the right number of them.
law 'any symbol can be declared as an operator, and then is one', <∔ ¢ (+-) \o/ &&&& ?! 日>, -> $sym {
    my $name = $sym.subst('\\', '\\\\');
    my ($infix, $prefix) = EVAL "sub infix:['$name'](\$a, \$b) \{ \$a * 10 + \$b \}; sub prefix:['$name'](\$a) \{ \$a + 1 \}; (4 $sym 2, ($sym 41))";
    ('infix' => equal($infix, 42), 'prefix' => equal($prefix, 42)) };
law 'too few or too many symbols for the kind of operator', (('circumfix:<⌊⌋>', 'TooFewParts'), ('circumfix:< ⌊ | ⌋ >', 'TooManyParts'), ('infix:< ⌊ ⌋ >', 'TooManyParts'), ('term:< foo bar >', 'TooManyParts')), -> $name, $error {
    throws-a({ EVAL "sub $name\(|) \{ \}" }, ::("X::Syntax::AddCategorical::$error")) };
law 'a category that does not exist is an error', <meow outfix in>, -> $c { throws-a({ EVAL "sub {$c}:<bar> \{ \}" }, X::Syntax::Extension::Category) };

done-laws;
