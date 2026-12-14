;; extends

; Draw the delimiters of attributes (#[...], #![...]) in the attribute color, so
; `#[derive(Debug)]` reads as one unit instead of peach text in gray brackets.
; Priority beats the stock @punctuation.* captures on the same nodes.
(attribute_item
  [ "#" "[" "]" ] @attribute
  (#set! priority 105))

(inner_attribute_item
  [ "#" "!" "[" "]" ] @attribute
  (#set! priority 105))

; Brackets inside the attribute's arguments, nested ones included: cfg(all(unix, test))
((token_tree
  [ "(" ")" "[" "]" ] @attribute)
  (#has-ancestor? @attribute attribute_item inner_attribute_item)
  (#set! priority 105))
