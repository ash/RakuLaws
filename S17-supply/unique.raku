# Laws behind roast/S17-supply/unique.t, squish.t and repeated.t
# Not covered: unique(:expires), which depends on the clock.
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent.Str;
use Test::Laws;
use Supplies;

my @lists = int-lists;
my @texts = lists-of(<a A b B ab Ab c>);
my &same-letters = { $^a.lc eq $^b.lc };

law 'unique is the list unique',               @lists, -> @a { gives @a, *.unique, @a.unique };
law 'squish is the list squish',               @lists, -> @a { gives @a, *.squish, @a.squish };
law 'repeated is the list repeated',           @lists, -> @a { gives @a, *.repeated, @a.repeated };
law 'unique(:as) is the list unique(:as)',     @lists, -> @a { gives @a, *.unique(:as(*.abs)), @a.unique(:as(*.abs)) };
law 'squish(:as) is the list squish(:as)',     @lists, -> @a { gives @a, *.squish(:as(*.abs)), @a.squish(:as(*.abs)) };
law 'repeated(:as) is the list repeated(:as)', @lists, -> @a { gives @a, *.repeated(:as(*.abs)), @a.repeated(:as(*.abs)) };
law 'unique(:with) is the list unique(:with)', @texts, -> @a { gives @a, *.unique(:with(&same-letters)), @a.unique(:with(&same-letters)) };
law 'squish(:with) is the list squish(:with)', @texts, -> @a { gives @a, *.squish(:with(&same-letters)), @a.squish(:with(&same-letters)) };
law 'repeated(:with) is the list repeated(:with)', @texts, -> @a { gives @a, *.repeated(:with(&same-letters)), @a.repeated(:with(&same-letters)) };
law 'unique, squish and repeated take :as and :with together', @texts, -> @a {
    my %how = as => *.substr(0, 1), with => &same-letters;
    |gives(@a, *.unique(|%how), @a.unique(|%how)), |gives(@a, *.squish(|%how), @a.squish(|%how)),
    |gives(@a, *.repeated(|%how), @a.repeated(|%how)) };

# Consequences.
law 'unique twice is unique',                  @lists, -> @a { gives @a, *.unique.unique, @a.unique };
law 'squish of a sorted supply is its unique', @lists, -> @a { gives @a, *.sort.squish, @a.sort.unique };
law 'unique and repeated share out the values', @lists, -> @a {
    my $s = Supply.from-list(@a);
    alike (|emitted($s.unique), |emitted($s.repeated)).Bag, @a.Bag };

done-laws;
