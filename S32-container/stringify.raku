# Laws behind roast/S32-container/stringify.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# The type objects of the containers: how each is written, without dying.
my @types = Set, SetHash, Bag, BagHash, Mix, MixHash, Array, List, Hash, Map, Pair, Range, Seq, Blob, Buf;

law 'the gist of a container type is its name in parentheses', @types, -> \T { same-str(T.gist, '(' ~ T.^name ~ ')') };
law 'the raku of a container type is its name', @types, -> \T { same-str(T.raku, T.^name) };
law 'the Str of a container type is the empty string', @types, -> \T {
    quietly { ('Str' => same-str(T.Str, ''), 'prefix ~' => same-str(~T, ''), 'in a string' => same-str("{T}", '')) } };
law 'stringifying a container type warns of an uninitialized value', @types, -> \T { my $warned = 0;
    { my $s = ~T; CONTROL { when CX::Warn { $warned++; .resume } } }
    $warned == 1 };

# And of the same containers with something in them.
my @elems = lists-of(<a b c d>, :max(6));
law 'a Set, Bag or Mix is written so that it can be read back', @elems, -> @l {
    use MONKEY-SEE-NO-EVAL;
    so (@l.Set, @l.SetHash, @l.Bag, @l.BagHash, @l.Mix, @l.MixHash).map({ EVAL(.raku) eqv $_ && .gist.starts-with(.^name ~ '(') }).all };
law 'the Str of a Set is its elements, of a Bag each with its count', @elems, -> @l {
    ('Set' => @l.Set.Str.words.sort.List eqv @l.unique.sort.List,
     'Bag' => @l.Bag.Str.words.sort.List eqv @l.unique.map({ my $n = +@l.grep($_); $n == 1 ?? $_ !! "$_\($n)" }).sort.List) };

done-laws;
