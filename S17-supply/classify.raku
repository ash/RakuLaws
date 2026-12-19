# Laws behind roast/S17-supply/classify.t and categorize.t
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent.Str;
use Test::Laws;
use Supplies;

my @lists = int-lists;

# The keys in the order they came, and the values under each. The sub-supplies are tapped as they come.
sub groups(@values, &chain) {
    my (@keys, %of);
    my $open = 0;
    my $source = Supplier.new;
    emitted chain($source.Supply).map({
        my $key = .key;
        @keys.push: $key;
        %of{$key} = [];
        $open++;
        .value.tap: { %of{$key}.push: $_ }, done => { $open-- };
        $key
    }), { $source.emit($_) for @values; $source.done };
    %( :@keys, :%of, :$open )
}
sub agrees(%got, %want, @order) {
    ('keys in order' => alike([%got<keys>.map(*.Str)], [@order.map(*.Str)]),
     'values' => alike(%got<of>.map({ .key => .value.List }).Map, %want.map({ .key => .value.List }).Map),
     'every group is done' => equal(%got<open>, 0)) }

law 'classify by code is the list classify',   @lists, -> @a {
    agrees groups(@a, *.classify(* % 3)), @a.classify(* % 3), @a.map(* % 3).unique };
law 'classify by a hash looks the value up',   @lists, -> @a {
    my %kind = (-5 .. 5).map({ $_ => $_ < 0 ?? 'neg' !! 'pos' });
    agrees groups(@a, *.classify(%kind)), @a.classify(%kind), @a.map({ %kind{$_} }).unique };
law 'classify by an array looks the value up', lists-of(0 .. 5), -> @a {
    my @kind = <a b a c b a>;
    agrees groups(@a, *.classify(@kind)), @a.classify(@kind), @a.map({ @kind[$_] }).unique };
law 'categorize puts a value under each of its keys', @lists, -> @a {
    my &kinds = { (($_ %% 2 ?? 'even' !! 'odd'), |($_ < 0 ?? 'neg' !! Empty)) };
    agrees groups(@a, *.categorize(&kinds)), @a.categorize(&kinds), @a.map({ |kinds($_) }).unique };
law 'categorize leaves out a value with no keys', @lists, -> @a {
    my &kinds = { $_ > 0 ?? ('pos',) !! () };
    agrees groups(@a, *.categorize(&kinds)), @a.categorize(&kinds), (@a.first(* > 0).defined ?? ('pos',) !! ()) };
law 'a classification is a supply of key => supply pairs', @lists, -> @a {
    my $source = Supplier.new;
    my @got = emitted($source.Supply.classify(* % 3), { $source.emit($_) for @a; $source.done });
    ('pairs' => ?(@got.all ~~ Pair), 'supplies' => ?(@got.map(*.value).all ~~ Supply)) };

done-laws;
