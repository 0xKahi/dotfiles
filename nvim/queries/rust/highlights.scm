;; extends

; Raise priority above LSP semantic tokens (125-127) so @keyword.return wins
("return" @keyword.return (#set! priority 130))

([
  "if"
  "else"
  "match"
] @keyword.conditional (#set! priority 130))

([
  "continue"
  "in"
  "loop"
  "while"
] @keyword.repeat (#set! priority 130))

; only `for` loops, not `impl Trait for Type`
(for_expression
  "for" @keyword.repeat (#set! priority 130))

([
  ","
  "."
  ":"
  "::"
  ";"
] @punctuation.delimiter (#set! priority 130))

; custom capture so arrows can have their own color (set in cyberpunk/config.lua)
([
  "->"
  "=>"
] @punctuation.delimiter.arrow (#set! priority 120))
