# Laws behind roast/S17-supply/sort.t, reverse.t, rotate.t, collate.t and grab.t
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent.Str;
use Test::Laws;
use Supplies;

my @lists = int-lists;
my @texts = lists-of(words-domain);

law 'sort is the list sort',                   @lists, -> @a { gives @a, *.sort, @a.sort };
law 'sort of strings is the list sort',        @texts, -> @a { gives @a, *.sort, @a.sort };
law 'sort(key) is the list sort(key)',         @lists, -> @a { gives @a, *.sort(*.abs), @a.sort(*.abs) };
law 'sort(comparison) is the list sort',       @lists, -> @a { gives @a, *.sort({ $^b <=> $^a }), @a.sort({ $^b <=> $^a }) };
law 'reverse is the list reverse',             @lists, -> @a { gives @a, *.reverse, @a.reverse };
law 'reverse undoes reverse',                  @lists, -> @a { gives @a, *.reverse.reverse, @a };
law 'rotate(n) is the list rotate',            pairs-of(@lists, -12 .. 12), -> @a, $n { gives @a, *.rotate($n), @a.rotate($n) };
law 'rotate is rotate(1)',                     @lists, -> @a { gives @a, *.rotate, @a.rotate };
law 'rotate(-n) undoes rotate(n)',             pairs-of(@lists, 0 .. 12), -> @a, $n { gives @a, *.rotate($n).rotate(-$n), @a };
law 'collate is the list collate',             lists-of(<a A b B c C d D ab aB Ab z Z 1 2 10>), -> @a { gives @a, *.collate, @a.collate };
law 'grab(f) emits f of all the values',       @lists, -> @a {
    |gives(@a, *.grab({ .map(* + 1) }), @a.map(* + 1)), |gives(@a, *.grab({ .sum }), (@a.sum,)), |gives(@a, *.grab(*.elems), (@a.elems,)) };
law 'sort, reverse and rotate emit nothing before the end', <sort reverse collate>, -> $m {
    my $source = Supplier.new;
    my @got;
    $source.Supply."$m"().tap: { @got.push: $_ };
    $source.emit($_) for 3, 1, 2;
    my $before = @got.elems;
    $source.done;
    ('before' => equal($before, 0), 'after' => equal(@got.elems, 3)) };

done-laws;
