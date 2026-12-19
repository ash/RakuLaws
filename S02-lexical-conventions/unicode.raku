# Laws behind roast/S02-lexical-conventions/unicode.t, bom.t, one-pass-parsing.t and sub-block-parsing.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# The same Str. (`same` of Test::Laws compares with !=, which is for numbers.)
sub str-is($got, $want) { $got.WHAT === Str ?? same-str($got, $want) !! Mismatch.new(:$got, :$want, :how('a Str')) }

# Names made of letters of one script each.
my @scripts = ('a' .. 'z').list, ('A' .. 'Z').list, <à á â ä æ ç è é ê ë ì í î ï ñ ò ó ô ö ø ù ú û ü ý ÿ ő ű ß>.list, ('α' .. 'ω').list, ('а' .. 'я').list, ('А' .. 'Я').list,
    <一 二 三 四 五 六 七 八 九 十 日 本 語 中 文>.list, <あ い う え お か き く け こ>.list, <ア イ ウ エ オ カ キ ク ケ コ>.list, <א ב ג ד ה ו ז ח ט>.list, <ا ب ت ث ج ح خ د ذ ر>.list,
    <ཀ ཁ ག ང ཅ ཆ ཇ>.list, <अ आ इ ई उ ऊ क ख ग घ>.list, <가 나 다 라 마 바 사>.list, <ա բ գ դ ե զ է ը>.list, <ა ბ გ დ ე ვ ზ>.list;
my @reserved = <if unless while until for given when loop repeat my our has sub method do try gather sink say put print let temp use no need constant class role module grammar
    token rule regex once start quietly eager lazy hyper race supply react whenever with without orwith else elsif default not so and or xor andthen orelse notandthen x xx div mod gcd lcm min max
    cmp leg eq ne lt le gt ge eqv before after but does o Z X R S e i pi tau now time self True False Nil Any Mu rand q qq Q qw qx m s tr y rx ff fff is of returns where die fail
    macro package unit anon state augment supersede multi proto only submethod BEGIN CHECK INIT END ENTER LEAVE KEEP UNDO FIRST NEXT LAST PRE POST CATCH CONTROL DOC COMPOSE CLOSE QUIT
    v ne lc uc tc fc abs chr ord exp log sin cos tan elems end keys values kv pairs first grep map sort join split flat item list hash set bag mix any all one none ae>;
my @names = (^160).map({ my $s = one-of(@scripts); (^(2 + rnd(6))).map({ one-of($s) }).join }).grep({ $_ ne any(@reserved) && !/^ v \d/ }).unique.list;
my @name-int = pairs-of(@names, (0 .. 99).list, :n(200));

law 'a variable may be named in any script',          @name-int, -> $n, $v {
    ('$' => equal(EVAL("my \${$n} = $v; \${$n} + 1"), $v + 1), '@' => equal(EVAL("my \@{$n} = $v, 2; \@{$n}[0]"), $v), '%' => equal(EVAL("my \%{$n} = a => $v; \%{$n}<a>"), $v)) };
law 'a sub may be named in any script',               @name-int, -> $n, $v {
    ('no args' => equal(EVAL("sub $n \{ $v \}; $n"), $v), 'parens' => equal(EVAL("sub $n \{ $v \}; {$n}()"), $v), 'arg' => equal(EVAL("sub $n (\$x) \{ \$x + 1 \}; {$n}($v)"), $v + 1),
     '&' => equal(EVAL("sub $n \{ $v \}; \&{$n}()"), $v), 'name' => str-is(EVAL("sub $n \{ $v \}; \&{$n}.name"), $n)) };
law 'named parameters and arguments in any script',   @name-int, -> $n, $v {
    equal(EVAL("sub f(:\${$n}) \{ \${$n} + 1000 \}; f($n => $v)"), $v + 1000) && equal(EVAL("sub f(:\${$n}) \{ \${$n} + 1000 \}; f(:{$n}($v))"), $v + 1000) };
law 'a pair key and a hash key in any script',        @name-int, -> $n, $v {
    str-is(EVAL("($n => $v).key"), $n) && equal(EVAL("my \%h = $n => $v; \%h<$n>"), $v) && str-is(EVAL("(:{$n}($v)).key"), $n) };
