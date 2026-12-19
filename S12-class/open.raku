# Laws behind roast/S12-class/augment-supersede.t, open.t, open_closed.t, extending-arrays.t
# and roast/S12-attributes/augment-and-initialization.t
# Not covered: supersede, `is open` and `is closed`, which no implementation has.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-TYPING;

augment class Int   { method law-triple { self * 3 }; method law-multi(Int $n) { self * $n } }
augment class Str   { method law-double { self.uc ~ self.lc } }
augment class Array { method law-ends { self.elems ?? (self[0], self[*-1]) !! () } }
augment class Hash  { method law-names { self.keys.sort.join(',') } }
augment class List  { method law-twice { gather { take $_ * 2 for self.list } } }
augment class Any   { method law-any { self.^name } }

my @ints   = flat small-ints(:max(10)), ints(:n(40));
my @lists  = int-lists(:n(80));
my @values = flat @ints, strings(:n(30)), small-rats(:n(20)), True, 2.5e0;

law 'a method added to Int is on every Int, however it was made', @ints, -> $x {
    ('value' => equal($x.law-triple, 3 * $x), 'computed' => equal(($x + 1).law-triple, 3 * $x + 3), 'argument' => equal($x.law-multi($x), $x * $x), 'hyper' => alike(($x, $x + 1)».law-triple.List, (3 * $x, 3 * $x + 3)), 'a subtype' => equal(True.law-triple, 3)) };
law 'integers out of a range have the added method', (0 .. 20).list, -> $n { alike((1 .. $n).map(*.law-triple).List, (1 .. $n).map(* * 3).List) };
law 'a method added to Str',                       strings(:n(60)), -> $s { same-str($s.law-double, $s.uc ~ $s.lc) && same-str("<$s>".law-double, "<$s>".uc ~ "<$s>".lc) };
law 'a method added to Array, Hash or List is on literals, variables and attributes', @lists.grep(*.elems).list, -> $l { my @a = $l.list; my %h = $l.map({ "k$_" => $_ }); my class C { has @.a; has %.h }; my $o = C.new(:@a, :%h); my @want = $l[0], $l[*-1]; my $names = %h.keys.sort.join(',');
    ('variable' => alike(@a.law-ends.List, @want.List), 'literal' => alike([|$l].law-ends.List, @want.List), 'attribute' => alike($o.a.law-ends.List, @want.List), 'hash' => same-str(%h.law-names, $names) && same-str($o.h.law-names, $names), 'list' => alike($l.List.law-twice.List, $l.map(* * 2).List)) };
law 'a method added to Any is on every value and class', @values, -> $x { my class Mine { }; same-str($x.law-any, $x.^name) && same-str(Mine.new.law-any, 'Mine') };
law 'the sub-class with its own method keeps it',  @ints, -> $x { my class Quiet { method law-any { 'quiet' } }; my class Loud is Quiet { }; Quiet.law-any eq 'quiet' && Loud.new.law-any eq 'quiet' };

class Something { has $.v; method first { "first $!v" } }
my @before = @values.map({ Something.new(v => $_) });
augment class Something { method later { 'later ' ~ self.first }; method ^meta-later($) { 'meta' } }
law 'objects made before the augment have the new method', @before, -> $o { same-str($o.later, 'later first ' ~ $o.v) };
law 'objects made after it too, and the old methods stay', @values, -> $x { my $o = Something.new(v => $x); same-str($o.later, "later first $x") && same-str($o.first, "first $x") };

# Runtime additions through the meta-object, for names only known at run time.
law 'a method added with .^add_method can be called by name', words-domain(:n(30)), -> $w { my class Grow { method base { 'base' } }; my $name = "m-" ~ $w.lc; Grow.^add_method($name, method ($x = 1) { "$name $x" }); Grow.^add_method("copy-$name", Grow.^lookup('base'));
    ('call' => same-str(Grow.new."$name"(5), "$name 5"), 'default' => same-str(Grow."$name"(), "$name 1"), 'can' => ?Grow.^can($name), 'copy' => same-str(Grow."copy-$name"(), 'base')) };

done-laws;
