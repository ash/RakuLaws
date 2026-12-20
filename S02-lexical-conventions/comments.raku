# Laws behind roast/S02-lexical-conventions/comments.t, pod-in-multi-line-exprs.t, finish-pod.t and roast/S02-literals/pod.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Arithmetic expressions as lists of tokens, so that something can be put between any two of them.
sub expr(Int $depth) {
    return (~rnd(50),) if $depth == 0 || rnd(4) == 0;
    given rnd(4) {
        when 0  { ('(', |expr($depth - 1), ')') }
        when 1  { (|expr($depth - 1), one-of(<max gcd lcm>), |expr($depth - 1)) }
        default { (|expr($depth - 1), one-of(<+ - *>), |expr($depth - 1)) }
    }
}
my @exprs = (^120).map({ expr(1 + rnd(3)).List.item }).grep(*.elems > 1).list;
sub plain($e) { EVAL $e.join(' ') }
# The tokens with $between($i) after token $i.
sub woven($e, &between) { $e.kv.map(-> $i, $t { $t ~ ' ' ~ between($i) }).join(' ') }

my @texts = flat 'a comment', '', 'say 1; die', '1 + 1', "it's", '"quoted', 'q{', '=begin pod', 'ünï cödé 日本', '#', '##', '#`', '\\', 'END', '$x @y %z &w', ascii-strings(:n(40));

# ---- comments to the end of the line ----
my @expr-text-at = pairs-of(@exprs, @texts, :n(150)).map(-> ($e, $t) { ($e, $t, rnd($e.elems)) }).List;      # and the token to put it after
law 'a # comment after any token does not change the value', @expr-text-at, -> $e, $t, $at {
    equal(EVAL(woven $e, { $_ == $at ?? "# $t\n" !! '' }), plain($e)) };
law 'a # comment after every token does not change the value', pairs-of(@exprs, @texts, :n(150)), -> $e, $t {
    equal(EVAL(woven $e, { "#$t\n" }), plain($e)) };
law 'a program that ends in a comment without a line end', pairs-of(@exprs, @texts, :n(100)), -> $e, $t { equal(EVAL($e.join(' ') ~ " # $t"), plain($e)) };
law 'lines that are only comments, before and after',      pairs-of(@exprs, @texts, :n(100)), -> $e, $t {
    equal(EVAL("# $t\n#$t\n\n" ~ $e.join(' ') ~ "\n#$t\n# $t"), plain($e)) };
law '# in a string is not a comment',                      @texts.grep({ !.contains("'") && !.contains('\\') }).list, -> $t {
    EVAL("'a # $t'") eq "a # $t" && EVAL("q[#$t] ~ 'x'") eq "#{$t}x" };

# ---- embedded comments ----
my @brackets = '(' => ')', '[' => ']', '{' => '}', '<' => '>', '«' => '»', '（' => '）', '〈' => '〉', '「' => '」', '『' => '』', '⁅' => '⁆', '❨' => '❩', '❰' => '❱', '⟦' => '⟧', '⦓' => '⦔', '【' => '】';
my @inner = @texts.grep({ $_ !~~ / <[ ( ) \[ \] { } < > ]> / }).list;
my @embedded = (^200).map({ my $b = one-of(@brackets); (one-of(@exprs), $b.key, $b.value, one-of(@inner)) }).list;
my @embedded-at = @embedded.map(-> ($e, $o, $c, $t) { ($e, $o, $c, $t, rnd($e.elems)) }).List;
law 'an embedded comment between any two tokens does not change the value', @embedded-at, -> $e, $o, $c, $t, $at {
    equal(EVAL(woven $e, { $_ == $at ?? '#`' ~ $o ~ $t ~ $c !! '' }), plain($e)) };
law 'an embedded comment after every token does not change the value',      @embedded, -> $e, $o, $c, $t {
    equal(EVAL(woven $e, { '#`' ~ $o ~ " $t " ~ $c }), plain($e)) };
law 'an embedded comment may run over several lines',       @embedded, -> $e, $o, $c, $t {
    equal(EVAL(woven $e, { $_ == 0 ?? '#`' ~ $o ~ "\n $t \n\n $t\n" ~ $c !! '' }), plain($e)) };
law 'balanced brackets of the same kind nest inside it',    @embedded, -> $e, $o, $c, $t {
    equal(EVAL(woven $e, { $_ == 0 ?? '#`' ~ $o ~ $t ~ $o ~ $t ~ $o ~ $c ~ $c ~ $t ~ $c !! '' }), plain($e)) };