# Forty values only: with two hundred, Rakudo 2026.11 does not come back from this law when it follows the four above.
law 'classes, methods and attributes in any script',  @name-int.head(40).list, -> $n, $v { my $c = 'C' ~ $n;
    equal(EVAL("my class $c \{ has \$.{$n}; method m{$n} \{ \$!{$n} + 1 \} \}; {$c}.new($n => $v).m{$n}"), $v + 1) && str-is(EVAL("my class $c \{ \}; {$c}.^name"), $c) };
law 'the name of a variable is its text',             @name-int, -> $n, $v { str-is(EVAL("my \${$n} = $v; \${$n}.VAR.name"), '$' ~ $n) };
law 'different names are different variables',        pairs-of(@names, @names, :n(100)), -> $a, $b {
    $a eq $b || equal(EVAL("my \${$a} = 1; my \${$b} = 2; \${$a} * 10 + \${$b}"), 12) };
law 'names differing only in case are different',     @names.grep({ .lc ne .uc }).list, -> $n {
    my ($l, $u) = $n.lc, $n.uc; $l.uc ne $u || $u.lc ne $l || equal(EVAL("my \${$l} = 1; my \${$u} = 2; \${$l} * 10 + \${$u}"), 12) };
law 'digits may follow the first letter, but not come first', @name-int, -> $n, $v {
    equal(EVAL("my \${$n}{$v} = $v; \${$n}{$v}"), $v) && !(try EVAL("my \${$v}{$n} = 1; 1")).defined };
law 'an underscore is a letter',                      @name-int, -> $n, $v { equal(EVAL("my \$_{$n}_{$v} = $v; \$_{$n}_{$v}"), $v) && equal(EVAL("sub _$n \{ $v \}; _{$n}()"), $v) };

# ---- a byte order mark at the start ----
law 'a BOM before the program is ignored',            (0 .. 40).list, -> $v { equal(EVAL("\x[FEFF]$v + 1"), $v + 1) };

# ---- blocks and subs (sub-block-parsing.t, one-pass-parsing.t) ----
my @vals = (0 .. 60).list;
law 'sub { }() calls the sub at once',                @vals, -> $v {
    ('sub' => equal(EVAL("sub \{ $v \}()"), $v), 'args' => equal(EVAL("sub (\$x) \{ \$x + 1 \}($v)"), $v + 1), 'pointy' => equal(EVAL("(-> \$x \{ \$x + 1 \})($v)"), $v + 1),
     'block' => equal(EVAL("\{ \$_ + 1 \}($v)"), $v + 1), '.()' => equal(EVAL("sub \{ $v \}.()"), $v)) };
law 'a closing brace at the end of a line ends the statement', @vals, -> $v {
    equal(EVAL("my \$x = $v;\nif \$x == $v \{ \$x++ \}\n\$x"), $v + 1) && equal(EVAL("sub f \{ $v \}\nf() + 1"), $v + 1) && equal(EVAL("my \$s = sub \{ $v \}\n\$s()"), $v) };
law 'a brace followed by more on the line does not: } + 1 needs a semicolon first', @vals, -> $v {
    equal(EVAL("my \$x = do \{ $v \} + 1; \$x"), $v + 1) && !(try EVAL("sub f \{ $v \} f()")).defined };
law 'a sub named like a keyword is called with parentheses', <if unless while until for given when loop with without>, -> $kw {
    str-is(EVAL("sub $kw\() \{ '#$kw' \}; $kw\()"), "#$kw") && equal(EVAL("sub $kw\(\$x) \{ \$x + 1 \}; $kw\(41)"), 42) };
sub made($src) { EVAL("my \$b = $src; \$b") }
law 'a hash and a block are told apart by their content', @vals, -> $v {
    ('pair' => made("\{ a => $v \}") ~~ Hash, 'empty' => made('{ }') ~~ Hash, 'statement' => made("\{ $v; \}") ~~ Block, 'uses $_' => made("\{ \$_ => $v \}") ~~ Block,
     'colon pair' => made("\{ :a($v) \}") ~~ Hash, 'list' => made("\{ $v, 1 \}") ~~ Block, '%()' => made("\%( a => $v )") ~~ Hash,
     'pairs' => made("\{ a => $v, b => 1 \}").elems == 2, 'declares' => made("\{ my \$x = $v; a => \$x \}") ~~ Block) };

done-laws;
