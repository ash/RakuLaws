# Laws behind roast/S06-signature/{slurpy-blocks,sub-ref}.t and S32-list/{first,first-k,first-end-k,grep,grep-k,map}.t:
# a block given behind the parentheses of a call, f():{ ... }, or before the colon, f { ... }: @list, and its $_ and @_.
# The calls are text, as an implementation without the form cannot compile the file.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

law 'f():{ ... } gives the block to *&block and to Code *$block', (('*&block', 'Code *$block') X ('foo', 0, 'bar', (1, 2))).map(*.List).List, -> $p, $v { my $call = $p.contains('&') ?? '&block' !! '$block'; alike(EVAL("my sub foo ($p) \{ return $call.() }; foo():\{ \$v }"), $v) };
my %blocks = '{ ($^a == 4) }' => { $_ == 4 }, '{ ($_ % 2) }' => { $_ % 2 }, '{ $_ > 100 }' => { $_ > 100 }, '{ $_ * 2 }' => { $_ * 2 };
my @calls = (<first grep map> X %blocks.keys.sort X ('', ', :k', ', :end, :k')).map(*.List).grep({ .[0] eq 'map' ?? !.[2] !! .[0] eq 'first' || .[2] ne ', :end, :k' }).List;
law '@list.first():{ ... } is @list.first({ ... }), so are grep and map, with their adverbs', @calls, -> $m, $b, $adverb { my @list = 1 .. 10; my &f = %blocks{$b}; my $c = do given $adverb { when '' { \(&f) }; when ', :k' { \(&f, :k) }; default { \(&f, :end, :k) } };
    alike(EVAL("\@list.$m\():$b$adverb").list.List, @list."$m"(|$c).list.List) };
law 'and grep { ... }: @list is the same', @calls.grep({ .[0] ne 'first' }).List, -> $m, $b, $adverb { my @list = 1 .. 10; my &f = %blocks{$b}; my $c = $adverb ?? \(&f, :k) !! \(&f); alike(EVAL("($m $b: \@list$adverb)").list.List, @list."$m"(|$c).list.List) };
law 'a block that has both $_ and @_ gets its first argument in $_ and the others in @_', ((2, 3, 4, 5), (1, 2), (7,)), -> *@l { my ($topic, @rest) := EVAL('my ($t, @r); my $c = { $t = $_; @r = @_ }; $c(|@l); ($t, @r.List)'); ('$_' => alike($topic, @l[0]), '@_' => alike(@rest[0], @l[1 .. *].List)) };

done-laws;
