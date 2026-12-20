# Laws behind roast/S17-supply/syntax.t, syntax-nonblocking-await.t and construction-recursion.t
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent.Str;
use Test::Laws;
use Supplies;

my @lists = int-lists;

law 'a supply block emits what it emits',      @lists, -> @a { alike emitted(supply { emit $_ for @a }), [|@a] };
law 'emit is also a method',                   @lists, -> @a { alike emitted(supply { .emit for @a }), [|@a] };
law 'a supply block runs again for each tap',  (1 .. 6), -> $n {
    my $runs = 0;
    my $s = supply { $runs++; emit $runs };
    alike [(emitted($s) xx $n).map(*.head)], [1 .. $n] };
law 'done ends a supply block at once',        pairs-of(@lists, 0 .. 8, :n(150)), -> @a, $n {
    my $after = 0;
    my @got = emitted(supply { for @a.kv -> $i, $x { if $i == $n { done; $after++ }; emit $x } });
    ('values' => alike(@got, [@a.head($n)]), 'after done' => equal($after, 0)) };
law 'die quits after the values before it',    @lists, -> @a {
    my (@got, @end);
    supply { emit $_ for @a; die 'oops' }.tap: { @got.push: $_ }, done => { @end.push: 'done' }, quit => { @end.push: .message };
    ('values' => alike(@got, [|@a]), 'end' => alike(@end, ['oops'])) };

law 'whenever with emit is map',               @lists, -> @a { gives @a, -> $s { supply { whenever $s { emit $_ * 2 } } }, @a.map(* * 2) };
law 'next in a whenever skips the value',      @lists, -> @a { gives @a, -> $s { supply { whenever $s { next if $_ %% 2; emit $_ } } }, @a.grep(* !%% 2) };
law 'last in a whenever takes no more values', @lists, -> @a {
    my $n = @a.first(* > 2, :k) // @a.elems;
    gives @a, -> $s { supply { whenever $s { last if $_ > 2; emit $_ } } }, @a.head($n) };
law 'done in a whenever ends the supply',      @lists, -> @a {
    my $n = @a.first(* > 2, :k) // @a.elems;
    gives @a, -> $s { supply { whenever $s { done if $_ > 2; emit $_ } } }, @a.head($n) };
law 'LAST runs once, after the values',        @lists, -> @a { gives @a, -> $s { supply { whenever $s { emit $_; LAST { emit 'end' } } } }, (|@a, 'end') };
law 'QUIT can take the place of the rest',     @lists, -> @a {
    my $source = Supplier.new;
    alike emitted(supply { whenever $source.Supply { emit $_; QUIT { default { emit .message; done } } } },
        { $source.emit($_) for @a; $source.quit('broken') }), [|@a, 'broken'] };
law 'a quit that nobody takes goes on',        words-domain(:n(40)), -> $w {
    my $source = Supplier.new;
    my @end;
    supply { whenever $source.Supply { ; } }.tap: { ; }, done => { @end.push: 'done' }, quit => { @end.push: .message };
    $source.quit($w);
    alike @end, [$w] };
law 'CLOSE runs once, on close or on done',    ('close', 'done', 'done then close'), -> $how {
    my $closed = 0;
    my $source = Supplier.new;
    my $tap = supply { whenever $source.Supply { emit $_ }; CLOSE { $closed++ } }.tap;
    $source.emit(1);
    my $before = $closed;
    $source.done if $how.contains('done');
    $tap.close if $how.contains('close');
    ('before' => equal($before, 0), 'after' => equal($closed, 1)) };
law 'done closes every source',                (1 .. 6), -> $n {
    my $closed = 0;
    my @s = Supplier.new xx $n + 1;
    supply {
        for @s.head($n) { whenever .Supply.on-close({ $closed++ }) { ; } }
        whenever @s[$n].Supply { done }
    }.tap;
    my $before = $closed;
    @s[$n].emit(1);
    ('before' => equal($before, 0), 'after' => equal($closed, $n)) };
law 'two whenevers are a merge',               lists-of((0, 1), :max(12)), -> @turns {
    my @s = Supplier.new xx 2;
    my @got = emitted(supply { whenever @s[0].Supply { emit "a$_" }; whenever @s[1].Supply { emit "b$_" } },
        { for @turns.kv -> $i, $t { @s[$t].emit($i) }; .done for @s });
    alike @got, [@turns.kv.map(-> $i, $t { <a b>[$t] ~ $i })] };

law 'react runs until its source is done',     @lists, -> @a { my @got; react { whenever Supply.from-list(@a) { @got.push: $_ } }; alike @got, [|@a] };
law 'done leaves a react early',               pairs-of(@lists, 1 .. 6, :n(150)), -> @a, $n {
    my @got;
    react { whenever Supply.from-list(@a) { @got.push: $_; done if @got == $n } };
    alike @got, [@a.head($n)] };
law 'whenever takes a Channel',                @lists, -> @a {
    my $c = Channel.new;
    $c.send($_) for @a;
    $c.close;
    my @got;
    in-time { react { whenever $c { @got.push: $_ } } };
    alike @got, [|@a] };
law 'whenever takes a Promise',                (1 .. 12), -> $n {
    my @got;
    in-time { react { for ^$n -> $i { whenever start { $i * 3 } { @got.push: $_ } } } };
    alike @got.Bag, (^$n).map(* * 3).Bag };
law 'only one whenever runs at a time',        (1 .. 5, 5, 5, 8, 8).flat.list, -> $threads {
    my @s = Supplier::Preserving.new xx $threads;
    my $sum = 0;
    for @s -> $s { start { $s.emit($_) for 1 .. 100; $s.done } }
    in-time { react { for @s { whenever .Supply { my $was = $sum; $sum = $was + $_ } } } };
    equal $sum, $threads * 5050 };
law 'a react passes on what its body dies with', words-domain(:n(30)), -> $w {
    same-str exception-of({ react { whenever Supply.from-list(1 .. 3) { die $w } } }).?message // '', $w };
law 'a whenever may await',                    (1 .. 10), -> $n {
    my @got;
    in-time { react { whenever Supply.from-list(^$n) -> $i { @got.push: await start { $i + 1 } } } };
    alike @got, [1 .. $n] };
law 'a supply block can be nested in another', @lists, -> @a {
    my $inner = supply { whenever Supply.from-list(@a) { emit $_ + 1 } };
    alike emitted(supply { whenever $inner { emit $_ * 2 } }), [@a.map((* + 1) * 2)] };
law 'emit and done belong in a supply or react', <emit done>, -> $what {
    my $e = exception-of { $what eq 'emit' ?? (emit 42) !! done };
    ('type' => $e ~~ X::ControlFlow, 'which' => same-str($e.?illegal // '', $what)) };

done-laws;
