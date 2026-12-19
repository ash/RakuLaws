# Laws behind roast/S32-hash/perl.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;
# Hashes are generated as lists of pairs with different keys, so that a domain value is
# written the same way on every implementation; a law makes its hash from the list.
my @pool = <a b c d e f g ab cd Z>;
sub pair-list($max = 7) { my @k = @pool; my @p; for ^rnd($max + 1) { last unless @k; @p.push: @k.splice(rnd(+@k), 1)[0] => rnd(21) - 10 }; @p.item }
my @hashes = flat [].item, [a => 1].item, [a => 1, b => 2].item, (^150).map({ pair-list });

my @values = flat (-3 .. 3), 'a', 'b c', 1.5, 2e0, True, Any, Int;
my @mixed = (^100).map({ my $ps = one-of(@hashes); [ $ps.map({ .key => one-of(@values) }) ].item });

law '.raku.EVAL gives back a hash',               @hashes, -> $ps { my %h = @$ps; my $back = EVAL %h.raku;
    ('eqv' => alike($back, %h), 'type' => $back.WHAT === Hash, 'of' => $back.of =:= Mu, 'keyof' => $back.keyof.raku eq 'Str(Any)') };
law '.raku.EVAL gives back a hash of mixed values', @mixed, -> $ps { my %h = @$ps; alike(EVAL(%h.raku), %h) };
law '.raku.EVAL gives back a hash in a scalar',   @mixed, -> $ps { my $h = %( @$ps ); my $back = EVAL $h.raku; alike($back, $h) };
law '.raku.EVAL gives back hashes in hashes and arrays', pairs-of(@hashes, @mixed, :n(100)), -> $ps, $qs { my %h = in => %( @$ps ), list => [ %( @$qs ), 1 ], x => 1;
    alike(EVAL(%h.raku), %h) };
law '.raku.EVAL gives back a typed hash',         @hashes, -> $ps { my Int %h = @$ps; my $back = EVAL %h.raku;
    ('eqv' => alike($back, %h), 'of' => $back.of =:= Int, 'keyof' => $back.keyof.raku eq 'Str(Any)') };
law '.raku.EVAL gives back a hash typed in keys and values', @hashes, -> $ps { my Int %h{Str} = @$ps; my $back = EVAL %h.raku;
    ('eqv' => alike($back, %h), 'of' => $back.of =:= Int, 'keyof' => $back.keyof =:= Str) };
law '.raku.EVAL gives back an object hash, its keys as they were', @hashes, -> $ps { my %h{Any} = $ps.map({ .value => .key }); my $back = EVAL %h.raku;
    alike($back, %h) && so all($back.keys.map(* ~~ Int)) };
law '.raku.EVAL gives back an empty hash of every kind', [1], -> $ { my %a; my Int %b; my %c{Int}; my Int %d{Str};
    ('plain' => alike(EVAL(%a.raku), %a), 'typed' => alike(EVAL(%b.raku), %b), 'object' => alike(EVAL(%c.raku), %c), 'both' => alike(EVAL(%d.raku), %d)) };
law '.raku of the result is the same text again', @mixed, -> $ps { my %h = @$ps; my $h = %( @$ps );
    same-str(EVAL(%h.raku).raku, %h.raku) && same-str(EVAL($h.raku).raku, $h.raku) };
law 'a hash in a scalar and the hash are written differently', @hashes, -> $ps { my %h = @$ps; my $h = %h; $h.raku ne %h.raku };
law '.raku of a hash with one pair',              pairs-of(<a b key Z>, (-5 .. 5)), -> $k, $v { my %h = $k => $v; my Int %t = $k => $v; my Int %s{Str} = $k => $v;
    ('plain' => same-str(%h.raku, "\{:{$k}($v)}"), 'typed' => same-str(%t.raku, "(my Int % = :{$k}($v))"), 'both' => same-str(%s.raku, "(my Int %\{Str} = :{$k}($v))")) };
law '.raku.EVAL gives back a Map and a Pair',     @hashes, -> $ps { my $m = Map.new(@$ps); my $back = EVAL $m.raku;
    alike($back, $m) && $back.WHAT === Map && so all($ps.map({ alike(EVAL(.raku), $_) })) };
law 'a hash that holds itself comes back holding itself', (1 .. 5).list, -> $depth { my %h; %h = :42a, :b(%h);
    my $back = EVAL %h.raku; my $at = $back; $at = $at<b> for ^$depth; $at<a> === 42 };
law 'a large hash comes back whole',              (1, 16, 64, 256).list, -> $n { my %b = ^(2 * $n); my %c = EVAL %b.raku; +%c == $n && alike(%c, %b) };

# How the pairs are ordered in the text is not a law here; this shows it.
table 'hash raku', @hashes.head(30), -> $ps { my %h = @$ps; %h.raku };
table 'hash gist', @hashes.head(30), -> $ps { my %h = @$ps; %h.gist };

done-laws;
