# Laws behind roast/S03-operators/flip-flop.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# What a flip-flop gives over a list, worked out with an explicit state.
# $xs, $xe: the start or end element is left out (^ff, ff^); $sed: the end is not tested on the element that started (fff).
sub machine(@l, &start, &end, :$xs, :$xe, :$sed) {
    my $on = False;
    @l.map(-> $x {
        if !$on {
            if start($x) {
                $on = True; my $r = !$xs;
                if !$sed && end($x) { $on = False; $r = False if $xe }
                $r
            } else { False }
        }
        elsif end($x) { $on = False; !$xe }
        else { True }
    }).List
}
my @lists = lists-of((1 .. 4).list, :n(250), :max(14));
my &a = * == 1; my &b = * == 2;

law 'a ff b is true from an a to the next b, both included', @lists, -> @l { alike(@l.map({ ?($_ == 1 ff $_ == 2) }).List, machine(@l, &a, &b)) };
law '^ff leaves the starting element out',  @lists, -> @l { alike(@l.map({ ?($_ == 1 ^ff $_ == 2) }).List, machine(@l, &a, &b, :xs)) };
law 'ff^ leaves the ending element out',    @lists, -> @l { alike(@l.map({ ?($_ == 1 ff^ $_ == 2) }).List, machine(@l, &a, &b, :xe)) };
law '^ff^ leaves both out',                 @lists, -> @l { alike(@l.map({ ?($_ == 1 ^ff^ $_ == 2) }).List, machine(@l, &a, &b, :xs, :xe)) };
law 'fff and its forms agree with ff when start and end cannot both hold', @lists, -> @l {
    ('fff' => alike(@l.map({ ?($_ == 1 fff $_ == 2) }).List, machine(@l, &a, &b)), '^fff' => alike(@l.map({ ?($_ == 1 ^fff $_ == 2) }).List, machine(@l, &a, &b, :xs)),
     'fff^' => alike(@l.map({ ?($_ == 1 fff^ $_ == 2) }).List, machine(@l, &a, &b, :xe)), '^fff^' => alike(@l.map({ ?($_ == 1 ^fff^ $_ == 2) }).List, machine(@l, &a, &b, :xs, :xe))) };
law 'with one condition for both, ff is true on single elements', @lists, -> @l { alike(@l.map({ ?($_ == 1 ff $_ == 1) }).List, @l.map(* == 1).List) };
law 'with one condition for both, fff runs from one match to the next', @lists, -> @l {
    alike(@l.map({ ?($_ == 1 fff $_ == 1) }).List, machine(@l, &a, &a, :sed)) && alike(@l.map({ ?($_ == 1 ^fff^ $_ == 1) }).List, machine(@l, &a, &a, :sed, :xs, :xe)) };
law 'overlapping conditions: ff tests the end on the starting element, fff does not', @lists, -> @l { my &s = * <= 2; my &e = * >= 2;
    ('ff' => alike(@l.map({ ?($_ <= 2 ff $_ >= 2) }).List, machine(@l, &s, &e)), 'fff' => alike(@l.map({ ?($_ <= 2 fff $_ >= 2) }).List, machine(@l, &s, &e, :sed)),
     '^ff' => alike(@l.map({ ?($_ <= 2 ^ff $_ >= 2) }).List, machine(@l, &s, &e, :xs)), 'ff^' => alike(@l.map({ ?($_ <= 2 ff^ $_ >= 2) }).List, machine(@l, &s, &e, :xe)),
     'fff^' => alike(@l.map({ ?($_ <= 2 fff^ $_ >= 2) }).List, machine(@l, &s, &e, :sed, :xe))) };
law 'a ff * never switches off',            @lists, -> @l { my $k = @l.first(* == 1, :k); alike(@l.map({ ?($_ == 1 ff *) }).List, @l.keys.map({ $k.defined && $_ >= $k }).List) };
law 'the sides are evaluated only when needed', @lists, -> @l { my ($na, $nb) = 0, 0; my @r = @l.map({ ?(do { $na++; $_ == 1 } ff do { $nb++; $_ == 2 }) }); my @m = machine(@l, &a, &b);
    my $prev = False; my ($ea, $eb) = 0, 0; for @l.kv -> $i, $x { if $prev { $eb++ } else { $ea++; $eb++ if $x == 1 }; $prev = @m[$i] && $x != 2 }
    equal($na, $ea) && equal($nb, $eb) };
law 'a true flip-flop counts the elements of its run', @lists, -> @l { my @r = @l.map({ ($_ == 1 ff $_ == 2) }); my @m = machine(@l, &a, &b); my $n = 0;
    so all(@l.keys.map(-> $i { $n = @m[$i] ?? $n + 1 !! 0; my $ok = @m[$i] ?? @r[$i] == $n !! !@r[$i]; $n = 0 if @l[$i] == 2; $ok })) };
law 'each closure has its own flip-flop state', @lists, -> @l { my &f = { ?($_ == 1 ff $_ == 2) }; my &g = { ?($_ == 1 ff $_ == 2) };
    my @x = @l.map(&f); my @y = @l.map(&g); alike(@x.List, @y.List) && alike(@x.List, machine(@l, &a, &b)) };

done-laws;
