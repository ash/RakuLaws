# Laws behind roast/S32-basics/pairup.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @even = lists-of((flat -5 .. 5, <a b c>), :max(10)).grep({ .elems %% 2 }).list;
my @odd  = lists-of((flat -5 .. 5, <a b c>), :max(9)).grep({ .elems % 2 }).list;

law 'pairup makes a pair of every two elements', @even, -> @l { my @p = @l.pairup;
    ('elems' => equal(+@p, @l.elems div 2), 'pairs' => so @p.map({ $_ ~~ Pair }).all,
     'keys' => @p.map(*.key).List eqv @l[0, 2 ... *].List, 'values' => @p.map(*.value).List eqv @l[1, 3 ... *].List) };
law 'the pairs laid out again are the list', @even, -> @l { @l.pairup.map({ |(.key, .value) }).List eqv @l.List };
law 'pairup is a Seq, and is what the loop over two at a time gives', @even, -> @l {
    @l.pairup ~~ Seq && @l.pairup eqv @l.map(-> $k, $v { $k => $v }) };
law 'a hash made from pairup has the last value for each key', @even, -> @l { my %h = @l.pairup; my %want; %want{.key} = .value for @l.pairup;
    %h eqv %want && %h.elems == @l[0, 2 ... *].map(~*).unique.elems };
law 'pairs already in the list stay as they are', @even, -> @l { my @with = flat ('p' => 1), @l, ('q' => 2);
    @with.pairup.List eqv (flat ('p' => 1), @l.pairup, ('q' => 2)).List };
law 'an odd number of elements is X::Pairup::OddNumber', @odd, -> @l { try { my @r = @l.pairup }; $! ~~ X::Pairup::OddNumber };
law 'pairup of a type object is an empty Seq', [Any, Int, Str, List], -> \T { T.pairup eqv ().Seq };

done-laws;
