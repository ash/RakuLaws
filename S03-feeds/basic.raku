# Laws behind roast/S03-feeds/basic.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @l  = int-lists(:n(150), :max(8));
my @w  = lists-of(<apple pear fig kiwi plum date lime>, :n(80), :max(6));
my @ks = (1 .. 5).list;
sub collect($first, $second?, *@rest) { ($first, $second, @rest.List) }

law 'a feed into an array is an assignment', @l, -> @a { my @b; my @c; @a ==> @b; @c <== @a; alike(@b, [@a.list]) && alike(@c, [@a.list]) && !(@b =:= @a) };
law 'the two directions say the same thing',  @l, -> @a { my @b; my @c; @a ==> grep { $_ %% 2 } ==> map { $_ * 3 } ==> @b; @c <== map { $_ * 3 } <== grep { $_ %% 2 } <== @a; alike(@b, @c) };
law 'a feed is the method chain',             @l, -> @a { my @b; @a ==> grep { $_ > 0 } ==> map { $_ + 1 } ==> sort() ==> @b; alike(@b, [@a.grep(* > 0).map(* + 1).sort]) };
law 'a feed is the nested call',              @l, -> @a { my @b; @a ==> map { $_ * $_ } ==> reverse() ==> @b; my @c; @c <== reverse() <== map { $_ * $_ } <== @a; alike(@b, [reverse(map { $_ * $_ }, @a)]) && alike(@c, @b) };
law 'one stage is the plain call',            @l, -> @a { my @g; @a ==> grep { $_ %% 2 } ==> @g; my @m; @a ==> map { -$_ } ==> @m; my @s; @a ==> sort() ==> @s; my @u; @a ==> unique() ==> @u;
    alike(@g, [@a.grep(* %% 2)]) && alike(@m, [@a.map(-*)]) && alike(@s, [@a.sort]) && alike(@u, [@a.unique]) };
law 'a feed has a value: do { } and ( ) give the result', @l, -> @a { my @f = do { @a ==> grep { $_ %% 2 } }; my @g = (@a ==> grep { $_ %% 2 }); my @h = (@a ==> map { $_ + 1 } ==> grep { $_ > 0 });
    alike(@f, [@a.grep(* %% 2)]) && alike(@g, @f) && alike(@h, [@a.map(* + 1).grep(* > 0)]) };
law 'the fed list goes after the arguments already given, into the slurpy', pairs-of(@l, @ks), -> @a, $k { my @r = (@a ==> collect($k)); my @q = (@a ==> collect($k, 'second'));
    equal(@r[0], $k) && !@r[1].defined && alike(@r[2], @a.List) && equal(@q[1], 'second') && alike(@q[2], @a.List) };
law 'head, tail, join and other listops take a feed', pairs-of(@l, @ks), -> @a, $k { my @h = (@a ==> head($k)); my @t = (@a ==> tail($k)); my $j = (@a ==> join('-')); my $n = (@a ==> elems()); my $s = (@a ==> sum());
    alike(@h, [@a.head($k)]) && alike(@t, [@a.tail($k)]) && same-str($j, @a.join('-')) && equal($n, +@a) && equal($s, @a.sum) };
law 'a feed does not change its source',      @l, -> @a { my @src = @a.list; my @out; @src ==> map { $_ * 2 } ==> grep { $_ > 4 } ==> @out; alike(@src, [@a.list]) };
law 'a source may be fed back into itself when taken eagerly', @l, -> @a { my @d = @a.list; @d <== grep { $_ % 2 } <== eager @d; my @e = @a.list; @e <== eager grep { $_ % 2 } <== @e; alike(@d, [@a.grep(* % 2)]) && alike(@e, @d) };
law 'an array in the middle of a feed keeps what passed it', @l, -> @a { my @tap; my @out; @out <== map { $_ + 1 } <== @tap <== grep { $_ %% 2 } <== @a; alike(@tap, [@a.grep(* %% 2)]) && alike(@out, [@a.grep(* %% 2).map(* + 1)]) };
law 'feeds of strings: the same chain as methods', @w, -> @a { my @b; @a ==> grep { .chars > 3 } ==> map { .uc } ==> sort() ==> @b; my $joined = (@a ==> map { .substr(0, 1) } ==> join(''));
    alike(@b, [@a.grep(*.chars > 3).map(*.uc).sort]) && same-str($joined, @a.map(*.substr(0, 1)).join) };
law 'a range, a list and a Seq feed alike',   @ks, -> $k { my @r; 1 .. $k ==> map { $_ * 2 } ==> @r; my @s; (1 .. $k).map(* + 0) ==> map { $_ * 2 } ==> @s; my @t; (1 .. $k).List ==> map { $_ * 2 } ==> @t;
    alike(@r, [(1 .. $k).map(* * 2)]) && alike(@s, @r) && alike(@t, @r) };
law 'the stages run in the order written',    @l, -> @a { my @log; my @out; @a ==> map { @log.push('first'); $_ } ==> map { @log.push('second'); $_ } ==> @out; equal(+@log, 2 * @a) && (!@a || @log[0] eq 'first') && alike(@out, [@a.list]) };
law 'feeding into a declaration declares and fills', @l, -> @a { my @b <== map { $_ + 1 } <== @a; @a ==> grep { $_ > 0 } ==> my @c; alike(@b, [@a.map(* + 1)]) && alike(@c, [@a.grep(* > 0)]) };
law 'a feed into an array is lazy at the source', @ks, -> $k { my $calls = 0; my @a <== gather for 1 .. 10 -> $i { $calls++; take $i }; my $before = $calls; my $v = @a[$k - 1]; $before <= 1 && equal($v, $k) && $calls <= $k + 1 };

done-laws;
