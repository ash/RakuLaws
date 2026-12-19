# Laws behind roast/S17-supply/merge.t and migrate.t
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent.Str;
use Test::Laws;
use Supplies;

my @lists = int-lists;
my @three = triples-of(@lists, @lists, @lists, :n(120));

law 'merge holds the values of all its sources', @three, -> @a, @b, @c {
    alike emitted(Supply.merge(|(@a, @b, @c).map({ Supply.from-list(@$_) }))).Bag, (|@a, |@b, |@c).Bag };
law 'merge keeps the order of each source',    @three, -> @a, @b, @c {
    my @tagged = (@a, @b, @c).kv.map(-> $k, @l { @l.map({ $k => $_ }).eager.List });
    my @got = emitted(Supply.merge(|@tagged.map({ Supply.from-list(@$_) })));
    (^3).map(-> $k { "source $k" => alike([@got.grep(*.key == $k)], [|@tagged[$k]]) }).List };
law 'merge passes values on in the order they are emitted', lists-of((0, 1, 2), :max(12)), -> @turns {
    my @s = Supplier.new xx 3;
    my $i = 0;
    my @got = emitted(Supply.merge(@s.map(*.Supply)), { @s[$_].emit($_ => $i++) for @turns; .done for @s });
    alike @got, [@turns.kv.map({ $^v => $^k })] };
law 'a.merge(b) is Supply.merge(a, b)',        pairs-of(@lists, @lists, :n(100)), -> @a, @b {
    my ($s, $t) = Supply.from-list(@a), Supply.from-list(@b);
    alike emitted($s.merge($t)).Bag, emitted(Supply.merge($s, $t)).Bag };
law 'merge of one supply is that supply',      @lists, -> @a { alike emitted(Supply.merge(Supply.from-list(@a))), [|@a] };
law 'merge of no supplies is empty',           [1], -> $ { alike emitted(Supply.merge()), [] };
law 'merge is done when its last source is',   (1 .. 6), -> $n {
    my @s = Supplier.new xx $n;
    my $done = 0;
    Supply.merge(@s.map(*.Supply)).tap: { ; }, done => { $done++ };
    my @after = @s.map({ .done; +$done }).eager;
    alike @after, [|(0 xx $n - 1), 1] };
law 'merge quits when any of its sources does', (^4), -> $k {
    my @s = Supplier.new xx 4;
    my @quit;
    Supply.merge(@s.map(*.Supply)).tap: { ; }, quit => { @quit.push: .message };
    @s[$k].quit: "source $k";
    alike @quit, ["source $k"] };
law 'merge loses nothing when its sources emit from several threads', (1 .. 6), -> $n {
    my @s = Supplier.new xx $n;
    my @got = emitted(Supply.merge(@s.map(*.Supply)), {
        for @s.kv -> $k, $s { start { $s.emit($k => $_) for ^50; $s.done } } });
    ('all' => equal(@got.elems, 50 * $n),
     'in order' => ?(^$n).map(-> $k { @got.grep(*.key == $k).map(*.value).List eqv (^50).List }).all) };

# A supply of supplies: migrate follows the latest one.
law 'migrate emits only what the latest supply does', lists-of((0, 1, 2), :max(12)), -> @turns {
    my $master = Supplier.new;
    my @s = Supplier.new xx 3;
    my @got;
    $master.Supply.migrate.tap: { @got.push: $_ };
    my @want;
    # On each turn the master moves to a supply, and then all three emit.
    for @turns.kv -> $i, $t {
        $master.emit(@s[$t].Supply);
        @s[$_].emit("$_ in turn $i") for ^3;
        @want.push: "$t in turn $i";
    }
    alike @got, @want };
law 'migrate wants supplies',                  (1, 'a', 2.5), -> $x {
    throws-a { emitted Supply.from-list(($x,)).migrate }, X::Supply::Migrate::Needs };

done-laws;