law 'doubled brackets let a single one stand inside',       @embedded, -> $e, $o, $c, $t {
    equal(EVAL(woven $e, { $_ == 0 ?? '#`' ~ $o ~ $o ~ " $t $c $t $o " ~ $c ~ $c !! '' }), plain($e)) };
law 'tripled brackets too',                                 @embedded, -> $e, $o, $c, $t {
    equal(EVAL(woven $e, { $_ == 0 ?? '#`' ~ $o x 3 ~ " $c$c $t $o$o " ~ $c x 3 !! '' }), plain($e)) };
law 'an embedded comment needs no space around it',         pairs-of((0 .. 50).list, (0 .. 50).list, :n(100)), -> $a, $b {
    equal(EVAL($a ~ '#`(x)+#`[y]' ~ $b), $a + $b) && equal(EVAL('#`(start)' ~ $a ~ '*' ~ $b ~ '#`(end)'), $a * $b) };
law 'what follows an embedded comment on its line is still code', @embedded, -> $e, $o, $c, $t {
    equal(EVAL('#`' ~ $o ~ $t ~ $c ~ ' ' ~ $e.join(' ')), plain($e)) };
law '#` not followed by a bracket is an error',             pairs-of(@exprs, (' ', "\t", "\n", 'x', '1', '-'), :n(60)), -> $e, $ch {
    !(try EVAL($e.join(' ') ~ ' #`' ~ $ch ~ "(c)")).defined };
law 'an unclosed embedded comment is an error',             @embedded, -> $e, $o, $c, $t { !(try EVAL($e.join(' ') ~ ' #`' ~ $o ~ $t)).defined };

# ---- pod ----
sub statement($e) { 'my $v = ' ~ $e.join(' ') ~ ";\n" }
my @pods = "=begin pod\nSome text.\n=end pod\n", "=begin comment\n\$v = 0; die;\n=end comment\n", "=begin pod\n=head1 Title\n\nA paragraph\nof two lines.\n\n=item one\n=item two\n\n=end pod\n",
    "=for comment\n\$v = 0;\nstill the comment\n\n", "=comment \$v = 0;\n\n", "=head1 A heading\n\n", "=begin code\n\$v = 0;\n=end code\n", "=begin pod\n\n    indented code\n\n=end pod\n",
    "=begin table\na | b\n1 | 2\n=end table\n", "=for head2\nA heading\nin two lines\n\n", "=begin pod\n=begin nested\ntext\n=end nested\n=end pod\n", "=pod one paragraph\nthat goes on\n\n", "=para text\n\n",
    "=begin  pod  :key<value>\ntext\n=end  pod\n", "=begin something-else\nwhatever\n=end something-else\n";
my @with-pod = pairs-of(@exprs, @pods, :n(200));
law 'a pod block between statements does not change the program', @with-pod, -> $e, $p { equal(EVAL(statement($e) ~ $p ~ '$v'), plain($e)) };
law 'a pod block before the first statement',               @with-pod, -> $e, $p { equal(EVAL($p ~ statement($e) ~ '$v'), plain($e)) };
law 'a pod block after the last statement',                 @with-pod, -> $e, $p { equal(EVAL(statement($e) ~ "\$v;\n" ~ $p), plain($e)) };
law 'several pod blocks in a row',                          pairs-of(@with-pod, @pods, :n(150)), -> $ep, $q { my ($e, $p) = $ep.list;
    equal(EVAL(statement($e) ~ $p ~ $q ~ $p ~ '$v'), plain($e)) };
my @with-pod-at = @with-pod.map(-> ($e, $p) { ($e, $p, rnd($e.elems - 1)) }).List;
law 'a pod block between the lines of one expression',      @with-pod-at, -> $e, $p, $at {
    equal(EVAL(woven $e, { $_ == $at ?? "\n$p" !! '' }), plain($e)) };
law 'a pod block inside a block and inside a sub',          @with-pod, -> $e, $p {
    equal(EVAL("\{\n" ~ statement($e) ~ $p ~ "\$v\n\}"), plain($e)) && equal(EVAL("sub f \{\n$p" ~ statement($e) ~ "\$v\n\}\nf()"), plain($e)) };
law 'pod does not show in $=pod of the value but the code still runs: =finish ends the program text', pairs-of(@exprs, @texts, :n(100)), -> $e, $t {
    equal(EVAL(statement($e) ~ "\$v\n=finish\n$t\n))) not code at all \{\{\n"), plain($e)) };
law '= at the start of a line in a string or after an operand is not pod', (1 .. 40).list, -> $n {
    equal(EVAL("my \$v\n= $n;\n\$v"), $n) && EVAL("'a\n=begin pod\nb'").lines.elems == 3 };

done-laws;
