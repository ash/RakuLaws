# Laws behind roast/S04-declarations/will.t: variables with a block that a phaser runs.
# The programs are text: an implementation without will init refuses the whole of one.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @orders = flat [(0, 1).item, ], (^20).map({ (^(1 + rnd(6))).map({ rnd(2) }).eager.List.item });   # 0, 1 is Roast's: INIT and then will init
law 'will init runs as an INIT does, and among them in their order', @orders, -> $l { our $law-init = ''; my @code = 'INIT $OUR::law-init ~= "%d,";', 'my $v%d will init { $OUR::law-init ~= "%d," };';
    EVAL $l.list.kv.map(-> $i, $k { @code[$k].subst('%d', $i, :g) }).join(' ') ~ ' 1'; same-str($law-init, (^$l.list).map(* ~ ',').join) };
law 'a will init comes after every BEGIN and CHECK, wherever they stand', (<BEGIN CHECK>.combinations(1 .. 2).map(*.List).List X (True, False)).map(*.List).List, -> $phasers, $first { our $law-when = ''; my $v = 'my $v will init { $OUR::law-when ~= "init" };'; my $p = $phasers.map({ "$_ \$OUR::law-when ~= '$_ ';" }).join(' ');
    EVAL(($first ?? "$v $p" !! "$p $v") ~ ' 1'); $law-when.ends-with('init') && so $phasers.map({ $law-when.contains($_) }).all };
law 'the block has the variable as its topic, and sees it by its name too', (<begin check init> X ('$', '@', '%')).map(*.List).List, -> $phaser, $sigil { our $law-same = Nil; EVAL 'my ' ~ $sigil ~ 'own will ' ~ $phaser ~ ' { $OUR::law-same = $_ === ' ~ $sigil ~ 'own }; 1'; $law-same === True };
law 'the phasers that a will gives to a block run as the phasers of the block do: those of the end backwards, post after all', (<leave keep undo>.permutations X (True, False)).map({ (.[0].List, .[1]) }).List, -> $order, $good { my %mark = leave => 'c', keep => 'e', undo => 'f';
    my $wills = $order.map({ "my \$v-$_ will $_ \{ \$s ~= '%mark{$_}' \};" }).join(' '); my $end = $good ?? '1' !! 'Nil';
    same-str(EVAL('my $s = ""; { my $ee will post { $s ~= "d"; 1 }; my $dd will enter { $s ~= "b" }; my $d will pre { $s ~= "a"; 1 }; ' ~ $wills ~ ' ' ~ $end ~ ' }; $s'), 'ab' ~ $order.reverse.grep(* ne ($good ?? 'undo' !! 'keep')).map({ %mark{$_} }).join ~ 'd') };
law 'and each of them has its variable as the topic, and sees it by its name too', <pre enter leave keep undo post>, -> $p { my $end = $p eq 'undo' ?? 'Nil' !! '1'; my $set = $p eq 'pre' | 'enter' ?? '' !! '= 42';
    alike(EVAL('my @seen; { my $v ' ~ "will $p" ~ ' { @seen.push($_ === $v, $_.defined); 1 } ' ~ $set ~ '; ' ~ $end ~ ' }; @seen.List'), (True, ?$set)) };
law 'those of a loop: first once, next in every round and last once, after undo in a round that fails', ((1, 2, 3, 5) X ('', '; Nil')).map(*.List).List, -> $n, $fail {
    same-str(EVAL('my $s = ""; for ^' ~ $n ~ ' { my $j will first { $s ~= "a" if $_ === $j; 1 }; my $k will next { $s ~= "b" if $_ === $k; 1 }; my $l will last { $s ~= "c" if $_ === $l; 1 }; my $u will undo { $s ~= "e" if $_ === $u }; 1' ~ $fail ~ ' }; $s'), 'a' ~ ($fail ?? 'eb' !! 'b') x $n ~ 'c') };

done-laws;
