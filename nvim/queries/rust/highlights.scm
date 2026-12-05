;; extends

; Raise priority above LSP semantic tokens (125-127) so @keyword.return wins
("return" @keyword.return (#set! priority 130))

([
  "if"
  "else"
  "match"
] @keyword.conditional (#set! priority 130))
